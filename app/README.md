# CyberIntel AI: Flutter app

The mobile console for CyberIntel AI. See the main `README.md` in the repo root for the whole project and how to start the engine and the backend.

## Run

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<laptop-ip>:9000
```

`API_BASE_URL` is the backend's address. A real phone must be on the same Wi-Fi as the laptop; on the Android emulator use `http://10.0.2.2:9000`. Demo accounts are listed in the main README.

## Structure

| Path | Contents |
|---|---|
| `lib/screens/` | The screens: splash, biometric, login, dashboard, incidents, live alerts, analytics, settings, Simulation Lab |
| `lib/providers/` | Riverpod state (login, filters, live alerts, alert levels, simulation) |
| `lib/data/repositories/` | Interfaces for each data source |
| `lib/data/api/` | The real implementations, using the backend |
| `lib/data/mock/` | The original mock implementations, kept for offline demos and tests |
| `lib/services/` | Biometric unlock (`local_auth`) |
| `lib/app/` | Router, theme and API configuration |

Screens never call the backend directly: they read providers, and the providers use repositories. Swapping mock data for the API only changed the providers.

## Checks

```powershell
flutter analyze
flutter test
```

## Notes

- Android only so far. The manifest allows plain HTTP for local development.
- Biometric unlock asks for the fingerprint on every launch, then the password, and again after 30 seconds in the background. It needs a fingerprint or screen lock set up on the phone.