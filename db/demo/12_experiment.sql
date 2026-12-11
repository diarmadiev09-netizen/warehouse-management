-- =====================================================================
--  12. SQL сұраныстарының өнімділігін эксперименттік зерттеу (12-апта)
--
--  Гипотеза: қозғалыс журналында сүзгіленетін бағандарға (product_id,
--  movement_date) B-tree индекстерін құру деректер көлемі өскен сайын
--  іздеу уақытын еселеп қысқартады.
--
--  Әдіс: exp схемасында негізгі кестелердің құрылымын қайталайтын
--  кестелер 3 көлемде (10 000, 100 000, 1 000 000 құжат жолы) толтырылады.
--  Әр сұраныс индекссіз және индекспен 5 рет орындалады (алдын ала
--  1 «қыздыру» орындалуы есепке алынбайды). Уақыт EXPLAIN (ANALYZE,
--  FORMAT JSON) нәтижесіндегі "Execution Time" өрісінен алынады.
--  Нәтижелер exp.results кестесіне жазылады.
-- =====================================================================

DROP SCHEMA IF EXISTS exp CASCADE;
CREATE SCHEMA exp;

CREATE TABLE exp.results (
    n_rows     INTEGER,
    query_code VARCHAR(5),
    variant    VARCHAR(10),          -- 'no_index' | 'index'
    run_no     INTEGER,
    exec_ms    NUMERIC(12,3),
    plan_node  TEXT                  -- жоспардың жоғарғы сканерлеу түрі
);

-- Бір сұраныстың орындалу уақытын EXPLAIN ANALYZE арқылы өлшеу
CREATE OR REPLACE FUNCTION exp.measure(p_sql TEXT, OUT exec_ms NUMERIC, OUT plan_text TEXT)
LANGUAGE plpgsql AS $$
DECLARE
    j JSON;
BEGIN
    EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' || p_sql INTO j;
    exec_ms   := (j->0->>'Execution Time')::NUMERIC;
    plan_text := j->0->'Plan'::TEXT;
END;
$$;

-- Жоспардан негізгі сканерлеу түрлерін алу (Seq Scan / Index Scan / Bitmap ...)
CREATE OR REPLACE FUNCTION exp.scan_types(p_plan TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
    SELECT string_agg(DISTINCT m[1], ', ' ORDER BY m[1])
      FROM regexp_matches(p_plan, '"Node Type":\s*"([A-Za-z ]*Scan)"', 'g') AS m;
$$;

CREATE OR REPLACE PROCEDURE exp.run_experiment(p_items INTEGER, p_repeats INTEGER DEFAULT 5)
LANGUAGE plpgsql AS $$
DECLARE
    v_movements INTEGER := ceil(p_items / 3.0)::INTEGER;
    q1 TEXT := $q$SELECT m.movement_date, m.movement_type, i.quantity, i.unit_price
                   FROM exp.movement_items i JOIN exp.movements m ON m.movement_id = i.movement_id
                  WHERE i.product_id = 417 ORDER BY m.movement_date$q$;
    q2 TEXT := $q$SELECT date_trunc('day', m.movement_date) AS d, SUM(i.quantity * i.unit_price)
                   FROM exp.movements m JOIN exp.movement_items i ON i.movement_id = m.movement_id
                  WHERE m.movement_date >= TIMESTAMP '2026-06-01' AND m.movement_date < TIMESTAMP '2026-06-08'
                    AND m.movement_type = 'OUT'
                  GROUP BY 1 ORDER BY 1$q$;
    q3 TEXT := $q$SELECT m.movement_id, m.movement_date FROM exp.movements m
                  WHERE m.doc_number = 'D' || lpad('77777', 8, '0')$q$;
    v_variant TEXT;
    r RECORD;
    k INTEGER;
    qc TEXT;
    qs TEXT;
BEGIN
    DROP TABLE IF EXISTS exp.movement_items, exp.movements;
    CREATE TABLE exp.movements (
        movement_id   BIGINT PRIMARY KEY,
        doc_number    VARCHAR(20) NOT NULL,
        movement_type VARCHAR(10) NOT NULL,
        movement_date TIMESTAMP   NOT NULL,
        warehouse_id  BIGINT      NOT NULL
    );
    CREATE TABLE exp.movement_items (
        item_id     BIGINT PRIMARY KEY,
        movement_id BIGINT  NOT NULL REFERENCES exp.movements(movement_id),
        product_id  BIGINT  NOT NULL,
        quantity    INTEGER NOT NULL,
        unit_price  NUMERIC(12,2) NOT NULL
    );

    PERFORM setseed(0.42);
    INSERT INTO exp.movements
    SELECT g,
           'D' || lpad(g::TEXT, 8, '0'),
           (ARRAY['IN','OUT','OUT','OUT','TRANSFER','WRITE_OFF'])[1 + floor(random() * 6)::INT],
           TIMESTAMP '2026-01-01' + random() * INTERVAL '340 days',
           1 + floor(random() * 3)::INT
      FROM generate_series(1, v_movements) g;

    INSERT INTO exp.movement_items
    SELECT g,
           1 + (g - 1) / 3,                               -- әр құжатта ~3 жол
           1 + floor(random() * 1000)::INT,               -- 1000 түрлі тауар (SKU)
           1 + floor(random() * 50)::INT,
           round((500 + random() * 300000)::NUMERIC, 2)
      FROM generate_series(1, p_items) g;
    ANALYZE exp.movements;
    ANALYZE exp.movement_items;

    FOREACH v_variant IN ARRAY ARRAY['no_index', 'index'] LOOP
        IF v_variant = 'index' THEN
            CREATE INDEX exp_items_product  ON exp.movement_items(product_id);
            CREATE INDEX exp_items_movement ON exp.movement_items(movement_id);
            CREATE INDEX exp_mov_date       ON exp.movements(movement_date);
            CREATE UNIQUE INDEX exp_mov_doc ON exp.movements(doc_number);
            ANALYZE exp.movements;
            ANALYZE exp.movement_items;
        END IF;

        FOR qc, qs IN SELECT * FROM (VALUES ('Q1', q1), ('Q2', q2), ('Q3', q3)) t LOOP
            PERFORM exp.measure(qs);                      -- қыздыру (warm-up), есепке алынбайды
            FOR k IN 1 .. p_repeats LOOP
                SELECT * INTO r FROM exp.measure(qs);
                INSERT INTO exp.results VALUES (p_items, qc, v_variant, k, r.exec_ms, exp.scan_types(r.plan_text));
            END LOOP;
        END LOOP;
    END LOOP;
END;
$$;

CALL exp.run_experiment(10000);
CALL exp.run_experiment(100000);
CALL exp.run_experiment(1000000);

-- Өлшеу хаттамасы (барлық қайталаулар)
\echo '=== Эксперимент хаттамасы ==='
SELECT n_rows, query_code, variant, run_no, exec_ms, plan_node
  FROM exp.results ORDER BY n_rows, query_code, variant DESC, run_no;

-- Математикалық өңдеу: орташа, стандартты ауытқу, жылдамдау коэффициенті, пайыздық өзгеріс
\echo '=== Жиынтық кесте ==='
WITH agg AS (
    SELECT n_rows, query_code, variant,
           AVG(exec_ms)         AS avg_ms,
           STDDEV_SAMP(exec_ms) AS sd_ms,
           MIN(plan_node)       AS plan_node
      FROM exp.results GROUP BY 1, 2, 3
)
SELECT a.n_rows, a.query_code,
       ROUND(a.avg_ms, 3) AS avg_no_index_ms, ROUND(a.sd_ms, 3) AS sd_no_index,
       ROUND(b.avg_ms, 3) AS avg_index_ms,    ROUND(b.sd_ms, 3) AS sd_index,
       ROUND(a.avg_ms / NULLIF(b.avg_ms, 0), 1)          AS speedup_k,
       ROUND(100 * (a.avg_ms - b.avg_ms) / a.avg_ms, 1)  AS time_reduction_pct,
       a.plan_node AS plan_no_index, b.plan_node AS plan_index
  FROM agg a JOIN agg b ON b.n_rows = a.n_rows AND b.query_code = a.query_code AND b.variant = 'index'
 WHERE a.variant = 'no_index'
 ORDER BY a.query_code, a.n_rows;

\copy (SELECT * FROM exp.results ORDER BY n_rows, query_code, variant, run_no) TO '/backup/experiment_results.csv' WITH CSV HEADER
