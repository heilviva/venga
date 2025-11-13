# 🔧 Решение проблемы "Out of memory" при запуске

## Проблема
```
error: Out of memory.
The Dart compiler exited unexpectedly.
```

## Решения

### 1. ✅ Увеличение памяти для Dart VM

Создайте или отредактируйте файл `.vscode/launch.json` (для VS Code) или настройте переменные окружения:

**Для Windows (PowerShell):**
```powershell
$env:DART_VM_OPTIONS="--old-gen-heap-size=4096"
flutter run -d windows
```

**Для Windows (CMD):**
```cmd
set DART_VM_OPTIONS=--old-gen-heap-size=4096
flutter run -d windows
```

**Постоянное решение (системные переменные):**
1. Откройте "Переменные среды" (Environment Variables)
2. Создайте новую системную переменную:
   - Имя: `DART_VM_OPTIONS`
   - Значение: `--old-gen-heap-size=4096`

### 2. ✅ Очистка кэша Flutter

```bash
# Очистка сборки
flutter clean

# Очистка кэша пакетов
flutter pub cache clean

# Переустановка зависимостей
flutter pub get
```

### 3. ✅ Удаление ненужных зависимостей

Удалена зависимость `printing`, которая не используется и может быть тяжелой.

### 4. ✅ Освобождение памяти системы

- Закройте другие приложения
- Перезапустите компьютер
- Освободите место на диске
- Увеличьте виртуальную память (файл подкачки)

### 5. ✅ Запуск в режиме release (меньше памяти)

```bash
flutter run -d windows --release
```

### 6. ✅ Проверка доступной памяти

**Минимальные требования:**
- RAM: 8 GB (рекомендуется 16 GB)
- Свободное место на диске: 10 GB

### 7. ✅ Альтернативный способ запуска

```bash
# Запуск с увеличенной памятью
dart --old-gen-heap-size=4096 run flutter_tools:flutter run -d windows
```

### 8. ✅ Настройка в VS Code

Создайте файл `.vscode/launch.json`:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "venga",
      "request": "launch",
      "type": "dart",
      "program": "lib/main.dart",
      "args": ["-d", "windows"],
      "vmAdditionalArgs": ["--old-gen-heap-size=4096"]
    }
  ]
}
```

### 9. ✅ Проверка версии Flutter

Убедитесь, что используете актуальную версию Flutter:

```bash
flutter --version
flutter upgrade
```

### 10. ✅ Упрощение зависимостей

Если проблема сохраняется, попробуйте временно удалить тяжелые зависимости:
- `fl_chart` (графики)
- `pdf` (можно заменить на более легкую альтернативу)

---

## Быстрое решение

1. **Откройте PowerShell от имени администратора**
2. **Выполните:**
   ```powershell
   $env:DART_VM_OPTIONS="--old-gen-heap-size=4096"
   cd C:\Users\ep777\venga\venga
   flutter clean
   flutter pub get
   flutter run -d windows
   ```

3. **Если не помогло, увеличьте память:**
   ```powershell
   $env:DART_VM_OPTIONS="--old-gen-heap-size=8192"
   ```

---

## Проверка решения

После применения решений проверьте:
1. Доступная память: `Get-ComputerInfo | Select-Object TotalPhysicalMemory`
2. Запуск приложения: `flutter run -d windows`
3. Логи ошибок: проверьте полный вывод консоли

---

## Дополнительные ресурсы

- [Flutter Troubleshooting](https://docs.flutter.dev/troubleshooting)
- [Dart VM Options](https://dart.dev/tools/dart-vm)
- [Memory Management](https://dart.dev/guides/language/effective-dart/memory)

