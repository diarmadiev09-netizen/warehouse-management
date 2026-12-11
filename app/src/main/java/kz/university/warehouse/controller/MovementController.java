package kz.university.warehouse.controller;

import jakarta.validation.Valid;
import kz.university.warehouse.dto.MovementRequest;
import kz.university.warehouse.dto.MovementResponse;
import kz.university.warehouse.entity.MovementType;
import kz.university.warehouse.service.MovementService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.time.LocalDate;
import java.util.List;

/** Тауар қозғалысы құжаттары: /api/movements */
@RestController
@RequestMapping("/api/movements")
public class MovementController {

    private final MovementService service;

    public MovementController(MovementService service) {
        this.service = service;
    }

    /** GET /api/movements?type=OUT&warehouseId=1&from=2026-11-01&to=2026-11-30&doc=OUT&limit=50 */
    @GetMapping
    public List<MovementResponse> list(@RequestParam(required = false) MovementType type,
                                       @RequestParam(required = false) Long warehouseId,
                                       @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
                                       @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
                                       @RequestParam(required = false) String doc,
                                       @RequestParam(defaultValue = "100") int limit) {
        return service.search(type, warehouseId, from, to, doc, limit);
    }

    @GetMapping("/{id}")
    public MovementResponse get(@PathVariable Long id) {
        return service.findById(id);
    }

    @PostMapping
    public ResponseEntity<MovementResponse> create(@Valid @RequestBody MovementRequest request) {
        MovementResponse created = service.create(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .location(ServletUriComponentsBuilder.fromCurrentRequest().path("/{id}")
                        .buildAndExpand(created.id()).toUri())
                .body(created);
    }

    /** Құжатты жою (сторно) — тек ADMIN. */
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable Long id) {
        service.delete(id);
    }
}
