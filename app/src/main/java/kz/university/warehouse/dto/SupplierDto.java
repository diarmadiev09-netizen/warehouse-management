package kz.university.warehouse.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** Жеткізуші DTO-сы (кіріс және шығыс). */
public record SupplierDto(
        Long id,
        @NotBlank(message = "Атауы міндетті")
        @Size(max = 150, message = "Атауы 150 таңбадан аспауы тиіс")
        String name,
        @NotBlank(message = "БСН міндетті")
        @Pattern(regexp = "^[0-9]{12}$", message = "БСН 12 цифрдан тұруы тиіс")
        String bin,
        @Pattern(regexp = "^\\+?[0-9]{10,15}$", message = "Телефон форматы: +77011234567")
        String phone,
        @Email(message = "Email форматы қате")
        String email,
        @Size(max = 255)
        String address
) { }
