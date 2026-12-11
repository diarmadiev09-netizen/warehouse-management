package kz.university.warehouse.controller;

import jakarta.validation.Valid;
import kz.university.warehouse.dto.EmployeeDto;
import kz.university.warehouse.dto.StockResponse;
import kz.university.warehouse.dto.SupplierDto;
import kz.university.warehouse.dto.WarehouseDto;
import kz.university.warehouse.service.DirectoryService;
import kz.university.warehouse.service.ReportService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** Анықтамалықтар: /api/suppliers, /api/warehouses, /api/employees */
@RestController
@RequestMapping("/api")
public class DirectoryController {

    private final DirectoryService directory;
    private final ReportService reports;

    public DirectoryController(DirectoryService directory, ReportService reports) {
        this.directory = directory;
        this.reports = reports;
    }

    // ---- Жеткізушілер ----
    @GetMapping("/suppliers")
    public List<SupplierDto> suppliers() { return directory.suppliers(); }

    @GetMapping("/suppliers/{id}")
    public SupplierDto supplier(@PathVariable Long id) { return directory.supplier(id); }

    @PostMapping("/suppliers")
    @ResponseStatus(HttpStatus.CREATED)
    public SupplierDto createSupplier(@Valid @RequestBody SupplierDto dto) { return directory.createSupplier(dto); }

    @PutMapping("/suppliers/{id}")
    public SupplierDto updateSupplier(@PathVariable Long id, @Valid @RequestBody SupplierDto dto) {
        return directory.updateSupplier(id, dto);
    }

    @DeleteMapping("/suppliers/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteSupplier(@PathVariable Long id) { directory.deleteSupplier(id); }

    // ---- Қоймалар ----
    @GetMapping("/warehouses")
    public List<WarehouseDto> warehouses() { return directory.warehouses(); }

    @GetMapping("/warehouses/{id}")
    public WarehouseDto warehouse(@PathVariable Long id) { return directory.warehouse(id); }

    /** Қойма қалдықтары: GET /api/warehouses/1/stock */
    @GetMapping("/warehouses/{id}/stock")
    public List<StockResponse> warehouseStock(@PathVariable Long id) {
        directory.warehouse(id);                       // жоқ болса — 404
        return reports.stock(id, null, null);
    }

    // ---- Қызметкерлер ----
    @GetMapping("/employees")
    public List<EmployeeDto> employees() { return directory.employees(); }
}
