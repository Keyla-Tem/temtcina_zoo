-- Лаба 5. Индексы под реальные сценарии чтения таблицы feedings.
-- Каждый индекс ниже проверяется в demo/lab5.sql через EXPLAIN ANALYZE.

-- Внешний ключ feedings.animal_id и частый поиск истории животного.
CREATE INDEX feedings_animal_fed_at_idx
    ON feedings (animal_id, fed_at DESC);

-- Внешний ключ feedings.keeper_id, фильтр по смотрителю и периоду.
-- INCLUDE делает индекс покрывающим для запроса из demo/lab5.sql.
CREATE INDEX feedings_keeper_fed_at_cover_idx
    ON feedings (keeper_id, fed_at DESC)
    INCLUDE (food, amount_kg);

-- Частичный индекс: редкая витаминная добавка занимает малую долю таблицы.
CREATE INDEX feedings_vitamin_fed_at_idx
    ON feedings (fed_at DESC)
    WHERE food = 'Витаминная добавка';

-- Полнотекстовый поиск по русскоязычному названию корма (задание ★★, вариант а).
CREATE INDEX feedings_food_fts_idx
    ON feedings
    USING gin (to_tsvector('russian', food));

-- Статистика нужна планировщику, а VACUUM — для Index Only Scan.
VACUUM (ANALYZE) feedings;
