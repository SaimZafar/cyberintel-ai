# CyberIntel AI: Backend

FastAPI + SQLite. It sits between the detection engine (`../ai`) and the Flutter app (`../app`): it logs users in, asks the engine to judge each event, stores the incidents, serves them to the app and pushes live alerts over a WebSocket.

## Run

From the repo root, with the root `.venv` set up as described in the main `README.md`:

```powershell
cd backend
..\.venv\Scripts\python seed.py                                   # once: database + demo users
..\.venv\Scripts\python -m uvicorn app.main:app --host 0.0.0.0 --port 9000
```

The engine (`ai/`, port 8000) must be running for `/ingest` and the Simulation Lab. Interactive docs: http://127.0.0.1:9000/docs

Run it as a single process (the default). The live-alert hub and the Simulation Lab keep their state in memory.

## Settings (environment variables)

| Variable | Default | Meaning |
|---|---|---|
| `DATABASE_URL` | `sqlite:///./cyberintel.db` | Database |
| `JWT_SECRET` | development value | **Change this before deploying** |
| `JWT_HOURS` | `12` | Login lifetime |
| `AI_URL` | `http://127.0.0.1:8000` | Where the engine runs |
| `WORKER_KEY` | `dev-worker-key` | Shared key for `/ingest`. **Change this before deploying** |

## Endpoints

Everything except `/health` and `/auth/login` needs `Authorization: Bearer <token>`.

| Method and path | Who | What |
|---|---|---|
| `GET /health` | anyone | Status |
| `POST /auth/login` | anyone | `{email, password}` returns `{token, user}` |
| `GET /auth/me` | signed in | The current user |
| `POST /ingest` | worker key or admin | `{source_id, event}`: judge one event, store an incident if it is an attack, push a live alert if it reaches the server level |
| `GET /incidents` | signed in | Filters `severity`, `category`, `status`, `query`; paging `limit`, `offset`; returns `{total, items}` |
| `GET /incidents/{id}` | signed in | One incident with its notes |
| `PATCH /incidents/{id}/status` | signed in | `New`, `Confirmed`, `False Alarm` or `Resolved` |
| `POST /incidents/{id}/notes` | signed in | `{text}` (up to 2000 characters) |
| `GET /stats/summary` | signed in | Counts by severity, events processed |
| `GET /stats/analytics` | signed in | `today`, `7d`, `30d` breakdowns |
| `GET /settings/server-alert-level` | signed in | `High` or `Critical` |
| `PUT /settings/server-alert-level` | admin | `{level}` |
| `WS /ws/alerts?token=...` | signed in | Live incidents as `{type: "incident", incident: {...}}` |
| `GET /simulation/status` | admin | `state`, `scenario`, `intensity`, `events_sent`, `events_total`, `incidents_created`, `error` |
| `POST /simulation/start` | admin | `{scenario, intensity, total}`: replay recorded events (`Normal`, `DoS`, `Reconnaissance`, `Exploits`; `Low`/`Medium`/`High` = 2/5/10 per second) |
| `POST /simulation/stop` | admin | Stop the replay |

An incident is stored only when the engine's `alert` flag is true. Timestamps are UTC with a trailing `Z`.

## Tools

```powershell
..\.venv\Scripts\python tools/send_events.py --category DoS --n 10 --delay 0.5
```

Sends real events from the demo pool to `/ingest`. Options: `--category` (or `all`), `--n`, `--delay`, `--seed`, `--key`, `--url`.

## Tests

```powershell
..\.venv\Scripts\python -m pytest -q
```

33 tests covering login and roles, ingest, incident filters and notes, the server alert level, live alerts and the Simulation Lab. They use a temporary database and a fake detector, so they need neither the engine nor the dataset.