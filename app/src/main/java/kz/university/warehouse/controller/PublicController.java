package kz.university.warehouse.controller;

import kz.university.warehouse.dto.ReportDtos.SystemInfo;
import kz.university.warehouse.service.ReportService;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

/** Ашық endpoint және ағымдағы пайдаланушы туралы ақпарат. */
@RestController
public class PublicController {

    private final ReportService service;

    public PublicController(ReportService service) {
        this.service = service;
    }

    /** Аутентификациясыз қолжетімді: GET /api/public/info */
    @GetMapping("/api/public/info")
    public SystemInfo info() {
        return service.info();
    }

    /** Кіру тексерісі (UI логин үшін): GET /api/auth/me */
    @GetMapping("/api/auth/me")
    public Map<String, Object> me(Authentication auth) {
        return Map.of("username", auth.getName(),
                "roles", auth.getAuthorities().stream().map(GrantedAuthority::getAuthority).toList());
    }
}
