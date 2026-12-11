package kz.university.warehouse.entity;

import jakarta.persistence.*;

import java.time.LocalDate;

/** Қойма қызметкері. Қызметкер — қойма: Many-to-One. */
@Entity
@Table(name = "employees")
public class Employee {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "employee_id")
    private Long id;

    @Column(name = "full_name", nullable = false, length = 150)
    private String fullName;

    @Column(nullable = false, length = 80)
    private String position;

    private String phone;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "warehouse_id", nullable = false)
    private Warehouse warehouse;

    @Column(name = "hired_at", nullable = false)
    private LocalDate hiredAt;

    public Long getId() { return id; }
    public String getFullName() { return fullName; }
    public String getPosition() { return position; }
    public String getPhone() { return phone; }
    public Warehouse getWarehouse() { return warehouse; }
    public LocalDate getHiredAt() { return hiredAt; }
}
