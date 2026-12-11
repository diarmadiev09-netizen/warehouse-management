package kz.university.warehouse.dto;

import java.time.LocalDate;

public record EmployeeDto(Long id, String fullName, String position, String phone,
                          Long warehouseId, String warehouseName, LocalDate hiredAt) { }
