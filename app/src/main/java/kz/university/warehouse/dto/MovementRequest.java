package kz.university.warehouse.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import kz.university.warehouse.entity.MovementType;

import java.math.BigDecimal;
import java.util.List;

/** Қозғалыс құжатын тіркеу сұранысы. */
public record MovementRequest(

        @Pattern(regexp = "^[A-Z]{2,3}-[0-9A-Z]{1,12}$", message = "Құжат нөмірі форматы: OUT-000123")
        String docNumber,                  // бос болса — сервер өзі береді

        @NotNull(message = "Құжат түрі міндетті (IN, OUT, TRANSFER, WRITE_OFF)")
        MovementType type,

        @NotNull(message = "Қойма міндетті")
        Long warehouseId,

        Long targetWarehouseId,

        Long supplierId,

        @NotNull(message = "Қызметкер міндетті")
        Long employeeId,

        @Size(max = 255, message = "Ескертпе 255 таңбадан аспауы тиіс")
        String note,

        @NotEmpty(message = "Құжатта кемінде бір жол болуы тиіс")
        @Size(max = 100, message = "Бір құжатта 100-ден көп жол болмайды")
        List<@Valid Item> items
) {
    public record Item(
            @NotNull(message = "Тауар міндетті")
            Long productId,

            @NotNull(message = "Саны міндетті")
            @Min(value = 1, message = "Саны кемінде 1")
            @Max(value = 100000, message = "Саны 100000-нан аспауы тиіс")
            Integer quantity,

            @DecimalMin(value = "0.00", message = "Баға теріс болмауы тиіс")
            BigDecimal unitPrice            // бос болса — тауардың ағымдағы бағасы
    ) { }
}
