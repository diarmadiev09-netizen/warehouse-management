package kz.university.warehouse.service;

import kz.university.warehouse.dto.ReportDtos.*;
import kz.university.warehouse.dto.StockResponse;
import kz.university.warehouse.exception.NotFoundException;
import kz.university.warehouse.repository.ProductRepository;
import kz.university.warehouse.repository.ReportRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;

/** Қалдықтар, есептер және аудит. */
@Service
public class ReportService {

    private static final Set<String> STATUSES = Set.of("ҚАЛЫПТЫ", "АЗ", "ТАУСЫЛДЫ");

    private final ReportRepository reports;
    private final ProductRepository products;

    public ReportService(ReportRepository reports, ProductRepository products) {
        this.reports = reports;
        this.products = products;
    }

    public List<StockResponse> stock(Long warehouseId, String status, String search) {
        if (status != null && !status.isBlank() && !STATUSES.contains(status)) {
            throw new IllegalArgumentException("status");
        }
        return reports.stock(warehouseId, status, search);
    }

    public List<WarehouseSummary> warehouseSummary() { return reports.warehouseSummary(); }

    public List<LowStock> lowStock(Long warehouseId) { return reports.lowStock(warehouseId); }

    public List<Turnover> turnover(int limit) { return reports.turnover(Math.min(Math.max(limit, 1), 100)); }

    public List<MonthlySales> monthlySales() { return reports.monthlySales(); }

    public Balance balance(Long productId, LocalDate onDate, Long warehouseId) {
        if (!products.existsById(productId)) {
            throw new NotFoundException("Тауар", productId);
        }
        LocalDateTime at = (onDate == null ? LocalDate.now() : onDate).atTime(23, 59, 59);
        return new Balance(productId, warehouseId, at, reports.productBalance(productId, at, warehouseId));
    }

    public List<AuditEntry> audit(int limit) { return reports.audit(Math.min(Math.max(limit, 1), 500)); }

    @Transactional
    public void refresh() { reports.refreshReports(); }

    public SystemInfo info() {
        return new SystemInfo("Қоймадағы тауар қозғалысын есепке алу жүйесі", "1.0.0",
                reports.count("products"), reports.count("warehouses"),
                reports.count("suppliers"), reports.count("movements"));
    }
}
