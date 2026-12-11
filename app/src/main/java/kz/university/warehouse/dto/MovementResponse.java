package kz.university.warehouse.dto;

import kz.university.warehouse.entity.MovementType;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** Құжат DTO-сы. Тізімде items = null (жеңіл жауап), бір құжатта — толық. */
public record MovementResponse(
        Long id,
        String docNumber,
        MovementType type,
        LocalDateTime movementDate,
        Long warehouseId,
        String warehouseName,
        String targetWarehouseName,
        String supplierName,
        String employeeName,
        String note,
        Integer totalQuantity,
        BigDecimal totalAmount,
        List<Line> items
) {
    public record Line(Long productId, String sku, String productName,
                       Integer quantity, BigDecimal unitPrice, BigDecimal amount) { }
}
