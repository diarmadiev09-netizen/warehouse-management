-- =====================================================================
--  02. Триггерлер және бизнес-ережелерді автоматтандыру (10-апта)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Көмекші функция: қалдықты delta шамасына өзгерту.
-- Қалдық жеткіліксіз болса — check_violation (23514) қатесі.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_change_stock(p_warehouse_id BIGINT,
                                           p_product_id   BIGINT,
                                           p_delta        INTEGER)
RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE
    v_current INTEGER;
BEGIN
    SELECT quantity INTO v_current
      FROM stock
     WHERE warehouse_id = p_warehouse_id AND product_id = p_product_id
       FOR UPDATE;                                   -- жолды бұғаттау (параллель жұмыс)

    IF COALESCE(v_current, 0) + p_delta < 0 THEN
        RAISE EXCEPTION 'Қоймада тауар жеткіліксіз: қойма=%, тауар=%, қалдық=%, қажет=%',
              p_warehouse_id, p_product_id, COALESCE(v_current, 0), -p_delta
              USING ERRCODE = 'check_violation';
    END IF;

    IF v_current IS NULL THEN
        INSERT INTO stock(warehouse_id, product_id, quantity) VALUES (p_warehouse_id, p_product_id, p_delta);
    ELSE
        UPDATE stock SET quantity = quantity + p_delta, updated_at = now()
         WHERE warehouse_id = p_warehouse_id AND product_id = p_product_id;
    END IF;
END;
$$;

-- ---------------------------------------------------------------------
-- Т1. Құжат жолы қосылғанда қалдықты автоматты өзгерту
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_apply_movement_item()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER                       -- қоймашы stock кестесін тікелей өзгерте алмайды,
SET search_path = public AS $$         -- тек триггер арқылы
DECLARE
    m movements%ROWTYPE;
    v_active BOOLEAN;
BEGIN
    SELECT * INTO m FROM movements WHERE movement_id = NEW.movement_id;

    SELECT is_active INTO v_active FROM products WHERE product_id = NEW.product_id;
    IF NOT v_active THEN
        RAISE EXCEPTION 'Белсенді емес тауармен операция жасауға болмайды (тауар=%)', NEW.product_id
              USING ERRCODE = 'check_violation';
    END IF;

    CASE m.movement_type
        WHEN 'IN'        THEN PERFORM fn_change_stock(m.warehouse_id, NEW.product_id,  NEW.quantity);
        WHEN 'OUT'       THEN PERFORM fn_change_stock(m.warehouse_id, NEW.product_id, -NEW.quantity);
        WHEN 'WRITE_OFF' THEN PERFORM fn_change_stock(m.warehouse_id, NEW.product_id, -NEW.quantity);
        WHEN 'TRANSFER'  THEN
            PERFORM fn_change_stock(m.warehouse_id,        NEW.product_id, -NEW.quantity);
            PERFORM fn_change_stock(m.target_warehouse_id, NEW.product_id,  NEW.quantity);
    END CASE;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_movement_items_apply ON movement_items;
CREATE TRIGGER trg_movement_items_apply
AFTER INSERT ON movement_items
FOR EACH ROW EXECUTE FUNCTION trg_fn_apply_movement_item();

-- ---------------------------------------------------------------------
-- Т2. Құжат жолын өзгертуге/жеке жоюға тыйым (бухгалтерлік тұтастық):
--     түзету тек бүкіл құжатты жою (сторно) және қайта енгізу арқылы.
--     pg_trigger_depth() > 1 — жою movements кестесінен CASCADE арқылы келді.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_forbid_item_change()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' AND pg_trigger_depth() > 1 THEN
        RETURN OLD;                                   -- құжатпен бірге каскадты жою
    END IF;
    RAISE EXCEPTION 'Құжат жолын жеке өзгертуге/жоюға болмайды. Бүкіл құжатты жойып, қайта енгізіңіз.'
          USING ERRCODE = 'check_violation';
END;
$$;

DROP TRIGGER IF EXISTS trg_movement_items_protect ON movement_items;
CREATE TRIGGER trg_movement_items_protect
BEFORE UPDATE OR DELETE ON movement_items
FOR EACH ROW EXECUTE FUNCTION trg_fn_forbid_item_change();

-- ---------------------------------------------------------------------
-- Т3. Құжатты жою (сторно): қалдықты кері қайтару
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_reverse_movement()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public AS $$
DECLARE
    it RECORD;
BEGIN
    FOR it IN SELECT product_id, quantity FROM movement_items WHERE movement_id = OLD.movement_id LOOP
        CASE OLD.movement_type
            WHEN 'IN'        THEN PERFORM fn_change_stock(OLD.warehouse_id, it.product_id, -it.quantity);
            WHEN 'OUT'       THEN PERFORM fn_change_stock(OLD.warehouse_id, it.product_id,  it.quantity);
            WHEN 'WRITE_OFF' THEN PERFORM fn_change_stock(OLD.warehouse_id, it.product_id,  it.quantity);
            WHEN 'TRANSFER'  THEN
                PERFORM fn_change_stock(OLD.target_warehouse_id, it.product_id, -it.quantity);
                PERFORM fn_change_stock(OLD.warehouse_id,        it.product_id,  it.quantity);
        END CASE;
    END LOOP;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_movements_reverse ON movements;
CREATE TRIGGER trg_movements_reverse
BEFORE DELETE ON movements
FOR EACH ROW EXECUTE FUNCTION trg_fn_reverse_movement();

-- ---------------------------------------------------------------------
-- Т4. Құжат күні болашақта болмауы тиіс + құжат түрін өзгертуге тыйым
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_check_movement()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.movement_date > now() + INTERVAL '5 minutes' THEN
        RAISE EXCEPTION 'Құжат күні болашақта болмауы тиіс: %', NEW.movement_date
              USING ERRCODE = 'check_violation';
    END IF;
    IF TG_OP = 'UPDATE' AND (NEW.movement_type <> OLD.movement_type
                          OR NEW.warehouse_id <> OLD.warehouse_id
                          OR NEW.target_warehouse_id IS DISTINCT FROM OLD.target_warehouse_id) THEN
        RAISE EXCEPTION 'Құжаттың түрі мен қоймасын өзгертуге болмайды'
              USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_movements_check ON movements;
CREATE TRIGGER trg_movements_check
BEFORE INSERT OR UPDATE ON movements
FOR EACH ROW EXECUTE FUNCTION trg_fn_check_movement();

-- ---------------------------------------------------------------------
-- Т5. Қалдық өзгерістерін журналға тіркеу (аудит)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_stock_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER                       -- кез келген рөл журналға жаза алады
SET search_path = public AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO stock_audit(warehouse_id, product_id, old_quantity, new_quantity, operation, changed_by)
        VALUES (NEW.warehouse_id, NEW.product_id, NULL, NEW.quantity, TG_OP, session_user);
    ELSIF TG_OP = 'UPDATE' AND NEW.quantity <> OLD.quantity THEN
        INSERT INTO stock_audit(warehouse_id, product_id, old_quantity, new_quantity, operation, changed_by)
        VALUES (NEW.warehouse_id, NEW.product_id, OLD.quantity, NEW.quantity, TG_OP, session_user);
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO stock_audit(warehouse_id, product_id, old_quantity, new_quantity, operation, changed_by)
        VALUES (OLD.warehouse_id, OLD.product_id, OLD.quantity, 0, TG_OP, session_user);
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_stock_audit ON stock;
CREATE TRIGGER trg_stock_audit
AFTER INSERT OR UPDATE OR DELETE ON stock
FOR EACH ROW EXECUTE FUNCTION trg_fn_stock_audit();

-- ---------------------------------------------------------------------
-- Т6. products.updated_at өрісін автоматты жаңарту
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_touch_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := clock_timestamp();   -- транзакция ішінде де нақты уақыт
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_products_touch ON products;
CREATE TRIGGER trg_products_touch
BEFORE UPDATE ON products
FOR EACH ROW EXECUTE FUNCTION trg_fn_touch_updated_at();
