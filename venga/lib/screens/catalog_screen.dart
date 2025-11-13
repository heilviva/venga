import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';
import '../providers/supplements_provider.dart';
import '../providers/auth_provider.dart';
import '../models/supplement.dart';
import 'admin_code_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  List<dynamic> _items = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final jsonStr = await rootBundle.loadString('assets/data/vitamins.json');
    final data = json.decode(jsonStr) as List<dynamic>;
    setState(() => _items = data);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final supplementsProvider = context.watch<SupplementsProvider>();
    
    // Объединяем стандартные добавки с пользовательскими
    List<dynamic> allItems = List.from(_items);
    
    // Добавляем добавки из каталога (созданные администратором)
    if (supplementsProvider.catalogSupplements.isNotEmpty) {
      final catalogSupplements = supplementsProvider.catalogSupplements.map((s) => {
        'name': s.name,
        'purpose': s.description,
        'sources': '',
        'dosage': s.dosage,
        'deficiency': '',
        'isUserCreated': true,
      }).toList();
      allItems.addAll(catalogSupplements);
    }
    
    final q = _query.toLowerCase();
    final filtered = allItems.where((e) {
      final name = (e['name'] ?? '').toString().toLowerCase();
      final purpose = (e['purpose'] ?? '').toString().toLowerCase();
      final sources = (e['sources'] ?? '').toString().toLowerCase();
      final dosage = (e['dosage'] ?? '').toString().toLowerCase();
      if (q.isEmpty) return true;
      return name.contains(q) || purpose.contains(q) || sources.contains(q) || dosage.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Каталог'),
        actions: [
          if (auth.isAuthenticated && auth.user!.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminCodeScreen()),
              ),
              tooltip: 'Панель администратора',
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Поиск...'),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
        ),
      ),
      body: ListView.builder(
        itemCount: filtered.length,
        itemBuilder: (_, i) {
          final item = filtered[i];
          final isUserCreated = item['isUserCreated'] == true;
          return ListTile(
            title: Row(
              children: [
                Text(item['name'] ?? ''),
                if (isUserCreated) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.person, size: 16, color: Colors.blue),
                ],
              ],
            ),
            subtitle: Text(item['purpose'] ?? ''),
            onTap: () => _showDetails(item),
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline, color: Colors.green),
              onPressed: () => _addToMyVitamins(context, item),
              tooltip: 'Добавить',
            ),
          );
        },
      ),
    );
  }

  void _showDetails(Map item) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text(item['name'] ?? '', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Для чего: ' + (item['purpose'] ?? '')),
            const SizedBox(height: 8),
            Text('В продуктах: ' + (item['sources'] ?? '')),
            const SizedBox(height: 8),
            Text('Дозировка: ' + (item['dosage'] ?? '')),
            const SizedBox(height: 8),
            Text('Дефицит: ' + (item['deficiency'] ?? '')),
          ],
        ),
      ),
    );
  }

  void _addToMyVitamins(BuildContext context, Map item) {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final s = Supplement(
      id: id,
      name: (item['name'] ?? '').toString(),
      description: (item['purpose'] ?? '').toString(),
      dosage: (item['dosage'] ?? '').toString(),
      schedule: SchedulePattern.daily,
      times: const [],
    );
    context.read<SupplementsProvider>().addSupplement(s);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Добавлено: ' + s.name)),
    );
  }
}


