import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/supplements_provider.dart';
import '../models/supplement.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dosageController = TextEditingController();
  final _purposeController = TextEditingController();
  final _sourcesController = TextEditingController();
  final _deficiencyController = TextEditingController();
  
  bool _isEditing = false;
  String? _editingId;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _dosageController.dispose();
    _purposeController.dispose();
    _sourcesController.dispose();
    _deficiencyController.dispose();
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

    // Дополнительная защита убрана - теперь доступ контролируется через AdminCodeScreen

    return Scaffold(
      appBar: AppBar(
        title: const Text('Панель администратора'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddDialog,
            tooltip: 'Добавить новую добавку',
          ),
        ],
      ),
      body: Consumer<SupplementsProvider>(
        builder: (context, supplementsProvider, child) {
          final supplements = supplementsProvider.catalogSupplements;
          
          if (supplements.isEmpty) {
            return const Center(
              child: Text('Нет добавок в каталоге'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: supplements.length,
            itemBuilder: (context, index) {
              final supplement = supplements[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(supplement.name),
                  subtitle: Text(supplement.description),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _editSupplement(supplement),
                        tooltip: 'Редактировать',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteSupplement(supplement.id),
                        tooltip: 'Удалить',
                      ),
                    ],
                  ),
                  onTap: () => _showDetails(supplement),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showAddDialog() {
    _clearFields();
    _isEditing = false;
    _editingId = null;
    _showSupplementDialog();
  }

  void _editSupplement(Supplement supplement) {
    _nameController.text = supplement.name;
    _descriptionController.text = supplement.description;
    _dosageController.text = supplement.dosage;
    _purposeController.text = supplement.description; // Используем description как purpose
    _sourcesController.text = ''; // Нет данных о источниках в модели
    _deficiencyController.text = ''; // Нет данных о дефиците в модели
    
    _isEditing = true;
    _editingId = supplement.id;
    _showSupplementDialog();
  }

  void _showSupplementDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_isEditing ? 'Редактировать добавку' : 'Добавить новую добавку'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Название'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Описание'),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _dosageController,
                decoration: const InputDecoration(labelText: 'Дозировка'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _purposeController,
                decoration: const InputDecoration(labelText: 'Назначение'),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _sourcesController,
                decoration: const InputDecoration(labelText: 'Источники'),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _deficiencyController,
                decoration: const InputDecoration(labelText: 'Симптомы дефицита'),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: _saveSupplement,
            child: Text(_isEditing ? 'Сохранить' : 'Добавить'),
          ),
        ],
      ),
    );
  }

  void _saveSupplement() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Название обязательно')),
      );
      return;
    }

    final supplement = Supplement(
      id: _isEditing ? _editingId! : DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      dosage: _dosageController.text.trim(),
      schedule: SchedulePattern.daily,
      times: const [],
    );

    final supplementsProvider = context.read<SupplementsProvider>();
    
    if (_isEditing) {
      supplementsProvider.updateCatalogSupplement(supplement);
    } else {
      supplementsProvider.addToCatalog(supplement);
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEditing ? 'Добавка обновлена' : 'Добавка добавлена')),
    );
  }

  void _deleteSupplement(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить добавку?'),
        content: const Text('Это действие нельзя отменить.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SupplementsProvider>().removeFromCatalog(id);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Добавка удалена')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showDetails(Supplement supplement) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text(supplement.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Описание: ${supplement.description}'),
            const SizedBox(height: 8),
            Text('Дозировка: ${supplement.dosage}'),
            const SizedBox(height: 8),
            Text('Расписание: ${supplement.schedule.name}'),
          ],
        ),
      ),
    );
  }

  void _clearFields() {
    _nameController.clear();
    _descriptionController.clear();
    _dosageController.clear();
    _purposeController.clear();
    _sourcesController.clear();
    _deficiencyController.clear();
  }
}
