package kz.university.warehouse.entity;

import jakarta.persistence.*;

import java.util.HashSet;
import java.util.Set;

/** Жеткізуші. Тауар — жеткізуші: Many-to-Many (product_suppliers). */
@Entity
@Table(name = "suppliers")
public class Supplier {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "supplier_id")
    private Long id;

    @Column(nullable = false, length = 150)
    private String name;

    /** Бизнес-сәйкестендіру нөмірі (12 цифр). */
    @Column(nullable = false, unique = true, length = 12)
    private String bin;

    private String phone;
    private String email;
    private String address;

    @ManyToMany(mappedBy = "suppliers")
    private Set<Product> products = new HashSet<>();

    public Long getId() { return id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getBin() { return bin; }
    public void setBin(String bin) { this.bin = bin; }
    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }
    public Set<Product> getProducts() { return products; }
}
