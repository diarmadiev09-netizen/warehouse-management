-- =====================================================================
--  11. Рөлдердің құқықтарын тексеру (13-апта)
--  SET ROLE арқылы әр рөлдің атынан әрекет жасаймыз (postgres-тен іске қосу)
-- =====================================================================
\set ON_ERROR_STOP off

\echo '=== Рөлдер және мүшелік ==='
SELECT r.rolname AS login, array_agg(g.rolname) AS member_of
  FROM pg_roles r
  JOIN pg_auth_members am ON am.member = r.oid
  JOIN pg_roles g ON g.oid = am.roleid
 WHERE r.rolname LIKE 'wh\_%' AND r.rolcanlogin
 GROUP BY r.rolname ORDER BY 1;

\echo '=== Құқықтар матрицасы (has_table_privilege) ==='
SELECT t.tbl,
       has_table_privilege('wh_admin',   t.tbl, 'INSERT') AS admin_ins,
       has_table_privilege('wh_keeper',  t.tbl, 'SELECT') AS keeper_sel,
       has_table_privilege('wh_keeper',  t.tbl, 'INSERT') AS keeper_ins,
       has_table_privilege('wh_keeper',  t.tbl, 'UPDATE') AS keeper_upd,
       has_table_privilege('wh_analyst', t.tbl, 'SELECT') AS analyst_sel
  FROM (VALUES ('products'), ('stock'), ('movements'), ('stock_audit'),
               ('v_stock_details'), ('mv_product_turnover')) t(tbl);

\echo '--- 1. wh_analyst: көріністі оқи алады ---'
SET ROLE wh_analyst;
SELECT warehouse_name, total_value FROM v_warehouse_summary ORDER BY 1;
\echo '--- 2. wh_analyst: products кестесін тікелей оқи алмайды (permission denied) ---'
SELECT count(*) FROM products;
RESET ROLE;

\echo '--- 3. wh_keeper: шығыс құжатын процедура арқылы тіркей алады ---'
SET ROLE wh_keeper;
BEGIN;
CALL sp_register_movement('OUT-SEC01', 'OUT', 1, 2, '[{"product_id":5,"quantity":1}]'::jsonb);
SELECT doc_number, movement_type FROM movements WHERE doc_number = 'OUT-SEC01';
ROLLBACK;
\echo '--- 4. wh_keeper: тауар бағасын өзгерте алмайды (permission denied) ---'
UPDATE products SET price = 1 WHERE product_id = 1;
\echo '--- 5. wh_keeper: қалдықты тікелей өзгерте алмайды (permission denied) ---'
UPDATE stock SET quantity = 999 WHERE warehouse_id = 1 AND product_id = 1;
RESET ROLE;

\echo '--- 6. wh_admin: аудит журналын өзгерте алмайды (permission denied) ---'
SET ROLE wh_admin;
DELETE FROM stock_audit WHERE audit_id = 1;
\echo '--- 7. wh_admin: тауар бағасын өзгерте алады ---'
BEGIN;
UPDATE products SET price = price WHERE product_id = 1 RETURNING sku, price;
ROLLBACK;
RESET ROLE;

\echo '=== REVOKE демонстрациясы: талдаушыдан функцияны алып тастау, қайта беру ==='
REVOKE EXECUTE ON FUNCTION fn_low_stock(BIGINT) FROM wh_analyst_role;
SELECT has_function_privilege('wh_analyst', 'fn_low_stock(bigint)', 'EXECUTE') AS after_revoke;
GRANT  EXECUTE ON FUNCTION fn_low_stock(BIGINT) TO wh_analyst_role;
SELECT has_function_privilege('wh_analyst', 'fn_low_stock(bigint)', 'EXECUTE') AS after_grant;
