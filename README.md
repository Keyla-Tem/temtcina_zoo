# Зоопарк "Восток - дело дальнее"

Тема № 11: **Зоопарк**. База хранит данные о животных Приморского края, их видах, вольерах, смотрителях и кормлениях, нужна сотрудникам зоопарка для учёта и ухода за животными.

| | |
| --- | --- |
| Главная таблица | `feedings` (кормления) |
| Связь N:M | смотрители и вольеры через `keeper_enclosures` |
| Бизнес-правило | хищника нельзя поселить в один вольер с травоядными |
| СУБД | PostgreSQL 17 в Docker |

## Задания курса

Правила курса, установка и порядок сдачи: [docs/README.md](docs/README.md).

| Лаба | Задание |
| --- | --- |
| 1. Модель данных и схема | [docs/lab-1.md](docs/lab-1.md) |
| 2. Запросы | [docs/lab-2.md](docs/lab-2.md) |
| 3. Логика в базе | [docs/lab-3.md](docs/lab-3.md) |
| 4. Транзакции и доступ | [docs/lab-4.md](docs/lab-4.md) |
| 5. Производительность | [docs/lab-5.md](docs/lab-5.md) |
| Витрина к защите | [docs/showcase.md](docs/showcase.md) |

## Как запустить

```bash
cp .env.example .env          # пароли и порт
docker compose up -d          # при первом запуске выполняются скрипты из db/
dbcheck run demo/lab1.sql     # сценарий лабы 1
```

Работа с базой: `docker compose exec db psql -U postgres -d app`. Сценарии выполняются в `psql` командой `\i /demo/lab1.sql`.

После изменения скриптов в `db/` базу нужно пересоздать: `docker compose down -v && docker compose up -d`.

## ER-диаграмма

```mermaid
erDiagram
    species ||--o{ animals : "вид животного"
    enclosures ||--o{ animals : "живёт в"
    animals ||--o{ feedings : "получает корм"
    keepers ||--o{ feedings : "кормит"
    keepers ||--o{ keeper_enclosures : "назначен"
    enclosures ||--o{ keeper_enclosures : "обслуживается"

    species {
        integer id PK
        text name UK
        text diet
    }
    enclosures {
        integer id PK
        text name UK
        integer capacity
    }
    keepers {
        integer id PK
        text last_name
        text first_name
        text patronymic
        integer age
        text phone UK
    }
    animals {
        integer id PK
        text name
        integer species_id FK
        integer enclosure_id FK
        date birth_date
        numeric weight_kg
        timestamptz updated_at
    }
    keeper_enclosures {
        integer keeper_id PK, FK
        integer enclosure_id PK, FK
    }
    feedings {
        integer id PK
        integer animal_id FK
        integer keeper_id FK
        timestamptz fed_at
        text food
        numeric amount_kg
    }
```

## Ограничения

| Ограничение | Таблица и колонки | Зачем |
| --- | --- | --- |
| `UNIQUE` | `species (name)` | не бывает двух видов с одним названием |
| `UNIQUE` | `enclosures (name)` | у вольеров не повторяются названия |
| `UNIQUE` | `keepers (phone)` | у двух смотрителей не может быть один телефон |
| `CHECK` | `enclosures (capacity)` | вместимость вольера больше нуля |
| `CHECK` | `animals (weight_kg)` | вес животного больше нуля |
| `CHECK` | `feedings (amount_kg)` | количество корма больше нуля |
| `CHECK` | `keepers (age)` | возраст смотрителя от 18 до 90 лет |
| `CHECK` | `keepers (phone)` | телефон в формате `+7` и десять цифр |

## Что сделано по лабам

| Лаба | Что сделано | Сценарий |
| --- | --- | --- |
| 1 | ER-диаграмма (6 таблиц, связь N:M смотрители и вольеры), схема с ключами и ограничениями, тестовые данные, три отклонённые базой вставки | `demo/lab1.sql` |
| 2 | 12 запросов: `JOIN`, группировка с `HAVING`, «сироты», подзапросы, `INSERT`/`UPDATE`/`DELETE` в транзакции с откатом; ★: `WITH`, оконные функции, динамика по месяцам, рекурсивный CTE | `demo/lab2.sql` |
| 3 | Представления `v_animal_card` и `v_enclosure_occupancy`, функции `free_places` и `feed_animal`, триггер правила «хищника нельзя к травоядным», служебный триггер `updated_at`; ★: материализованное представление `mv_species_feeding_report`, функция поиска `find_animals`; ★★: журнал `feedings_log` с триггером и функция `feeding_at` | `demo/lab3.sql` |
| 4 | Откат транзакции, гонка и её исправление блокировкой вольера (`settle_animal`), роли `app_reader`/`app_writer`; ★: уровни изоляции и взаимоблокировка; ★★: Row Level Security и резервная копия | `demo/lab4.sql`, `demo/race.sql`, `demo/race_fixed.sql` |
| 5 | 120 000 дополнительных кормлений (всего 121 539), три проверяемых запроса, составной/покрывающий и частичный индексы, GIN полнотекстовый поиск ★★, поиск без подходящего индекса, размеры таблицы и индексов | `db/30_bigdata.sql`, `db/31_indexes.sql`, `demo/lab5.sql` |

## Нормализация

Исходная таблица, в которой всё хранится в одном месте (одна строка = одно кормление):

| животное | вид | питание | вольер | вместимость | смотрители вольера | время | корм | кг |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Амурчик | Амурский тигр | predator | Вольер амурских тигров | 4 | Есенин, Ахматова | 14.10 09:00 | Говядина | 6.00 |
| Амурчик | Амурский тигр | predator | Вольер амурских тигров | 4 | Есенин, Ахматова | 15.10 09:00 | Говядина | 6.00 |
| Полосочка | Амурский тигр | predator | Вольер амурских тигров | 4 | Есенин, Ахматова | 14.10 09:30 | Говядина | 5.00 |

**Где повторы.** Вид «Амурский тигр» и его питание записаны в каждой строке кормления каждого тигра. Вместимость вольера и список его смотрителей тоже повторяются в каждой строке. Если вольер станет вмещать 5 животных или сменится смотритель, придётся править много строк, и где-нибудь останется старое значение.

**Как разделено:**

- **1НФ.** В ячейке «смотрители вольера» стоял список через запятую. Смотрители вынесены в отдельную таблицу `keepers`, а связь «смотритель и вольер» (N:M) хранится в `keeper_enclosures`.
- **2НФ.** Ключ строки кормления это «животное + время». Но вид, вес и вольер зависят только от животного, то есть от части ключа. Они вынесены в таблицу `animals`, а в `feedings` остались только время, корм и количество.
- **3НФ.** В `animals` питание зависит от вида, а не от самого животного, значит, оно перенесено в `species`. Вместимость зависит от вольера, значит, она в `enclosures`.

Результат: `species`, `enclosures`, `keepers`, `animals`, `keeper_enclosures`, `feedings`. Каждый факт записан один раз.

## Что происходит при удалении

| Связь | Поведение | Причина |
| --- | --- | --- |
| `animals.species_id` → `species` | `RESTRICT` | нельзя удалить вид, пока есть животные этого вида |
| `animals.enclosure_id` → `enclosures` | `RESTRICT` | нельзя удалить вольер, пока в нём живут животные |
| `keeper_enclosures.keeper_id` → `keepers` | `CASCADE` | при удалении смотрителя его назначения на вольеры не нужны |
| `keeper_enclosures.enclosure_id` → `enclosures` | `CASCADE` | при удалении вольера назначения смотрителей исчезают вместе с ним |
| `feedings.animal_id` → `animals` | `CASCADE` | записи о кормлении не нужны без животного |
| `feedings.keeper_id` → `keepers` | `RESTRICT` | нельзя удалить смотрителя, пока остались записи о его кормлениях |

## Гонка

**Что происходит.** Правило «хищника нельзя поселить к травоядным» проверяет триггер: он смотрит, кто уже живёт в вольере. Если двоих заселяют одновременно, каждый триггер не видит незафиксированную вставку другого.

**Шаги** (`demo/race.sql`):
1. В пустой вольер `race-test` окно A вставляет тигра, окно B вставляет оленя. Транзакции открыты, ни одна не зафиксирована.
2. Триггер окна A не видит оленя, триггер окна B не видит тигра, оба пропускают вставку.
3. Оба окна фиксируют транзакции: в одном вольере хищник и травоядное, правило нарушено (`[check]` возвращает `false`).

**Исправление.** Операция `settle_animal` (`db/20_race_fix.sql`) сначала блокирует строку вольера (`SELECT ... FOR UPDATE`), и только потом вставляет животное. Второе окно ждёт, пока первое зафиксируется, а затем его триггер уже видит первого жителя и отклоняет вставку (`demo/race_fixed.sql`, `[check]` возвращает `true`).

## Роли

| Роль | Что может |
| --- | --- |
| `app_reader` | читает только представления `v_animal_card`, `v_enclosure_occupancy`, `mv_species_feeding_report` |
| `app_writer` | то же, плюс вызывает `feed_animal` и `settle_animal`; таблицы напрямую менять не может |
| `app_keeper` | видит только свои кормления (Row Level Security) |

Пароли ролей лежат в `.env` (в репозиторий не попадает), образец в `.env.example`.

## Резервная копия

\`\`\`bash
docker compose exec db pg_dump -U postgres -Fc -f /tmp/app.dump app
docker compose exec db createdb -U postgres app_restore
docker compose exec db pg_restore -U postgres -d app_restore /tmp/app.dump
docker compose exec db psql -U postgres -d app_restore -c "SELECT count(*) FROM feedings;"   # 121539, как в основной базе
docker compose exec db dropdb -U postgres app_restore
\`\`\`

## Производительность

Главная таблица лабораторной — `feedings`. Скрипт `db/30_bigdata.sql` добавляет 120 000 строк через `generate_series`. Вместе с 19 начальными кормлениями и 1 520 строками из `db/03_generate.sql` после свежей инициализации получается **121 539 строк**. Генератор не затрагивает животное №1, поскольку предыдущие демонстрации проверяют его историю. На время массовой загрузки отключается только аудитный триггер `trg_feedings_log`; внешние ключи и `CHECK` остаются включёнными.

### Индексы

`db/31_indexes.sql` создаёт четыре индекса:

| Индекс | Тип и назначение |
| --- | --- |
| `feedings_animal_fed_at_idx` | Составной B-tree `(animal_id, fed_at DESC)` для истории кормлений животного; начинается с внешнего ключа `animal_id`. |
| `feedings_keeper_fed_at_cover_idx` | Составной покрывающий B-tree `(keeper_id, fed_at DESC) INCLUDE (food, amount_kg)`; начинается с внешнего ключа `keeper_id`. |
| `feedings_vitamin_fed_at_idx` | Частичный B-tree только для строк `food = 'Витаминная добавка'`. |
| `feedings_food_fts_idx` | Функциональный GIN по `to_tsvector('russian', food)` для полнотекстового поиска (★★, вариант а). |

### Сравнение планов «до» и «после»

В `demo/lab5.sql` есть три пары запросов. В шагах «до» индексы не удаляются: внутри транзакции `SET LOCAL enable_indexscan = off` и `SET LOCAL enable_bitmapscan = off` временно заставляют PostgreSQL использовать последовательное чтение. `ROLLBACK` возвращает настройки после каждого измерения. В шагах «после» планировщик использует созданные индексы.

| Запрос | План «до» | Время «до», мс | План «после» | Время «после», мс |
| --- | --- | --- | --- | --- |
| История кормлений животного (`animal_id = 2`) | `Seq Scan` | **27.737 мс** | `Index Scan` (`feedings_animal_fed_at_idx`) | **0.161 мс** |
| Кормления смотрителя за период | `Seq Scan` | **38.796 мс** | `Index Only Scan` (`feedings_keeper_fed_at_cover_idx`) | **0.271 мс** |
| Витаминная добавка | `Seq Scan` | **23.321 мс** | `Bitmap Index Scan` (`feedings_vitamin_fed_at_idx`) | **0.469 мс** |

Дополнительный запрос с `LIKE '%Мяс%'` также выполняет `Seq Scan`: **68.613 мс**. Полнотекстовый запрос `tsvector @@ tsquery` использует `feedings_food_fts_idx`: **0.444 мс**. Это значения из фактического запуска `python -m dbcheck run demo/lab5.sql --sql` в Docker; при повторном запуске время может немного отличаться из-за кеша и нагрузки.

### Когда индекс не используется

В шаге 8 выполняется `food LIKE '%Мяс%'`. Условие ищет подстроку с произвольным началом: обычный B-tree не может использовать такой шаблон как диапазон ключей. GIN-индекс полнотекстового поиска предназначен для `to_tsvector(...) @@ tsquery`, а не для `LIKE`. Поэтому запрос выполняет `Seq Scan`, хотя индексы таблицы существуют. Это демонстрирует ситуацию, когда индекс есть, но не подходит условию запроса.

### Полнотекстовый поиск ★★

Шаг 9 использует `to_tsvector('russian', food) @@ plainto_tsquery('russian', 'витаминная добавка')`. Выражение совпадает с функциональным GIN-индексом `feedings_food_fts_idx`, поэтому PostgreSQL может использовать индексный план. Предыдущий шаг с `LIKE` служит сравнением и ожидает `Seq Scan`.

### Размеры

По фактическому выводу `dbcheck` после запуска в Docker:

| Объект | Размер |
| --- | ---: |
| Таблица `feedings` | **10 176 kB** |
| Все индексы таблицы `feedings` | **15 MB** |
| Таблица вместе с индексами и вспомогательными данными | **25 MB** |
| `feedings_keeper_fed_at_cover_idx` | **8 224 kB** |
| `feedings_animal_fed_at_idx` | **3 768 kB** |
| `feedings_pkey` | **2 672 kB** |
| `feedings_food_fts_idx` | **312 kB** |
| `feedings_vitamin_fed_at_idx` | **16 kB** |

Значения сняты запросами `pg_size_pretty(pg_relation_size(...))`, `pg_indexes_size(...)` и `pg_total_relation_size(...)` из фактического прогона `demo/lab5.sql`.

