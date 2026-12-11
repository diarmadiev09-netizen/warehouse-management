package kz.university.warehouse.dto;

import java.math.BigDecimal;

public record StockResponse(Long warehouseId, String warehouseName, Long productId, String sku,
                            String productName, String categoryName, String unit, Integer quantity,
                            Integer minStock, BigDecimal price, BigDecimal stockValue, String status) { }
