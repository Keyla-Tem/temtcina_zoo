-- Лаба 5. Большой объём данных для проверки производительности.
-- Главная таблица проекта — feedings. Добавляем 120 000 кормлений:
-- вместе с 19 начальными кормлениями и 1 520 строками из лабы 3 получается 121 539 строк.
-- Животное №1 намеренно не затрагиваем: demo/lab3.sql проверяет для него точное число кормлений.
-- Аудитный триггер отключён только на время загрузки тестового массива:
-- массовая генерация — подготовка тестовых данных, а не реальные действия сотрудников.
-- Ограничения CHECK и внешние ключи при этом продолжают работать.

SELECT setseed(0.5);

ALTER TABLE feedings DISABLE TRIGGER trg_feedings_log;

INSERT INTO feedings (animal_id, keeper_id, fed_at, food, amount_kg)
SELECT
    a.id,
    ke.keeper_id,
    timestamptz '2026-01-01 08:00:00+10'
        + ((g.n - 1) % 365) * interval '1 day'
        + ((g.n - 1) % 600) * interval '1 minute',
    CASE
        WHEN g.n % 1000 = 0 THEN 'Витаминная добавка'
        WHEN s.diet = 'predator' THEN 'Мясо'
        WHEN s.diet = 'herbivore' THEN 'Сено и веточки'
        ELSE 'Смешанный корм'
    END,
    GREATEST(
        round((a.weight_kg / 40 * (0.5 + random()))::numeric, 2),
        0.10
    )
FROM generate_series(1, 120000) AS g(n)
JOIN animals a
  ON a.id = 2 + ((g.n - 1) % 18)
JOIN species s
  ON s.id = a.species_id
JOIN LATERAL (
    SELECT keeper_id
    FROM keeper_enclosures
    WHERE enclosure_id = a.enclosure_id
    ORDER BY keeper_id
    OFFSET ((g.n - 1) % 2)
    LIMIT 1
) AS ke ON true;

ALTER TABLE feedings ENABLE TRIGGER trg_feedings_log;

-- Обновляем статистику и visibility map до создания покрывающего индекса.
VACUUM (ANALYZE) feedings;
