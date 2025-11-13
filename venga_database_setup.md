# Настройка базы данных PostgreSQL для приложения Venga

## Описание

База данных PostgreSQL для приложения Venga - это система для отслеживания витаминов и добавок, ведения дневника самочувствия и управления достижениями пользователей.

## Структура базы данных

### Основные таблицы:

1. **users** - Пользователи приложения
2. **vitamins_catalog** - Каталог витаминов и добавок
3. **user_supplements** - Пользовательские добавки
4. **supplement_times** - Время приема добавок
5. **intake_logs** - Журнал приема добавок
6. **diary_entries** - Записи дневника пользователя
7. **achievements** - Достижения пользователей
8. **notification_settings** - Настройки уведомлений
9. **admin_codes** - Коды для получения прав администратора

### Представления (Views):

1. **user_supplements_with_times** - Добавки с информацией о времени приема
2. **supplement_intake_stats** - Статистика приема добавок
3. **diary_stats** - Статистика дневника

## Установка

### 1. Установка PostgreSQL

#### Windows:
```bash
# Скачайте и установите PostgreSQL с официального сайта
# https://www.postgresql.org/download/windows/
```

#### macOS:
```bash
# Используя Homebrew
brew install postgresql
brew services start postgresql
```

#### Linux (Ubuntu/Debian):
```bash
sudo apt update
sudo apt install postgresql postgresql-contrib
sudo systemctl start postgresql
sudo systemctl enable postgresql
```

### 2. Создание базы данных

```bash
# Подключение к PostgreSQL
sudo -u postgres psql

# Создание базы данных и пользователя
CREATE DATABASE venga_db;
CREATE USER venga_user WITH PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE venga_db TO venga_user;
\q
```

### 3. Импорт схемы

```bash
# Импорт схемы базы данных
psql -U venga_user -d venga_db -f venga_database_schema.sql
```

### 4. Проверка установки

```bash
# Подключение к базе данных
psql -U venga_user -d venga_db

# Проверка таблиц
\dt

# Проверка представлений
\dv

# Выход
\q
```

## Настройка подключения в приложении

### Для Flutter приложения добавьте в `pubspec.yaml`:

```yaml
dependencies:
  postgres: ^3.0.0
  # или
  sqflite: ^2.3.0  # для локальной SQLite базы
```

### Пример подключения к PostgreSQL:

```dart
import 'package:postgres/postgres.dart';

class DatabaseService {
  late PostgreSQLConnection _connection;
  
  Future<void> connect() async {
    _connection = PostgreSQLConnection(
      'localhost',  // хост
      5432,        // порт
      'venga_db',  // имя базы данных
      username: 'venga_user',
      password: 'your_secure_password',
    );
    
    await _connection.open();
  }
  
  Future<void> disconnect() async {
    await _connection.close();
  }
}
```

## Основные функции

### 1. Управление пользователями
- Регистрация и аутентификация
- Управление ролями (пользователь/администратор)
- Настройки профиля

### 2. Каталог витаминов
- 50+ предустановленных витаминов и добавок
- Поиск по названию, назначению, источникам
- Информация о дозировке и симптомах дефицита

### 3. Управление добавками
- Создание персональных добавок
- Настройка времени приема
- Различные схемы приема (ежедневно, по будням, через день)

### 4. Журнал приема
- Отметка о приеме добавок
- История приема с возможностью добавления заметок
- Статистика соблюдения режима

### 5. Дневник самочувствия
- Оценка настроения (1-5)
- Отслеживание сна
- Персональные заметки
- Анализ корреляций

### 6. Система достижений
- Автоматические достижения
- Отслеживание прогресса
- Мотивационные элементы

### 7. Уведомления
- Напоминания о приеме добавок
- Напоминания о ведении дневника
- Уведомления о достижениях

## Безопасность

### Рекомендации:

1. **Используйте сильные пароли** для пользователей базы данных
2. **Ограничьте доступ** - настройте firewall для PostgreSQL
3. **Регулярно обновляйте** PostgreSQL до последней версии
4. **Делайте резервные копии** базы данных
5. **Используйте SSL** для подключений в продакшене

### Создание резервной копии:

```bash
# Создание бэкапа
pg_dump -U venga_user -h localhost venga_db > venga_backup.sql

# Восстановление из бэкапа
psql -U venga_user -h localhost venga_db < venga_backup.sql
```

## Мониторинг и оптимизация

### Полезные запросы для мониторинга:

```sql
-- Размер базы данных
SELECT pg_size_pretty(pg_database_size('venga_db'));

-- Размер таблиц
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- Активные подключения
SELECT count(*) FROM pg_stat_activity WHERE state = 'active';
```

### Индексы для оптимизации:

Все необходимые индексы уже созданы в схеме, но при необходимости можно добавить дополнительные:

```sql
-- Индекс для поиска по названию витамина
CREATE INDEX idx_vitamins_catalog_name ON vitamins_catalog USING gin(to_tsvector('russian', name));

-- Индекс для поиска по назначению
CREATE INDEX idx_vitamins_catalog_purpose ON vitamins_catalog USING gin(to_tsvector('russian', purpose));
```

## Масштабирование

### Для высоких нагрузок:

1. **Настройте connection pooling** (например, PgBouncer)
2. **Используйте read replicas** для аналитических запросов
3. **Партиционируйте большие таблицы** (например, intake_logs по месяцам)
4. **Настройте мониторинг** производительности

### Пример партиционирования intake_logs:

```sql
-- Создание партиционированной таблицы
CREATE TABLE intake_logs_partitioned (
    LIKE intake_logs INCLUDING ALL
) PARTITION BY RANGE (intake_date);

-- Создание партиций по месяцам
CREATE TABLE intake_logs_2024_01 PARTITION OF intake_logs_partitioned
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
```

## Поддержка

При возникновении проблем:

1. Проверьте логи PostgreSQL: `/var/log/postgresql/`
2. Убедитесь, что все индексы созданы корректно
3. Проверьте права доступа пользователей
4. Мониторьте использование ресурсов

## Лицензия

База данных создана для приложения Venga и может быть использована в соответствии с лицензией проекта.



