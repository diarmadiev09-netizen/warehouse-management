package kz.university.warehouse.repository;

import kz.university.warehouse.dto.ReportDtos.*;
import kz.university.warehouse.dto.StockResponse;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.util.ArrayList;
import java.util.List;

/**
 * PostgreSQL серверлік объектілерімен (VIEW, MATERIALIZED VIEW, FUNCTION,
 * PROCEDURE) JdbcTemplate арқылы жұмыс істейтін репозиторий.
 */
@Repository
public class ReportRepository {

    private final JdbcTemplate jdbc;

    public ReportRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    /** v_stock_details көрінісі (сүзгілермен). */
    public List<StockResponse> stock(Long warehouseId, String status, String search) {
        StringBuilder sql = new StringBuilder("""
                SELECT warehouse_id, warehouse_name, product_id, sku, product_name, category_name, unit,
                       quantity, min_stock, price, stock_value, stock_status
                  FROM v_stock_details WHERE 1 = 1""");
        List<Object> args = new ArrayList<>();
        if (warehouseId != null) { sql.append(" AND warehouse_id = ?"); args.add(warehouseId); }
        if (status != null && !status.isBlank()) { sql.append(" AND stock_status = ?"); args.add(status); }
        if (search != null && !search.isBlank()) {
            sql.append(" AND (product_name ILIKE ? OR sku ILIKE ?)");
            args.add("%" + search + "%");
            args.add("%" + search + "%");
        }
        sql.append(" ORDER BY warehouse_id, sku");
        return jdbc.query(sql.toString(), (rs, i) -> new StockResponse(
                rs.getLong("warehouse_id"), rs.getString("warehouse_name"),
                rs.getLong("product_id"), rs.getString("sku"), rs.getString("product_name"),
                rs.getString("category_name"), rs.getString("unit"),
                rs.getInt("quantity"), rs.getInt("min_stock"),
                rs.getBigDecimal("price"), rs.getBigDecimal("stock_value"), rs.getString("stock_status")),
                args.toArray());
    }

    /** v_warehouse_summary көрінісі. */
    public List<WarehouseSummary> warehouseSummary() {
        return jdbc.query("SELECT * FROM v_warehouse_summary ORDER BY warehouse_id", (rs, i) -> new WarehouseSummary(
                rs.getLong("warehouse_id"), rs.getString("warehouse_name"), rs.getString("city"),
                rs.getInt("products_in_stock"), rs.getLong("total_units"),
                rs.getBigDecimal("total_value"), rs.getInt("low_stock_positions")));
    }

    /** fn_low_stock() кестелік функциясы. */
    public List<LowStock> lowStock(Long warehouseId) {
        return jdbc.query("SELECT * FROM fn_low_stock(?)", (rs, i) -> new LowStock(
                rs.getString("warehouse_name"), rs.getString("sku"), rs.getString("product_name"),
                rs.getInt("quantity"), rs.getInt("min_stock"), rs.getInt("shortage")), warehouseId);
    }

    /** mv_product_turnover материалданған көрінісі. */
    public List<Turnover> turnover(int limit) {
        return jdbc.query("""
                SELECT sku, product_name, category_name, qty_in, qty_out, qty_written_off, sales_amount, last_movement
                  FROM mv_product_turnover ORDER BY sales_amount DESC LIMIT ?""", (rs, i) -> new Turnover(
                rs.getString("sku"), rs.getString("product_name"), rs.getString("category_name"),
                rs.getLong("qty_in"), rs.getLong("qty_out"), rs.getLong("qty_written_off"),
                rs.getBigDecimal("sales_amount"),
                rs.getTimestamp("last_movement") == null ? null : rs.getTimestamp("last_movement").toLocalDateTime()),
                limit);
    }

    /** Айлық сатылым динамикасы: CTE + LAG терезелік функциясы. */
    public List<MonthlySales> monthlySales() {
        return jdbc.query("""
                WITH monthly AS (
                    SELECT date_trunc('month', m.movement_date)::DATE AS month,
                           SUM(i.quantity * i.unit_price)             AS sales,
                           COUNT(DISTINCT m.movement_id)              AS docs
                      FROM movements m JOIN movement_items i ON i.movement_id = m.movement_id
                     WHERE m.movement_type = 'OUT'
                     GROUP BY 1)
                SELECT to_char(month, 'YYYY-MM') AS month, sales, docs,
                       ROUND(100.0 * (sales - LAG(sales) OVER (ORDER BY month))
                             / NULLIF(LAG(sales) OVER (ORDER BY month), 0), 1) AS change_percent
                  FROM monthly ORDER BY month""", (rs, i) -> new MonthlySales(
                rs.getString("month"), rs.getBigDecimal("sales"), rs.getInt("docs"),
                rs.getBigDecimal("change_percent")));
    }

    /** fn_product_balance(): тауардың берілген күнгі қалдығы. */
    public Integer productBalance(Long productId, java.time.LocalDateTime onDate, Long warehouseId) {
        return jdbc.queryForObject("SELECT fn_product_balance(?, ?, ?)", Integer.class,
                productId, java.sql.Timestamp.valueOf(onDate), warehouseId);
    }

    /** stock_audit журналы (соңғы жазбалар). */
    public List<AuditEntry> audit(int limit) {
        return jdbc.query("""
                SELECT a.audit_id, w.name AS warehouse_name, p.sku, p.name AS product_name,
                       a.old_quantity, a.new_quantity, a.operation, a.changed_by, a.changed_at
                  FROM stock_audit a
                  JOIN warehouses w ON w.warehouse_id = a.warehouse_id
                  JOIN products   p ON p.product_id   = a.product_id
                 ORDER BY a.audit_id DESC LIMIT ?""", (rs, i) -> new AuditEntry(
                rs.getLong("audit_id"), rs.getString("warehouse_name"), rs.getString("sku"),
                rs.getString("product_name"), (Integer) rs.getObject("old_quantity"), rs.getInt("new_quantity"),
                rs.getString("operation"), rs.getString("changed_by"),
                rs.getTimestamp("changed_at").toLocalDateTime()), limit);
    }

    /** sp_refresh_reports() сақталатын процедурасы. */
    public void refreshReports() {
        jdbc.execute("CALL sp_refresh_reports()");
    }

    public long count(String table) {
        return switch (table) {
            case "products", "movements", "warehouses", "suppliers" ->
                    jdbc.queryForObject("SELECT count(*) FROM " + table, Long.class);
            default -> throw new IllegalArgumentException(table);
        };
    }
}
