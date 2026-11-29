import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config.dart';
import '../models/recognition_result.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../widgets/face_box_painter.dart';
import '../widgets/results_panel.dart';

/// Home screen: mirrors the dark web UI with Upload from Gallery,
/// Take Photo with Camera, bounding-box preview, and recognition results.
class HomeScreen extends StatefulWidget {
  final VoidCallback onHistoryUpdated;

  const HomeScreen({super.key, required this.onHistoryUpdated});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();

  bool? _apiOnline;
  bool _isLoading = false;
  bool _hasRunPrediction = false;
  String? _imagePath;
  String? _errorMessage;
  List<FaceDetection> _faces = [];

  @override
  void initState() {
    super.initState();
    _checkApi();
  }

  Future<void> _checkApi() async {
    final ok = await ApiService.checkHealth();
    if (mounted) {
      setState(() => _apiOnline = ok);
    }
  }

  Future<void> _pickAndPredict(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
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
        source: source == ImageSource.camera ? "Camera" : "Gallery",
        imagePath: picked.path,
        faces: detected,
      );
      await HistoryService.addRecord(record);
      widget.onHistoryUpdated();

      if (!mounted) return;
      setState(() {
        _faces = detected;
        _hasRunPrediction = true;
        _apiOnline = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            "Could not reach ${AppConfig.predictEndpoint}. (${e.toString()})";
        _hasRunPrediction = true;
        _apiOnline = false;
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
          _buildStatusHeader(),
          const SizedBox(height: 14),
          _buildViewportCard(),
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

  Widget _buildStatusHeader() {
    final color = _apiOnline == true
        ? const Color(0xFF22C55E)
        : (_apiOnline == false ? const Color(0xFFEF4444) : const Color(0xFFF59E0B));
    final label = _apiOnline == true
        ? "API is running"
        : (_apiOnline == false ? "API offline" : "Checking API...");

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            AppConfig.baseUrl,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
          ),
        ),
        InkWell(
          onTap: _checkApi,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF121827),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFF26324D)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildViewportCard() {
    return Container(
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
            "Detection Viewport",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Container(
            height: 320,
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
                      Icon(Icons.face_retouching_natural,
                          size: 48, color: Color(0xFF475569)),
                      SizedBox(height: 10),
                      Text(
                        "Upload from gallery or take a photo",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Supports JPG and PNG images",
                        style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                      ),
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
                        Text("Analyzing faces..."),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed:
                _isLoading ? null : () => _pickAndPredict(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text("Upload from Gallery"),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22C55E),
              foregroundColor: const Color(0xFF052E16),
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed:
                _isLoading ? null : () => _pickAndPredict(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text("Take Photo with Camera"),
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFF182135),
              foregroundColor: const Color(0xFFF1F5F9),
              side: const BorderSide(color: Color(0xFF26324D)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
