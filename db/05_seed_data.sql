-- =====================================================================
--  05. Тестілік деректер жиынтығы (6-апта)
--  Анықтамалықтар қолмен, қозғалыстар — детерминделген генератормен
--  (setseed) жасалады, сондықтан нәтиже әр орындауда бірдей.
-- =====================================================================

INSERT INTO categories(name, description) VALUES
 ('Электроника',            'Смартфондар, ноутбуктер, аксессуарлар'),
 ('Тұрмыстық техника',      'Үйге арналған электр құралдары'),
 ('Азық-түлік',             'Ұзақ сақталатын азық-түлік өнімдері'),
 ('Құрылыс материалдары',   'Цемент, бояу, құрал-саймандар'),
 ('Кеңсе тауарлары',        'Қағаз, қаламдар, кеңсе жабдықтары'),
 ('Тұрмыстық химия',        'Жуғыш және тазалағыш заттар');

INSERT INTO suppliers(name, bin, phone, email, address) VALUES
 ('«ТехноИмпорт» ЖШС',      '180440012345', '+77012223344', 'sales@technoimport.kz', 'Алматы қ., Сейфуллин д-лы, 410'),
 ('«Дала Азық» АҚ',         '150540098765', '+77172556677', 'info@dalaazyk.kz',      'Астана қ., Тәуелсіздік д-лы, 12'),
 ('«ҚұрылысСнаб» ЖШС',      '200840054321', '+77252334455', 'order@kurylyssnab.kz',  'Шымкент қ., Байтұрсынов к-сі, 7'),
 ('«КеңсеПро» ЖК',          '990240011122', '+77015556677', 'kensepro@mail.kz',      'Алматы қ., Абай д-лы, 150'),
 ('«ТазаҮй» ЖШС',           '170340033344', '+77273334455', 'zakaz@tazauy.kz',       'Алматы қ., Рысқұлов д-лы, 88'),
 ('«ЭлектроТрейд» ЖШС',     '210140077788', '+77172998877', 'b2b@electrotrade.kz',   'Астана қ., Қабанбай батыр д-лы, 30');

INSERT INTO warehouses(name, city, address, capacity_m3) VALUES
 ('Орталық қойма',  'Алматы',  'Алматы қ., Бекмаханов к-сі, 93',   5000),
 ('Солтүстік қойма','Астана',  'Астана қ., Индустриалды аймақ, 5',  3200),
 ('Оңтүстік қойма', 'Шымкент', 'Шымкент қ., Темірлан тас жолы, 21', 2500);

INSERT INTO employees(full_name, position, phone, warehouse_id, hired_at) VALUES
 ('Серікбаев Арман Нұрланұлы',    'Қойма меңгерушісі', '+77011112233', 1, '2021-03-01'),
 ('Әбілова Дана Маратқызы',       'Қоймашы',           '+77012223344', 1, '2023-06-15'),
 ('Жұмабеков Ерлан Сәкенұлы',     'Қойма меңгерушісі', '+77013334455', 2, '2020-09-10'),
 ('Қасымова Әйгерім Болатқызы',   'Қоймашы',           '+77014445566', 2, '2024-01-20'),
 ('Төлеген Нұрсұлтан Асқарұлы',   'Қойма меңгерушісі', '+77015556677', 3, '2022-02-01'),
 ('Оспанова Жансая Ерікқызы',     'Қоймашы',           '+77016667788', 3, '2025-04-05');

INSERT INTO products(sku, name, category_id, unit, price, min_stock) VALUES
 ('EL-1001', 'Смартфон Samsung Galaxy A55',        1, 'дана', 189990, 15),
 ('EL-1002', 'Ноутбук Lenovo IdeaPad 5',           1, 'дана', 349990,  8),
 ('EL-1003', 'Құлаққап JBL Tune 520BT',            1, 'дана',  24990, 25),
 ('EL-1004', 'Қуат банкі Xiaomi 20000 mAh',        1, 'дана',  14990, 30),
 ('EL-1005', 'USB-C кабелі 1 м',                   1, 'дана',   2490, 60),
 ('TT-2001', 'Тоңазытқыш Indesit DS 4180',         2, 'дана', 219990,  5),
 ('TT-2002', 'Кір жуғыш машина LG F2J3',           2, 'дана', 259990,  5),
 ('TT-2003', 'Электр шәйнек Tefal 1,7 л',          2, 'дана',  15990, 20),
 ('TT-2004', 'Шаңсорғыш Philips 2000',             2, 'дана',  59990, 10),
 ('TT-2005', 'Микротолқынды пеш Samsung',          2, 'дана',  49990,  8),
 ('AT-3001', 'Күріш «Лаззат» 5 кг',                3, 'қорап',  4290, 40),
 ('AT-3002', 'Ұн «Цесна» жоғары сұрып 10 кг',      3, 'қорап',  5490, 50),
 ('AT-3003', 'Күнбағыс майы «Шедевр» 1 л',         3, 'л',      1190,100),
 ('AT-3004', 'Қант 1 кг',                          3, 'кг',      590,120),
 ('AT-3005', 'Шай «Пиала» 250 г',                  3, 'дана',   1890, 60),
 ('KM-4001', 'Цемент М400 50 кг',                  4, 'қорап',  2890, 80),
 ('KM-4002', 'Интерьер бояуы ақ 10 л',             4, 'л',     12990, 20),
 ('KM-4003', 'Шуруповерт Makita DF333',            4, 'дана',  44990,  6),
 ('KM-4004', 'Құрылыс скотчы 48 мм',               4, 'дана',    790, 50),
 ('KM-4005', 'Ламинат 33 класс',                   4, 'м',      4590, 40),
 ('KT-5001', 'Қағаз А4 SvetoCopy 500 п.',          5, 'қорап',  2690, 70),
 ('KT-5002', 'Шарикті қалам (50 дана)',            5, 'қорап',  2190, 30),
 ('KT-5003', 'Степлер Deli №24',                   5, 'дана',   1490, 20),
 ('KT-5004', 'Папка-тіркеуіш А4',                  5, 'дана',    990, 40),
 ('KT-5005', 'Маркер жиынтығы 4 түсті',            5, 'дана',   1290, 25),
 ('TX-6001', 'Кір жуғыш ұнтақ Ariel 3 кг',         6, 'дана',   5990, 40),
 ('TX-6002', 'Ыдыс жуғыш сұйықтық Fairy 900 мл',   6, 'дана',   1690, 60),
 ('TX-6003', 'Еден жуғыш құрал Mr.Proper 1 л',     6, 'л',      1490, 40),
 ('TX-6004', 'Дәретхана қағазы (12 орам)',         6, 'қорап',  2990, 50),
 ('TX-6005', 'Зарарсыздандырғыш гель 500 мл',      6, 'дана',   1990, 30);

-- Тауар — жеткізуші байланысы (M:N): негізгі және қосалқы жеткізуші
INSERT INTO product_suppliers(product_id, supplier_id)
SELECT p.product_id,
       CASE c.name
           WHEN 'Электроника'          THEN 1
           WHEN 'Тұрмыстық техника'    THEN 6
           WHEN 'Азық-түлік'           THEN 2
           WHEN 'Құрылыс материалдары' THEN 3
           WHEN 'Кеңсе тауарлары'      THEN 4
           ELSE 5
       END
  FROM products p JOIN categories c ON c.category_id = p.category_id;

INSERT INTO product_suppliers(product_id, supplier_id)
SELECT product_id, 1 FROM products WHERE category_id = 2      -- техниканы ТехноИмпорт та жеткізеді
UNION ALL
SELECT product_id, 6 FROM products WHERE category_id = 1 AND sku IN ('EL-1003','EL-1004','EL-1005');

-- ---------------------------------------------------------------------
-- Қозғалыстар генераторы: 2026 жыл бойы кіріс, шығыс, ауыстыру,
-- есептен шығару. Қалдықты триггер өзі есептейді.
-- ---------------------------------------------------------------------
DO $$
DECLARE
    v_day       DATE;
    v_seq       INTEGER := 0;
    v_mid       BIGINT;
    v_wh        BIGINT;
    v_twh       BIGINT;
    v_emp       BIGINT;
    v_prod      RECORD;
    v_avail     INTEGER;
    v_qty       INTEGER;
    v_lines     INTEGER;
    v_ts        TIMESTAMP;
    v_sup       RECORD;
    r           DOUBLE PRECISION;
BEGIN
    PERFORM setseed(0.2026);

    -- 1) Бастапқы кіріс: әр қойма × әр жеткізуші
    FOR v_wh IN SELECT warehouse_id FROM warehouses ORDER BY 1 LOOP
        FOR v_sup IN SELECT DISTINCT ps.supplier_id
                       FROM product_suppliers ps ORDER BY 1 LOOP
            v_seq := v_seq + 1;
            SELECT employee_id INTO v_emp FROM employees WHERE warehouse_id = v_wh ORDER BY employee_id LIMIT 1;
            INSERT INTO movements(doc_number, movement_type, movement_date, warehouse_id, supplier_id, employee_id, note)
            VALUES ('IN-' || lpad(v_seq::TEXT, 6, '0'), 'IN',
                    TIMESTAMP '2026-01-05 09:00' + (v_wh || ' hours')::INTERVAL,
                    v_wh, v_sup.supplier_id, v_emp, 'Бастапқы қалдық')
            RETURNING movement_id INTO v_mid;

            INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
            SELECT v_mid, p.product_id, p.min_stock * (2 + floor(random() * 3))::INTEGER, round(p.price * 0.7, 2)
              FROM products p
             WHERE p.product_id IN (SELECT product_id FROM product_suppliers WHERE supplier_id = v_sup.supplier_id)
               AND p.product_id NOT IN (SELECT i.product_id FROM movement_items i
                                          JOIN movements m ON m.movement_id = i.movement_id
                                         WHERE m.warehouse_id = v_wh);
            IF NOT EXISTS (SELECT 1 FROM movement_items WHERE movement_id = v_mid) THEN
                DELETE FROM movements WHERE movement_id = v_mid;   -- бос құжатты сақтамаймыз
                v_seq := v_seq - 1;
            END IF;
        END LOOP;
    END LOOP;

    -- 2) Күнделікті операциялар
    v_day := DATE '2026-01-12';
    WHILE v_day <= DATE '2026-12-05' LOOP
        -- 2.1 Шығыс (сату): күніне 0..3 құжат
        FOR k IN 1 .. floor(random() * 4)::INTEGER LOOP
            v_wh  := 1 + floor(random() * 3)::INTEGER;
            SELECT employee_id INTO v_emp FROM employees WHERE warehouse_id = v_wh ORDER BY random() LIMIT 1;
            v_ts  := v_day + make_interval(hours => 9 + floor(random() * 9)::INTEGER, mins => floor(random() * 60)::INTEGER);
            v_seq := v_seq + 1;
            INSERT INTO movements(doc_number, movement_type, movement_date, warehouse_id, employee_id, note)
            VALUES ('OUT-' || lpad(v_seq::TEXT, 6, '0'), 'OUT', v_ts, v_wh, v_emp, 'Клиентке босату')
            RETURNING movement_id INTO v_mid;

            v_lines := 0;
            FOR v_prod IN SELECT p.product_id, p.price, p.min_stock, s.quantity
                            FROM stock s JOIN products p ON p.product_id = s.product_id
                           WHERE s.warehouse_id = v_wh AND s.quantity > 0
                           ORDER BY random() LIMIT 1 + floor(random() * 4)::INTEGER LOOP
                v_qty := LEAST(v_prod.quantity, 1 + floor(random() * GREATEST(v_prod.min_stock / 2, 2))::INTEGER);
                INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
                VALUES (v_mid, v_prod.product_id, v_qty, v_prod.price);
                v_lines := v_lines + 1;
            END LOOP;
            IF v_lines = 0 THEN DELETE FROM movements WHERE movement_id = v_mid; END IF;
        END LOOP;

        -- 2.2 Толықтыру (кіріс): әр 7 күн сайын әр қоймада минимумнан төмен тауарлар
        IF extract(dow FROM v_day) = 1 THEN
            FOR v_wh IN SELECT warehouse_id FROM warehouses ORDER BY 1 LOOP
                FOR v_sup IN SELECT DISTINCT ps.supplier_id
                               FROM stock s
                               JOIN products p ON p.product_id = s.product_id
                               JOIN product_suppliers ps ON ps.product_id = p.product_id
                              WHERE s.warehouse_id = v_wh AND s.quantity < p.min_stock * 1.2
                              ORDER BY 1 LOOP
                    IF random() < 0.85 THEN                    -- кейбір тапсырыстар кешігеді
                        v_seq := v_seq + 1;
                        SELECT employee_id INTO v_emp FROM employees WHERE warehouse_id = v_wh ORDER BY employee_id LIMIT 1;
                        INSERT INTO movements(doc_number, movement_type, movement_date, warehouse_id, supplier_id, employee_id, note)
                        VALUES ('IN-' || lpad(v_seq::TEXT, 6, '0'), 'IN', v_day + TIME '08:30', v_wh, v_sup.supplier_id, v_emp, 'Жоспарлы толықтыру')
                        RETURNING movement_id INTO v_mid;

                        INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
                        SELECT v_mid, p.product_id, p.min_stock * (2 + floor(random() * 2))::INTEGER, round(p.price * 0.7, 2)
                          FROM stock s
                          JOIN products p ON p.product_id = s.product_id
                         WHERE s.warehouse_id = v_wh AND s.quantity < p.min_stock * 1.2
                           AND p.product_id IN (SELECT product_id FROM product_suppliers WHERE supplier_id = v_sup.supplier_id)
                           AND NOT EXISTS (SELECT 1 FROM movement_items x WHERE x.movement_id = v_mid AND x.product_id = p.product_id);

                        IF NOT EXISTS (SELECT 1 FROM movement_items WHERE movement_id = v_mid) THEN
                            DELETE FROM movements WHERE movement_id = v_mid;
                        END IF;
                    END IF;
                END LOOP;
            END LOOP;
        END IF;

        -- 2.3 Қоймааралық ауыстыру (~8% күндер)
        r := random();
        IF r < 0.08 THEN
            v_wh  := 1;                                    -- орталық қоймадан
            v_twh := 2 + floor(random() * 2)::INTEGER;     -- солтүстік / оңтүстікке
            SELECT employee_id INTO v_emp FROM employees WHERE warehouse_id = v_wh ORDER BY employee_id LIMIT 1;
            v_seq := v_seq + 1;
            INSERT INTO movements(doc_number, movement_type, movement_date, warehouse_id, target_warehouse_id, employee_id, note)
            VALUES ('TR-' || lpad(v_seq::TEXT, 6, '0'), 'TRANSFER', v_day + TIME '11:00', v_wh, v_twh, v_emp, 'Қоймааралық ауыстыру')
            RETURNING movement_id INTO v_mid;

            v_lines := 0;
            FOR v_prod IN SELECT p.product_id, p.price, s.quantity
                            FROM stock s JOIN products p ON p.product_id = s.product_id
                           WHERE s.warehouse_id = v_wh AND s.quantity > p.min_stock
                           ORDER BY random() LIMIT 3 LOOP
                INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
                VALUES (v_mid, v_prod.product_id, GREATEST(1, (v_prod.quantity / 5)), round(v_prod.price * 0.7, 2));
                v_lines := v_lines + 1;
            END LOOP;
            IF v_lines = 0 THEN DELETE FROM movements WHERE movement_id = v_mid; END IF;

        -- 2.4 Есептен шығару (~3% күндер)
        ELSIF r > 0.97 THEN
            v_wh := 1 + floor(random() * 3)::INTEGER;
            SELECT employee_id INTO v_emp FROM employees WHERE warehouse_id = v_wh ORDER BY employee_id LIMIT 1;
            SELECT s.product_id, s.quantity, p.price INTO v_prod
              FROM stock s JOIN products p ON p.product_id = s.product_id
             WHERE s.warehouse_id = v_wh AND s.quantity > 2
             ORDER BY random() LIMIT 1;
            IF FOUND THEN
                v_seq := v_seq + 1;
                INSERT INTO movements(doc_number, movement_type, movement_date, warehouse_id, employee_id, note)
                VALUES ('WO-' || lpad(v_seq::TEXT, 6, '0'), 'WRITE_OFF', v_day + TIME '17:30', v_wh, v_emp, 'Бүлінген тауар')
                RETURNING movement_id INTO v_mid;
                INSERT INTO movement_items(movement_id, product_id, quantity, unit_price)
                VALUES (v_mid, v_prod.product_id, 1 + floor(random() * 2)::INTEGER, round(v_prod.price * 0.7, 2));
            END IF;
        END IF;

        v_day := v_day + 1;
    END LOOP;
END $$;

-- Бір тауарды белсенді емес етеміз (бизнес-ережені тексеру үшін)
UPDATE products SET is_active = FALSE WHERE sku = 'KT-5004';

-- 2026-12-06: ірі көтерме тапсырыстар — бірнеше позиция минимумнан төмен түседі.
-- Құжаттар sp_register_movement процедурасы арқылы тіркеледі.
DO $$
DECLARE
    r     RECORD;
    v_id  BIGINT;
    v_no  INTEGER := (SELECT MAX(movement_id) FROM movements);
BEGIN
    FOR r IN SELECT s.warehouse_id, p.product_id, p.price,
                    s.quantity - GREATEST(p.min_stock / 3, 0) AS qty,
                    (SELECT employee_id FROM employees e WHERE e.warehouse_id = s.warehouse_id
                      ORDER BY employee_id DESC LIMIT 1) AS emp
               FROM stock s JOIN products p ON p.product_id = s.product_id
              WHERE (s.warehouse_id, p.sku) IN ((1,'EL-1003'), (1,'TT-2003'), (2,'AT-3001'),
                                                (2,'KM-4001'), (3,'TX-6001'), (3,'EL-1001'), (3,'KT-5001'))
    LOOP
        v_no := v_no + 1;
        v_id := NULL;
        CALL sp_register_movement(
            'OUT-' || lpad(v_no::TEXT, 6, '0'), 'OUT', r.warehouse_id, r.emp,
            jsonb_build_array(jsonb_build_object('product_id', r.product_id, 'quantity', r.qty, 'unit_price', r.price)),
            NULL, NULL, 'Көтерме тапсырыс', v_id);
        UPDATE movements SET movement_date = TIMESTAMP '2026-12-06 14:00' WHERE movement_id = v_id;
    END LOOP;
END $$;

CALL sp_refresh_reports();
ANALYZE;
