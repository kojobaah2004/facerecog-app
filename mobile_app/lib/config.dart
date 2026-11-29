/// Backend API configuration for the Face Recognition System Flutter app.
///
/// Switch [baseUrl] depending on where you are testing:
/// 1. Android Emulator -> "http://10.0.2.2:8000" (maps to your laptop's localhost:8000)
/// 2. Real Phone (same Wi-Fi) -> "http://YOUR_LAPTOP_IP:8000" (e.g. "http://192.168.1.45:8000")
/// 3. Cloud Deployment (Render) -> "https://facerecog-app.onrender.com"
class AppConfig {
  // Default URL for Android Emulator calling the local FastAPI backend
  static const String baseUrl = "http://10.0.2.2:8000";

  // Uncomment this line instead to call your always-on Render deployment:
  // static const String baseUrl = "https://facerecog-app.onrender.com";

  static String get predictEndpoint => "$baseUrl/predict";
  static String get healthEndpoint => "$baseUrl/health";
}
