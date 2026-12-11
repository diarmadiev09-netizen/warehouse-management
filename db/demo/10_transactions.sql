-- =====================================================================
--  10. Транзакциялар және көппайдаланушылық режим (11-апта)
--  BEGIN, COMMIT, ROLLBACK, SAVEPOINT, оқшаулау деңгейлері
-- =====================================================================
\set ON_ERROR_STOP off

\echo '=== Сценарий 1. Сәтті транзакция: ауыстыру құжаты (COMMIT) ==='
SELECT warehouse_id, quantity FROM stock WHERE product_id = 3 ORDER BY warehouse_id;
BEGIN;
    INSERT INTO movements(doc_number, movement_type, warehouse_id, target_warehouse_id, employee_id, note)
    VALUES ('TR-TX0001', 'TRANSFER', 1, 2, 1, 'Транзакция демо');
    INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
    VALUES (currval('movements_movement_id_seq'), 3, 5, 17493);
COMMIT;
SELECT warehouse_id, quantity FROM stock WHERE product_id = 3 ORDER BY warehouse_id;

\echo '=== Сценарий 2. Атомарлық: екінші жол қате → бүкіл құжат ROLLBACK ==='
BEGIN;
    INSERT INTO movements(doc_number, movement_type, warehouse_id, employee_id, note)
    VALUES ('OUT-TX0002', 'OUT', 1, 1, 'Атомарлық демо');
    INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
    VALUES (currval('movements_movement_id_seq'), 3, 1, 24990);         -- дұрыс
    INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
    VALUES (currval('movements_movement_id_seq'), 2, 999999, 349990);   -- қалдық жеткіліксіз
COMMIT;   -- қате болғандықтан PostgreSQL ROLLBACK орындайды
SELECT count(*) AS doc_saved FROM movements WHERE doc_number = 'OUT-TX0002';

\echo '=== Сценарий 3. SAVEPOINT: жартылай болдырмау ==='
BEGIN;
    INSERT INTO categories(name) VALUES ('Уақытша санат 1');
    SAVEPOINT sp1;
    INSERT INTO categories(name) VALUES ('Электроника');                -- UNIQUE бұзылады
    ROLLBACK TO SAVEPOINT sp1;
    INSERT INTO categories(name) VALUES ('Уақытша санат 2');
COMMIT;
SELECT name FROM categories WHERE name LIKE 'Уақытша%';
DELETE FROM categories WHERE name LIKE 'Уақытша%';

\echo '=== Сценарий 4. Оқшаулау деңгейі REPEATABLE READ: тұрақты снимок ==='
BEGIN ISOLATION LEVEL REPEATABLE READ;
    SELECT quantity AS first_read FROM stock WHERE warehouse_id = 1 AND product_id = 3;
    -- осы кезде басқа сессия (dblink арқылы емес, 2-терминалда) қалдықты өзгертсе де,
    -- бұл транзакция ішінде нәтиже өзгермейді (MVCC снимогы)
    SELECT quantity AS second_read FROM stock WHERE warehouse_id = 1 AND product_id = 3;
COMMIT;

\echo '=== Сценарий 5. Бұғаттау: SELECT ... FOR UPDATE NOWAIT ==='
-- 1-терминал: BEGIN; SELECT * FROM stock WHERE warehouse_id=1 AND product_id=3 FOR UPDATE;
-- 2-терминал: BEGIN; SELECT * FROM stock WHERE warehouse_id=1 AND product_id=3 FOR UPDATE NOWAIT;
--   → ERROR: could not obtain lock on row in relation "stock"
-- Бұл fn_change_stock() ішіндегі FOR UPDATE бір тауарды екі қоймашы бір уақытта
-- «екі рет сатып жібермеуін» (lost update) қамтамасыз етеді.
SELECT 'FOR UPDATE сценарийі екі терминалда көрсетіледі' AS info;

\echo '=== Сценарий 1-дің әсерін кері қайтару (сторно) ==='
DELETE FROM movements WHERE doc_number = 'TR-TX0001';
SELECT warehouse_id, quantity FROM stock WHERE product_id = 3 ORDER BY warehouse_id;
