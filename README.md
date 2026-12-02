# CyberIntel AI

CyberIntel AI is a mobile security console. A detection engine scores network flows, a backend stores the incidents and pushes live alerts, and a Flutter app lets analysts triage them: filter, read the explanation, change the status, add notes and watch alerts arrive in real time.

It is one project for two courses: **Introduction to AI** (the detection engine) and **Mobile App Development** (the app and its backend).

| Folder | Contents |
|---|---|
| `ai/` | The detection engine: XGBoost classifier, Isolation Forest anomaly score, severity score, SHAP explanations, and the FastAPI `/detect` service. See `ai/README.md` |
| `backend/` | FastAPI + SQLite backend: login, incidents, stats, live alerts over WebSocket, the Simulation Lab. See `backend/README.md` |
| `app/` | The Flutter app (Android). See `app/README.md` |

## How the parts fit

```
 demo events                      +-------------+
 (Simulation Lab or      POST     |   backend   |   /detect   +-----------+
  tools/send_events.py) -------> |  :9000      | ----------> |  ai/ :8000|
                                  |  SQLite     | <---------- |  engine   |
                                  +------+------+   decision  +-----------+
                                         |
                       REST + WebSocket  |  /ws/alerts
                                         v
                                  +-------------+
                                  | Flutter app |
                                  +-------------+
```

1. An event (one network flow) reaches the backend at `/ingest`.
2. The backend asks the engine at `/detect` for the decision.
3. If the engine raises an alert, the backend stores an incident.
4. The backend pushes it live to connected phones, but only if its severity reaches the **server alert level**.
5. Each phone shows it only if it also passes the user's own **alert level**. A user's level can never be lower than the server's.

## Features

- Login with roles. Analysts triage incidents; admins can also change the server alert level and use the Simulation Lab.
- Dashboard with counts by severity and events processed. Analytics for today, 7 days and 30 days.
- Incident list with filters (severity, category, status) and search. Detail view with the explanation, the top reasons, suggested steps, status changes and notes.
- Live Alerts tab over a WebSocket, with automatic reconnect.
- Real biometric unlock: fingerprint, then password, on every launch. The app locks again after 30 seconds in the background.
- Simulation Lab (admin): replays recorded UNSW-NB15 events through the real engine at 2, 5 or 10 events per second.

## Run it

You need three things running: the engine, the backend and the app. Commands are for Windows PowerShell.

### 1. One-time setup

Create one virtual environment at the repo root and install both parts:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r ai/requirements.txt --extra-index-url https://download.pytorch.org/whl/cpu
pip install -r backend/requirements.txt
```

Create the database and the two demo users (once):

```powershell
cd backend
..\.venv\Scripts\python seed.py
cd ..
```

### 2. Start the engine (terminal 1)

```powershell
cd ai
..\.venv\Scripts\python -m uvicorn service.main:app --port 8000
```

Wait for "Application startup complete" (10 to 30 seconds). The trained models are included, so no dataset is needed.

### 3. Start the backend (terminal 2)

```powershell
cd backend
..\.venv\Scripts\python -m uvicorn app.main:app --host 0.0.0.0 --port 9000
```

API docs: http://127.0.0.1:9000/docs

### 4. Run the app (terminal 3)

The phone and the laptop must be on the same Wi-Fi. Find the laptop's address with `ipconfig` (the Wi-Fi adapter's IPv4 address), then:

```powershell
cd app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<laptop-ip>:9000
```

On the Android emulator use `http://10.0.2.2:9000`. If a real phone cannot reach the backend, allow the port once in an administrator PowerShell:

```powershell
New-NetFirewallRule -DisplayName "CyberIntel backend" -Direction Inbound -Protocol TCP -LocalPort 9000 -Action Allow -Profile Private
```

The app uses plain HTTP so it can talk to a laptop on the local network. That is for development only; use HTTPS for a real deployment.

### Demo accounts

| Role | Email | Password |
|---|---|---|
| Analyst | `analyst@cyberintel.test` | `password123` |
| Admin | `admin@cyberintel.test` | `adminpassword` |

### Try it

- Log in as admin, open **Settings**, then **Simulation Lab**, pick a scenario and tap **Start Replay**. Watch the **Alerts** tab.
- Or send events from the command line (from `backend/`):

  ```powershell
  ..\.venv\Scripts\python tools/send_events.py --category Exploits --n 20 --delay 0.5
  ```
- As admin, set the **server alert level** to Critical in Settings. High alerts are then stored but no longer pushed.

## Tests

```powershell
cd backend
..\.venv\Scripts\python -m pytest -q      # 33 tests, no engine or dataset needed

cd ..\app
flutter analyze
flutter test
```

## Status

- AI engine: complete. 10-class macro F1 0.514 on the official UNSW-NB15 test partition, about 96 ms per event.
- Backend: complete (auth, ingest, incidents, stats, live alerts, settings, Simulation Lab), with automated tests.
- App: connected to the backend for login, incidents, stats, live alerts, the server alert level and the Simulation Lab. Biometric unlock is real.
- Not built: push notifications while the app is closed, offline cache.

## Notes

- The UNSW-NB15 dataset is not included and must be downloaded separately (see `ai/README.md`). The Simulation Lab uses a small recorded sample, `ai/data/processed/demo_pool.parquet`.
- The default `JWT_SECRET` and `WORKER_KEY` are for development. Set your own through environment variables before deploying anywhere. `/detect` has no authentication and must stay on a private network.
- Analytics hour labels are shown in UTC.
- Secrets such as Firebase service-account keys must never be committed. The root `.gitignore` excludes them.