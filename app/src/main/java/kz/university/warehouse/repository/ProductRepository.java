package kz.university.warehouse.repository;

import kz.university.warehouse.entity.Product;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ProductRepository extends JpaRepository<Product, Long> {

    boolean existsBySku(String sku);

    boolean existsBySkuAndIdNot(String sku, Long id);

    @EntityGraph(attributePaths = {"category", "suppliers"})
    Optional<Product> findWithDetailsById(Long id);

    /** Атауы/артикулы бойынша іздеу + санат пен белсенділік сүзгісі (JPQL). */
    @EntityGraph(attributePaths = {"category", "suppliers"})
    @Query("""
            SELECT DISTINCT p FROM Product p
             WHERE (:search IS NULL
                    OR LOWER(p.name) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%'))
                    OR LOWER(p.sku)  LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
               AND (:categoryId IS NULL OR p.category.id = :categoryId)
               AND (:active IS NULL OR p.active = :active)
             ORDER BY p.sku
            """)
    List<Product> search(@Param("search") String search,
                         @Param("categoryId") Long categoryId,
                         @Param("active") Boolean active);

    /** Тауардың барлық қоймалардағы жалпы қалдығы. */
    @Query(value = "SELECT COALESCE(SUM(quantity), 0) FROM stock WHERE product_id = :id", nativeQuery = true)
    Integer totalStock(@Param("id") Long id);

    @Query(value = "SELECT EXISTS (SELECT 1 FROM movement_items WHERE product_id = :id)", nativeQuery = true)
    boolean hasMovements(@Param("id") Long id);
}
