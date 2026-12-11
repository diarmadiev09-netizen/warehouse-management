-- =====================================================================
--  06. Тестілік деректер: INSERT / UPDATE / DELETE және қате, шекаралық
--      деректерді тексеру (6-апта)
--  Әр қате сценарий SAVEPOINT ішінде орындалады — скрипт тоқтамайды.
--  Іске қосу: psql -U postgres -d warehouse_db -f 06_data_quality.sql
-- =====================================================================
\set ON_ERROR_STOP off
\echo '=== 1. Дұрыс INSERT ==='
BEGIN;
INSERT INTO categories(name, description) VALUES ('Спорт тауарлары', 'Тест санаты') RETURNING *;
INSERT INTO products(sku, name, category_id, unit, price, min_stock)
VALUES ('SP-7001', 'Футбол добы Adidas', currval('categories_category_id_seq'), 'дана', 12990, 10) RETURNING product_id, sku, price;

\echo '=== 2. UPDATE: бағаны 10% көтеру (updated_at триггерімен) ==='
UPDATE products SET price = round(price * 1.10, 2) WHERE sku = 'SP-7001' RETURNING sku, price, updated_at > created_at AS touched;

\echo '=== 3. DELETE: қозғалысы жоқ тауарды жою ==='
DELETE FROM products WHERE sku = 'SP-7001' RETURNING sku;
ROLLBACK;

\echo '=== 4. Қате деректер (әрқайсысы бас тартылуы тиіс) ==='
\echo '--- 4.1 Теріс баға (CHECK) ---'
INSERT INTO products(sku, name, category_id, price) VALUES ('EL-9999', 'Тест', 1, -100);
\echo '--- 4.2 Артикул форматы қате (CHECK regex) ---'
INSERT INTO products(sku, name, category_id, price) VALUES ('abc123', 'Тест', 1, 100);
\echo '--- 4.3 Қайталанатын артикул (UNIQUE) ---'
INSERT INTO products(sku, name, category_id, price) VALUES ('EL-1001', 'Дубль', 1, 100);
\echo '--- 4.4 Жоқ санат (FOREIGN KEY) ---'
INSERT INTO products(sku, name, category_id, price) VALUES ('EL-9998', 'Тест', 999, 100);
\echo '--- 4.5 Атауы жоқ (NOT NULL) ---'
INSERT INTO products(sku, name, category_id, price) VALUES ('EL-9997', NULL, 1, 100);
\echo '--- 4.6 БСН 12 цифр емес (CHECK) ---'
INSERT INTO suppliers(name, bin) VALUES ('Тест ЖШС', '12345');
\echo '--- 4.7 Жеткізушісіз кіріс (бизнес-ереже CHECK) ---'
INSERT INTO movements(doc_number, movement_type, warehouse_id, employee_id) VALUES ('IN-T1', 'IN', 1, 1);
\echo '--- 4.8 Сол қоймаға ауыстыру (CHECK) ---'
INSERT INTO movements(doc_number, movement_type, warehouse_id, target_warehouse_id, employee_id) VALUES ('TR-T1', 'TRANSFER', 1, 1, 1);
\echo '--- 4.9 Санатты жою, оған тауарлар сілтейді (ON DELETE RESTRICT) ---'
DELETE FROM categories WHERE category_id = 1;

\echo '=== 5. Шекаралық мәндер ==='
BEGIN;
\echo '--- 5.1 Баға = 0 (рұқсат), min_stock = 0 (рұқсат) ---'
INSERT INTO products(sku, name, category_id, price, min_stock) VALUES ('KT-000', 'Тегін үлгі', 5, 0, 0) RETURNING sku, price, min_stock;
\echo '--- 5.2 Саны 0 құжат жолы (бас тартылады: quantity > 0) ---'
SAVEPOINT s1;
INSERT INTO movements(doc_number, movement_type, warehouse_id, supplier_id, employee_id) VALUES ('IN-B1','IN',1,1,1);
INSERT INTO movement_items(movement_id, product_id, quantity, unit_price) VALUES (currval('movements_movement_id_seq'), 1, 0, 100);
ROLLBACK TO SAVEPOINT s1;
ROLLBACK;

\echo '=== 6. Деректер сапасын бақылау сұраныстары (нәтиже 0 болуы тиіс) ==='
SELECT 'Теріс қалдық'                          AS check_name, count(*) FROM stock WHERE quantity < 0
UNION ALL
SELECT 'Жолсыз құжаттар',                      count(*) FROM movements m WHERE NOT EXISTS (SELECT 1 FROM movement_items i WHERE i.movement_id = m.movement_id)
UNION ALL
SELECT 'Қалдық ≠ қозғалыстар тарихы',          count(*) FROM products p
       WHERE fn_product_balance(p.product_id) <> COALESCE((SELECT sum(quantity) FROM stock s WHERE s.product_id = p.product_id), 0)
UNION ALL
SELECT 'Болашақ күнмен құжаттар',              count(*) FROM movements WHERE movement_date > now()
UNION ALL
SELECT 'Жеткізушісі жоқ тауарлар',             count(*) FROM products p WHERE NOT EXISTS (SELECT 1 FROM product_suppliers ps WHERE ps.product_id = p.product_id);
