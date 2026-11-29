/// Data models for YOLO face detections and saved local recognition history.

class FaceDetection {
  final String name;
  final double confidence;
  final List<double> bbox; // [x1, y1, x2, y2] in original image pixel coordinates

  const FaceDetection({
    required this.name,
    required this.confidence,
    required this.bbox,
  });

  factory FaceDetection.fromJson(Map<String, dynamic> json) {
    final rawBox = (json["bbox"] as List<dynamic>? ?? [])
        .map((e) => (e as num).toDouble())
        .toList();

    return FaceDetection(
      name: (json["name"] ?? "Unknown").toString(),
      confidence: (json["confidence"] as num? ?? 0).toDouble(),
      bbox: rawBox.length == 4 ? rawBox : const [0, 0, 0, 0],
    );
  }

  Map<String, dynamic> toJson() => {
        "name": name,
        "confidence": confidence,
        "bbox": bbox,
      };
}

class RecognitionRecord {
  final String id;
  final DateTime timestamp;
  final String source; // "Gallery" or "Camera"
  final String imagePath;
  final List<FaceDetection> faces;

  const RecognitionRecord({
    required this.id,
    required this.timestamp,
    required this.source,
    required this.imagePath,
    required this.faces,
  });

  factory RecognitionRecord.fromJson(Map<String, dynamic> json) {
    final rawFaces = (json["faces"] as List<dynamic>? ?? [])
        .map((e) => FaceDetection.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return RecognitionRecord(
      id: (json["id"] ?? "").toString(),
      timestamp: DateTime.tryParse((json["timestamp"] ?? "").toString()) ??
          DateTime.now(),
      source: (json["source"] ?? "Image").toString(),
      imagePath: (json["imagePath"] ?? "").toString(),
      faces: rawFaces,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "timestamp": timestamp.toIso8601String(),
        "source": source,
        "imagePath": imagePath,
        "faces": faces.map((f) => f.toJson()).toList(),
      };
}
