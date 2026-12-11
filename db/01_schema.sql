-- =====================================================================
--  «Қоймадағы тауар қозғалысын есепке алу жүйесі»
--  01. Физикалық модель (PostgreSQL 15+)
--  5-апта: деректер типтері, PRIMARY KEY, FOREIGN KEY, NOT NULL,
--          UNIQUE, CHECK шектеулері
-- =====================================================================

DROP TABLE IF EXISTS stock_audit       CASCADE;
DROP TABLE IF EXISTS movement_items    CASCADE;
DROP TABLE IF EXISTS movements         CASCADE;
DROP TABLE IF EXISTS stock             CASCADE;
DROP TABLE IF EXISTS product_suppliers CASCADE;
DROP TABLE IF EXISTS products          CASCADE;
DROP TABLE IF EXISTS employees         CASCADE;
DROP TABLE IF EXISTS warehouses        CASCADE;
DROP TABLE IF EXISTS suppliers         CASCADE;
DROP TABLE IF EXISTS categories        CASCADE;

-- 1. Тауар санаттары ---------------------------------------------------
CREATE TABLE categories (
    category_id  BIGSERIAL    PRIMARY KEY,
    name         VARCHAR(100) NOT NULL UNIQUE,
    description  VARCHAR(500)
);

-- 2. Жеткізушілер -------------------------------------------------------
CREATE TABLE suppliers (
    supplier_id  BIGSERIAL    PRIMARY KEY,
    name         VARCHAR(150) NOT NULL,
    bin          CHAR(12)     NOT NULL UNIQUE,           -- бизнес-сәйкестендіру нөмірі
    phone        VARCHAR(20),
    email        VARCHAR(120),
    address      VARCHAR(255),
    CONSTRAINT chk_suppliers_bin   CHECK (bin ~ '^[0-9]{12}$'),
    CONSTRAINT chk_suppliers_email CHECK (email IS NULL OR email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);

-- 3. Қоймалар ----------------------------------------------------------
CREATE TABLE warehouses (
    warehouse_id BIGSERIAL    PRIMARY KEY,
    name         VARCHAR(100) NOT NULL UNIQUE,
    city         VARCHAR(80)  NOT NULL,
    address      VARCHAR(255) NOT NULL,
    capacity_m3  NUMERIC(10,2) NOT NULL CHECK (capacity_m3 > 0)
);

-- 4. Қызметкерлер (қоймашылар) -----------------------------------------
CREATE TABLE employees (
    employee_id  BIGSERIAL    PRIMARY KEY,
    full_name    VARCHAR(150) NOT NULL,
    position     VARCHAR(80)  NOT NULL,
    phone        VARCHAR(20),
    warehouse_id BIGINT       NOT NULL REFERENCES warehouses(warehouse_id) ON DELETE RESTRICT,
    hired_at     DATE         NOT NULL DEFAULT CURRENT_DATE
);

-- 5. Тауарлар ----------------------------------------------------------
CREATE TABLE products (
    product_id   BIGSERIAL     PRIMARY KEY,
    sku          VARCHAR(20)   NOT NULL UNIQUE,          -- артикул
    name         VARCHAR(150)  NOT NULL,
    category_id  BIGINT        NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    unit         VARCHAR(10)   NOT NULL DEFAULT 'дана',
    price        NUMERIC(12,2) NOT NULL,
    min_stock    INTEGER       NOT NULL DEFAULT 0,
    is_active    BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at   TIMESTAMP     NOT NULL DEFAULT now(),
    updated_at   TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT chk_products_sku       CHECK (sku ~ '^[A-Z]{2,4}-[0-9]{3,6}$'),
    CONSTRAINT chk_products_price     CHECK (price >= 0),
    CONSTRAINT chk_products_min_stock CHECK (min_stock >= 0),
    CONSTRAINT chk_products_unit      CHECK (unit IN ('дана','кг','л','м','қорап'))
);

-- 6. Тауар — Жеткізуші (M:N) -------------------------------------------
CREATE TABLE product_suppliers (
    product_id   BIGINT NOT NULL REFERENCES products(product_id)   ON DELETE CASCADE,
    supplier_id  BIGINT NOT NULL REFERENCES suppliers(supplier_id) ON DELETE CASCADE,
    PRIMARY KEY (product_id, supplier_id)
);

-- 7. Ағымдағы қалдық (қойма × тауар) -----------------------------------
CREATE TABLE stock (
    warehouse_id BIGINT    NOT NULL REFERENCES warehouses(warehouse_id) ON DELETE CASCADE,
    product_id   BIGINT    NOT NULL REFERENCES products(product_id)     ON DELETE CASCADE,
    quantity     INTEGER   NOT NULL DEFAULT 0,
    updated_at   TIMESTAMP NOT NULL DEFAULT now(),
    PRIMARY KEY (warehouse_id, product_id),
    CONSTRAINT chk_stock_quantity CHECK (quantity >= 0)  -- теріс қалдыққа тыйым
);

-- 8. Қозғалыс құжаты (тақырыбы) ----------------------------------------
--    IN        — кіріс (жеткізушіден)
--    OUT       — шығыс (сату / беру)
--    TRANSFER  — қоймааралық ауыстыру
--    WRITE_OFF — есептен шығару (бүлінген, жоғалған)
CREATE TABLE movements (
    movement_id         BIGSERIAL   PRIMARY KEY,
    doc_number          VARCHAR(20) NOT NULL UNIQUE,
    movement_type       VARCHAR(10) NOT NULL,
    movement_date       TIMESTAMP   NOT NULL DEFAULT now(),
    warehouse_id        BIGINT      NOT NULL REFERENCES warehouses(warehouse_id),
    target_warehouse_id BIGINT               REFERENCES warehouses(warehouse_id),
    supplier_id         BIGINT               REFERENCES suppliers(supplier_id),
    employee_id         BIGINT      NOT NULL REFERENCES employees(employee_id),
    note                VARCHAR(255),
    CONSTRAINT chk_movements_type CHECK (movement_type IN ('IN','OUT','TRANSFER','WRITE_OFF')),
    -- бизнес-ереже: кіріс міндетті түрде жеткізушімен
    CONSTRAINT chk_movements_in_supplier CHECK (movement_type <> 'IN' OR supplier_id IS NOT NULL),
    -- бизнес-ереже: ауыстыру басқа қоймаға ғана
    CONSTRAINT chk_movements_transfer CHECK (
        (movement_type = 'TRANSFER' AND target_warehouse_id IS NOT NULL AND target_warehouse_id <> warehouse_id)
     OR (movement_type <> 'TRANSFER' AND target_warehouse_id IS NULL))
);

-- 9. Құжат жолдары -------------------------------------------------------
CREATE TABLE movement_items (
    item_id      BIGSERIAL     PRIMARY KEY,
    movement_id  BIGINT        NOT NULL REFERENCES movements(movement_id) ON DELETE CASCADE,
    product_id   BIGINT        NOT NULL REFERENCES products(product_id),
    quantity     INTEGER       NOT NULL,
    unit_price   NUMERIC(12,2) NOT NULL,
    CONSTRAINT chk_items_quantity   CHECK (quantity > 0),
    CONSTRAINT chk_items_unit_price CHECK (unit_price >= 0),
    CONSTRAINT uq_items_movement_product UNIQUE (movement_id, product_id)
);

-- 10. Қалдық өзгерістерінің журналы (триггер толтырады) -----------------
CREATE TABLE stock_audit (
    audit_id     BIGSERIAL   PRIMARY KEY,
    warehouse_id BIGINT      NOT NULL,
    product_id   BIGINT      NOT NULL,
    old_quantity INTEGER,
    new_quantity INTEGER     NOT NULL,
    operation    VARCHAR(10) NOT NULL,
    changed_by   VARCHAR(63) NOT NULL DEFAULT current_user,
    changed_at   TIMESTAMP   NOT NULL DEFAULT now()
);

-- Сыртқы кілттер мен жиі сүзгіленетін бағандарға арналған индекстер
CREATE INDEX idx_products_category    ON products(category_id);
CREATE INDEX idx_employees_warehouse  ON employees(warehouse_id);
CREATE INDEX idx_movements_date       ON movements(movement_date);
CREATE INDEX idx_movements_warehouse  ON movements(warehouse_id);
CREATE INDEX idx_items_product        ON movement_items(product_id);
CREATE INDEX idx_stock_product        ON stock(product_id);
CREATE INDEX idx_audit_changed_at     ON stock_audit(changed_at);

COMMENT ON TABLE movements      IS 'Тауар қозғалысы құжаты: кіріс, шығыс, ауыстыру, есептен шығару';
COMMENT ON TABLE movement_items IS 'Құжаттың тауарлық жолдары';
COMMENT ON TABLE stock          IS 'Қойма бойынша тауардың ағымдағы қалдығы (триггер арқылы жаңартылады)';
