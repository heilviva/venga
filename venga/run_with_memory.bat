@echo off
REM Скрипт для запуска Flutter приложения с увеличенной памятью
REM Использование: run_with_memory.bat

REM Устанавливаем переменную окружения для увеличения памяти Dart VM
set DART_VM_OPTIONS=--old-gen-heap-size=4096

echo Запуск Flutter приложения с увеличенной памятью (4 GB)...
echo DART_VM_OPTIONS: %DART_VM_OPTIONS%

REM Переходим в директорию проекта
cd /d "%~dp0"

REM Очистка (опционально, раскомментируйте если нужно)
REM echo Очистка проекта...
REM flutter clean

REM Получение зависимостей
echo Получение зависимостей...
flutter pub get

REM Запуск приложения
echo Запуск приложения на Windows...
flutter run -d windows

pause

