package kz.university.warehouse.service;

import kz.university.warehouse.dto.MovementRequest;
import kz.university.warehouse.dto.MovementResponse;
import kz.university.warehouse.entity.*;
import kz.university.warehouse.exception.BusinessException;
import kz.university.warehouse.exception.NotFoundException;
import kz.university.warehouse.repository.*;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Қозғалыс құжаттарының бизнес-логикасы.
 * Java деңгейінде құжат құрылымы тексеріледі, ал қалдық жеткіліктілігі мен
 * оның өзгеруін PostgreSQL триггері атомарлы түрде орындайды.
 */
@Service
public class MovementService {

    private final MovementRepository movements;
    private final WarehouseRepository warehouses;
    private final SupplierRepository suppliers;
    private final EmployeeRepository employees;
    private final ProductRepository products;

    public MovementService(MovementRepository movements, WarehouseRepository warehouses,
                           SupplierRepository suppliers, EmployeeRepository employees,
                           ProductRepository products) {
        this.movements = movements;
        this.warehouses = warehouses;
        this.suppliers = suppliers;
        this.employees = employees;
        this.products = products;
    }

    @Transactional(readOnly = true)
    public List<MovementResponse> search(MovementType type, Long warehouseId, LocalDate from, LocalDate to,
                                         String doc, int limit) {
        LocalDateTime f = from == null ? null : from.atStartOfDay();
        LocalDateTime t = to == null ? null : to.plusDays(1).atStartOfDay();
        String d = (doc == null || doc.isBlank()) ? null : doc.trim();
        int size = Math.min(Math.max(limit, 1), 500);
        return movements.search(type, warehouseId, f, t, d, PageRequest.of(0, size)).stream()
                .map(m -> DtoMapper.toDto(m, false)).toList();
    }

    @Transactional(readOnly = true)
    public MovementResponse findById(Long id) {
        return movements.findDetailedById(id).map(m -> DtoMapper.toDto(m, true))
                .orElseThrow(() -> new NotFoundException("Құжат", id));
    }

    @Transactional
    public MovementResponse create(MovementRequest req) {
        validateHeader(req);

        Movement m = new Movement();
        m.setType(req.type());
        m.setMovementDate(LocalDateTime.now());
        m.setWarehouse(warehouses.findById(req.warehouseId())
                .orElseThrow(() -> new NotFoundException("Қойма", req.warehouseId())));
        if (req.targetWarehouseId() != null) {
            m.setTargetWarehouse(warehouses.findById(req.targetWarehouseId())
                    .orElseThrow(() -> new NotFoundException("Қабылдаушы қойма", req.targetWarehouseId())));
        }
        if (req.supplierId() != null) {
            m.setSupplier(suppliers.findById(req.supplierId())
                    .orElseThrow(() -> new NotFoundException("Жеткізуші", req.supplierId())));
        }
        m.setEmployee(employees.findById(req.employeeId())
                .orElseThrow(() -> new NotFoundException("Қызметкер", req.employeeId())));
        m.setNote(req.note());
        m.setDocNumber(req.docNumber() != null ? req.docNumber() : generateDocNumber(req.type()));
        if (movements.existsByDocNumber(m.getDocNumber())) {
            throw new BusinessException("Нөмірі " + m.getDocNumber() + " құжат бұрыннан бар");
        }

        for (MovementRequest.Item it : req.items()) {
            Product p = products.findById(it.productId())
                    .orElseThrow(() -> new NotFoundException("Тауар", it.productId()));
            m.addItem(new MovementItem(p, it.quantity(), it.unitPrice() != null ? it.unitPrice() : p.getPrice()));
        }

        try {
            // flush: INSERT дереу орындалады → триггер қалдықты тексеріп, өзгертеді
            movements.saveAndFlush(m);
        } catch (DataIntegrityViolationException ex) {
            throw new BusinessException(dbMessage(ex));
        }
        return DtoMapper.toDto(m, true);
    }

    /** Құжатты жою (сторно): триггер қалдықты кері қайтарады. */
    @Transactional
    public void delete(Long id) {
        if (!movements.existsById(id)) {
            throw new NotFoundException("Құжат", id);
        }
        try {
            movements.deleteWithReversal(id);
        } catch (DataIntegrityViolationException ex) {
            throw new BusinessException("Құжатты жою мүмкін емес: " + dbMessage(ex));
        }
    }

    /** Құжат тақырыбының бизнес-ережелері (дерекқордағы CHECK шектеулерімен сәйкес). */
    private void validateHeader(MovementRequest req) {
        switch (req.type()) {
            case IN -> {
                if (req.supplierId() == null) throw new BusinessException("Кіріс құжатында жеткізуші міндетті");
                if (req.targetWarehouseId() != null) throw new BusinessException("Кіріс құжатында қабылдаушы қойма болмайды");
            }
            case TRANSFER -> {
                if (req.targetWarehouseId() == null) throw new BusinessException("Ауыстыру үшін қабылдаушы қойма міндетті");
                if (req.targetWarehouseId().equals(req.warehouseId()))
                    throw new BusinessException("Қабылдаушы қойма жіберуші қоймадан өзгеше болуы тиіс");
            }
            case OUT, WRITE_OFF -> {
                if (req.targetWarehouseId() != null) throw new BusinessException("Бұл құжат түрінде қабылдаушы қойма болмайды");
            }
        }
        Set<Long> seen = new HashSet<>();
        for (MovementRequest.Item it : req.items()) {
            if (!seen.add(it.productId())) {
                throw new BusinessException("Тауар (id=" + it.productId() + ") құжатта екі рет көрсетілген");
            }
        }
    }

    private String generateDocNumber(MovementType type) {
        String prefix = switch (type) {
            case IN -> "IN";
            case OUT -> "OUT";
            case TRANSFER -> "TR";
            case WRITE_OFF -> "WO";
        };
        return prefix + "-" + String.format("%06d", movements.nextNumber());
    }

    private static String dbMessage(DataIntegrityViolationException ex) {
        Throwable root = org.springframework.core.NestedExceptionUtils.getMostSpecificCause(ex);
        String msg = root.getMessage() == null ? "Деректер тұтастығы бұзылды" : root.getMessage();
        msg = msg.replaceFirst("^ERROR:\\s*", "");
        int cut = msg.indexOf('\n');
        return cut > 0 ? msg.substring(0, cut).trim() : msg.trim();
    }
}
