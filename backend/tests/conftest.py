"""Shared test setup.

Every test gets a fresh, empty database with the two demo users, and a fake AI detector,
so the tests need neither the AI service nor the real dataset.
"""
import os
import tempfile
from pathlib import Path

# Must be set BEFORE the app is imported: config.py reads it at import time.
_tmp = tempfile.mkdtemp(prefix="cyberintel-tests-")
os.environ["DATABASE_URL"] = f"sqlite:///{Path(_tmp).as_posix()}/test.db"

import pytest
from fastapi.testclient import TestClient

from app import main, simulation
from app.db import Base, SessionLocal, Setting, User, engine
from app.security import hash_password

ANALYST = ("analyst@cyberintel.test", "password123")
ADMIN = ("admin@cyberintel.test", "adminpassword")

# bcrypt is slow on purpose, so hash each password once instead of once per test
_HASHES = {ANALYST[1]: hash_password(ANALYST[1]), ADMIN[1]: hash_password(ADMIN[1])}


def make_result(level="High", category="DoS", score=None):
    """What the AI service would return for an attack."""
    scores = {"Low": 20.0, "Medium": 50.0, "High": 75.0, "Critical": 90.0}
    return {
        "alert": True,
        "p_attack": 0.99,
        "attack_category": category,
        "attack_family": category,
        "name_is_confident": True,
        "name_confidence": 0.9,
        "confidence": 0.9,
        "anomaly_score": 0.5,
        "severity_score": score if score is not None else scores[level],
        "severity_level": level,
        "severity_breakdown": {"confidence": 0.9, "anomaly": 0.5, "category_weight": 0.7},
        "top_features": [],
        "explanation_text": "test explanation",
        "suggested_steps": ["step one"],
    }


async def fake_detector(event: dict) -> dict:
    """Test events say what they want: {'normal': True} or {'level': 'Critical', 'category': 'DoS'}."""
    if event.get("normal"):
        return {"alert": False, "p_attack": 0.01}
    return make_result(event.get("level", "High"), event.get("category", "DoS"))


@pytest.fixture(autouse=True)
def fresh_state(monkeypatch):
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    db = SessionLocal()
    db.add(User(name="Alex Mercer", email=ANALYST[0],
                password_hash=_HASHES[ANALYST[1]], role="analyst"))
    db.add(User(name="Sarah Connor", email=ADMIN[0],
                password_hash=_HASHES[ADMIN[1]], role="admin"))
    db.add(Setting(key="server_alert_level", value="High"))
    db.commit()
    db.close()

    main.app.dependency_overrides[main.get_detector] = lambda: fake_detector
    monkeypatch.setattr(main, "call_detector", fake_detector)   # used by the Simulation Lab
    monkeypatch.setattr(main, "sim", simulation.Simulation())   # no run left over from another test
    yield
    main.app.dependency_overrides.clear()


@pytest.fixture()
def client():
    with TestClient(main.app) as c:
        yield c


def login(client, creds):
    r = client.post("/auth/login", json={"email": creds[0], "password": creds[1]})
    assert r.status_code == 200, r.text
    return r.json()["token"]


@pytest.fixture()
def admin_h(client):
    return {"Authorization": f"Bearer {login(client, ADMIN)}"}


@pytest.fixture()
def analyst_h(client):
    return {"Authorization": f"Bearer {login(client, ANALYST)}"}


WORKER_H = {"X-Worker-Key": "dev-worker-key"}


def ingest(client, event, source="host-1", headers=WORKER_H):
    return client.post("/ingest", json={"source_id": source, "event": event}, headers=headers)
