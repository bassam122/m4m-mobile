# m4m Flutter App

AI fashion model shot generator — mobile client for model4me.

## Setup

### 1. Install Flutter
https://docs.flutter.dev/get-started/install

### 2. Set your server URL
Edit `lib/services/api_service.dart`:
```dart
const String kBaseUrl = 'http://10.0.2.2:8000'; // Android emulator
// const String kBaseUrl = 'http://192.168.x.x:8000'; // Physical device (use your machine IP)
// const String kBaseUrl = 'https://your-domain.com'; // Production
```

### 3. Install dependencies
```bash
flutter pub get
```

### 4. iOS — add permissions to Info.plist
Copy the keys from `ios/Runner/Info_additions.plist` into your
`ios/Runner/Info.plist` file.

### 5. Run
```bash
# Android emulator
flutter run

# iOS simulator
flutter run -d iPhone

# Physical device
flutter run -d <device-id>
```

## Backend changes required

Deploy `app/api/routers/mobile.py` — a new router added to the backend
that exposes JSON endpoints for the app:

| Endpoint | Description |
|---|---|
| `POST /api/v1/auth/login` | Returns Bearer token |
| `GET  /api/v1/credits` | Current credit balance |
| `POST /api/v1/generate` | Upload image, queue generation |
| `GET  /api/v1/status/{job_id}` | Poll job progress |
| `GET  /api/v1/results/{job_id}` | Get generated image URLs |

## App structure

```
lib/
├── main.dart               # App entry, theme
├── screens/
│   ├── splash_screen.dart  # Startup + auth check
│   ├── login_screen.dart   # Username/password login
│   ├── home_screen.dart    # Image picker + options
│   ├── processing_screen.dart  # Generation progress
│   └── result_screen.dart  # Show + save results
├── services/
│   └── api_service.dart    # All API calls + token storage
└── widgets/
    ├── option_pill.dart    # Selectable pill button
    └── credit_badge.dart   # Credits display in app bar
```
