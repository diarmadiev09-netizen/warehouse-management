package kz.university.warehouse.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** Есептік DTO-лар (PostgreSQL көріністері мен функцияларының нәтижелері). */
public final class ReportDtos {

    private ReportDtos() { }

    public record WarehouseSummary(Long warehouseId, String warehouseName, String city, Integer productsInStock,
                                   Long totalUnits, BigDecimal totalValue, Integer lowStockPositions) { }

    public record LowStock(String warehouseName, String sku, String productName,
                           Integer quantity, Integer minStock, Integer shortage) { }

    public record Turnover(String sku, String productName, String categoryName, Long qtyIn, Long qtyOut,
                           Long qtyWrittenOff, BigDecimal salesAmount, LocalDateTime lastMovement) { }

    public record MonthlySales(String month, BigDecimal sales, Integer documents, BigDecimal changePercent) { }

    public record AuditEntry(Long id, String warehouseName, String sku, String productName, Integer oldQuantity,
                             Integer newQuantity, String operation, String changedBy, LocalDateTime changedAt) { }

    public record Balance(Long productId, Long warehouseId, LocalDateTime onDate, Integer balance) { }

    public record SystemInfo(String system, String version, long products, long warehouses,
                             long suppliers, long movements) { }
}
