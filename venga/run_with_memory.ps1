# Скрипт для запуска Flutter приложения с увеличенной памятью
# Использование: .\run_with_memory.ps1

# Устанавливаем переменную окружения для увеличения памяти Dart VM
$env:DART_VM_OPTIONS="--old-gen-heap-size=4096"

Write-Host "Запуск Flutter приложения с увеличенной памятью (4 GB)..." -ForegroundColor Green
Write-Host "DART_VM_OPTIONS: $env:DART_VM_OPTIONS" -ForegroundColor Yellow

# Переходим в директорию проекта
Set-Location -Path $PSScriptRoot

# Очистка (опционально, раскомментируйте если нужно)
# Write-Host "Очистка проекта..." -ForegroundColor Yellow
# flutter clean

# Получение зависимостей
Write-Host "Получение зависимостей..." -ForegroundColor Yellow
flutter pub get

# Запуск приложения
Write-Host "Запуск приложения на Windows..." -ForegroundColor Yellow
flutter run -d windows

