import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/recognition_result.dart';

/// Handles HTTP communication with the FastAPI YOLO backend.
class ApiService {
  /// Checks GET /health to verify whether the backend is reachable.
  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse(AppConfig.healthEndpoint))
          .timeout(const Duration(seconds: 8));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Sends an image file to POST /predict and parses the detected faces list.
  static Future<List<FaceDetection>> predictImage(String imagePath) async {
    final uri = Uri.parse(AppConfig.predictEndpoint);
    final request = http.MultipartRequest("POST", uri);

    request.files.add(await http.MultipartFile.fromPath("file", imagePath));

    final streamedResponse =
        await request.send().timeout(const Duration(seconds: 45));
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      String detail = "Server returned ${response.statusCode}";
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded["detail"] != null) {
          detail = decoded["detail"].toString();
        }
      } catch (_) {}
      throw Exception(detail);
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawFaces = decoded["faces"] as List<dynamic>? ?? [];

    return rawFaces
        .map((item) => FaceDetection.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
