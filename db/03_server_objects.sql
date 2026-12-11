-- =====================================================================
--  03. Серверлік объектілер (9-апта):
--      VIEW, MATERIALIZED VIEW, FUNCTION, PROCEDURE
-- =====================================================================

-- ---------------------------------------------------------------------
-- V1. Қалдықтың толық көрінісі (қойма, тауар, санат, құн, мәртебе)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_stock_details AS
SELECT w.warehouse_id,
       w.name                         AS warehouse_name,
       p.product_id,
       p.sku,
       p.name                         AS product_name,
       c.name                         AS category_name,
       p.unit,
       s.quantity,
       p.min_stock,
       p.price,
       (s.quantity * p.price)::NUMERIC(14,2) AS stock_value,
       CASE
           WHEN s.quantity = 0            THEN 'ТАУСЫЛДЫ'
           WHEN s.quantity < p.min_stock  THEN 'АЗ'
           ELSE 'ҚАЛЫПТЫ'
       END                            AS stock_status,
       s.updated_at
  FROM stock s
  JOIN warehouses w ON w.warehouse_id = s.warehouse_id
  JOIN products   p ON p.product_id   = s.product_id
  JOIN categories c ON c.category_id  = p.category_id;

-- ---------------------------------------------------------------------
-- V2. Қозғалыстар журналы (құжат + жолдар саны + сомасы)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_movement_journal AS
SELECT m.movement_id,
       m.doc_number,
       m.movement_type,
       m.movement_date,
       w.name                AS warehouse_name,
       tw.name               AS target_warehouse_name,
       s.name                AS supplier_name,
       e.full_name           AS employee_name,
       COUNT(i.item_id)      AS items_count,
       COALESCE(SUM(i.quantity), 0)                 AS total_quantity,
       COALESCE(SUM(i.quantity * i.unit_price), 0)  AS total_amount
  FROM movements m
  JOIN warehouses w       ON w.warehouse_id  = m.warehouse_id
  LEFT JOIN warehouses tw ON tw.warehouse_id = m.target_warehouse_id
  LEFT JOIN suppliers  s  ON s.supplier_id   = m.supplier_id
  JOIN employees e        ON e.employee_id   = m.employee_id
  LEFT JOIN movement_items i ON i.movement_id = m.movement_id
 GROUP BY m.movement_id, w.name, tw.name, s.name, e.full_name;

-- ---------------------------------------------------------------------
-- V3. Қоймалар бойынша жиынтық құн (есептер беті үшін)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_warehouse_summary AS
SELECT w.warehouse_id,
       w.name                                   AS warehouse_name,
       w.city,
       COUNT(s.product_id) FILTER (WHERE s.quantity > 0)          AS products_in_stock,
       COALESCE(SUM(s.quantity), 0)                               AS total_units,
       COALESCE(SUM(s.quantity * p.price), 0)::NUMERIC(14,2)      AS total_value,
       COUNT(*) FILTER (WHERE s.quantity < p.min_stock)           AS low_stock_positions
  FROM warehouses w
  LEFT JOIN stock    s ON s.warehouse_id = w.warehouse_id
  LEFT JOIN products p ON p.product_id   = s.product_id
 GROUP BY w.warehouse_id, w.name, w.city;

-- ---------------------------------------------------------------------
-- MV1. Тауар айналымы (ауыр агрегат — материалданған көрініс)
-- ---------------------------------------------------------------------
DROP MATERIALIZED VIEW IF EXISTS mv_product_turnover;
CREATE MATERIALIZED VIEW mv_product_turnover AS
SELECT p.product_id,
       p.sku,
       p.name AS product_name,
       c.name AS category_name,
       COALESCE(SUM(i.quantity) FILTER (WHERE m.movement_type = 'IN'), 0)        AS qty_in,
       COALESCE(SUM(i.quantity) FILTER (WHERE m.movement_type = 'OUT'), 0)       AS qty_out,
       COALESCE(SUM(i.quantity) FILTER (WHERE m.movement_type = 'WRITE_OFF'), 0) AS qty_written_off,
       COALESCE(SUM(i.quantity * i.unit_price) FILTER (WHERE m.movement_type = 'OUT'), 0)::NUMERIC(14,2) AS sales_amount,
       MAX(m.movement_date)                                                      AS last_movement
  FROM products p
  JOIN categories c          ON c.category_id = p.category_id
  LEFT JOIN movement_items i ON i.product_id  = p.product_id
  LEFT JOIN movements m      ON m.movement_id = i.movement_id
 GROUP BY p.product_id, p.sku, p.name, c.name
WITH NO DATA;

CREATE UNIQUE INDEX uq_mv_product_turnover ON mv_product_turnover(product_id);  -- CONCURRENTLY үшін

-- ---------------------------------------------------------------------
-- F1. Тауардың белгілі бір күнгі қалдығы (тарихтан есептеу)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_product_balance(p_product_id   BIGINT,
                                              p_on_date      TIMESTAMP DEFAULT now(),
                                              p_warehouse_id BIGINT    DEFAULT NULL)
RETURNS INTEGER
LANGUAGE sql STABLE AS $$
    SELECT COALESCE(SUM(
             CASE
               WHEN m.movement_type = 'IN'                          THEN  i.quantity
               WHEN m.movement_type IN ('OUT','WRITE_OFF')          THEN -i.quantity
               WHEN m.movement_type = 'TRANSFER' AND p_warehouse_id IS NULL THEN 0
               WHEN m.movement_type = 'TRANSFER' AND m.warehouse_id = p_warehouse_id        THEN -i.quantity
               WHEN m.movement_type = 'TRANSFER' AND m.target_warehouse_id = p_warehouse_id THEN  i.quantity
               ELSE 0
             END), 0)::INTEGER
      FROM movement_items i
      JOIN movements m ON m.movement_id = i.movement_id
     WHERE i.product_id = p_product_id
       AND m.movement_date <= p_on_date
       AND (p_warehouse_id IS NULL
            OR m.warehouse_id = p_warehouse_id
            OR m.target_warehouse_id = p_warehouse_id);
$$;

-- ---------------------------------------------------------------------
-- F2. Қалдығы минимумнан төмен тауарлар (кестелік функция)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_low_stock(p_warehouse_id BIGINT DEFAULT NULL)
RETURNS TABLE (warehouse_name VARCHAR, sku VARCHAR, product_name VARCHAR,
               quantity INTEGER, min_stock INTEGER, shortage INTEGER)
LANGUAGE sql STABLE AS $$
    SELECT w.name, p.sku, p.name, s.quantity, p.min_stock, (p.min_stock - s.quantity)
      FROM stock s
      JOIN products   p ON p.product_id   = s.product_id
      JOIN warehouses w ON w.warehouse_id = s.warehouse_id
     WHERE s.quantity < p.min_stock
       AND p.is_active
       AND (p_warehouse_id IS NULL OR s.warehouse_id = p_warehouse_id)
     ORDER BY (p.min_stock - s.quantity) DESC;
$$;

-- ---------------------------------------------------------------------
-- P1. Қозғалыс құжатын тіркеу (бір транзакцияда тақырып + жолдар)
--     p_items: '[{"product_id":1,"quantity":5,"unit_price":1200}, ...]'
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_register_movement(
    p_doc_number    VARCHAR,
    p_type          VARCHAR,
    p_warehouse_id  BIGINT,
    p_employee_id   BIGINT,
    p_items         JSONB,
    p_supplier_id   BIGINT  DEFAULT NULL,
    p_target_wh_id  BIGINT  DEFAULT NULL,
    p_note          VARCHAR DEFAULT NULL,
    INOUT p_movement_id BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    it JSONB;
BEGIN
    IF p_items IS NULL OR jsonb_array_length(p_items) = 0 THEN
        RAISE EXCEPTION 'Құжатта кемінде бір жол болуы тиіс' USING ERRCODE = 'check_violation';
    END IF;

    INSERT INTO movements(doc_number, movement_type, warehouse_id, target_warehouse_id,
                          supplier_id, employee_id, note)
    VALUES (p_doc_number, p_type, p_warehouse_id, p_target_wh_id, p_supplier_id, p_employee_id, p_note)
    RETURNING movement_id INTO p_movement_id;

    FOR it IN SELECT * FROM jsonb_array_elements(p_items) LOOP
        INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
        VALUES (p_movement_id,
                (it->>'product_id')::BIGINT,
                (it->>'quantity')::INTEGER,
                COALESCE((it->>'unit_price')::NUMERIC,
                         (SELECT price FROM products WHERE product_id = (it->>'product_id')::BIGINT)));
    END LOOP;
END;
$$;

-- ---------------------------------------------------------------------
-- P2. Материалданған көріністі жаңарту
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_refresh_reports()
LANGUAGE plpgsql AS $$
BEGIN
    REFRESH MATERIALIZED VIEW mv_product_turnover;
END;
$$;
