package kz.university.warehouse.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** Клиентке қайтарылатын тауар DTO-сы: тек қажетті өрістер, ішкі байланыстарсыз. */
public record ProductResponse(
        Long id,
        String sku,
        String name,
        Long categoryId,
        String categoryName,
        String unit,
        BigDecimal price,
        Integer minStock,
        boolean active,
        Integer totalStock,
        List<SupplierShort> suppliers,
        LocalDateTime updatedAt
) {
    public record SupplierShort(Long id, String name) { }
}
