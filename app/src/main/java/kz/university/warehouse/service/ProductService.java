package kz.university.warehouse.service;

import kz.university.warehouse.dto.ProductRequest;
import kz.university.warehouse.dto.ProductResponse;
import kz.university.warehouse.entity.Category;
import kz.university.warehouse.entity.Product;
import kz.university.warehouse.entity.Supplier;
import kz.university.warehouse.exception.BusinessException;
import kz.university.warehouse.exception.NotFoundException;
import kz.university.warehouse.repository.CategoryRepository;
import kz.university.warehouse.repository.ProductRepository;
import kz.university.warehouse.repository.SupplierRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashSet;
import java.util.List;

/** Тауарлармен жұмыс істеудің бизнес-логикасы. */
@Service
public class ProductService {

    private final ProductRepository products;
    private final CategoryRepository categories;
    private final SupplierRepository suppliers;

    /** Тәуелділіктер конструктор арқылы енгізіледі (Dependency Injection). */
    public ProductService(ProductRepository products, CategoryRepository categories, SupplierRepository suppliers) {
        this.products = products;
        this.categories = categories;
        this.suppliers = suppliers;
    }

    @Transactional(readOnly = true)
    public List<ProductResponse> findAll(String search, Long categoryId, Boolean active) {
        String q = (search == null || search.isBlank()) ? null : search.trim();
        return products.search(q, categoryId, active).stream()
                .map(p -> DtoMapper.toDto(p, products.totalStock(p.getId())))
                .toList();
    }

    @Transactional(readOnly = true)
    public ProductResponse findById(Long id) {
        Product p = products.findWithDetailsById(id).orElseThrow(() -> new NotFoundException("Тауар", id));
        return DtoMapper.toDto(p, products.totalStock(id));
    }

    @Transactional
    public ProductResponse create(ProductRequest req) {
        if (products.existsBySku(req.sku())) {
            throw new BusinessException("Артикулы " + req.sku() + " тауар бұрыннан бар");
        }
        Product p = new Product();
        apply(p, req);
        Product saved = products.saveAndFlush(p);
        return DtoMapper.toDto(saved, 0);
    }

    @Transactional
    public ProductResponse update(Long id, ProductRequest req) {
        Product p = products.findWithDetailsById(id).orElseThrow(() -> new NotFoundException("Тауар", id));
        if (products.existsBySkuAndIdNot(req.sku(), id)) {
            throw new BusinessException("Артикулы " + req.sku() + " басқа тауарға тиесілі");
        }
        apply(p, req);
        products.saveAndFlush(p);
        return findById(id);
    }

    /** Қозғалысы бар тауарды жоюға болмайды — оны белсенді емес ету ұсынылады. */
    @Transactional
    public void delete(Long id) {
        if (!products.existsById(id)) {
            throw new NotFoundException("Тауар", id);
        }
        if (products.hasMovements(id)) {
            throw new BusinessException("Тауар бойынша қозғалыстар бар, оны жоюға болмайды. Белсенді емес етіңіз (active=false).");
        }
        products.deleteById(id);
    }

    private void apply(Product p, ProductRequest req) {
        Category category = categories.findById(req.categoryId())
                .orElseThrow(() -> new NotFoundException("Санат", req.categoryId()));
        p.setSku(req.sku());
        p.setName(req.name().trim());
        p.setCategory(category);
        p.setUnit(req.unit());
        p.setPrice(req.price());
        p.setMinStock(req.minStock());
        p.setActive(req.active() == null || req.active());
        if (req.supplierIds() != null) {
            List<Supplier> found = suppliers.findAllById(req.supplierIds());
            if (found.size() != new HashSet<>(req.supplierIds()).size()) {
                throw new NotFoundException("Жеткізуші", req.supplierIds());
            }
            p.setSuppliers(new HashSet<>(found));
        }
    }
}
