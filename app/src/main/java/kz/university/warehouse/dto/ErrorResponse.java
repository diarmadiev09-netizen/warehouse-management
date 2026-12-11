package kz.university.warehouse.dto;

import java.time.LocalDateTime;
import java.util.Map;

/** Барлық қателер үшін бірыңғай JSON жауап. */
public record ErrorResponse(LocalDateTime timestamp, int status, String error, String message,
                            String path, Map<String, String> fieldErrors) { }
