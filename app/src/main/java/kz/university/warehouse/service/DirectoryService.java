package kz.university.warehouse.service;

import kz.university.warehouse.dto.EmployeeDto;
import kz.university.warehouse.dto.SupplierDto;
import kz.university.warehouse.dto.WarehouseDto;
import kz.university.warehouse.entity.Supplier;
import kz.university.warehouse.exception.BusinessException;
import kz.university.warehouse.exception.NotFoundException;
import kz.university.warehouse.repository.EmployeeRepository;
import kz.university.warehouse.repository.SupplierRepository;
import kz.university.warehouse.repository.WarehouseRepository;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/** Анықтамалықтар: жеткізушілер, қоймалар, қызметкерлер. */
@Service
public class DirectoryService {

    private final SupplierRepository suppliers;
    private final WarehouseRepository warehouses;
    private final EmployeeRepository employees;

    public DirectoryService(SupplierRepository suppliers, WarehouseRepository warehouses,
                            EmployeeRepository employees) {
        this.suppliers = suppliers;
        this.warehouses = warehouses;
        this.employees = employees;
    }

    // ---- Жеткізушілер ----
    @Transactional(readOnly = true)
    public List<SupplierDto> suppliers() {
        return suppliers.findAll(Sort.by("id")).stream().map(DtoMapper::toDto).toList();
    }

    @Transactional(readOnly = true)
    public SupplierDto supplier(Long id) {
        return DtoMapper.toDto(getSupplier(id));
    }

    @Transactional
    public SupplierDto createSupplier(SupplierDto dto) {
        if (suppliers.existsByBin(dto.bin())) {
            throw new BusinessException("БСН " + dto.bin() + " бойынша жеткізуші бұрыннан бар");
        }
        Supplier s = new Supplier();
        apply(s, dto);
        return DtoMapper.toDto(suppliers.save(s));
    }

    @Transactional
    public SupplierDto updateSupplier(Long id, SupplierDto dto) {
        Supplier s = getSupplier(id);
        apply(s, dto);
        return DtoMapper.toDto(suppliers.saveAndFlush(s));
    }

    @Transactional
    public void deleteSupplier(Long id) {
        suppliers.delete(getSupplier(id));
        suppliers.flush();      // кіріс құжаттары сілтейтін болса — FK қатесі → 409
    }

    private void apply(Supplier s, SupplierDto dto) {
        s.setName(dto.name().trim());
        s.setBin(dto.bin());
        s.setPhone(dto.phone());
        s.setEmail(dto.email());
        s.setAddress(dto.address());
    }

    private Supplier getSupplier(Long id) {
        return suppliers.findById(id).orElseThrow(() -> new NotFoundException("Жеткізуші", id));
    }

    // ---- Қоймалар және қызметкерлер (тек оқу) ----
    @Transactional(readOnly = true)
    public List<WarehouseDto> warehouses() {
        return warehouses.findAll(Sort.by("id")).stream().map(DtoMapper::toDto).toList();
    }

    @Transactional(readOnly = true)
    public WarehouseDto warehouse(Long id) {
        return warehouses.findById(id).map(DtoMapper::toDto)
                .orElseThrow(() -> new NotFoundException("Қойма", id));
    }

    @Transactional(readOnly = true)
    public List<EmployeeDto> employees() {
        return employees.findAllByOrderByIdAsc().stream().map(DtoMapper::toDto).toList();
    }
}
