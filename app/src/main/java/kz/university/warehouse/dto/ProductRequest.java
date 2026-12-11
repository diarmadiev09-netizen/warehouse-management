package kz.university.warehouse.dto;

import jakarta.validation.constraints.*;

import java.math.BigDecimal;
import java.util.List;

/** Тауарды қосу/өзгертуге арналған кіріс DTO (Bean Validation ережелерімен). */
public record ProductRequest(

        @NotBlank(message = "Артикул міндетті")
        @Pattern(regexp = "^[A-Z]{2,4}-[0-9]{3,6}$", message = "Артикул форматы: 2-4 бас әріп, сызықша, 3-6 цифр (мыс. EL-1001)")
        String sku,

        @NotBlank(message = "Атауы міндетті")
        @Size(min = 2, max = 150, message = "Атауы 2-150 таңба болуы тиіс")
        String name,

        @NotNull(message = "Санат міндетті")
        @Positive(message = "Санат идентификаторы оң сан болуы тиіс")
        Long categoryId,

        @NotBlank(message = "Өлшем бірлігі міндетті")
        @Pattern(regexp = "^(дана|кг|л|м|қорап)$", message = "Өлшем бірлігі: дана, кг, л, м, қорап")
        String unit,

        @NotNull(message = "Бағасы міндетті")
        @DecimalMin(value = "0.00", message = "Баға теріс болмауы тиіс")
        @DecimalMax(value = "9999999999.99", message = "Баға тым үлкен")
        @Digits(integer = 10, fraction = 2, message = "Бағада ең көбі 2 ондық таңба")
        BigDecimal price,

        @NotNull(message = "Минималды қалдық міндетті")
        @Min(value = 0, message = "Минималды қалдық 0-ден кем болмауы тиіс")
        @Max(value = 100000, message = "Минималды қалдық 100000-нан аспауы тиіс")
        Integer minStock,

        Boolean active,

        List<@Positive Long> supplierIds
) { }
