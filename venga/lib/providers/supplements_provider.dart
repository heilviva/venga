import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/supplement.dart';
import '../services/storage_service.dart';
import '../services/notifications_service.dart';

class SupplementsProvider extends ChangeNotifier {
  final List<Supplement> _supplements = [];
  final List<IntakeLog> _intakeLogs = [];
  final List<Supplement> _catalogSupplements = []; // Добавки в каталоге
  String? _currentUserId;

  SupplementsProvider() {
    _load();
  }

  List<Supplement> get supplements => List.unmodifiable(_supplements);
  List<IntakeLog> get intakeLogs => List.unmodifiable(_intakeLogs);
  List<Supplement> get catalogSupplements => List.unmodifiable(_catalogSupplements);

  // Обновляем пользователя при смене аккаунта
  void setCurrentUser(String? userId) {
    if (_currentUserId != userId) {
      _currentUserId = userId;
      // Используем addPostFrameCallback для безопасного обновления
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _load();
      });
    }
  }

  Future<void> _load() async {
    final box = Hive.box(StorageService.supplementsBox);
    
    // Загружаем личные добавки пользователя
    final userKey = _currentUserId != null ? 'user_${_currentUserId}' : 'default';
    final userData = box.get(userKey) as Map?;
    
    _supplements.clear();
    _intakeLogs.clear();
    
    if (userData != null) {
      final list = (userData['supplements'] as List?) ?? [];
      for (final s in list) {
        final scheduleName = (s['schedule'] as String?) ?? SchedulePattern.daily.name;
        final timesRaw = (s['times'] as List?) ?? [];
        final times = <SupplementTime>[];
        for (final t in timesRaw) {
          times.add(SupplementTime(
            hour: (t['hour'] as num).toInt(),
            minute: (t['minute'] as num).toInt(),
            period: IntakeTimeOfDay.values.firstWhere(
              (p) => p.name == t['period'],
              orElse: () => IntakeTimeOfDay.morning,
            ),
          ));
        }
        _supplements.add(Supplement(
          id: s['id'],
          name: s['name'],
          description: s['description'] ?? '',
          dosage: s['dosage'] ?? '',
          schedule: SchedulePattern.values.firstWhere(
            (e) => e.name == scheduleName,
            orElse: () => SchedulePattern.daily,
          ),
          times: times,
        ));
      }
      final logs = (userData['intakeLogs'] as List?) ?? [];
      for (final l in logs) {
        _intakeLogs.add(IntakeLog(
          supplementId: l['supplementId'],
          date: DateTime.parse(l['date']),
          timeIndex: l['timeIndex'],
        ));
      }
    }
    
    // Загружаем каталог добавок (общий для всех)
    final catalogData = box.get('catalog') as Map?;
    _catalogSupplements.clear();
    if (catalogData != null) {
      final catalogList = (catalogData['supplements'] as List?) ?? [];
      for (final s in catalogList) {
        final scheduleName = (s['schedule'] as String?) ?? SchedulePattern.daily.name;
        final timesRaw = (s['times'] as List?) ?? [];
        final times = <SupplementTime>[];
        for (final t in timesRaw) {
          times.add(SupplementTime(
            hour: (t['hour'] as num).toInt(),
            minute: (t['minute'] as num).toInt(),
            period: IntakeTimeOfDay.values.firstWhere(
              (p) => p.name == t['period'],
              orElse: () => IntakeTimeOfDay.morning,
            ),
          ));
        }
        _catalogSupplements.add(Supplement(
          id: s['id'],
          name: s['name'],
          description: s['description'] ?? '',
          dosage: s['dosage'] ?? '',
          schedule: SchedulePattern.values.firstWhere(
            (e) => e.name == scheduleName,
            orElse: () => SchedulePattern.daily,
          ),
          times: times,
        ));
      }
    }
    
    notifyListeners();
  }

  Future<void> _save() async {
    final box = Hive.box(StorageService.supplementsBox);
    final userKey = _currentUserId != null ? 'user_${_currentUserId}' : 'default';
    
    await box.put(userKey, {
      'supplements': _supplements
          .map((s) => {
                'id': s.id,
                'name': s.name,
                'description': s.description,
                'dosage': s.dosage,
                'schedule': s.schedule.name,
                'times': s.times
                    .map((t) => {
                          'hour': t.hour,
                          'minute': t.minute,
                          'period': t.period.name,
                        })
                    .toList(),
              })
          .toList(),
      'intakeLogs': _intakeLogs
          .map((l) => {
                'supplementId': l.supplementId,
                'date': l.date.toIso8601String(),
                'timeIndex': l.timeIndex,
              })
          .toList(),
    });
  }

  Future<void> _saveCatalog() async {
    final box = Hive.box(StorageService.supplementsBox);
    await box.put('catalog', {
      'supplements': _catalogSupplements
          .map((s) => {
                'id': s.id,
                'name': s.name,
                'description': s.description,
                'dosage': s.dosage,
                'schedule': s.schedule.name,
                'times': s.times
                    .map((t) => {
                          'hour': t.hour,
                          'minute': t.minute,
                          'period': t.period.name,
                        })
                    .toList(),
              })
          .toList(),
    });
  }

  // Добавление добавки в личное расписание пользователя
  void addSupplement(Supplement s) {
    _supplements.add(s);
    _scheduleNotificationsFor(s);
    _save();
    notifyListeners();
  }

  // Добавление добавки в каталог (для администратора)
  void addToCatalog(Supplement s) {
    _catalogSupplements.add(s);
    _saveCatalog();
    notifyListeners();
  }

  void updateCatalogSupplement(Supplement s) {
    final idx = _catalogSupplements.indexWhere((e) => e.id == s.id);
    if (idx == -1) return;
    _catalogSupplements[idx] = s;
    _saveCatalog();
    notifyListeners();
  }

  void removeFromCatalog(String id) {
    _catalogSupplements.removeWhere((e) => e.id == id);
    _saveCatalog();
    notifyListeners();
  }

  void updateSupplement(Supplement s) {
    final idx = _supplements.indexWhere((e) => e.id == s.id);
    if (idx == -1) return;
    // Отменяем старые уведомления для этого элемента
    _cancelNotificationsFor(_supplements[idx]);
    _supplements[idx] = s;
    _scheduleNotificationsFor(s);
    _save();
    notifyListeners();
  }

  void removeSupplement(String id) {
    final existing = _supplements.firstWhere((e) => e.id == id, orElse: () =>
      const Supplement(id: '', name: '', description: '', dosage: ''));
    if (existing.id.isNotEmpty) {
      _cancelNotificationsFor(existing);
      _supplements.removeWhere((e) => e.id == id);
    }
    _save();
    notifyListeners();
  }

  void markIntake(String id, DateTime date, {int? timeIndex}) {
    _intakeLogs.add(IntakeLog(supplementId: id, date: date, timeIndex: timeIndex));
    _save();
    notifyListeners();
  }

  // Планирование уведомлений для добавки (ежедневно по указанным временам)
  void _scheduleNotificationsFor(Supplement s) {
    for (int i = 0; i < s.times.length; i++) {
      final t = s.times[i];
      final notifId = _notificationId(s.id, i);
      NotificationsService.scheduleDaily(
        id: notifId,
        title: 'Пора принять ' + s.name,
        body: s.dosage,
        hour: t.hour,
        minute: t.minute,
      );
    }
  }

  // Отмена уведомлений для добавки
  void _cancelNotificationsFor(Supplement s) {
    for (int i = 0; i < s.times.length; i++) {
      NotificationsService.cancel(_notificationId(s.id, i));
    }
  }

  int _notificationId(String supplementId, int timeIndex) {
    // Простейший хеш на основе id + индекса
    return supplementId.hashCode ^ timeIndex;
  }
}


