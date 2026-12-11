-- =====================================================================
--  09. Серверлік объектілерді шақыру (9-апта) және триггерлерді
--      тексеру (10-апта)
-- =====================================================================
\set ON_ERROR_STOP off

\echo '=== VIEW: v_stock_details (АЗ / ТАУСЫЛДЫ мәртебелі позициялар) ==='
SELECT warehouse_name, sku, product_name, quantity, min_stock, stock_status
  FROM v_stock_details WHERE stock_status <> 'ҚАЛЫПТЫ' ORDER BY warehouse_name, sku;

\echo '=== VIEW: v_warehouse_summary ==='
SELECT * FROM v_warehouse_summary ORDER BY warehouse_id;

\echo '=== MATERIALIZED VIEW: mv_product_turnover (ТОП-5 сатылым) ==='
SELECT sku, product_name, qty_in, qty_out, qty_written_off, sales_amount
  FROM mv_product_turnover ORDER BY sales_amount DESC LIMIT 5;

\echo '=== FUNCTION: fn_product_balance — EL-1001 қалдығы әр түрлі күнге ==='
SELECT d::DATE AS on_date,
       fn_product_balance(1, d)        AS all_warehouses,
       fn_product_balance(1, d, 1)     AS central_wh
  FROM generate_series(TIMESTAMP '2026-01-31', TIMESTAMP '2026-11-30', INTERVAL '2 months') d;

\echo '=== FUNCTION: fn_low_stock(2) — Солтүстік қойма ==='
SELECT * FROM fn_low_stock(2);

\echo '=== PROCEDURE + TRIGGER: кіріс құжатын тіркеу, қалдық автоматты өседі ==='
BEGIN;
SELECT warehouse_id, product_id, quantity AS before FROM stock WHERE warehouse_id = 2 AND product_id = 16;
CALL sp_register_movement('IN-DEMO01', 'IN', 2, 3,
     '[{"product_id":16,"quantity":100,"unit_price":2000},{"product_id":11,"quantity":50}]'::jsonb,
     p_supplier_id => 3, p_note => 'Демо кіріс');
SELECT warehouse_id, product_id, quantity AS after FROM stock WHERE warehouse_id = 2 AND product_id IN (16, 11);
SELECT audit_id, warehouse_id, product_id, old_quantity, new_quantity, operation, changed_by
  FROM stock_audit ORDER BY audit_id DESC LIMIT 2;

\echo '=== TRIGGER: жеткіліксіз қалдықпен шығыс — бас тартылады ==='
SAVEPOINT before_out;
CALL sp_register_movement('OUT-DEMO01', 'OUT', 1, 1, '[{"product_id":2,"quantity":100000}]'::jsonb);
ROLLBACK TO SAVEPOINT before_out;

\echo '=== TRIGGER: белсенді емес тауармен операция — бас тартылады ==='
SAVEPOINT before_inactive;
CALL sp_register_movement('IN-DEMO02', 'IN', 1, 1, '[{"product_id":24,"quantity":5}]'::jsonb, p_supplier_id => 4);
ROLLBACK TO SAVEPOINT before_inactive;

\echo '=== TRIGGER: құжат жолын UPDATE — бас тартылады ==='
SAVEPOINT before_upd;
UPDATE movement_items SET quantity = 1 WHERE item_id = 1;
ROLLBACK TO SAVEPOINT before_upd;

\echo '=== TRIGGER: болашақ күнмен құжат — бас тартылады ==='
SAVEPOINT before_future;
INSERT INTO movements(doc_number, movement_type, movement_date, warehouse_id, employee_id)
VALUES ('OUT-FUT', 'OUT', now() + INTERVAL '3 days', 1, 1);
ROLLBACK TO SAVEPOINT before_future;

\echo '=== TRIGGER: құжатты жою (сторно) — қалдық кері қайтады ==='
DELETE FROM movements WHERE doc_number = 'IN-DEMO01';
SELECT warehouse_id, product_id, quantity AS after_delete FROM stock WHERE warehouse_id = 2 AND product_id IN (16, 11);
ROLLBACK;

\echo '=== PROCEDURE: материалданған көріністі жаңарту ==='
CALL sp_refresh_reports();
SELECT count(*) AS mv_rows FROM mv_product_turnover;
