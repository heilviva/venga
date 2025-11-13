import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../providers/theme_provider.dart';
import '../services/storage_service.dart';
import '../providers/auth_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Темная тема'),
            value: theme.themeMode == ThemeMode.dark,
            onChanged: (v) => theme.setThemeMode(v ? ThemeMode.dark : ThemeMode.light),
          ),
          ListTile(
            title: const Text('Выйти из аккаунта'),
            onTap: () async {
              if (context.mounted) {
                await context.read<AuthProvider>().logout();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Вы вышли из аккаунта')),
                );
              }
            },
          ),
          ListTile(
            title: const Text('Удалить аккаунт'),
            subtitle: const Text('Полностью удаляет профиль и ВСЕ данные приложения'),
            textColor: Colors.red,
            onTap: () async {
              final auth = context.read<AuthProvider>();
              final user = auth.user;
              if (user != null) {
                // Полное удаление данных приложения
                await Hive.box(StorageService.supplementsBox).clear();
                await Hive.box(StorageService.diaryBox).clear();
                await Hive.box(StorageService.achievementsBox).clear();
                await Hive.box(StorageService.themeBox).clear();
                await Hive.box(StorageService.profileBox).delete(user.email);
                await Hive.box(StorageService.authBox).clear();
                await auth.logout();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Аккаунт удалён')),
                  );
                }
              }
            },
          )
        ],
      ),
    );
  }
}


