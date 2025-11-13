class DiaryEntryModel {
  final DateTime date;
  final int mood; // 1..5
  final double sleepHours;
  final String note;

  const DiaryEntryModel({
    required this.date,
    required this.mood,
    required this.sleepHours,
    this.note = '',
  });
}


