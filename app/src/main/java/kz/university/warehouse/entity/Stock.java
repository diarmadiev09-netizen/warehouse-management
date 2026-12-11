package kz.university.warehouse.entity;

import jakarta.persistence.*;
import org.hibernate.annotations.Immutable;

import java.time.LocalDateTime;

/**
 * Ағымдағы қалдық. Тек оқуға арналған ({@code @Immutable}):
 * мәндерді тек дерекқор триггері өзгертеді.
 */
@Entity
@Immutable
@Table(name = "stock")
public class Stock {

    @EmbeddedId
    private StockId id;

    @MapsId("warehouseId")
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "warehouse_id")
    private Warehouse warehouse;

    @MapsId("productId")
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "product_id")
    private Product product;

    private Integer quantity;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    public StockId getId() { return id; }
    public Warehouse getWarehouse() { return warehouse; }
    public Product getProduct() { return product; }
    public Integer getQuantity() { return quantity; }
    public LocalDateTime getUpdatedAt() { return updatedAt; }
}
