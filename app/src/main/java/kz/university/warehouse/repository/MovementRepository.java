package kz.university.warehouse.repository;

import kz.university.warehouse.entity.Movement;
import kz.university.warehouse.entity.MovementType;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface MovementRepository extends JpaRepository<Movement, Long> {

    @EntityGraph(attributePaths = {"warehouse", "targetWarehouse", "supplier", "employee", "items", "items.product"})
    Optional<Movement> findDetailedById(Long id);

    @EntityGraph(attributePaths = {"warehouse", "targetWarehouse", "supplier", "employee"})
    @Query("""
            SELECT m FROM Movement m
             WHERE (:type IS NULL OR m.type = :type)
               AND (:warehouseId IS NULL OR m.warehouse.id = :warehouseId OR m.targetWarehouse.id = :warehouseId)
               AND (CAST(:dateFrom AS LocalDateTime) IS NULL OR m.movementDate >= :dateFrom)
               AND (CAST(:dateTo   AS LocalDateTime) IS NULL OR m.movementDate <  :dateTo)
               AND (:doc IS NULL OR LOWER(m.docNumber) LIKE LOWER(CONCAT('%', CAST(:doc AS string), '%')))
             ORDER BY m.movementDate DESC, m.id DESC
            """)
    List<Movement> search(@Param("type") MovementType type,
                          @Param("warehouseId") Long warehouseId,
                          @Param("dateFrom") LocalDateTime dateFrom,
                          @Param("dateTo") LocalDateTime dateTo,
                          @Param("doc") String doc,
                          Pageable pageable);

    /** Келесі құжат нөмірі үшін тізбектің ағымдағы мәні. */
    @Query(value = "SELECT COALESCE(MAX(movement_id), 0) + 1 FROM movements", nativeQuery = true)
    Long nextNumber();

    boolean existsByDocNumber(String docNumber);

    /**
     * Құжатты SQL арқылы жою: BEFORE DELETE триггері (сторно) қалдықты кері қайтарады,
     * ал жолдар ON DELETE CASCADE арқылы жойылады.
     */
    @Modifying
    @Query(value = "DELETE FROM movements WHERE movement_id = :id", nativeQuery = true)
    int deleteWithReversal(@Param("id") Long id);
}
