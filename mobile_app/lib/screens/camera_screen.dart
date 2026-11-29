import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config.dart';
import '../models/recognition_result.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../widgets/face_box_painter.dart';
import '../widgets/results_panel.dart';

/// Dedicated Camera screen for capturing photos and viewing live detections.
class CameraScreen extends StatefulWidget {
  final VoidCallback onHistoryUpdated;

  const CameraScreen({super.key, required this.onHistoryUpdated});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = false;
  bool _hasRunPrediction = false;
  String? _imagePath;
  String? _errorMessage;
  List<FaceDetection> _faces = [];

  Future<void> _capturePhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 92,
    );
    if (picked == null) return;

    setState(() {
      _imagePath = picked.path;
      _faces = [];
      _errorMessage = null;
      _isLoading = true;
      _hasRunPrediction = false;
    });

    try {
      final detected = await ApiService.predictImage(picked.path);
      final record = RecognitionRecord(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        timestamp: DateTime.now(),
        source: "Camera",
        imagePath: picked.path,
        faces: detected,
      );
      await HistoryService.addRecord(record);
      widget.onHistoryUpdated();

      if (!mounted) return;
      setState(() {
        _faces = detected;
        _hasRunPrediction = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            "Could not reach ${AppConfig.predictEndpoint}. (${e.toString()})";
        _hasRunPrediction = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF121827),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF26324D)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Camera Capture",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 340,
                  decoration: BoxDecoration(
                    color: const Color(0xFF080C15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF26324D)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_imagePath == null)
                        const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt_outlined,
                                size: 48, color: Color(0xFF475569)),
                            SizedBox(height: 10),
                            Text("Tap below to open your phone camera"),
                          ],
                        )
                      else
                        AnnotatedFaceImage(
                          imagePath: _imagePath!,
                          faces: _faces,
                        ),
                      if (_isLoading)
                        Container(
                          color: const Color(0xC7080C15),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: Color(0xFF22C55E)),
                              SizedBox(height: 12),
                              Text("Analyzing snapshot..."),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _capturePhoto,
                  icon: const Icon(Icons.camera),
                  label: Text(
                    _imagePath == null ? "Open Camera" : "Take Another Photo",
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ResultsPanel(
            faces: _faces,
            hasRunPrediction: _hasRunPrediction,
            errorMessage: _errorMessage,
          ),
        ],
      ),
    );
  }
}
