package kz.university.warehouse.controller;

import kz.university.warehouse.dto.ReportDtos.*;
import kz.university.warehouse.dto.StockResponse;
import kz.university.warehouse.service.ReportService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;

/** Қалдықтар мен есептер: /api/stock, /api/reports/** */
@RestController
@RequestMapping("/api")
public class ReportController {

    private final ReportService service;

    public ReportController(ReportService service) {
        this.service = service;
    }

    /** GET /api/stock?warehouseId=1&status=АЗ&search=EL */
    @GetMapping("/stock")
    public List<StockResponse> stock(@RequestParam(required = false) Long warehouseId,
                                     @RequestParam(required = false) String status,
                                     @RequestParam(required = false) String search) {
        return service.stock(warehouseId, status, search);
    }

    @GetMapping("/reports/warehouses")
    public List<WarehouseSummary> warehouses() { return service.warehouseSummary(); }

    @GetMapping("/reports/low-stock")
    public List<LowStock> lowStock(@RequestParam(required = false) Long warehouseId) {
        return service.lowStock(warehouseId);
    }

    @GetMapping("/reports/turnover")
    public List<Turnover> turnover(@RequestParam(defaultValue = "10") int limit) { return service.turnover(limit); }

    @GetMapping("/reports/monthly-sales")
    public List<MonthlySales> monthly() { return service.monthlySales(); }

    /** Тауардың белгілі күнгі қалдығы: GET /api/reports/balance/1?date=2026-06-30&warehouseId=1 */
    @GetMapping("/reports/balance/{productId}")
    public Balance balance(@PathVariable Long productId,
                           @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
                           @RequestParam(required = false) Long warehouseId) {
        return service.balance(productId, date, warehouseId);
    }
}
