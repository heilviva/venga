enum AchievementType { firstSupplement, weekStreak, firstDiaryEntry }

class AchievementModel {
  final AchievementType type;
  final DateTime achievedAt;
  final String title;
  final String description;

  const AchievementModel({
    required this.type,
    required this.achievedAt,
    required this.title,
    required this.description,
  });
}


