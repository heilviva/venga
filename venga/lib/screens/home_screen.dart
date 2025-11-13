// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/supplement.dart' hide AchievementType; // Импортируем нашу модель
import '../providers/supplements_provider.dart';
import '../providers/achievements_provider.dart';
import '../models/achievement.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  List<Supplement> _generateSupplements() {
    return [
      Supplement(
        id: '1',
        name: 'Витамин D3',
        description: 'Для здоровья костей и иммунитета',
        dosage: '1 капсула в день',
      ),
      Supplement(
        id: '2',
        name: 'Омега-3',
        description: 'Для здоровья сердца и мозга',
        dosage: '2 капсулы во время еды',
      ),
      Supplement(
        id: '3',
        name: 'Витамин C',
        description: 'Антиоксидант для иммунной системы',
        dosage: '1 таблетка ежедневно',
      ),
      Supplement(
        id: '4',
        name: 'Магний',
        description: 'Для нервной системы и мышц',
        dosage: '2 капсулы перед сном',
      ),
      Supplement(
        id: '5',
        name: 'Цинк',
        description: 'Для иммунитета и метаболизма',
        dosage: '1 таблетка в день',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final supplementsProvider = context.watch<SupplementsProvider>();
    final supplements = supplementsProvider.supplements.isEmpty
        ? _generateSupplements()
        : supplementsProvider.supplements;

    final total = supplements.length.toString();
    final todayCount = supplements.where((s) => _isScheduledForDate(s, DateTime.now())).length.toString();
    final tomorrowCount = supplements.where((s) => _isScheduledForDate(s, DateTime.now().add(const Duration(days: 1)))).length.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Venga - Мои витамины'),
        backgroundColor: Colors.green[100],
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Add search functionality
              print('Поиск активирован');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Header with statistics
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.green[50],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(total, 'Всего'),
                _buildStatItem(todayCount, 'Сегодня'),
                _buildStatItem(tomorrowCount, 'Завтра'),
              ],
            ),
          ),
          // Supplements list
          Expanded(
            child: ListView.builder(
              itemCount: supplements.length,
              itemBuilder: (ctx, index) {
                final supplement = supplements[index];
                return _buildSupplementCard(context, supplement);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showAddSupplementDialog(context);
        },
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  bool _isScheduledForDate(Supplement s, DateTime date) {
    switch (s.schedule) {
      case SchedulePattern.daily:
        return true;
      case SchedulePattern.weekdays:
        final weekday = date.weekday; // 1..7 (Mon..Sun)
        return weekday >= DateTime.monday && weekday <= DateTime.friday;
      case SchedulePattern.alternate:
        final base = DateTime(2024, 1, 1);
        final diff = date.difference(DateTime(base.year, base.month, base.day)).inDays;
        return diff % 2 == 0;
    }
  }

  Widget _buildSupplementCard(BuildContext context, Supplement supplement) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  supplement.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () {
                    _showSupplementOptions(context, supplement);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(supplement.description),
            const SizedBox(height: 8),
            Text(
              'Дозировка: ${supplement.dosage}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(supplement.schedule == SchedulePattern.daily ? 'Ежедневно' : 'По расписанию'),
                  backgroundColor: Colors.green[100],
                ),
                for (final t in supplement.times)
                  Chip(
                    label: Text(t.formatted + ' · ' + _periodLabel(t.period)),
                    backgroundColor: Colors.blue[100],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _periodLabel(IntakeTimeOfDay p) {
    switch (p) {
      case IntakeTimeOfDay.morning:
        return 'утро';
      case IntakeTimeOfDay.afternoon:
        return 'день';
      case IntakeTimeOfDay.evening:
        return 'вечер';
      case IntakeTimeOfDay.night:
        return 'ночь';
    }
  }

  void _showSupplementOptions(BuildContext context, Supplement supplement) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Редактировать'),
              onTap: () {
                Navigator.pop(context);
                _showAddSupplementDialog(context, existing: supplement);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Удалить'),
              onTap: () {
                Navigator.pop(context);
                context.read<SupplementsProvider>().removeSupplement(supplement.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('Напоминание'),
              onTap: () {
                Navigator.pop(context);
                print('Напоминание для: ${supplement.name}');
              },
            ),
          ],
        );
      },
    );
  }

  void _showAddSupplementDialog(BuildContext context, {Supplement? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final descController = TextEditingController(text: existing?.description ?? '');
    final doseController = TextEditingController(text: existing?.dosage ?? '');
    SchedulePattern schedule = existing?.schedule ?? SchedulePattern.daily;
    final List<SupplementTime> times = List.of(existing?.times ?? []);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(existing == null ? 'Добавить витамин' : 'Редактировать витамин'),
          content: StatefulBuilder(
            builder: (context, setModalState) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Название витамина',
                  ),
                ),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Описание',
                  ),
                ),
                TextField(
                  controller: doseController,
                  decoration: const InputDecoration(
                    labelText: 'Дозировка',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Расписание:'),
                    const SizedBox(width: 12),
                    DropdownButton<SchedulePattern>(
                      value: schedule,
                      items: [
                        DropdownMenuItem(value: SchedulePattern.daily, child: const Text('Ежедневно')),
                        DropdownMenuItem(value: SchedulePattern.weekdays, child: const Text('Будни')),
                        DropdownMenuItem(value: SchedulePattern.alternate, child: const Text('Через день')),
                      ]
                          .toList(),
                      onChanged: (v) {
                        setModalState(() => schedule = v ?? SchedulePattern.daily);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Время приёма', style: Theme.of(context).textTheme.titleMedium),
                ),
                const SizedBox(height: 8),
                for (int i = 0; i < times.length; i++)
                  _timeRow(
                    context,
                    times[i],
                    onChanged: (updated) => setModalState(() => times[i] = updated),
                    onRemove: () => setModalState(() => times.removeAt(i)),
                  ),
                TextButton.icon(
                  onPressed: () async {
                    final now = TimeOfDay.now();
                    final picked = await showTimePicker(context: context, initialTime: now);
                    if (picked != null) {
                      setModalState(() {
                        final period = picked.hour < 12
                            ? IntakeTimeOfDay.morning
                            : picked.hour < 17
                                ? IntakeTimeOfDay.afternoon
                                : picked.hour < 21
                                    ? IntakeTimeOfDay.evening
                                    : IntakeTimeOfDay.night;
                        times.add(SupplementTime(hour: picked.hour, minute: picked.minute, period: period));
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Добавить время'),
                ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                final name = nameController.text.trim();
                final desc = descController.text.trim();
                final dose = doseController.text.trim();
                if (name.isEmpty) return;
                if (existing == null) {
                  final id = DateTime.now().millisecondsSinceEpoch.toString();
                  final s = Supplement(
                    id: id,
                    name: name,
                    description: desc,
                    dosage: dose.isEmpty ? '1 капсула' : dose,
                    schedule: schedule,
                    times: times,
                  );
                  context.read<SupplementsProvider>().addSupplement(s);
                  context.read<AchievementsProvider>().addAchievement(
                        AchievementModel(
                          type: AchievementType.firstSupplement,
                          achievedAt: DateTime.now(),
                          title: 'Первый шаг',
                          description: 'Добавлена первая добавка',
                        ),
                      );
                } else {
                  final updated = Supplement(
                    id: existing.id,
                    name: name,
                    description: desc,
                    dosage: dose.isEmpty ? existing.dosage : dose,
                    times: times,
                    schedule: schedule,
                  );
                  context.read<SupplementsProvider>().updateSupplement(updated);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: Text(existing == null ? 'Добавить' : 'Сохранить'),
            ),
          ],
        );
      },
    );
  }

  Widget _timeRow(BuildContext context, SupplementTime time,
      {required ValueChanged<SupplementTime> onChanged, required VoidCallback onRemove}) {
    return Row(
      children: [
        Expanded(child: Text(time.formatted)),
        DropdownButton<IntakeTimeOfDay>(
          value: time.period,
          items: IntakeTimeOfDay.values
              .map((p) => DropdownMenuItem(value: p, child: Text(_periodLabel(p))))
              .toList(),
          onChanged: (p) {
            if (p == null) return;
            onChanged(SupplementTime(hour: time.hour, minute: time.minute, period: p));
          },
        ),
        IconButton(onPressed: onRemove, icon: const Icon(Icons.close)),
      ],
    );
  }
}