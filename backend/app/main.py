import json
from collections import Counter as Tally
from contextlib import asynccontextmanager
from datetime import timedelta
from typing import Optional

import httpx
from fastapi import (Depends, FastAPI, HTTPException, Query, WebSocket,
                     WebSocketDisconnect)
from pydantic import BaseModel, Field
from sqlalchemy import func, or_

from . import config, simulation
from .db import Counter, Incident, Note, SessionLocal, Setting, User, init_db, now
from .security import (admin_only, current_user, get_db, make_token,
                       user_from_token, verify_password, worker_or_admin)


@asynccontextmanager
async def lifespan(app):
    init_db()
    yield


app = FastAPI(title="CyberIntel backend", lifespan=lifespan)
STATUSES = ["New", "Confirmed", "False Alarm", "Resolved"]
LEVEL_RANK = {"Low": 0, "Medium": 1, "High": 2, "Critical": 3}


# ---------- basics ----------
@app.get("/health")
def health():
    return {"status": "ok"}


# ---------- auth ----------
class LoginBody(BaseModel):
    email: str
    password: str


@app.post("/auth/login")
def login(body: LoginBody, db=Depends(get_db)):
    user = db.query(User).filter(func.lower(User.email) == body.email.strip().lower()).first()
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(401, "Incorrect email or password")
    return {"token": make_token(user), "user": user.to_dict()}


@app.get("/auth/me")
def me(user: User = Depends(current_user)):
    return user.to_dict()

# ---------- detector (replaceable in tests) ----------
async def call_detector(event: dict) -> dict:
    try:
        async with httpx.AsyncClient(timeout=15) as c:
            r = await c.post(f"{config.AI_URL}/detect", json=event)
    except httpx.HTTPError:
        raise HTTPException(503, "AI service is not reachable")
    if r.status_code != 200:
        raise HTTPException(502, f"AI service error {r.status_code}")
    return r.json()


def get_detector():
    return call_detector


# ---------- live alert hub ----------
class Hub:
    def __init__(self):
        self.clients: set[WebSocket] = set()

    async def send_all(self, message: dict):
        dead = []
        for ws in list(self.clients):
            try:
                await ws.send_text(json.dumps(message))
            except Exception:
                dead.append(ws)
        for ws in dead:
            self.clients.discard(ws)


hub = Hub()


def server_level(db) -> str:
    row = db.get(Setting, "server_alert_level")
    return row.value if row else "High"


def bump(db, key):
    row = db.get(Counter, key)
    if row is None:
        row = Counter(key=key, value=0)
        db.add(row)
    row.value = (row.value or 0) + 1


# ---------- ingest ----------
class IngestBody(BaseModel):
    source_id: str = Field(min_length=1)
    event: dict


async def process_event(db, source_id: str, event: dict, detect) -> dict:
    """Run one event through the detector and store an incident if it is an attack.
    A live alert goes out when the severity reaches the server alert level.
    Used by /ingest and by the Simulation Lab."""
    result = await detect(event)
    bump(db, "events_processed")
    if not result.get("alert"):
        db.commit()
        return {"created": False, "p_attack": result.get("p_attack")}

    inc = Incident(
        source_id=source_id,
        service=str(event.get("service", "-")),
        attack_category=result["attack_category"],
        attack_family=result.get("attack_family"),
        name_is_confident=result.get("name_is_confident", True),
        name_confidence=result.get("name_confidence", 0.0),
        p_attack=result.get("p_attack", 0.0),
        confidence=result["confidence"],
        anomaly_score=result["anomaly_score"],
        severity_score=result["severity_score"],
        severity_level=result["severity_level"],
        status="New",
        evidence_json=json.dumps(result),
    )
    db.add(inc)
    db.commit()
    db.refresh(inc)
    data = inc.to_dict()

    # a live alert goes out only if the severity reaches the server alert level
    if LEVEL_RANK[inc.severity_level] >= LEVEL_RANK[server_level(db)]:
        await hub.send_all({"type": "incident", "incident": data})
    return {"created": True, "incident": data}


@app.post("/ingest")
async def ingest(body: IngestBody, db=Depends(get_db), _=Depends(worker_or_admin),
                 detect=Depends(get_detector)):
    return await process_event(db, body.source_id, body.event, detect)


# ---------- incidents ----------
def _norm(v: Optional[str]) -> Optional[str]:
    return None if v is None or v.strip() == "" or v.lower() == "all" else v.strip()


@app.get("/incidents")
def list_incidents(severity: Optional[str] = None, category: Optional[str] = None,
                   status: Optional[str] = None, query: Optional[str] = None,
                   limit: int = Query(50, ge=1, le=200), offset: int = Query(0, ge=0),
                   db=Depends(get_db), _=Depends(current_user)):
    q = db.query(Incident)
    if _norm(severity):
        q = q.filter(func.lower(Incident.severity_level) == severity.lower())
    if _norm(category):
        q = q.filter(func.lower(Incident.attack_category) == category.lower())
    if _norm(status):
        q = q.filter(func.lower(Incident.status) == status.lower())
    if _norm(query):
        like = f"%{query.strip().lower()}%"
        conds = [func.lower(Incident.attack_category).like(like),
                 func.lower(Incident.attack_family).like(like),
                 func.lower(Incident.source_id).like(like)]
        if query.strip().isdigit():
            conds.append(Incident.id == int(query.strip()))
        q = q.filter(or_(*conds))
    total = q.count()
    rows = q.order_by(Incident.created_at.desc(), Incident.id.desc()).offset(offset).limit(limit).all()
    return {"total": total, "items": [r.to_dict(with_notes=False) for r in rows]}


def _get(db, incident_id: int) -> Incident:
    inc = db.get(Incident, incident_id)
    if not inc:
        raise HTTPException(404, "Incident not found")
    return inc


@app.get("/incidents/{incident_id}")
def get_incident(incident_id: int, db=Depends(get_db), _=Depends(current_user)):
    return _get(db, incident_id).to_dict()


class StatusBody(BaseModel):
    status: str


@app.patch("/incidents/{incident_id}/status")
def set_status(incident_id: int, body: StatusBody, db=Depends(get_db), _=Depends(current_user)):
    if body.status not in STATUSES:
        raise HTTPException(422, f"status must be one of {STATUSES}")
    inc = _get(db, incident_id)
    inc.status = body.status
    db.commit()
    return inc.to_dict()


class NoteBody(BaseModel):
    text: str


@app.post("/incidents/{incident_id}/notes", status_code=201)
def add_note(incident_id: int, body: NoteBody, db=Depends(get_db), user: User = Depends(current_user)):
    text = body.text.strip()
    if not text:
        raise HTTPException(422, "Write a note first")
    if len(text) > 2000:
        raise HTTPException(422, "Note is too long (max 2000 characters)")
    inc = _get(db, incident_id)
    note = Note(incident_id=inc.id, user_name=user.name, note_text=text)
    db.add(note)
    db.commit()
    db.refresh(note)
    return note.to_dict()

# ---------- stats ----------
@app.get("/stats/summary")
def summary(db=Depends(get_db), _=Depends(current_user)):
    counts = dict(db.query(Incident.severity_level, func.count()).group_by(Incident.severity_level).all())
    ev = db.get(Counter, "events_processed")
    return {"low": counts.get("Low", 0), "medium": counts.get("Medium", 0),
            "high": counts.get("High", 0), "critical": counts.get("Critical", 0),
            "events_processed": ev.value if ev else 0, "connection": "live"}


def _dataset(rows, days, offset_minutes=0):
    """Chart data. Times are shifted by the viewer's UTC offset so labels match their clock."""
    shift = timedelta(minutes=offset_minutes)
    cats = Tally(r.attack_category for r in rows)
    sev = Tally(r.severity_level for r in rows)
    svc = Tally(r.service for r in rows)
    over = Tally()
    for r in rows:
        t = r.created_at + shift
        if days == 1:
            bucket = t.replace(minute=0, second=0, microsecond=0)              # the hour
        else:
            bucket = t.replace(hour=0, minute=0, second=0, microsecond=0)      # the day
        over[bucket] += 1
    label = "%H:00" if days == 1 else "%d %b"
    return {
        "by_category": dict(cats.most_common()),
        # sorted by the real time, not by the label text ("01 Dec" must come after "30 Nov")
        "over_time": [{"label": k.strftime(label), "count": v} for k, v in sorted(over.items())],
        "by_severity": {k: sev.get(k, 0) for k in ["Low", "Medium", "High", "Critical"]},
        "top_services": [{"service": k, "count": v} for k, v in svc.most_common(5)],
    }


@app.get("/stats/analytics")
def analytics(tz_offset: int = Query(0, ge=-840, le=840, description="viewer's offset from UTC, in minutes"),
              db=Depends(get_db), _=Depends(current_user)):
    out = {}
    for key, days in (("today", 1), ("7d", 7), ("30d", 30)):
        since = now() - timedelta(days=days)
        rows = db.query(Incident).filter(Incident.created_at >= since).all()
        out[key] = _dataset(rows, days, tz_offset)
    return out


# ---------- settings ----------
class LevelBody(BaseModel):
    level: str


@app.get("/settings/server-alert-level")
def get_level(db=Depends(get_db), _=Depends(current_user)):
    return {"level": server_level(db)}


@app.put("/settings/server-alert-level")
def put_level(body: LevelBody, db=Depends(get_db), _=Depends(admin_only)):
    if body.level not in ("High", "Critical"):
        raise HTTPException(422, "level must be High or Critical")
    row = db.get(Setting, "server_alert_level")
    if row:
        row.value = body.level
    else:
        db.add(Setting(key="server_alert_level", value=body.level))
    db.commit()
    return {"level": body.level}


# ---------- live alerts ----------
@app.websocket("/ws/alerts")
async def ws_alerts(ws: WebSocket, token: str = ""):
    db = SessionLocal()
    try:
        user_from_token(token, db)
    except HTTPException:
        await ws.close(code=4401)
        return
    finally:
        db.close()
    await ws.accept()
    hub.clients.add(ws)
    try:
        while True:
            await ws.receive_text()     # keep-alive; the client may send "ping"
    except WebSocketDisconnect:
        pass
    finally:
        hub.clients.discard(ws)

# ---------- simulation lab (admin only) ----------
sim = simulation.Simulation()


async def _sim_send(source_id: str, event: dict) -> bool:
    """One replayed event, through the same path as /ingest. True if an incident was created."""
    db = SessionLocal()
    try:
        out = await process_event(db, source_id, event, call_detector)
        return out["created"]
    finally:
        db.close()


class SimStartBody(BaseModel):
    scenario: str = "DoS"          # Normal, DoS, Reconnaissance, Exploits
    intensity: str = "Medium"      # Low (2/s), Medium (5/s), High (10/s)
    total: int = Field(100, ge=1, le=2000)


@app.get("/simulation/status")
async def sim_status(_=Depends(admin_only)):
    return sim.status()


@app.post("/simulation/start")
async def sim_start(body: SimStartBody, _=Depends(admin_only)):
    try:
        return sim.start(body.scenario, body.intensity, body.total, _sim_send)
    except simulation.SimulationError as e:
        raise HTTPException(e.status, str(e))


@app.post("/simulation/stop")
async def sim_stop(_=Depends(admin_only)):
    return sim.stop()