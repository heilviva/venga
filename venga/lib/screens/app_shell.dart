import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'home_screen.dart';
import 'diary_screen.dart';
import 'catalog_screen.dart';
import 'settings_screen.dart';
import 'profile_screen.dart';
import 'admin_code_screen.dart';
import '../providers/auth_provider.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAuthenticated && auth.user!.isAdmin;
    
    final pages = [
      const HomeScreen(),
      const DiaryScreen(),
      const CatalogScreen(),
      const ProfileScreen(),
      const SettingsScreen(),
    ];

    final destinations = [
      const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Главная'),
      const NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Дневник'),
      const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Каталог'),
      const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Профиль'),
      const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Настройки'),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          if (i == 5 && isAdmin) {
            // Если нажали на админ-вкладку, открываем экран ввода кода
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminCodeScreen()),
            );
          } else {
            setState(() => _index = i);
          }
        },
        destinations: [
          ...destinations,
          if (isAdmin) const NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined), 
            selectedIcon: Icon(Icons.admin_panel_settings), 
            label: 'Админ'
          ),
        ],
      ),
    );
  }
}


