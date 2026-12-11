package kz.university.warehouse.controller;

import kz.university.warehouse.dto.ReportDtos.AuditEntry;
import kz.university.warehouse.service.ReportService;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/** Тек ADMIN рөліне арналған: /api/admin/** */
@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private final ReportService service;

    public AdminController(ReportService service) {
        this.service = service;
    }

    @GetMapping("/audit")
    public List<AuditEntry> audit(@RequestParam(defaultValue = "50") int limit) {
        return service.audit(limit);
    }

    /** Материалданған көріністі жаңарту (sp_refresh_reports процедурасы). */
    @PostMapping("/refresh-reports")
    public Map<String, String> refresh() {
        service.refresh();
        return Map.of("status", "OK", "message", "mv_product_turnover жаңартылды");
    }
}
