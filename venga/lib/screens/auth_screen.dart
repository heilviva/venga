import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;
  bool _isAdmin = false;
  String? _error;
  String? _pendingEmail; // when waiting for code
  final _code = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isLogin ? 'Вход' : 'Регистрация')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(_error!, style: const TextStyle(color: Colors.red)),
                  ),
                if (_pendingEmail == null) ...[
                  TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
                ] else ...[
                  Text('Мы отправили код на: ${_pendingEmail!}'),
                ],
                const SizedBox(height: 8),
                if (_pendingEmail == null) ...[
                  TextField(controller: _password, decoration: const InputDecoration(labelText: 'Пароль'), obscureText: true),
                ],
                if (_pendingEmail == null && !_isLogin) ...[
                  const SizedBox(height: 8),
                  TextField(controller: _name, decoration: const InputDecoration(labelText: 'Имя')),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    title: const Text('Администратор'),
                    subtitle: const Text('Доступ к управлению каталогом'),
                    value: _isAdmin,
                    onChanged: (value) => setState(() => _isAdmin = value ?? false),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
                if (_pendingEmail != null) ...[
                  const SizedBox(height: 8),
                  // Показываем код в демо-режиме
                  Consumer<AuthProvider>(
                    builder: (context, auth, _) {
                      final code = auth.lastVerificationCode;
                      if (code != null) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            border: Border.all(color: Colors.blue.shade200),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'ДЕМО-РЕЖИМ: Код подтверждения',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                code,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 4,
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'В реальном приложении код будет отправлен на почту',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  TextField(
                    controller: _code,
                    decoration: const InputDecoration(labelText: 'Код из письма'),
                    keyboardType: TextInputType.number,
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : (_pendingEmail == null ? _submit : _verify),
                    child: Text(_pendingEmail == null ? (_isLogin ? 'Войти' : 'Зарегистрироваться') : 'Подтвердить'),
                  ),
                ),
                if (_pendingEmail == null)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _isLogin = !_isLogin;
                            _error = null;
                          }),
                  child: Text(_isLogin ? 'Нет аккаунта? Регистрация' : 'Уже есть аккаунт? Войти'),
                ),
                if (_pendingEmail != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: _loading ? null : _resend,
                        child: const Text('Отправить код снова'),
                      ),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => setState(() {
                                  _pendingEmail = null;
                                  _code.clear();
                                }),
                        child: const Text('Изменить email'),
                      )
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      if (_isLogin) {
        await auth.login(_email.text.trim(), _password.text);
      } else {
        await auth.register(_email.text.trim(), _password.text, _name.text.trim(), isAdmin: _isAdmin);
        setState(() {
          _pendingEmail = _email.text.trim();
          _code.clear(); // Очищаем поле кода
        });
      }
    } catch (e) {
      final errorMsg = e.toString().replaceAll('Exception: ', '');
      setState(() => _error = errorMsg);
      // Если это ошибка о неподтвержденном email при входе, показываем экран ввода кода
      if (errorMsg.contains('не подтвержден')) {
        setState(() {
          _pendingEmail = _email.text.trim();
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'Введите код подтверждения');
      return;
    }
    
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      await auth.verifyEmail(_pendingEmail!, _code.text.trim());
      setState(() {
        _pendingEmail = null;
        _code.clear();
      });
      // Показываем сообщение об успешной верификации
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email успешно подтвержден!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      final errorMsg = e.toString().replaceAll('Exception: ', '');
      setState(() => _error = errorMsg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      await auth.resendVerificationCode(_pendingEmail!);
      // Показываем сообщение об успешной отправке
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Код отправлен повторно'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      // Обновляем состояние, чтобы показать новый код
      setState(() {});
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}


