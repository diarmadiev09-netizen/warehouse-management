package kz.university.warehouse.dto;

import java.math.BigDecimal;

public record WarehouseDto(Long id, String name, String city, String address, BigDecimal capacityM3) { }
