-- Лаба 5. Производительность.
-- Запуск: python -m dbcheck run demo/lab5.sql --sql
-- Для планов "до" индексы НЕ удаляются. Временно отключаем индексные планы
-- только на время EXPLAIN ANALYZE через SET LOCAL, затем ROLLBACK возвращает настройки.

-- 1. Главная таблица содержит не менее 100 000 строк.
-- expect: value 121539
SELECT count(*) FROM feedings;


-- 2. ЗАПРОС №1 ДО индекса: история кормлений животного.
-- Индексы остаются в БД, но планировщик временно не может выбрать индексный путь.
-- expect: plan seq
BEGIN;
SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
EXPLAIN ANALYZE
SELECT id, animal_id, fed_at, food, amount_kg
FROM feedings
WHERE animal_id = 2
ORDER BY fed_at DESC
LIMIT 20;
ROLLBACK;


-- 3. ЗАПРОС №1 ПОСЛЕ: составной индекс по animal_id и fed_at.
-- expect: plan feedings_animal_fed_at_idx
EXPLAIN ANALYZE
SELECT id, animal_id, fed_at, food, amount_kg
FROM feedings
WHERE animal_id = 2
ORDER BY fed_at DESC
LIMIT 20;


-- 4. ЗАПРОС №2 ДО индекса: кормления смотрителя за период.
-- expect: plan seq
BEGIN;
SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
EXPLAIN ANALYZE
SELECT fed_at, food, amount_kg
FROM feedings
WHERE keeper_id = 1
  AND fed_at >= timestamptz '2026-01-01 00:00:00+10'
  AND fed_at <  timestamptz '2027-01-01 00:00:00+10'
ORDER BY fed_at DESC
LIMIT 20;
ROLLBACK;


-- 5. ЗАПРОС №2 ПОСЛЕ: покрывающий индекс с INCLUDE.
-- VACUUM ANALYZE выполняется после генерации данных и создания индекса.
-- expect: plan only
EXPLAIN ANALYZE
SELECT fed_at, food, amount_kg
FROM feedings
WHERE keeper_id = 1
  AND fed_at >= timestamptz '2026-01-01 00:00:00+10'
  AND fed_at <  timestamptz '2027-01-01 00:00:00+10'
ORDER BY fed_at DESC
LIMIT 20;


-- 6. ЗАПРОС №3 ДО частичного индекса.
-- expect: plan seq
BEGIN;
SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
EXPLAIN ANALYZE
SELECT id, fed_at, amount_kg
FROM feedings
WHERE food = 'Витаминная добавка'
ORDER BY fed_at DESC;
ROLLBACK;


-- 7. ЗАПРОС №3 ПОСЛЕ: частичный индекс по редкому виду корма.
-- expect: plan feedings_vitamin_fed_at_idx
EXPLAIN ANALYZE
SELECT id, fed_at, amount_kg
FROM feedings
WHERE food = 'Витаминная добавка'
ORDER BY fed_at DESC;


-- 8. Индекс не помогает: поиск подстроки через LIKE.
-- Индекс существует, но B-tree не обслуживает шаблон с ведущим %,
-- а GIN полнотекстового поиска не обслуживает оператор LIKE.
-- expect: plan seq
EXPLAIN ANALYZE
SELECT id, food
FROM feedings
WHERE food LIKE '%Мяс%';


-- 9. ★★ Полнотекстовый поиск: GIN по to_tsvector('russian', food).
-- expect: plan feedings_food_fts_idx
EXPLAIN ANALYZE
SELECT id, food
FROM feedings
WHERE to_tsvector('russian', food)
      @@ plainto_tsquery('russian', 'витаминная добавка');


-- 10. Размер таблицы, всех индексов и суммарный размер.
-- expect: rows 1
SELECT
    pg_size_pretty(pg_relation_size('feedings')) AS table_size,
    pg_size_pretty(pg_indexes_size('feedings')) AS indexes_size,
    pg_size_pretty(pg_total_relation_size('feedings')) AS total_size;


-- 11. Размер каждого индекса.
-- expect: rows >= 4
SELECT
    indexrelid::regclass AS index_name,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes
WHERE relname = 'feedings'
ORDER BY pg_relation_size(indexrelid) DESC;
