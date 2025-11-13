import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'admin_screen.dart';

class AdminCodeScreen extends StatefulWidget {
  const AdminCodeScreen({super.key});

  @override
  State<AdminCodeScreen> createState() => _AdminCodeScreenState();
}

class _AdminCodeScreenState extends State<AdminCodeScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  static const String _adminCode = '2956';

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    
    if (!auth.isAuthenticated || !auth.user!.isAdmin) {
      return const Scaffold(
        body: Center(
          child: Text('Доступ запрещен'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Код администратора'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _cancel,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  size: 80,
                  color: Colors.red.shade700,
                ),
                const SizedBox(height: 24),
                Text(
                  'Введите код администратора',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Для доступа к панели администратора требуется специальный код',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    labelText: 'Код администратора',
                    hintText: 'Введите код',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    errorText: _error,
                  ),
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    letterSpacing: 2,
                  ),
                  onSubmitted: (_) => _isLoading ? null : _verifyCode(),
                  maxLength: 4,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _verifyCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Проверить код',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _isLoading ? null : _cancel,
                  child: const Text('Отмена'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _verifyCode() async {
    if (_codeController.text.trim().isEmpty) {
      setState(() {
        _error = 'Введите код';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    // Имитация проверки кода
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      if (_codeController.text.trim() == _adminCode) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AdminScreen()),
        );
      } else {
        setState(() {
          _error = 'Неверный код';
          _isLoading = false;
        });
        // Очищаем поле ввода при неверном коде
        _codeController.clear();
        // Вибрация при неверном коде
        HapticFeedback.vibrate();
      }
    }
  }

  void _cancel() {
    Navigator.of(context).pop();
  }
}
