package kz.university.warehouse.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;

import java.io.Serializable;
import java.util.Objects;

/** stock кестесінің құрама бастапқы кілті (warehouse_id, product_id). */
@Embeddable
public class StockId implements Serializable {

    @Column(name = "warehouse_id")
    private Long warehouseId;

    @Column(name = "product_id")
    private Long productId;

    public StockId() { }

    public StockId(Long warehouseId, Long productId) {
        this.warehouseId = warehouseId;
        this.productId = productId;
    }

    public Long getWarehouseId() { return warehouseId; }
    public Long getProductId() { return productId; }

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (!(o instanceof StockId other)) return false;
        return Objects.equals(warehouseId, other.warehouseId) && Objects.equals(productId, other.productId);
    }

    @Override
    public int hashCode() { return Objects.hash(warehouseId, productId); }
}
