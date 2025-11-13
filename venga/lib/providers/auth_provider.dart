import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/storage_service.dart';
import '../services/email_service.dart';
import '../models/user.dart';

class AuthProvider extends ChangeNotifier {
  AppUser? _user;

  AuthProvider() {
    _load();
  }

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  String? _pendingEmail; // email, ожидающий подтверждения
  String? get pendingEmail => _pendingEmail;
  String? _lastVerificationCode; // последний отправленный код (для демо-режима)
  String? get lastVerificationCode => _lastVerificationCode;

  Future<void> _load() async {
    final box = Hive.box(StorageService.authBox);
    final data = box.get('user') as Map?;
    if (data != null) {
      _user = AppUser.fromMap(Map<String, dynamic>.from(data));
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final box = Hive.box(StorageService.authBox);
    if (_user == null) {
      await box.delete('user');
    } else {
      await box.put('user', _user!.toMap());
    }
  }

  Future<void> register(String email, String password, String displayName, {bool isAdmin = false}) async {
    // Simple local auth with email verification
    final profile = Hive.box(StorageService.profileBox);
    if (profile.containsKey(email)) {
      throw Exception('Пользователь уже существует');
    }
    final code = _generateCode();
    final expiresAt = DateTime.now().add(const Duration(minutes: 15));
    await profile.put(email, {
      'password': password,
      'displayName': displayName,
      'role': isAdmin ? 'admin' : 'user',
      'verified': false,
      'verificationCode': code,
      'codeExpiresAt': expiresAt.toIso8601String(),
    });

    _pendingEmail = email;
    _lastVerificationCode = code;
    
    // Отправляем код на почту
    try {
      await EmailService.sendVerificationCode(toEmail: email, code: code);
      _lastVerificationCode = EmailService.lastCode ?? code;
    } catch (e) {
      // В демо-режиме ошибок не будет, но на случай реальной отправки сохраняем код
      debugPrint('Ошибка отправки кода: $e');
      // В демо-режиме продолжаем работу, код сохранен
      if (!EmailService.isDevelopmentMode) {
        // В продакшене можно решить: либо выбросить исключение, либо продолжать
        // Для удобства разработки продолжаем работу
      }
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final profile = Hive.box(StorageService.profileBox);
    final data = profile.get(email) as Map?;
    if (data == null || data['password'] != password) {
      throw Exception('Неверный email или пароль');
    }
    if ((data['verified'] as bool?) != true) {
      _pendingEmail = email;
      throw Exception('Email не подтвержден. Проверьте почту и введите код.');
    }
    final roleName = data['role'] as String? ?? 'user';
    final role = UserRole.values.firstWhere(
      (r) => r.name == roleName,
      orElse: () => UserRole.user,
    );
    _user = AppUser(
      id: email, 
      email: email, 
      displayName: data['displayName'] ?? '',
      role: role,
    );
    await _save();
    notifyListeners();
  }

  Future<void> resendVerificationCode(String email) async {
    final profile = Hive.box(StorageService.profileBox);
    final data = profile.get(email) as Map?;
    if (data == null) throw Exception('Пользователь не найден');
    final code = _generateCode();
    final expiresAt = DateTime.now().add(const Duration(minutes: 15));
    data['verificationCode'] = code;
    data['codeExpiresAt'] = expiresAt.toIso8601String();
    await profile.put(email, data);
    
    _lastVerificationCode = code;
    
    // Отправляем код на почту
    try {
      await EmailService.sendVerificationCode(toEmail: email, code: code);
      _lastVerificationCode = EmailService.lastCode ?? code;
    } catch (e) {
      debugPrint('Ошибка отправки кода: $e');
      // В демо-режиме ошибок не будет, код уже сохранен
      if (!EmailService.isDevelopmentMode) {
        // В продакшене можно решить: либо выбросить исключение, либо продолжать
        // Для удобства разработки продолжаем работу
      }
    }
    notifyListeners();
  }

  Future<void> verifyEmail(String email, String code) async {
    final profile = Hive.box(StorageService.profileBox);
    final data = profile.get(email) as Map?;
    if (data == null) throw Exception('Пользователь не найден');
    final stored = (data['verificationCode'] as String?) ?? '';
    final expiresStr = data['codeExpiresAt'] as String?;
    final expired = expiresStr == null ? true : DateTime.now().isAfter(DateTime.parse(expiresStr));
    if (expired) throw Exception('Код истек. Запросите новый.');
    if (stored != code) throw Exception('Неверный код.');
    data['verified'] = true;
    data.remove('verificationCode');
    data.remove('codeExpiresAt');
    await profile.put(email, data);

    final roleName = data['role'] as String? ?? 'user';
    final role = UserRole.values.firstWhere((r) => r.name == roleName, orElse: () => UserRole.user);
    _user = AppUser(id: email, email: email, displayName: data['displayName'] ?? '', role: role);
    _pendingEmail = null;
    await _save();
    notifyListeners();
  }

  String _generateCode() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final six = (now % 1000000).toString().padLeft(6, '0');
    return six;
  }

  Future<void> logout() async {
    _user = null;
    await _save();
    notifyListeners();
  }
}


