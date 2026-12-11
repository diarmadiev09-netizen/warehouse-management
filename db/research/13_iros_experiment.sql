-- =====================================================================
--  Семестрлік ғылыми-зерттеу жұмысы (iROS)
--  Тақырып: деректер көлемі мен индекстеудің қойма дерекқорындағы
--           SQL сұраныстарының өнімділігіне әсері
--
--  Тәуелсіз айнымалылар : деректер көлемі (1 000, 10 000, 100 000, 1 000 000
--                          құжат жолы), зерттелетін индекстің болуы/болмауы
--  Тәуелді айнымалы      : EXPLAIN ANALYZE "Execution Time", мс; жоспар түрі
--  Бақыланатын           : бір компьютер, PostgreSQL 17, бірдей сұраныстар,
--                          бірдей генератор (setseed), ANALYZE + 1 қыздыру
--  Қайталау              : әр жағдай 5 рет
--
--  Іске қосу: docker exec -i warehouse-postgres psql -U postgres -d warehouse_db
--             < db/research/13_iros_experiment.sql
-- =====================================================================
\pset pager off
DROP SCHEMA IF EXISTS iros CASCADE;
CREATE SCHEMA iros;

CREATE TABLE iros.results (
    n_rows     INTEGER,
    query_code VARCHAR(5),
    variant    VARCHAR(10),          -- 'no_index' | 'index'
    run_no     INTEGER,
    exec_ms    NUMERIC(12,3),
    plan_node  TEXT,                 -- жоспардағы сканерлеу түрлері
    rows_out   BIGINT                -- сұраныс қайтарған жолдар саны
);

CREATE OR REPLACE FUNCTION iros.measure(p_sql TEXT, OUT exec_ms NUMERIC, OUT plan_text TEXT, OUT rows_out BIGINT)
LANGUAGE plpgsql AS $$
DECLARE j JSON;
BEGIN
    EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' || p_sql INTO j;
    exec_ms   := (j->0->>'Execution Time')::NUMERIC;
    plan_text := (j->0->'Plan')::TEXT;
    rows_out  := (j->0->'Plan'->>'Actual Rows')::BIGINT;
END;
$$;

CREATE OR REPLACE FUNCTION iros.scan_types(p_plan TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
    SELECT string_agg(DISTINCT m[1], ', ' ORDER BY m[1])
      FROM regexp_matches(p_plan, '"Node Type":\s*"([A-Za-z ]*Scan)"', 'g') AS m;
$$;

-- Зерттелетін үш сұраныс (жеке жобаның қозғалыс журналына сәйкес)
CREATE OR REPLACE FUNCTION iros.q(p_code TEXT) RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE p_code
      -- Q1: бір тауардың қозғалыс тарихы (жоғары селективті, ~0,1%)
      WHEN 'Q1' THEN $q$SELECT m.movement_date, m.movement_type, i.quantity, i.unit_price
                          FROM iros.movement_items i JOIN iros.movements m ON m.movement_id = i.movement_id
                         WHERE i.product_id = 417 ORDER BY m.movement_date$q$
      -- Q2: бір аптадағы шығыстардың күндік сомасы (күн аралығы + түрі, ~1,5%)
      WHEN 'Q2' THEN $q$SELECT date_trunc('day', m.movement_date) AS d, SUM(i.quantity * i.unit_price)
                          FROM iros.movements m JOIN iros.movement_items i ON i.movement_id = m.movement_id
                         WHERE m.movement_date >= TIMESTAMP '2026-06-01' AND m.movement_date < TIMESTAMP '2026-06-08'
                           AND m.movement_type = 'OUT'
                         GROUP BY 1 ORDER BY 1$q$
      -- Q3: құжатты нөмірі бойынша іздеу (1 жол)
      WHEN 'Q3' THEN $q$SELECT m.movement_id, m.movement_date FROM iros.movements m
                         WHERE m.doc_number = 'D00000250'$q$
    END;
$$;

CREATE OR REPLACE PROCEDURE iros.build(p_items INTEGER)
LANGUAGE plpgsql AS $$
DECLARE v_movements INTEGER := ceil(p_items / 3.0)::INTEGER;
BEGIN
    DROP TABLE IF EXISTS iros.movement_items, iros.movements;
    CREATE TABLE iros.movements (
        movement_id   BIGINT PRIMARY KEY,
        doc_number    VARCHAR(20) NOT NULL,
        movement_type VARCHAR(10) NOT NULL,
        movement_date TIMESTAMP   NOT NULL,
        warehouse_id  BIGINT      NOT NULL);
    CREATE TABLE iros.movement_items (
        item_id     BIGINT PRIMARY KEY,
        movement_id BIGINT  NOT NULL REFERENCES iros.movements(movement_id),
        product_id  BIGINT  NOT NULL,
        quantity    INTEGER NOT NULL,
        unit_price  NUMERIC(12,2) NOT NULL);
    PERFORM setseed(0.42);
    INSERT INTO iros.movements
    SELECT g, 'D' || lpad(g::TEXT, 8, '0'),
           (ARRAY['IN','OUT','OUT','OUT','TRANSFER','WRITE_OFF'])[1 + floor(random() * 6)::INT],
           TIMESTAMP '2026-01-01' + random() * INTERVAL '340 days',
           1 + floor(random() * 3)::INT
      FROM generate_series(1, v_movements) g;
    INSERT INTO iros.movement_items
    SELECT g, 1 + (g - 1) / 3, 1 + floor(random() * 1000)::INT, 1 + floor(random() * 50)::INT,
           round((500 + random() * 300000)::NUMERIC, 2)
      FROM generate_series(1, p_items) g;
    ANALYZE iros.movements;
    ANALYZE iros.movement_items;
END;
$$;

CREATE OR REPLACE PROCEDURE iros.set_indexes(p_on BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
    DROP INDEX IF EXISTS iros.ix_items_product, iros.ix_items_movement, iros.ix_mov_date, iros.ix_mov_doc;
    IF p_on THEN
        CREATE INDEX ix_items_product  ON iros.movement_items(product_id);   -- Q1
        CREATE INDEX ix_items_movement ON iros.movement_items(movement_id);  -- Q1, Q2 (JOIN)
        CREATE INDEX ix_mov_date       ON iros.movements(movement_date);     -- Q2
        CREATE UNIQUE INDEX ix_mov_doc ON iros.movements(doc_number);        -- Q3
    END IF;
    ANALYZE iros.movements;
    ANALYZE iros.movement_items;
END;
$$;

CREATE OR REPLACE PROCEDURE iros.run(p_items INTEGER, p_repeats INTEGER DEFAULT 5)
LANGUAGE plpgsql AS $$
DECLARE v TEXT; qc TEXT; r RECORD; k INTEGER;
BEGIN
    CALL iros.build(p_items);
    FOREACH v IN ARRAY ARRAY['no_index', 'index'] LOOP
        CALL iros.set_indexes(v = 'index');
        FOREACH qc IN ARRAY ARRAY['Q1', 'Q2', 'Q3'] LOOP
            PERFORM iros.measure(iros.q(qc));                     -- қыздыру, есепке алынбайды
            FOR k IN 1 .. p_repeats LOOP
                SELECT * INTO r FROM iros.measure(iros.q(qc));
                INSERT INTO iros.results VALUES (p_items, qc, v, k, r.exec_ms, iros.scan_types(r.plan_text), r.rows_out);
            END LOOP;
        END LOOP;
    END LOOP;
END;
$$;

CALL iros.run(1000);
CALL iros.run(10000);
CALL iros.run(1000000);
CALL iros.run(100000);          -- соңғы: төмендегі EXPLAIN листингтері 100 000 жолда алынады

\echo '=== Жиынтық: орташа, min, max, стандартты ауытқу ==='
SELECT n_rows, query_code, variant,
       ROUND(AVG(exec_ms), 3) AS avg_ms, MIN(exec_ms) AS min_ms, MAX(exec_ms) AS max_ms,
       ROUND(STDDEV_SAMP(exec_ms), 4) AS sd_ms, MIN(plan_node) AS plan, MIN(rows_out) AS rows_out
  FROM iros.results GROUP BY 1, 2, 3 ORDER BY 2, 1, 3 DESC;

\copy (SELECT * FROM iros.results ORDER BY query_code, n_rows, variant DESC, run_no) TO '/backup/iros_results.csv' WITH CSV HEADER

-- Скриншоттарға арналған толық орындалу жоспарлары (100 000 жол)
\o /backup/iros_explain_100k.txt
\echo '=== Q1, 100 000 жол, ИНДЕКССІЗ ==='
CALL iros.set_indexes(false);
EXPLAIN (ANALYZE, BUFFERS) SELECT m.movement_date, m.movement_type, i.quantity, i.unit_price
  FROM iros.movement_items i JOIN iros.movements m ON m.movement_id = i.movement_id
 WHERE i.product_id = 417 ORDER BY m.movement_date;
\echo '=== Q2, 100 000 жол, ИНДЕКССІЗ ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT date_trunc('day', m.movement_date) AS d, SUM(i.quantity * i.unit_price)
  FROM iros.movements m JOIN iros.movement_items i ON i.movement_id = m.movement_id
 WHERE m.movement_date >= TIMESTAMP '2026-06-01' AND m.movement_date < TIMESTAMP '2026-06-08' AND m.movement_type = 'OUT'
 GROUP BY 1 ORDER BY 1;
\echo '=== Q1, 100 000 жол, ИНДЕКСПЕН ==='
CALL iros.set_indexes(true);
EXPLAIN (ANALYZE, BUFFERS) SELECT m.movement_date, m.movement_type, i.quantity, i.unit_price
  FROM iros.movement_items i JOIN iros.movements m ON m.movement_id = i.movement_id
 WHERE i.product_id = 417 ORDER BY m.movement_date;
\echo '=== Q2, 100 000 жол, ИНДЕКСПЕН ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT date_trunc('day', m.movement_date) AS d, SUM(i.quantity * i.unit_price)
  FROM iros.movements m JOIN iros.movement_items i ON i.movement_id = m.movement_id
 WHERE m.movement_date >= TIMESTAMP '2026-06-01' AND m.movement_date < TIMESTAMP '2026-06-08' AND m.movement_type = 'OUT'
 GROUP BY 1 ORDER BY 1;
\o
