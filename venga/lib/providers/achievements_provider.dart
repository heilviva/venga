import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/achievement.dart';
import '../services/storage_service.dart';

class AchievementsProvider extends ChangeNotifier {
  final List<AchievementModel> _achievements = [];

  AchievementsProvider() {
    _load();
  }

  List<AchievementModel> get achievements => List.unmodifiable(_achievements);

  Future<void> _load() async {
    final box = Hive.box(StorageService.achievementsBox);
    final list = (box.get('achievements') as List?) ?? [];
    _achievements.clear();
    for (final a in list) {
      _achievements.add(AchievementModel(
        type: AchievementType.values.firstWhere(
          (t) => t.name == a['type'],
          orElse: () => AchievementType.firstSupplement,
        ),
        achievedAt: DateTime.parse(a['achievedAt']),
        title: a['title'] ?? '',
        description: a['description'] ?? '',
      ));
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final box = Hive.box(StorageService.achievementsBox);
    await box.put('achievements', _achievements
        .map((a) => {
              'type': a.type.name,
              'achievedAt': a.achievedAt.toIso8601String(),
              'title': a.title,
              'description': a.description,
            })
        .toList());
  }

  void addAchievement(AchievementModel a) {
    if (_achievements.any((e) => e.type == a.type)) return;
    _achievements.add(a);
    _save();
    notifyListeners();
  }
}


