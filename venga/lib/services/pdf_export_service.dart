import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/diary_entry.dart';
import '../models/supplement.dart';

class PdfExportService {
  // Кэш для шрифта
  static pw.Font? _font;
  static pw.Font? _fontBold;
  
  /// Загрузка шрифта с поддержкой кириллицы
  static Future<void> _loadFonts() async {
    if (_font != null) return; // Шрифты уже загружены
    
    try {
      // Пробуем загрузить системный шрифт Windows с поддержкой кириллицы
      if (Platform.isWindows) {
        final fontsDir = Directory(r'C:\Windows\Fonts');
        if (fontsDir.existsSync()) {
          // Пробуем найти шрифты с поддержкой кириллицы
          final fontFiles = fontsDir.listSync()
              .whereType<File>()
              .where((f) => f.path.toLowerCase().endsWith('.ttf'))
              .toList();
          
          // Приоритетные шрифты для обычного текста
          final preferredFonts = ['arial', 'calibri', 'segoeui', 'times'];
          for (final preferred in preferredFonts) {
            final fontFile = fontFiles.firstWhere(
              (f) => f.path.toLowerCase().contains(preferred) &&
                     !f.path.toLowerCase().contains('bd') &&
                     !f.path.toLowerCase().contains('bold') &&
                     !f.path.toLowerCase().contains('b.ttf'),
              orElse: () => File(''),
            );
            
            if (fontFile.existsSync()) {
              try {
                final fontBytes = fontFile.readAsBytesSync();
                final fontData = ByteData.view(fontBytes.buffer);
                _font = pw.Font.ttf(fontData);
                print('Загружен шрифт для обычного текста: ${fontFile.path}');
                break;
              } catch (e) {
                continue;
              }
            }
          }
          
          // Приоритетные шрифты для жирного текста
          final preferredBoldFonts = ['arialbd', 'calibrib', 'segoeuib', 'timesbd'];
          for (final preferred in preferredBoldFonts) {
            final fontFile = fontFiles.firstWhere(
              (f) => f.path.toLowerCase().contains(preferred) ||
                     (f.path.toLowerCase().contains('arial') && f.path.toLowerCase().contains('bd')) ||
                     (f.path.toLowerCase().contains('calibri') && f.path.toLowerCase().contains('b.ttf')) ||
                     (f.path.toLowerCase().contains('segoeui') && f.path.toLowerCase().contains('b.ttf')),
              orElse: () => File(''),
            );
            
            if (fontFile.existsSync()) {
              try {
                final fontBytes = fontFile.readAsBytesSync();
                final fontData = ByteData.view(fontBytes.buffer);
                _fontBold = pw.Font.ttf(fontData);
                print('Загружен шрифт для жирного текста: ${fontFile.path}');
                break;
              } catch (e) {
                continue;
              }
            }
          }
          
          // Если жирный шрифт не найден, используем обычный
          if (_fontBold == null && _font != null) {
            _fontBold = _font;
          }
          
          // Если всё еще не нашли шрифт, пробуем любой TTF шрифт
          if (_font == null && fontFiles.isNotEmpty) {
            for (final fontFile in fontFiles) {
              try {
                final fontBytes = fontFile.readAsBytesSync();
                final fontData = ByteData.view(fontBytes.buffer);
                _font = pw.Font.ttf(fontData);
                _fontBold = _font;
                break;
              } catch (e) {
                continue;
              }
            }
          }
        }
      }
      
      // Если не удалось загрузить системный шрифт, используем встроенный
      // ВНИМАНИЕ: Встроенные шрифты PDF не поддерживают кириллицу!
      // Для правильного отображения нужен TTF шрифт с поддержкой Unicode
      if (_font == null) {
        // Используем встроенный шрифт PDF как последний вариант
        // Но кириллица будет отображаться как "XXXX"
        _font = pw.Font.helvetica();
        _fontBold = pw.Font.helveticaBold();
        print('ВНИМАНИЕ: Не удалось загрузить системный шрифт с поддержкой кириллицы!');
        print('Кириллица может отображаться некорректно в PDF.');
      }
    } catch (e) {
      // В случае ошибки используем встроенный шрифт
      _font = pw.Font.helvetica();
      _fontBold = pw.Font.helveticaBold();
      print('Ошибка загрузки шрифта: $e');
    }
  }
  
  /// Создание стиля текста с поддержкой кириллицы
  static pw.TextStyle _textStyle({
    double fontSize = 12,
    PdfColor? color,
    pw.FontWeight fontWeight = pw.FontWeight.normal,
  }) {
    final font = fontWeight == pw.FontWeight.bold ? _fontBold : _font;
    return pw.TextStyle(
      font: font,
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
    );
  }

  /// Генерация PDF со статистикой за неделю
  /// Возвращает путь к сохраненному файлу
  static Future<String> exportWeeklyStatistics({
    required DateTime weekStart,
    required Map<DateTime, DiaryEntryModel> diaryEntries,
    required List<Supplement> supplements,
    required List<IntakeLog> intakeLogs,
    required String userName,
  }) async {
    // Загружаем шрифты перед созданием PDF
    await _loadFonts();
    
    final pdf = pw.Document();
    final weekEnd = weekStart.add(const Duration(days: 6));
    
    // Форматирование дат (используем стандартную локаль для избежания ошибок)
    final dateFormat = DateFormat('dd.MM.yyyy');
    final weekFormat = DateFormat('dd MMM');
    
    // Собираем данные по дням недели
    final weekData = _collectWeekData(
      weekStart: weekStart,
      diaryEntries: diaryEntries,
      supplements: supplements,
      intakeLogs: intakeLogs,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Заголовок
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Статистика по неделям',
                  style: _textStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${dateFormat.format(weekStart)} - ${dateFormat.format(weekEnd)}',
                  style: _textStyle(fontSize: 14, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Пользователь: $userName',
                  style: _textStyle(fontSize: 12, color: PdfColors.grey600),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 30),
          
          // Общая статистика
          pw.Header(
            level: 1,
            child: pw.Text('Общая статистика', style: _textStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 10),
          _buildSummaryStats(weekData),
          pw.SizedBox(height: 20),
          
          // Статистика по дням
          pw.Header(
            level: 1,
            child: pw.Text('Статистика по дням', style: _textStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 10),
          _buildDailyStats(weekData, weekFormat),
          pw.SizedBox(height: 20),
          
          // Статистика по добавкам
          pw.Header(
            level: 1,
            child: pw.Text('Приём добавок', style: _textStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 10),
          _buildSupplementStats(weekData, supplements),
          pw.SizedBox(height: 20),
          
          // График настроения
          pw.Header(
            level: 1,
            child: pw.Text('Динамика настроения', style: _textStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 10),
          _buildMoodChart(weekData, weekFormat),
        ],
      ),
    );

    // Сохранение PDF в файл
    final pdfBytes = await pdf.save();
    
    // Получаем путь для сохранения
    Directory? directory;
    try {
      if (Platform.isWindows) {
        // Для Windows используем папку Downloads
        final userProfile = Platform.environment['USERPROFILE'];
        if (userProfile != null) {
          directory = Directory('$userProfile\\Downloads');
          // Создаем папку, если её нет
          if (!await directory.exists()) {
            await directory.create(recursive: true);
          }
        } else {
          directory = await getApplicationDocumentsDirectory();
        }
      } else if (Platform.isAndroid || Platform.isIOS) {
        // Для мобильных используем временную директорию
        directory = await getTemporaryDirectory();
      } else {
        // Для других платформ (Linux, macOS)
        directory = await getApplicationDocumentsDirectory();
      }
    } catch (e) {
      directory = await getApplicationDocumentsDirectory();
    }

    // Создаем имя файла с датой (убираем недопустимые символы для Windows)
    final fileName = 'Venga_Статистика_${dateFormat.format(weekStart).replaceAll('.', '_')}_${dateFormat.format(weekEnd).replaceAll('.', '_')}.pdf';
    final filePath = '${directory.path}/$fileName';
    
    // Сохраняем файл
    final file = File(filePath);
    await file.writeAsBytes(pdfBytes);
    
    // Открываем PDF в браузере
    try {
      if (Platform.isWindows) {
        // Пробуем открыть в Chrome, если доступен
        final chromePath = _findChromePath();
        if (chromePath != null) {
          await Process.run(chromePath, [filePath], runInShell: false);
        } else {
          // Иначе открываем в программе по умолчанию для PDF
          await Process.run('cmd', ['/c', 'start', '', filePath], runInShell: false);
        }
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [filePath]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [filePath]);
      }
      // Возвращаем путь к файлу для отображения пользователю
      return filePath;
    } catch (e) {
      // Если не удалось открыть, всё равно возвращаем путь к файлу
      throw Exception('PDF сохранен в: $filePath\nНе удалось открыть автоматически. Откройте файл вручную.');
    }
  }
  
  /// Поиск пути к Chrome на Windows
  static String? _findChromePath() {
    if (!Platform.isWindows) return null;
    
    final localAppData = Platform.environment['LOCALAPPDATA'];
    final possiblePaths = <String>[
      r'C:\Program Files\Google\Chrome\Application\chrome.exe',
      r'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
    ];
    
    if (localAppData != null) {
      possiblePaths.add('$localAppData\\Google\\Chrome\\Application\\chrome.exe');
    }
    
    for (final path in possiblePaths) {
      final file = File(path);
      if (file.existsSync()) {
        return path;
      }
    }
    
    return null;
  }

  /// Сбор данных за неделю
  static Map<DateTime, WeekDayData> _collectWeekData({
    required DateTime weekStart,
    required Map<DateTime, DiaryEntryModel> diaryEntries,
    required List<Supplement> supplements,
    required List<IntakeLog> intakeLogs,
  }) {
    final weekData = <DateTime, WeekDayData>{};
    
    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final dayKey = DateTime(day.year, day.month, day.day);
      
      final diaryEntry = diaryEntries[dayKey];
      final dayIntakes = intakeLogs.where((log) {
        final logDate = DateTime(log.date.year, log.date.month, log.date.day);
        return logDate == dayKey;
      }).toList();
      
      weekData[dayKey] = WeekDayData(
        date: dayKey,
        mood: diaryEntry?.mood,
        sleepHours: diaryEntry?.sleepHours,
        note: diaryEntry?.note ?? '',
        intakeCount: dayIntakes.length,
        supplements: dayIntakes.map((log) {
          try {
            final supplement = supplements.firstWhere(
              (s) => s.id == log.supplementId,
              orElse: () => Supplement(id: log.supplementId, name: 'Неизвестно', description: '', dosage: ''),
            );
            return supplement.name;
          } catch (e) {
            return 'Неизвестно';
          }
        }).toList(),
      );
    }
    
    return weekData;
  }

  /// Общая статистика
  static pw.Widget _buildSummaryStats(Map<DateTime, WeekDayData> weekData) {
    final entries = weekData.values.toList();
    
    final moodEntries = entries.where((e) => e.mood != null).toList();
    final avgMood = moodEntries.isEmpty
        ? 0.0
        : moodEntries.map((e) => e.mood!).fold<double>(0, (sum, mood) => sum + mood) / moodEntries.length;
    
    final sleepEntries = entries.where((e) => e.sleepHours != null).toList();
    final avgSleep = sleepEntries.isEmpty
        ? 0.0
        : sleepEntries.map((e) => e.sleepHours!).fold<double>(0, (sum, sleep) => sum + sleep) / sleepEntries.length;
    
    final totalIntakes = entries.fold<int>(0, (sum, e) => sum + e.intakeCount);
    final daysWithEntries = entries.where((e) => e.mood != null || e.sleepHours != null).length;
    
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            'Среднее настроение',
            moodEntries.isEmpty ? '-' : avgMood.toStringAsFixed(1),
          ),
          _buildStatItem(
            'Средний сон',
            sleepEntries.isEmpty ? '-' : '${avgSleep.toStringAsFixed(1)} ч',
          ),
          _buildStatItem('Всего приёмов', totalIntakes.toString()),
          _buildStatItem('Дней с записями', '$daysWithEntries/7'),
        ],
      ),
    );
  }

  static pw.Widget _buildStatItem(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(value, style: _textStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(label, style: _textStyle(fontSize: 10, color: PdfColors.grey700)),
      ],
    );
  }

  /// Статистика по дням
  static pw.Widget _buildDailyStats(
    Map<DateTime, WeekDayData> weekData,
    DateFormat weekFormat,
  ) {
    final headers = ['День', 'Настроение', 'Сон (ч)', 'Приёмов', 'Заметки'];
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: headers.map((h) => pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(h, style: _textStyle(fontWeight: pw.FontWeight.bold)),
        )).toList(),
      ),
    ];
    
    final sortedDays = weekData.keys.toList()..sort();
    for (final day in sortedDays) {
      final data = weekData[day]!;
      final dayName = _getDayName(day.weekday);
      final dateStr = weekFormat.format(day);
      
      rows.add(
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('$dayName\n$dateStr', style: _textStyle(fontSize: 10)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(
                data.mood != null ? _moodToString(data.mood!) : '-',
                style: _textStyle(fontSize: 10),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(
                data.sleepHours != null ? data.sleepHours!.toStringAsFixed(1) : '-',
                style: _textStyle(fontSize: 10),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(data.intakeCount.toString(), style: _textStyle(fontSize: 10)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(
                data.note.isNotEmpty ? data.note : '-',
                style: _textStyle(fontSize: 9, color: PdfColors.grey600),
                maxLines: 2,
              ),
            ),
          ],
        ),
      );
    }
    
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: rows,
    );
  }

  /// Статистика по добавкам
  static pw.Widget _buildSupplementStats(
    Map<DateTime, WeekDayData> weekData,
    List<Supplement> supplements,
  ) {
    final supplementCounts = <String, int>{};
    for (final data in weekData.values) {
      for (final supplement in data.supplements) {
        supplementCounts[supplement] = (supplementCounts[supplement] ?? 0) + 1;
      }
    }
    
    if (supplementCounts.isEmpty) {
      return pw.Text('За эту неделю добавки не принимались', style: _textStyle(color: PdfColors.grey600));
    }
    
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(8),
            child: pw.Text('Добавка', style: _textStyle(fontWeight: pw.FontWeight.bold)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(8),
            child: pw.Text('Приёмов за неделю', style: _textStyle(fontWeight: pw.FontWeight.bold)),
          ),
        ],
      ),
    ];
    
    supplementCounts.forEach((supplement, count) {
      rows.add(
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(supplement, style: _textStyle(fontSize: 10)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(count.toString(), style: _textStyle(fontSize: 10)),
            ),
          ],
        ),
      );
    });
    
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: rows,
    );
  }

  /// График настроения
  static pw.Widget _buildMoodChart(
    Map<DateTime, WeekDayData> weekData,
    DateFormat weekFormat,
  ) {
    final sortedDays = weekData.keys.toList()..sort();
    final moods = sortedDays.map((day) => weekData[day]!.mood).toList();
    
    if (moods.every((m) => m == null)) {
      return pw.Text('Нет данных о настроении за эту неделю', style: _textStyle(color: PdfColors.grey600));
    }
    
    return pw.Container(
      height: 200,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          for (int i = 0; i < sortedDays.length; i++)
            pw.Expanded(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  if (moods[i] != null)
                    pw.Container(
                      height: (moods[i]! * 30).toDouble(),
                      decoration: pw.BoxDecoration(
                        color: _getMoodColor(moods[i]!),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                    )
                  else
                    pw.SizedBox(height: 0),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    weekFormat.format(sortedDays[i]),
                    style: _textStyle(fontSize: 8),
                  ),
                  if (moods[i] != null)
                    pw.Text(
                      moods[i]!.toString(),
                      style: _textStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _getDayName(int weekday) {
    const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return days[weekday - 1];
  }

  static String _moodToString(int mood) {
    const moods = ['', 'Ужасно', 'Плохо', 'Нормально', 'Хорошо', 'Отлично'];
    return moods[mood];
  }

  static PdfColor _getMoodColor(int mood) {
    switch (mood) {
      case 1:
        return PdfColors.red700;
      case 2:
        return PdfColors.orange700;
      case 3:
        return PdfColors.yellow700;
      case 4:
        return PdfColors.green700;
      case 5:
        return PdfColors.green900;
      default:
        return PdfColors.grey400;
    }
  }
}

/// Данные за один день
class WeekDayData {
  final DateTime date;
  final int? mood;
  final double? sleepHours;
  final String note;
  final int intakeCount;
  final List<String> supplements;

  WeekDayData({
    required this.date,
    this.mood,
    this.sleepHours,
    required this.note,
    required this.intakeCount,
    required this.supplements,
  });
}

