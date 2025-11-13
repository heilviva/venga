-- Примеры запросов для работы с базой данных Venga

-- ==============================================
-- ЗАПРОСЫ ДЛЯ ПОЛЬЗОВАТЕЛЕЙ
-- ==============================================

-- Создание нового пользователя
INSERT INTO users (email, display_name, role) 
VALUES ('user@example.com', 'Иван Иванов', 'user');

-- Получение пользователя по email
SELECT * FROM users WHERE email = 'user@example.com';

-- Обновление роли пользователя на администратора
UPDATE users SET role = 'admin' WHERE email = 'user@example.com';

-- ==============================================
-- ЗАПРОСЫ ДЛЯ ДОБАВОК
-- ==============================================

-- Добавление новой добавки пользователю
INSERT INTO user_supplements (user_id, vitamin_id, name, description, dosage, schedule_pattern)
VALUES (
    (SELECT id FROM users WHERE email = 'user@example.com'),
    (SELECT id FROM vitamins_catalog WHERE name = 'Витамин D3'),
    'Витамин D3 1000 МЕ',
    'Ежедневный прием витамина D3',
    '1000 МЕ',
    'daily'
);

-- Добавление времени приема для добавки
INSERT INTO supplement_times (supplement_id, hour, minute, period)
VALUES (
    (SELECT id FROM user_supplements WHERE name = 'Витамин D3 1000 МЕ'),
    9, 0, 'morning'
);

-- Получение всех добавок пользователя с временем приема
SELECT * FROM user_supplements_with_times 
WHERE user_id = (SELECT id FROM users WHERE email = 'user@example.com');

-- ==============================================
-- ЗАПРОСЫ ДЛЯ ЖУРНАЛА ПРИЕМА
-- ==============================================

-- Запись приема добавки
INSERT INTO intake_logs (user_id, supplement_id, intake_date, intake_time, time_index)
VALUES (
    (SELECT id FROM users WHERE email = 'user@example.com'),
    (SELECT id FROM user_supplements WHERE name = 'Витамин D3 1000 МЕ'),
    CURRENT_DATE,
    '09:00:00',
    0
);

-- Получение истории приема добавки за последние 30 дней
SELECT 
    il.intake_date,
    il.intake_time,
    us.name as supplement_name,
    il.notes
FROM intake_logs il
JOIN user_supplements us ON il.supplement_id = us.id
WHERE il.user_id = (SELECT id FROM users WHERE email = 'user@example.com')
  AND il.intake_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY il.intake_date DESC, il.intake_time DESC;

-- Статистика приема добавок пользователя
SELECT * FROM supplement_intake_stats 
WHERE user_id = (SELECT id FROM users WHERE email = 'user@example.com');

-- ==============================================
-- ЗАПРОСЫ ДЛЯ ДНЕВНИКА
-- ==============================================

-- Добавление записи в дневник
INSERT INTO diary_entries (user_id, entry_date, mood, sleep_hours, note)
VALUES (
    (SELECT id FROM users WHERE email = 'user@example.com'),
    CURRENT_DATE,
    4,
    7.5,
    'Хороший день, чувствую себя энергично'
);

-- Получение записей дневника за последние 7 дней
SELECT 
    entry_date,
    mood,
    sleep_hours,
    note
FROM diary_entries
WHERE user_id = (SELECT id FROM users WHERE email = 'user@example.com')
  AND entry_date >= CURRENT_DATE - INTERVAL '7 days'
ORDER BY entry_date DESC;

-- Статистика дневника пользователя
SELECT * FROM diary_stats 
WHERE user_id = (SELECT id FROM users WHERE email = 'user@example.com');

-- ==============================================
-- ЗАПРОСЫ ДЛЯ ДОСТИЖЕНИЙ
-- ==============================================

-- Добавление достижения
INSERT INTO achievements (user_id, achievement_type, title, description)
VALUES (
    (SELECT id FROM users WHERE email = 'user@example.com'),
    'firstSupplement',
    'Первый шаг',
    'Добавлена первая добавка'
);

-- Получение всех достижений пользователя
SELECT 
    achievement_type,
    title,
    description,
    achieved_at
FROM achievements
WHERE user_id = (SELECT id FROM users WHERE email = 'user@example.com')
ORDER BY achieved_at DESC;

-- ==============================================
-- ЗАПРОСЫ ДЛЯ НАСТРОЕК УВЕДОМЛЕНИЙ
-- ==============================================

-- Создание настроек уведомлений для пользователя
INSERT INTO notification_settings (user_id, supplement_reminders, diary_reminders, reminder_time, timezone)
VALUES (
    (SELECT id FROM users WHERE email = 'user@example.com'),
    true,
    true,
    '09:00:00',
    'Europe/Moscow'
);

-- Обновление настроек уведомлений
UPDATE notification_settings 
SET supplement_reminders = false, reminder_time = '10:00:00'
WHERE user_id = (SELECT id FROM users WHERE email = 'user@example.com');

-- ==============================================
-- АНАЛИТИЧЕСКИЕ ЗАПРОСЫ
-- ==============================================

-- Топ-5 самых популярных витаминов
SELECT 
    vc.name,
    COUNT(us.id) as user_count
FROM vitamins_catalog vc
LEFT JOIN user_supplements us ON vc.id = us.vitamin_id
GROUP BY vc.id, vc.name
ORDER BY user_count DESC
LIMIT 5;

-- Пользователи с наибольшим количеством записей в дневнике
SELECT 
    u.email,
    u.display_name,
    ds.total_entries,
    ds.avg_mood,
    ds.avg_sleep_hours
FROM users u
JOIN diary_stats ds ON u.id = ds.user_id
ORDER BY ds.total_entries DESC
LIMIT 10;

-- Статистика по приему добавок за последний месяц
SELECT 
    us.name as supplement_name,
    COUNT(il.id) as total_intakes,
    COUNT(DISTINCT il.intake_date) as days_taken,
    ROUND(COUNT(il.id)::decimal / GREATEST(COUNT(DISTINCT il.intake_date), 1), 2) as avg_per_day
FROM user_supplements us
LEFT JOIN intake_logs il ON us.id = il.supplement_id 
    AND il.intake_date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY us.id, us.name
ORDER BY total_intakes DESC;

-- Корреляция между настроением и сном
SELECT 
    CASE 
        WHEN mood >= 4 THEN 'Хорошее настроение'
        WHEN mood = 3 THEN 'Нейтральное настроение'
        ELSE 'Плохое настроение'
    END as mood_category,
    AVG(sleep_hours) as avg_sleep,
    COUNT(*) as entries_count
FROM diary_entries
GROUP BY 
    CASE 
        WHEN mood >= 4 THEN 'Хорошее настроение'
        WHEN mood = 3 THEN 'Нейтральное настроение'
        ELSE 'Плохое настроение'
    END
ORDER BY avg_sleep DESC;

-- ==============================================
-- ЗАПРОСЫ ДЛЯ АДМИНИСТРАТОРОВ
-- ==============================================

-- Создание административного кода
INSERT INTO admin_codes (code, created_by, expires_at)
VALUES (
    'ADMIN2024',
    (SELECT id FROM users WHERE email = 'admin@example.com'),
    CURRENT_TIMESTAMP + INTERVAL '30 days'
);

-- Проверка административного кода
SELECT 
    ac.code,
    ac.is_active,
    ac.expires_at,
    u.email as created_by_email
FROM admin_codes ac
LEFT JOIN users u ON ac.created_by = u.id
WHERE ac.code = 'ADMIN2024' 
  AND ac.is_active = true 
  AND (ac.expires_at IS NULL OR ac.expires_at > CURRENT_TIMESTAMP);

-- Статистика по всем пользователям
SELECT 
    COUNT(*) as total_users,
    COUNT(CASE WHEN role = 'admin' THEN 1 END) as admin_count,
    COUNT(CASE WHEN created_at >= CURRENT_DATE - INTERVAL '30 days' THEN 1 END) as new_users_30d
FROM users;

-- ==============================================
-- ЗАПРОСЫ ДЛЯ ОЧИСТКИ ДАННЫХ
-- ==============================================

-- Удаление старых записей приема (старше 1 года)
DELETE FROM intake_logs 
WHERE intake_date < CURRENT_DATE - INTERVAL '1 year';

-- Деактивация неиспользуемых добавок (без записей приема за 90 дней)
UPDATE user_supplements 
SET is_active = false
WHERE id NOT IN (
    SELECT DISTINCT supplement_id 
    FROM intake_logs 
    WHERE intake_date >= CURRENT_DATE - INTERVAL '90 days'
);

-- ==============================================
-- ЗАПРОСЫ ДЛЯ РЕЗЕРВНОГО КОПИРОВАНИЯ
-- ==============================================

-- Экспорт данных пользователя
SELECT 
    u.email,
    u.display_name,
    u.role,
    u.created_at as user_created_at,
    us.name as supplement_name,
    us.dosage,
    us.schedule_pattern,
    il.intake_date,
    il.intake_time,
    de.entry_date,
    de.mood,
    de.sleep_hours,
    de.note
FROM users u
LEFT JOIN user_supplements us ON u.id = us.user_id
LEFT JOIN intake_logs il ON us.id = il.supplement_id
LEFT JOIN diary_entries de ON u.id = de.user_id
WHERE u.email = 'user@example.com'
ORDER BY il.intake_date DESC, de.entry_date DESC;


