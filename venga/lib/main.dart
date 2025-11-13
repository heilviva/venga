// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/app_shell.dart';
import 'screens/admin_code_screen.dart';
import 'services/storage_service.dart';
import 'services/notifications_service.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_screen.dart';
import 'providers/supplements_provider.dart';
import 'providers/diary_provider.dart';
import 'providers/achievements_provider.dart';
import 'providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.initialize();
  await NotificationsService.initialize();
  await ensureTimeZonesInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SupplementsProvider()),
        ChangeNotifierProvider(create: (_) => DiaryProvider()),
        ChangeNotifierProvider(create: (_) => AchievementsProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Venga',
          theme: theme.lightTheme,
          darkTheme: theme.darkTheme,
          themeMode: theme.themeMode,
          home: Consumer2<AuthProvider, SupplementsProvider>(
            builder: (context, auth, supplements, _) {
              // Обновляем текущего пользователя в SupplementsProvider после сборки
              WidgetsBinding.instance.addPostFrameCallback((_) {
                supplements.setCurrentUser(auth.user?.id);
              });
              return auth.isAuthenticated ? const AppShell() : const AuthScreen();
            },
          ),
          routes: {
            '/admin': (context) => const AdminCodeScreen(),
          },
        ),
      ),
    );
  }
}