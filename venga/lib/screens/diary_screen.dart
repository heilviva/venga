import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../providers/diary_provider.dart';
import '../models/diary_entry.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  double _sleep = 7.0;
  int _mood = 3;
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diary = context.watch<DiaryProvider>();
    final entry = diary.entries[DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day)];

    if (entry != null) {
      _sleep = entry.sleepHours;
      _mood = entry.mood;
      _noteController.text = entry.note;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Дневник самочувствия')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            headerStyle: const HeaderStyle(formatButtonVisible: false),
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            eventLoader: (day) {
              final key = DateTime(day.year, day.month, day.day);
              return diary.entries.containsKey(key) ? [diary.entries[key]!] : [];
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Самочувствие'),
              DropdownButton<int>(
                value: _mood,
                items: const [
                  {"v": 1, "t": "ужасно"},
                  {"v": 2, "t": "плохо"},
                  {"v": 3, "t": "нормально"},
                  {"v": 4, "t": "хорошо"},
                  {"v": 5, "t": "отлично"}
                ]
                    .map((m) => DropdownMenuItem(value: m["v"] as int, child: Text(m["t"] as String)))
                    .toList(),
                onChanged: (v) => setState(() => _mood = v ?? 3),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Сон: '),
              Expanded(
                child: Slider(
                  min: 0,
                  max: 12,
                  divisions: 24,
                  value: _sleep,
                  label: _sleep.toStringAsFixed(1),
                  onChanged: (v) => setState(() => _sleep = double.parse(v.toStringAsFixed(1))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(labelText: 'Заметки'),
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              final e = DiaryEntryModel(
                date: _selectedDay,
                mood: _mood,
                sleepHours: _sleep,
                note: _noteController.text,
              );
              context.read<DiaryProvider>().upsert(e);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Запись сохранена')),
              );
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}


