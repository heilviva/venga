-- Схема базы данных для приложения Venga
-- База данных для отслеживания витаминов и добавок

-- Создание базы данных
CREATE DATABASE venga_db;
\c venga_db;

-- Создание расширений
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Таблица пользователей
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    display_name VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Таблица витаминов и добавок (каталог)
CREATE TABLE vitamins_catalog (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    purpose TEXT,
    sources TEXT,
    dosage VARCHAR(100),
    deficiency_symptoms TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Таблица пользовательских добавок
CREATE TABLE user_supplements (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    vitamin_id UUID REFERENCES vitamins_catalog(id) ON DELETE SET NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    dosage VARCHAR(100) NOT NULL,
    schedule_pattern VARCHAR(20) NOT NULL DEFAULT 'daily' CHECK (schedule_pattern IN ('daily', 'weekdays', 'alternate')),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Таблица времени приема добавок
CREATE TABLE supplement_times (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    supplement_id UUID NOT NULL REFERENCES user_supplements(id) ON DELETE CASCADE,
    hour INTEGER NOT NULL CHECK (hour >= 0 AND hour <= 23),
    minute INTEGER NOT NULL CHECK (minute >= 0 AND minute <= 59),
    period VARCHAR(20) NOT NULL CHECK (period IN ('morning', 'afternoon', 'evening', 'night')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Таблица журнала приема добавок
CREATE TABLE intake_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    supplement_id UUID NOT NULL REFERENCES user_supplements(id) ON DELETE CASCADE,
    intake_date DATE NOT NULL,
    intake_time TIME,
    time_index INTEGER, -- индекс времени приема (0, 1, 2...)
    taken_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Таблица дневника пользователя
CREATE TABLE diary_entries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    entry_date DATE NOT NULL,
    mood INTEGER NOT NULL CHECK (mood >= 1 AND mood <= 5),
    sleep_hours DECIMAL(4,2) NOT NULL CHECK (sleep_hours >= 0 AND sleep_hours <= 24),
    note TEXT DEFAULT '',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, entry_date)
);

-- Таблица достижений
CREATE TABLE achievements (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    achievement_type VARCHAR(50) NOT NULL CHECK (achievement_type IN ('firstSupplement', 'weekStreak', 'firstDiaryEntry')),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    achieved_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Таблица настроек уведомлений
CREATE TABLE notification_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    supplement_reminders BOOLEAN DEFAULT true,
    diary_reminders BOOLEAN DEFAULT true,
    achievement_notifications BOOLEAN DEFAULT true,
    reminder_time TIME DEFAULT '09:00',
    timezone VARCHAR(50) DEFAULT 'UTC',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id)
);

-- Таблица административных кодов
CREATE TABLE admin_codes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(50) UNIQUE NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP WITH TIME ZONE
);

-- Индексы для оптимизации запросов
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_user_supplements_user_id ON user_supplements(user_id);
CREATE INDEX idx_supplement_times_supplement_id ON supplement_times(supplement_id);
CREATE INDEX idx_intake_logs_user_date ON intake_logs(user_id, intake_date);
CREATE INDEX idx_intake_logs_supplement_date ON intake_logs(supplement_id, intake_date);
CREATE INDEX idx_diary_entries_user_date ON diary_entries(user_id, entry_date);
CREATE INDEX idx_achievements_user_id ON achievements(user_id);
CREATE INDEX idx_achievements_type ON achievements(achievement_type);
CREATE INDEX idx_notification_settings_user_id ON notification_settings(user_id);

-- Функция для автоматического обновления updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Триггеры для автоматического обновления updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_supplements_updated_at BEFORE UPDATE ON user_supplements
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_diary_entries_updated_at BEFORE UPDATE ON diary_entries
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_notification_settings_updated_at BEFORE UPDATE ON notification_settings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Вставка данных каталога витаминов
INSERT INTO vitamins_catalog (name, purpose, sources, dosage, deficiency_symptoms) VALUES
('Витамин A', 'Зрение, иммунитет', 'Морковь, печень', '700–900 мкг/д', 'Сухость кожи, куриная слепота'),
('Витамин B1', 'Энергетический обмен', 'Зерновые, свинина', '1.1–1.2 мг/д', 'Слабость, неврологические проблемы'),
('Витамин B2', 'Метаболизм', 'Молоко, яйца', '1.1–1.3 мг/д', 'Трещины губ, дерматит'),
('Витамин B3', 'Обмен веществ', 'Птица, рыба', '14–16 мг/д', 'Пеллагра'),
('Витамин B5', 'Синтез гормонов', 'Авокадо, грибы', '5 мг/д', 'Редко'),
('Витамин B6', 'Нервная система', 'Картофель, бананы', '1.3–1.7 мг/д', 'Раздражительность, анемия'),
('Витамин B7 (Биотин)', 'Кожа, волосы', 'Яйца, орехи', '30 мкг/д', 'Сыпь, выпадение волос'),
('Витамин B9 (Фолат)', 'Кроветворение', 'Зелень, бобовые', '400 мкг/д', 'Анемия'),
('Витамин B12', 'Нервная система', 'Мясо, молочные', '2.4 мкг/д', 'Мегалобластная анемия'),
('Витамин C', 'Антиоксидант', 'Цитрусы, ягоды', '75–90 мг/д', 'Цинга'),
('Витамин D3', 'Кости, иммунитет', 'Солнце, жирная рыба', '1000–2000 МЕ/д', 'Остеопороз, слабость'),
('Витамин E', 'Антиоксидант', 'Масла, орехи', '15 мг/д', 'Неврология (редко)'),
('Витамин K', 'Свертываемость', 'Зелень', '90–120 мкг/д', 'Кровоточивость'),
('Кальций', 'Кости', 'Молочные, зелень', '1000–1200 мг/д', 'Остеопения'),
('Магний', 'Нервная система', 'Орехи, зерновые', '200–400 мг/д', 'Судороги'),
('Калий', 'Сердце', 'Бананы, картофель', '2600–3400 мг/д', 'Слабость'),
('Цинк', 'Иммунитет', 'Мясо, морепродукты', '8–11 мг/д', 'Дерматит'),
('Железо', 'Кроветворение', 'Красное мясо', '8–18 мг/д', 'Анемия'),
('Йод', 'Щитовидка', 'Морская капуста', '150 мкг/д', 'Зоб'),
('Селен', 'Антиоксидант', 'Бразильский орех', '55 мкг/д', 'Кардиомиопатия'),
('Медь', 'Метаболизм', 'Печень, орехи', '900 мкг/д', 'Анемия'),
('Марганец', 'Ферменты', 'Зерно, орехи', '1.8–2.3 мг/д', 'Редко'),
('Хром', 'Метаболизм глюкозы', 'Мясо, цельнозерно', '25–35 мкг/д', 'Редко'),
('Молибден', 'Ферменты', 'Бобовые', '45 мкг/д', 'Редко'),
('Омега-3', 'Сердце, мозг', 'Рыбий жир', '1000–2000 мг/д', 'Воспаления'),
('Омега-6', 'Кожа, волосы', 'Растительные масла', '10–17 г/д', 'Редко'),
('Лютеин', 'Зрение', 'Зелень', '10 мг/д', 'Утомляемость глаз'),
('Коэнзим Q10', 'Энергия', 'Мясо, рыба', '100–200 мг/д', 'Снижение выносливости'),
('Карнитин', 'Энергетика', 'Мясо', '500–2000 мг/д', 'Слабость'),
('Турмерик (куркумин)', 'Противовоспалительный', 'Специя', '500–1000 мг/д', '—'),
('Пробиотики', 'Микробиота', 'Кисломолочные', '10^9–10^10 КОЕ/д', 'Дисбиоз'),
('Пребиотики', 'Питание микробиоты', 'Клетчатка', '3–5 г/д', '—'),
('Витамин PP (Ниацин)', 'Обмен', 'Мясо', '14–16 мг/д', 'Пеллагра'),
('Витамин H (Биотин)', 'Кожа', 'Яйца', '30 мкг/д', 'Сыпь'),
('Бета-каротин', 'Антиоксидант', 'Морковь', '3–6 мг/д', '—'),
('Витамин U', 'ЖКТ', 'Капуста', '—', '—'),
('Бор', 'Минерал', 'Фрукты', '1–3 мг/д', '—'),
('Кремний', 'Кожа, волосы', 'Зерновые', '10–25 мг/д', '—'),
('Ликопин', 'Антиоксидант', 'Томаты', '10 мг/д', '—'),
('Астаксантин', 'Антиоксидант', 'Креветки', '4–12 мг/д', '—'),
('Глюкозамин', 'Суставы', 'Добавки', '1500 мг/д', '—'),
('Хондроитин', 'Суставы', 'Добавки', '800–1200 мг/д', '—'),
('МСМ', 'Суставы', 'Добавки', '1000–3000 мг/д', '—'),
('Мелатонин', 'Сон', 'Синтез', '1–5 мг перед сном', 'Бессонница'),
('Гинкго билоба', 'Кровообращение', 'Экстракт', '120–240 мг/д', '—'),
('Женьшень', 'Тонус', 'Корень', '200–400 мг/д', '—'),
('Родиола розовая', 'Стресс', 'Экстракт', '200–400 мг/д', '—'),
('Ашваганда', 'Стресс', 'Экстракт', '300–600 мг/д', '—'),
('Эхинацея', 'Иммунитет', 'Экстракт', '900–1500 мг/д', '—'),
('Витамин T', 'Метаболизм', 'Грибы', '—', '—'),
('Инозитол', 'Нервная система', 'Зерновые', '2–4 г/д', '—'),
('Таурин', 'Нервная система', 'Мясо', '500–2000 мг/д', '—');

-- Создание представлений для удобства запросов

-- Представление для пользовательских добавок с информацией о времени приема
CREATE VIEW user_supplements_with_times AS
SELECT 
    us.id,
    us.user_id,
    us.vitamin_id,
    vc.name as vitamin_name,
    us.name,
    us.description,
    us.dosage,
    us.schedule_pattern,
    us.is_active,
    us.created_at,
    us.updated_at,
    COALESCE(
        json_agg(
            json_build_object(
                'id', st.id,
                'hour', st.hour,
                'minute', st.minute,
                'period', st.period,
                'formatted', LPAD(st.hour::text, 2, '0') || ':' || LPAD(st.minute::text, 2, '0')
            )
        ) FILTER (WHERE st.id IS NOT NULL),
        '[]'::json
    ) as times
FROM user_supplements us
LEFT JOIN vitamins_catalog vc ON us.vitamin_id = vc.id
LEFT JOIN supplement_times st ON us.id = st.supplement_id
GROUP BY us.id, us.user_id, us.vitamin_id, vc.name, us.name, us.description, 
         us.dosage, us.schedule_pattern, us.is_active, us.created_at, us.updated_at;

-- Представление для статистики приема добавок
CREATE VIEW supplement_intake_stats AS
SELECT 
    us.id as supplement_id,
    us.user_id,
    us.name as supplement_name,
    COUNT(il.id) as total_intakes,
    COUNT(DISTINCT il.intake_date) as days_taken,
    MIN(il.intake_date) as first_intake,
    MAX(il.intake_date) as last_intake,
    CASE 
        WHEN COUNT(DISTINCT il.intake_date) > 0 
        THEN ROUND(COUNT(il.id)::decimal / COUNT(DISTINCT il.intake_date), 2)
        ELSE 0 
    END as avg_intakes_per_day
FROM user_supplements us
LEFT JOIN intake_logs il ON us.id = il.supplement_id
GROUP BY us.id, us.user_id, us.name;

-- Представление для статистики дневника
CREATE VIEW diary_stats AS
SELECT 
    user_id,
    COUNT(*) as total_entries,
    AVG(mood) as avg_mood,
    AVG(sleep_hours) as avg_sleep_hours,
    MIN(entry_date) as first_entry,
    MAX(entry_date) as last_entry
FROM diary_entries
GROUP BY user_id;

-- Комментарии к таблицам
COMMENT ON TABLE users IS 'Пользователи приложения';
COMMENT ON TABLE vitamins_catalog IS 'Каталог витаминов и добавок';
COMMENT ON TABLE user_supplements IS 'Пользовательские добавки';
COMMENT ON TABLE supplement_times IS 'Время приема добавок';
COMMENT ON TABLE intake_logs IS 'Журнал приема добавок';
COMMENT ON TABLE diary_entries IS 'Записи дневника пользователя';
COMMENT ON TABLE achievements IS 'Достижения пользователей';
COMMENT ON TABLE notification_settings IS 'Настройки уведомлений';
COMMENT ON TABLE admin_codes IS 'Коды для получения прав администратора';
