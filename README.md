# CyberIntel AI

CyberIntel AI is a mobile app that sends security analysts network threat alerts and explains each one. This repository holds the whole project.

| Folder | Contents |
|---|---|
| `ai/` | The detection engine: XGBoost classifier, Isolation Forest anomaly score, severity score, SHAP explanations, and the FastAPI `/detect` service |
| `app/` | The Flutter mobile app (currently running on mock data) |
| `worker/` | Planned: the simulation and push worker that connects the engine to the app |

## How the parts fit

The engine takes one network flow and returns the attack category, a severity score, an `alert` flag and the reasons behind the decision. The app shows the resulting incidents to analysts and lets them change the status and add notes.

## Run the AI engine

All commands run from inside `ai/`. See `ai/README.md` for the data setup and the full details.

```powershell
cd ai
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt --extra-index-url https://download.pytorch.org/whl/cpu
python -m uvicorn service.main:app --port 8000
```

The trained models are included, so the service starts without any data.

## Run the app

```powershell
cd app
flutter pub get
flutter run
```

The app currently reads its data from `app/assets/mock/`. Test accounts are in `app/assets/mock/users.json`.

## Status

- AI engine: complete, 10-class macro F1 0.514 on the official UNSW-NB15 test partition, about 96 ms per event.
- Mobile app: all screens built on mock data.
- Backend and live connection: in progress.

## Notes

- The UNSW-NB15 dataset is not included and must be downloaded separately.
- Secrets such as Firebase service-account keys must never be committed. The root `.gitignore` excludes them.