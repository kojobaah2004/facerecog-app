# Face Recognition System — Flutter Mobile App

Matches the dark theme and features of the web frontend and connects to the same FastAPI YOLO backend (`POST /predict` and `GET /health`).

## Features
- **Home Screen:** Upload from Gallery, Take Photo with Camera, green bounding boxes + labels drawn directly over the image, and results list (`"Name - 94% - Face 1"`).
- **Camera Screen:** Dedicated photo capture tab with automatic bounding-box rendering.
- **History Screen:** Automatically saves the last **10** recognitions locally using `shared_preferences`.

## Backend URL Configuration (`lib/config.dart`)
Open `lib/config.dart` and choose the URL that matches your setup:
- **Android Emulator (default):** `http://10.0.2.2:8000`
- **Real Phone on same Wi-Fi:** Change to your laptop's IPv4 address (e.g., `http://192.168.1.45:8000`, and start uvicorn with `--host 0.0.0.0 --port 8000`)
- **Live Render Server (works anywhere):** Uncomment `https://facerecog-app.onrender.com`

## Setup & Run Steps (when Flutter SDK is ready)
```bash
cd mobile_app
flutter create .
flutter pub get
flutter run
```

### Android Cleartext HTTP Note (for local `http://10.0.2.2:8000`)
After running `flutter create .`, open `android/app/src/main/AndroidManifest.xml` and add `android:usesCleartextTraffic="true"` inside the `<application ...>` tag so Android allows `http://` calls to your local laptop server (not needed if using your `https://...onrender.com` URL).

### iOS Camera/Gallery Permissions
After running `flutter create .` on macOS, add `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` to `ios/Runner/Info.plist`.
