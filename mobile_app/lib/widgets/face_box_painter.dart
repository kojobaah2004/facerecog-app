import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../models/recognition_result.dart';

/// Displays an image from [imagePath] and overlays green bounding boxes
/// with "Name 94%" labels for every detected face.
class AnnotatedFaceImage extends StatefulWidget {
  final String imagePath;
  final List<FaceDetection> faces;

  const AnnotatedFaceImage({
    super.key,
    required this.imagePath,
    required this.faces,
  });

  @override
  State<AnnotatedFaceImage> createState() => _AnnotatedFaceImageState();
}

class _AnnotatedFaceImageState extends State<AnnotatedFaceImage> {
  ui.Image? _decodedImage;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant AnnotatedFaceImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (!mounted) return;
      setState(() {
        _decodedImage = frame.image;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _decodedImage = null;
        _loadError = "Unable to load image preview";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return Center(
        child: Text(
          _loadError!,
          style: const TextStyle(color: Color(0xFF94A3B8)),
        ),
      );
    }

    final img = _decodedImage;
    if (img == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF22C55E)),
      );
    }

    // FittedBox + SizedBox(img.width, img.height) ensures bounding box coordinates
    // in original pixel space scale proportionally with zero distortion.
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: img.width.toDouble(),
        height: img.height.toDouble(),
        child: CustomPaint(
          painter: _FaceBoxPainter(image: img, faces: widget.faces),
        ),
      ),
    );
  }
}

class _FaceBoxPainter extends CustomPainter {
  final ui.Image image;
  final List<FaceDetection> faces;

  _FaceBoxPainter({required this.image, required this.faces});

  @override
  void paint(Canvas canvas, Size size) {
    // Draw the base image
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: image,
      fit: BoxFit.fill,
    );

    final baseScale = math.max(size.width, size.height) / 700.0;
    final strokeWidth = math.max(2.0, 3.0 * baseScale);
    final fontSize = math.max(14.0, 18.0 * baseScale);
    final padX = math.max(6.0, 8.0 * baseScale);
    final padY = math.max(4.0, 5.0 * baseScale);

    final boxPaint = Paint()
      ..color = const Color(0xFF22C55E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final labelBgPaint = Paint()
      ..color = const Color(0xFF22C55E)
      ..style = PaintingStyle.fill;

    for (final face in faces) {
      final x1 = face.bbox[0];
      final y1 = face.bbox[1];
      final x2 = face.bbox[2];
      final y2 = face.bbox[3];

      // Draw green bounding box around detected face
      canvas.drawRect(Rect.fromLTRB(x1, y1, x2, y2), boxPaint);

      final pct = (face.confidence * 100).round();
      final textSpan = TextSpan(
        text: "${face.name} $pct%",
        style: TextStyle(
          color: const Color(0xFF052E16),
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      );

      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      final pillW = textPainter.width + padX * 2;
      final pillH = textPainter.height + padY * 2;
      final labelX = math.max(0.0, math.min(x1, size.width - pillW));
      final labelY = y1 - pillH >= 0 ? y1 - pillH : math.max(0.0, y1);

      canvas.drawRect(
        Rect.fromLTWH(labelX, labelY, pillW, pillH),
        labelBgPaint,
      );
      textPainter.paint(canvas, Offset(labelX + padX, labelY + padY));
    }
  }

  @override
  bool shouldRepaint(covariant _FaceBoxPainter oldDelegate) {
    return oldDelegate.image != image || oldDelegate.faces != faces;
  }
}
