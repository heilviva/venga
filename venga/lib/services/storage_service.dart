import 'package:hive_flutter/hive_flutter.dart';

class StorageService {
  static const String supplementsBox = 'supplements_box';
  static const String diaryBox = 'diary_box';
  static const String achievementsBox = 'achievements_box';
  static const String themeBox = 'theme_box';
  static const String authBox = 'auth_box';
  static const String profileBox = 'profile_box';

  static Future<void> initialize() async {
    await Hive.initFlutter();
    // In a full impl, register Hive TypeAdapters here.
    await Hive.openBox(supplementsBox);
    await Hive.openBox(diaryBox);
    await Hive.openBox(achievementsBox);
    await Hive.openBox(themeBox);
    await Hive.openBox(authBox);
    await Hive.openBox(profileBox);
  }
}


