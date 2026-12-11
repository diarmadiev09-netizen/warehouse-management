-- =====================================================================
--  07. Көпкестелі және аналитикалық SQL сұраныстары (7-апта)
--  JOIN, GROUP BY, HAVING, агрегаттық функциялар, ішкі сұраныстар, CASE
-- =====================================================================

\echo '=== С1. Санаттар бойынша қойма құны (JOIN + GROUP BY + HAVING) ==='
-- Мақсаты: қай санатқа қанша капитал «қатып» тұрғанын көру
SELECT c.name                                   AS category,
       COUNT(DISTINCT p.product_id)             AS products,
       SUM(s.quantity)                          AS units,
       SUM(s.quantity * p.price)::NUMERIC(14,0) AS stock_value
  FROM stock s
  JOIN products   p ON p.product_id  = s.product_id
  JOIN categories c ON c.category_id = p.category_id
 GROUP BY c.name
HAVING SUM(s.quantity * p.price) > 1000000
 ORDER BY stock_value DESC;

\echo '=== С2. Жеткізушілер бойынша 2026 ж. кіріс көлемі (LEFT JOIN + агрегат) ==='
SELECT sp.name                                               AS supplier,
       COUNT(DISTINCT m.movement_id)                         AS receipts,
       COALESCE(SUM(i.quantity), 0)                          AS units,
       COALESCE(SUM(i.quantity * i.unit_price), 0)::NUMERIC(14,0) AS purchase_amount,
       ROUND(AVG(i.unit_price), 2)                           AS avg_unit_price
  FROM suppliers sp
  LEFT JOIN movements m      ON m.supplier_id = sp.supplier_id AND m.movement_type = 'IN'
                            AND m.movement_date >= DATE '2026-01-01'
  LEFT JOIN movement_items i ON i.movement_id = m.movement_id
 GROUP BY sp.name
 ORDER BY purchase_amount DESC;

\echo '=== С3. Орташа бағадан қымбат және сатылымы бар тауарлар (ішкі сұраныс) ==='
SELECT p.sku, p.name, p.price,
       (SELECT COALESCE(SUM(i.quantity), 0)
          FROM movement_items i JOIN movements m ON m.movement_id = i.movement_id
         WHERE i.product_id = p.product_id AND m.movement_type = 'OUT') AS sold_units
  FROM products p
 WHERE p.price > (SELECT AVG(price) FROM products)
   AND EXISTS (SELECT 1 FROM movement_items i JOIN movements m ON m.movement_id = i.movement_id
                WHERE i.product_id = p.product_id AND m.movement_type = 'OUT')
 ORDER BY sold_units DESC;

\echo '=== С4. ABC-талдау: сатылым үлесі бойынша тауарларды топтау (CASE) ==='
WITH sales AS (
    SELECT p.sku, p.name, SUM(i.quantity * i.unit_price) AS amount
      FROM movement_items i
      JOIN movements m ON m.movement_id = i.movement_id AND m.movement_type = 'OUT'
      JOIN products  p ON p.product_id  = i.product_id
     GROUP BY p.sku, p.name
), ranked AS (
    SELECT *, SUM(amount) OVER (ORDER BY amount DESC) / SUM(amount) OVER () AS cum_share
      FROM sales
)
SELECT sku, name, amount::NUMERIC(14,0),
       ROUND(cum_share * 100, 1) AS cum_percent,
       CASE WHEN cum_share <= 0.80 THEN 'A'
            WHEN cum_share <= 0.95 THEN 'B'
            ELSE 'C' END        AS abc_class
  FROM ranked
 ORDER BY amount DESC;

\echo '=== С5. Қызметкерлердің өнімділігі: құжат саны мен сомасы, түрі бойынша (CASE + FILTER) ==='
SELECT e.full_name, w.name AS warehouse,
       COUNT(*)                                            AS documents,
       COUNT(*) FILTER (WHERE m.movement_type = 'IN')      AS receipts,
       COUNT(*) FILTER (WHERE m.movement_type = 'OUT')     AS issues,
       SUM(CASE WHEN m.movement_type = 'OUT' THEN i.quantity * i.unit_price ELSE 0 END)::NUMERIC(14,0) AS sales_amount
  FROM movements m
  JOIN employees  e ON e.employee_id  = m.employee_id
  JOIN warehouses w ON w.warehouse_id = e.warehouse_id
  JOIN movement_items i ON i.movement_id = m.movement_id
 GROUP BY e.full_name, w.name
 ORDER BY sales_amount DESC;

\echo '=== С6. Есептен шығару үлесі 1%-дан асатын тауарлар (HAVING + бөлу) ==='
SELECT p.sku, p.name,
       SUM(i.quantity) FILTER (WHERE m.movement_type = 'WRITE_OFF') AS written_off,
       SUM(i.quantity) FILTER (WHERE m.movement_type = 'OUT')       AS sold,
       ROUND(100.0 * SUM(i.quantity) FILTER (WHERE m.movement_type = 'WRITE_OFF')
                   / NULLIF(SUM(i.quantity) FILTER (WHERE m.movement_type = 'OUT'), 0), 2) AS loss_percent
  FROM movement_items i
  JOIN movements m ON m.movement_id = i.movement_id
  JOIN products  p ON p.product_id  = i.product_id
 GROUP BY p.sku, p.name
HAVING SUM(i.quantity) FILTER (WHERE m.movement_type = 'WRITE_OFF') > 0
   AND 100.0 * SUM(i.quantity) FILTER (WHERE m.movement_type = 'WRITE_OFF')
       / NULLIF(SUM(i.quantity) FILTER (WHERE m.movement_type = 'OUT'), 0) > 1
 ORDER BY loss_percent DESC;
