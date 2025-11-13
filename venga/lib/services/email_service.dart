import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:flutter/foundation.dart';

class EmailService {
  // Режим разработки: если true, код не отправляется на почту, а сохраняется локально
  static const bool isDevelopmentMode = true;
  
  // Последний отправленный код (для демо-режима)
  static String? _lastCode;
  static String? get lastCode => _lastCode;
  
  // Configure your SMTP here. For Gmail use app password and smtp.gmail.com:587
  static String smtpHost = 'smtp.example.com';
  static int smtpPort = 587;
  static bool useTls = true;
  static String smtpUsername = 'no-reply@example.com';
  static String smtpPassword = 'CHANGE_ME';
  static String fromName = 'Venga';

  static Future<void> sendVerificationCode({
    required String toEmail,
    required String code,
  }) async {
    // Сохраняем код для демо-режима
    _lastCode = code;
    
    // В режиме разработки не отправляем реальные письма
    if (isDevelopmentMode) {
      debugPrint('=== ДЕМО-РЕЖИМ: Код подтверждения для $toEmail: $code ===');
      return;
    }

    try {
      final smtpServer = SmtpServer(
        smtpHost,
        port: smtpPort,
        ssl: false,
        allowInsecure: !useTls,
        username: smtpUsername,
        password: smtpPassword,
      );

      final message = Message()
        ..from = Address(smtpUsername, fromName)
        ..recipients.add(toEmail)
        ..subject = 'Код подтверждения регистрации'
        ..text = 'Ваш код подтверждения: $code\nДействителен 15 минут.';

      await send(message, smtpServer);
      debugPrint('Код подтверждения отправлен на $toEmail');
    } catch (e) {
      debugPrint('Ошибка отправки письма: $e');
      // В демо-режиме не выбрасываем исключение, код уже сохранен
      if (!isDevelopmentMode) {
        rethrow;
      }
    }
  }
}


