import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recognition_result.dart';

/// Stores the last 10 facial recognition results locally using SharedPreferences.
class HistoryService {
  static const String _storageKey = "face_recognition_history_v1";
  static const int maxItems = 10;

  /// Loads saved history ordered from newest to oldest.
  static Future<List<RecognitionRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => RecognitionRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Prepends a new recognition record and trims history to the last 10 entries.
  static Future<List<RecognitionRecord>> addRecord(RecognitionRecord record) async {
    final current = await loadHistory();
    final updated = [record, ...current].take(maxItems).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(updated.map((r) => r.toJson()).toList()),
    );
    return updated;
  }

  /// Clears all locally stored recognition history.
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
