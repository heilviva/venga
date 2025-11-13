import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/diary_entry.dart';
import '../services/storage_service.dart';

class DiaryProvider extends ChangeNotifier {
  final Map<DateTime, DiaryEntryModel> _entries = {};

  DiaryProvider() {
    _load();
  }

  Map<DateTime, DiaryEntryModel> get entries => Map.unmodifiable(_entries);

  Future<void> _load() async {
    final box = Hive.box(StorageService.diaryBox);
    final list = (box.get('entries') as List?) ?? [];
    _entries.clear();
    for (final e in list) {
      final date = DateTime.parse(e['date']);
      _entries[DateTime(date.year, date.month, date.day)] = DiaryEntryModel(
        date: date,
        mood: e['mood'],
        sleepHours: (e['sleepHours'] as num).toDouble(),
        note: e['note'] ?? '',
      );
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final box = Hive.box(StorageService.diaryBox);
    await box.put('entries', _entries.values
        .map((e) => {
              'date': e.date.toIso8601String(),
              'mood': e.mood,
              'sleepHours': e.sleepHours,
              'note': e.note,
            })
        .toList());
  }

  void upsert(DiaryEntryModel entry) {
    final key = DateTime(entry.date.year, entry.date.month, entry.date.day);
    _entries[key] = entry;
    _save();
    notifyListeners();
  }
}


