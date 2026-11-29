import 'dart:io';

import 'package:flutter/material.dart';

import '../models/recognition_result.dart';
import '../services/history_service.dart';
import '../widgets/face_box_painter.dart';

/// History screen displaying the last 10 recognitions stored locally.
class HistoryScreen extends StatelessWidget {
  final List<RecognitionRecord> records;
  final VoidCallback onClearHistory;

  const HistoryScreen({
    super.key,
    required this.records,
    required this.onClearHistory,
  });

  String _formatTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, "0");
    return "${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}";
  }

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history, size: 52, color: Color(0xFF475569)),
              SizedBox(height: 12),
              Text(
                "No recognition history yet",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 6),
              Text(
                "Your last 10 gallery and camera recognitions will be saved here locally.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Last ${records.length} Recognition${records.length == 1 ? '' : 's'}",
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton.icon(
                onPressed: onClearHistory,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text("Clear"),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFFCA5A5),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            itemCount: records.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = records[index];
              final summary = item.faces.isEmpty
                  ? "No face detected"
                  : item.faces
                      .asMap()
                      .entries
                      .map((e) =>
                          "${e.value.name} - ${(e.value.confidence * 100).round()}% - Face ${e.key + 1}")
                      .join("\n");

              final fileExists =
                  item.imagePath.isNotEmpty && File(item.imagePath).existsSync();

              return InkWell(
                onTap: fileExists
                    ? () => _showPreviewDialog(context, item)
                    : null,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF121827),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item.faces.isNotEmpty
                          ? const Color(0x4D22C55E)
                          : const Color(0xFF26324D),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: const Color(0xFF080C15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF26324D)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: fileExists
                            ? Image.file(
                                File(item.imagePath),
                                fit: BoxFit.cover,
                              )
                            : const Icon(Icons.image_not_supported,
                                color: Color(0xFF475569)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item.source,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF22C55E),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  _formatTime(item.timestamp),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              summary,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFFF1F5F9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showPreviewDialog(BuildContext context, RecognitionRecord item) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF121827),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 360,
                width: double.infinity,
                child: AnnotatedFaceImage(
                  imagePath: item.imagePath,
                  faces: item.faces,
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text("Close"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
