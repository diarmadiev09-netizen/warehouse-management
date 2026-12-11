package kz.university.warehouse.service;

import kz.university.warehouse.dto.*;
import kz.university.warehouse.entity.*;

import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;

/** Entity → DTO түрлендіру. Клиентке ішкі байланыстар мен қажетсіз өрістер жіберілмейді. */
public final class DtoMapper {

    private DtoMapper() { }

    public static ProductResponse toDto(Product p, Integer totalStock) {
        List<ProductResponse.SupplierShort> suppliers = p.getSuppliers().stream()
                .sorted(Comparator.comparing(Supplier::getId))
                .map(s -> new ProductResponse.SupplierShort(s.getId(), s.getName()))
                .toList();
        return new ProductResponse(p.getId(), p.getSku(), p.getName(),
                p.getCategory().getId(), p.getCategory().getName(), p.getUnit(), p.getPrice(),
                p.getMinStock(), p.isActive(), totalStock, suppliers, p.getUpdatedAt());
    }

    public static CategoryDto toDto(Category c) {
        return new CategoryDto(c.getId(), c.getName(), c.getDescription(), c.getProducts().size());
    }

    public static SupplierDto toDto(Supplier s) {
        return new SupplierDto(s.getId(), s.getName(), s.getBin(), s.getPhone(), s.getEmail(), s.getAddress());
    }

    public static WarehouseDto toDto(Warehouse w) {
        return new WarehouseDto(w.getId(), w.getName(), w.getCity(), w.getAddress(), w.getCapacityM3());
    }

    public static EmployeeDto toDto(Employee e) {
        return new EmployeeDto(e.getId(), e.getFullName(), e.getPosition(), e.getPhone(),
                e.getWarehouse().getId(), e.getWarehouse().getName(), e.getHiredAt());
    }

    /** withItems = false — тізім үшін жеңіл нұсқа. */
    public static MovementResponse toDto(Movement m, boolean withItems) {
        List<MovementResponse.Line> lines = null;
        Integer totalQty = null;
        BigDecimal totalAmount = null;
        if (withItems) {
            lines = m.getItems().stream().map(i -> new MovementResponse.Line(
                    i.getProduct().getId(), i.getProduct().getSku(), i.getProduct().getName(),
                    i.getQuantity(), i.getUnitPrice(),
                    i.getUnitPrice().multiply(BigDecimal.valueOf(i.getQuantity())))).toList();
            totalQty = lines.stream().mapToInt(MovementResponse.Line::quantity).sum();
            totalAmount = lines.stream().map(MovementResponse.Line::amount).reduce(BigDecimal.ZERO, BigDecimal::add);
        }
        return new MovementResponse(m.getId(), m.getDocNumber(), m.getType(), m.getMovementDate(),
                m.getWarehouse().getId(), m.getWarehouse().getName(),
                m.getTargetWarehouse() == null ? null : m.getTargetWarehouse().getName(),
                m.getSupplier() == null ? null : m.getSupplier().getName(),
                m.getEmployee().getFullName(), m.getNote(), totalQty, totalAmount, lines);
    }
}
