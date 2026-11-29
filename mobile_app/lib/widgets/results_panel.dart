import 'package:flutter/material.dart';
import '../models/recognition_result.dart';

/// Displays detected faces ("Kwame - 94% - Face 1") or the empty/no-face prompt.
class ResultsPanel extends StatelessWidget {
  final List<FaceDetection> faces;
  final bool hasRunPrediction;
  final String? errorMessage;

  const ResultsPanel({
    super.key,
    required this.faces,
    required this.hasRunPrediction,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF121827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF26324D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Recognition Results",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: faces.isNotEmpty
                      ? const Color(0x2422C55E)
                      : const Color(0xFF182135),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: faces.isNotEmpty
                        ? const Color(0x5922C55E)
                        : const Color(0xFF26324D),
                  ),
                ),
                child: Text(
                  "${faces.length} ${faces.length == 1 ? 'face' : 'faces'}",
                  style: TextStyle(
                    fontSize: 12,
                    color: faces.isNotEmpty
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (errorMessage != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0x24EF4444),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x59EF4444)),
              ),
              child: Text(
                errorMessage!,
                style: const TextStyle(color: Color(0xFFFECACA), fontSize: 13),
              ),
            ),
          ],
          if (!hasRunPrediction)
            _emptyBox(
              "Results will appear here after you upload an image or take a photo.",
              isWarning: false,
            )
          else if (faces.isEmpty)
            _emptyBox(
              "No face detected, try another image",
              isWarning: true,
            )
          else
            Column(
              children: List.generate(faces.length, (index) {
                final face = faces[index];
                final pct = (face.confidence * 100).round().clamp(0, 100);
                final boxText =
                    face.bbox.map((v) => v.round().toString()).join(", ");

                return Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(
                    bottom: index == faces.length - 1 ? 0 : 10,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF182135),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x4D22C55E)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${face.name} - $pct% - Face ${index + 1}",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF8FAFC),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: pct / 100.0,
                          minHeight: 6,
                          backgroundColor: const Color(0x3394A3B8),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF22C55E),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Box: [$boxText]",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          fontFamily: "monospace",
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _emptyBox(String message, {required bool isWarning}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF182135),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWarning
              ? const Color(0x66F59E0B)
              : const Color(0xFF26324D),
        ),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          color: isWarning
              ? const Color(0xFFFDE68A)
              : const Color(0xFF94A3B8),
        ),
      ),
    );
  }
}
