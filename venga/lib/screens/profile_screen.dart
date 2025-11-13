import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/diary_provider.dart';
import '../providers/supplements_provider.dart';
import '../services/storage_service.dart';
import '../services/pdf_export_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

// Экран профиля пользователя: показывает email и имя, даёт возможность изменить имя
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    _name.text = _name.text.isEmpty ? user.displayName : _name.text;

    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(user.displayName.isEmpty ? 'Без имени' : user.displayName),
            subtitle: Text(user.email),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Имя (отображаемое)'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              // Сохраняем имя в профиле
              final profile = Hive.box(StorageService.profileBox);
              final data = (profile.get(user.email) as Map?) ?? {};
              data['displayName'] = _name.text.trim();
              await profile.put(user.email, data);
              // Обновляем текущего пользователя
              await context.read<AuthProvider>().login(user.email, data['password'] ?? '');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Имя сохранено')),
                );
              }
            },
            child: const Text('Сохранить имя'),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Экспорт данных',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Выгрузите статистику за неделю в формате PDF',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _showWeekSelector(context),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Экспорт статистики (PDF)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _showWeekSelector(BuildContext context) {
    final now = DateTime.now();
    // Находим начало текущей недели (понедельник)
    // DateTime.weekday: 1=Monday, 7=Sunday
    final daysFromMonday = (now.weekday - 1) % 7;
    final startOfWeek = DateTime(now.year, now.month, now.day).subtract(Duration(days: daysFromMonday));
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выберите неделю'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Текущая неделя'),
              subtitle: Text(_getWeekRange(startOfWeek)),
              onTap: () {
                Navigator.pop(context);
                _exportStatistics(context, startOfWeek);
              },
            ),
            ListTile(
              title: const Text('Прошлая неделя'),
              subtitle: Text(_getWeekRange(startOfWeek.subtract(const Duration(days: 7)))),
              onTap: () {
                Navigator.pop(context);
                _exportStatistics(context, startOfWeek.subtract(const Duration(days: 7)));
              },
            ),
            ListTile(
              title: const Text('Две недели назад'),
              subtitle: Text(_getWeekRange(startOfWeek.subtract(const Duration(days: 14)))),
              onTap: () {
                Navigator.pop(context);
                _exportStatistics(context, startOfWeek.subtract(const Duration(days: 14)));
              },
            ),
            ListTile(
              title: const Text('Три недели назад'),
              subtitle: Text(_getWeekRange(startOfWeek.subtract(const Duration(days: 21)))),
              onTap: () {
                Navigator.pop(context);
                _exportStatistics(context, startOfWeek.subtract(const Duration(days: 21)));
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
        ],
      ),
    );
  }

  String _getWeekRange(DateTime weekStart) {
    final weekEnd = weekStart.add(const Duration(days: 6));
    final format = DateFormat('dd.MM.yyyy');
    return '${format.format(weekStart)} - ${format.format(weekEnd)}';
  }

  Future<void> _exportStatistics(BuildContext context, DateTime weekStart) async {
    try {
      final auth = context.read<AuthProvider>();
      final diary = context.read<DiaryProvider>();
      final supplements = context.read<SupplementsProvider>();
      
      final userName = auth.user?.displayName ?? auth.user?.email ?? 'Пользователь';
      
      // Показываем индикатор загрузки
      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );
      }
      
      final filePath = await PdfExportService.exportWeeklyStatistics(
        weekStart: weekStart,
        diaryEntries: diary.entries,
        supplements: supplements.supplements,
        intakeLogs: supplements.intakeLogs,
        userName: userName,
      );
      
      if (context.mounted) {
        Navigator.pop(context); // Закрываем индикатор загрузки
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF успешно создан!\nФайл: ${filePath.split(RegExp(r'[/\\]')).last}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        // Закрываем индикатор загрузки, если он открыт
        try {
          Navigator.pop(context);
        } catch (_) {
          // Игнорируем, если диалог уже закрыт
        }
        
        // Показываем ошибку пользователю
        final errorMessage = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка при создании PDF: $errorMessage'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        
        // Логируем полную ошибку для отладки
        debugPrint('PDF Export Error: $e');
        debugPrint('Stack trace: $stackTrace');
      }
    }
  }
}


