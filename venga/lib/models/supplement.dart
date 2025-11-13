// lib/models/supplement.dart


enum IntakeTimeOfDay { morning, afternoon, evening, night }

class SupplementTime {
  final int hour;
  final int minute;
  final IntakeTimeOfDay period;

  const SupplementTime({
    required this.hour,
    required this.minute,
    required this.period,
  });

  String get formatted =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

enum SchedulePattern { daily, weekdays, alternate }

class Supplement {
  final String id;
  final String name;
  final String description;
  final String dosage;
  final List<SupplementTime> times;
  final SchedulePattern schedule;

  const Supplement({
    required this.id,
    required this.name,
    required this.description,
    required this.dosage,
    this.times = const [],
    this.schedule = SchedulePattern.daily,
  });
}

class IntakeLog {
  final String supplementId;
  final DateTime date;
  final int? timeIndex;

  const IntakeLog({
    required this.supplementId,
    required this.date,
    this.timeIndex,
  });
}

class DiaryEntry {
  final DateTime date;
  final int mood; // 1..5
  final double sleepHours;
  final String note;

  const DiaryEntry({
    required this.date,
    required this.mood,
    required this.sleepHours,
    this.note = '',
  });
}

enum AchievementType { firstSupplement, weekStreak, firstDiaryEntry }

class Achievement {
  final AchievementType type;
  final DateTime achievedAt;

  const Achievement({
    required this.type,
    required this.achievedAt,
  });
}