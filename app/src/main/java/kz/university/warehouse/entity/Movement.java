package kz.university.warehouse.entity;

import jakarta.persistence.*;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Тауар қозғалысы құжаты (тақырыбы).
 * Құжат — жолдар: One-to-Many; құжат — қойма/жеткізуші/қызметкер: Many-to-One.
 * Қалдықты Java коды емес, PostgreSQL триггері (trg_movement_items_apply) өзгертеді.
 */
@Entity
@Table(name = "movements")
public class Movement {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "movement_id")
    private Long id;

    @Column(name = "doc_number", nullable = false, unique = true, length = 20)
    private String docNumber;

    @Enumerated(EnumType.STRING)
    @Column(name = "movement_type", nullable = false, length = 10)
    private MovementType type;

    @Column(name = "movement_date", nullable = false)
    private LocalDateTime movementDate;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "warehouse_id", nullable = false)
    private Warehouse warehouse;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "target_warehouse_id")
    private Warehouse targetWarehouse;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "supplier_id")
    private Supplier supplier;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "employee_id", nullable = false)
    private Employee employee;

    private String note;

    /** Жолдар құжатпен бірге сақталады (PERSIST). Жою — тек SQL арқылы (сторно триггері). */
    @OneToMany(mappedBy = "movement", cascade = CascadeType.PERSIST)
    @OrderBy("id")
    private List<MovementItem> items = new ArrayList<>();

    public void addItem(MovementItem item) {
        item.setMovement(this);
        items.add(item);
    }

    public Long getId() { return id; }
    public String getDocNumber() { return docNumber; }
    public void setDocNumber(String docNumber) { this.docNumber = docNumber; }
    public MovementType getType() { return type; }
    public void setType(MovementType type) { this.type = type; }
    public LocalDateTime getMovementDate() { return movementDate; }
    public void setMovementDate(LocalDateTime movementDate) { this.movementDate = movementDate; }
    public Warehouse getWarehouse() { return warehouse; }
    public void setWarehouse(Warehouse warehouse) { this.warehouse = warehouse; }
    public Warehouse getTargetWarehouse() { return targetWarehouse; }
    public void setTargetWarehouse(Warehouse targetWarehouse) { this.targetWarehouse = targetWarehouse; }
    public Supplier getSupplier() { return supplier; }
    public void setSupplier(Supplier supplier) { this.supplier = supplier; }
    public Employee getEmployee() { return employee; }
    public void setEmployee(Employee employee) { this.employee = employee; }
    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
    public List<MovementItem> getItems() { return items; }
}
