package kz.university.warehouse.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Санат DTO-сы (кіріс және шығыс). */
public record CategoryDto(
        Long id,
        @NotBlank(message = "Санат атауы міндетті")
        @Size(min = 2, max = 100, message = "Санат атауы 2-100 таңба")
        String name,
        @Size(max = 500, message = "Сипаттама 500 таңбадан аспауы тиіс")
        String description,
        Integer productsCount
) { }
