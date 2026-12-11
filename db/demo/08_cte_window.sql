-- =====================================================================
--  08. CTE және терезелік функциялар (8-апта)
--  WITH, ROW_NUMBER(), RANK(), DENSE_RANK(), LAG(), LEAD(), SUM() OVER
-- =====================================================================

\echo '=== W1. Әр қоймадағы ТОП-3 сатылатын тауар (CTE + ROW_NUMBER) ==='
WITH wh_sales AS (
    SELECT w.name AS warehouse, p.name AS product, SUM(i.quantity) AS sold
      FROM movements m
      JOIN movement_items i ON i.movement_id = m.movement_id
      JOIN products   p ON p.product_id   = i.product_id
      JOIN warehouses w ON w.warehouse_id = m.warehouse_id
     WHERE m.movement_type = 'OUT'
     GROUP BY w.name, p.name
)
SELECT warehouse, product, sold, rn
  FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY warehouse ORDER BY sold DESC) AS rn FROM wh_sales) t
 WHERE rn <= 3
 ORDER BY warehouse, rn;

\echo '=== W2. Санат ішіндегі тауарлардың сатылым рейтингі (RANK және DENSE_RANK) ==='
WITH s AS (
    SELECT c.name AS category, p.name AS product, COALESCE(SUM(i.quantity), 0) AS sold
      FROM products p
      JOIN categories c ON c.category_id = p.category_id
      LEFT JOIN movement_items i ON i.product_id = p.product_id
                                 AND i.movement_id IN (SELECT movement_id FROM movements WHERE movement_type = 'OUT')
     GROUP BY c.name, p.name
)
SELECT category, product, sold,
       RANK()       OVER (PARTITION BY category ORDER BY sold DESC) AS rnk,
       DENSE_RANK() OVER (PARTITION BY category ORDER BY sold DESC) AS dense_rnk
  FROM s
 WHERE category IN ('Электроника', 'Азық-түлік')
 ORDER BY category, rnk;

\echo '=== W3. Айлық сатылым динамикасы: алдыңғы аймен салыстыру (LAG, LEAD) ==='
WITH monthly AS (
    SELECT date_trunc('month', m.movement_date)::DATE           AS month,
           SUM(i.quantity * i.unit_price)::NUMERIC(14,0)        AS sales
      FROM movements m
      JOIN movement_items i ON i.movement_id = m.movement_id
     WHERE m.movement_type = 'OUT'
     GROUP BY 1
)
SELECT to_char(month, 'YYYY-MM')                            AS month,
       sales,
       LAG(sales)  OVER (ORDER BY month)                    AS prev_month,
       LEAD(sales) OVER (ORDER BY month)                    AS next_month,
       ROUND(100.0 * (sales - LAG(sales) OVER (ORDER BY month))
             / NULLIF(LAG(sales) OVER (ORDER BY month), 0), 1) AS change_percent,
       SUM(sales) OVER (ORDER BY month)                     AS running_total
  FROM monthly
 ORDER BY month;

\echo '=== W4. Тауар қалдығының тарихы: жинақталған сома (SUM OVER) — EL-1001, Орталық қойма ==='
WITH moves AS (
    SELECT m.movement_date, m.doc_number, m.movement_type,
           CASE WHEN m.movement_type = 'IN'                               THEN  i.quantity
                WHEN m.movement_type = 'TRANSFER' AND m.target_warehouse_id = 1 THEN i.quantity
                ELSE -i.quantity END AS delta
      FROM movements m
      JOIN movement_items i ON i.movement_id = m.movement_id
      JOIN products p       ON p.product_id  = i.product_id
     WHERE p.sku = 'EL-1001' AND (m.warehouse_id = 1 OR m.target_warehouse_id = 1)
)
SELECT movement_date, doc_number, movement_type, delta,
       SUM(delta) OVER (ORDER BY movement_date, doc_number ROWS UNBOUNDED PRECEDING) AS balance
  FROM moves
 ORDER BY movement_date DESC
 LIMIT 10;

\echo '=== W5. Рекурсивті CTE: келесі 6 айға күнтізбе және жоспарлы қажеттілік ==='
WITH RECURSIVE months(m) AS (
    SELECT DATE '2027-01-01'
    UNION ALL
    SELECT (m + INTERVAL '1 month')::DATE FROM months WHERE m < DATE '2027-06-01'
), avg_sales AS (
    SELECT AVG(s)::NUMERIC(14,0) AS avg_month
      FROM (SELECT date_trunc('month', m.movement_date), SUM(i.quantity * i.unit_price) AS s
              FROM movements m JOIN movement_items i ON i.movement_id = m.movement_id
             WHERE m.movement_type = 'OUT' GROUP BY 1) t
)
SELECT to_char(m, 'YYYY-MM') AS plan_month, a.avg_month AS forecast_sales
  FROM months, avg_sales a;
