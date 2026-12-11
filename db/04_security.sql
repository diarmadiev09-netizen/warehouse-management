-- =====================================================================
--  04. Қауіпсіздік және қолжетімділікті басқару (13-апта)
--      Рөлдер: әкімші, қоймашы, талдаушы + қосымшаның техникалық логині
--  ЕСКЕРТУ: құпиясөздер тек оқу демонстрациясына арналған.
-- =====================================================================

-- 1. Топтық рөлдер (NOLOGIN) -------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_admin_role')   THEN CREATE ROLE wh_admin_role   NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_keeper_role')  THEN CREATE ROLE wh_keeper_role  NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_analyst_role') THEN CREATE ROLE wh_analyst_role NOLOGIN; END IF;
END $$;

-- 2. Пайдаланушы логиндері ----------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_admin')   THEN CREATE ROLE wh_admin   LOGIN PASSWORD 'Admin#2026';   END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_keeper')  THEN CREATE ROLE wh_keeper  LOGIN PASSWORD 'Keeper#2026';  END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_analyst') THEN CREATE ROLE wh_analyst LOGIN PASSWORD 'Analyst#2026'; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'wh_app')     THEN CREATE ROLE wh_app     LOGIN PASSWORD 'App#2026';     END IF;
END $$;

GRANT wh_admin_role   TO wh_admin, wh_app;
GRANT wh_keeper_role  TO wh_keeper;
GRANT wh_analyst_role TO wh_analyst;

-- 3. Ең аз артықшылық қағидасы: алдымен бәрін алып тастау ----------------
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON ALL FUNCTIONS  IN SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON ALL PROCEDURES IN SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO wh_admin_role, wh_keeper_role, wh_analyst_role;

-- 4. Әкімші: барлық деректерге толық құқық ------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO wh_admin_role;
GRANT USAGE, SELECT, UPDATE          ON ALL SEQUENCES IN SCHEMA public TO wh_admin_role;
GRANT EXECUTE ON FUNCTION fn_product_balance(BIGINT, TIMESTAMP, BIGINT), fn_low_stock(BIGINT) TO wh_admin_role;
GRANT EXECUTE ON PROCEDURE sp_register_movement(VARCHAR, VARCHAR, BIGINT, BIGINT, JSONB, BIGINT, BIGINT, VARCHAR, BIGINT),
                           sp_refresh_reports() TO wh_admin_role;
ALTER MATERIALIZED VIEW mv_product_turnover OWNER TO wh_admin_role;   -- REFRESH тек иесіне рұқсат

-- 5. Қоймашы: анықтамалықтарды оқу, қозғалыс құжаттарын енгізу ------------
GRANT SELECT ON categories, suppliers, warehouses, employees, products,
                product_suppliers, stock, movements, movement_items,
                v_stock_details, v_movement_journal TO wh_keeper_role;
GRANT INSERT ON movements, movement_items TO wh_keeper_role;
GRANT USAGE  ON SEQUENCE movements_movement_id_seq, movement_items_item_id_seq TO wh_keeper_role;
GRANT EXECUTE ON FUNCTION  fn_low_stock(BIGINT) TO wh_keeper_role;
GRANT EXECUTE ON PROCEDURE sp_register_movement(VARCHAR, VARCHAR, BIGINT, BIGINT, JSONB, BIGINT, BIGINT, VARCHAR, BIGINT)
      TO wh_keeper_role;

-- 6. Талдаушы: тек есептік көріністерді оқу ------------------------------
GRANT SELECT ON v_stock_details, v_movement_journal, v_warehouse_summary, mv_product_turnover
      TO wh_analyst_role;
GRANT EXECUTE ON FUNCTION fn_product_balance(BIGINT, TIMESTAMP, BIGINT), fn_low_stock(BIGINT) TO wh_analyst_role;

-- 7. Журналды (аудитті) ешкім өзгерте алмайды, тек әкімші оқиды ------------
REVOKE INSERT, UPDATE, DELETE ON stock_audit FROM wh_admin_role;
GRANT  SELECT ON stock_audit TO wh_admin_role;
