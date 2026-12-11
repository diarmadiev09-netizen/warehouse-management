package kz.university.warehouse.service;

import kz.university.warehouse.dto.CategoryDto;
import kz.university.warehouse.entity.Category;
import kz.university.warehouse.exception.BusinessException;
import kz.university.warehouse.exception.NotFoundException;
import kz.university.warehouse.repository.CategoryRepository;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class CategoryService {

    private final CategoryRepository categories;

    public CategoryService(CategoryRepository categories) {
        this.categories = categories;
    }

    @Transactional(readOnly = true)
    public List<CategoryDto> findAll() {
        return categories.findAll(Sort.by("id")).stream().map(DtoMapper::toDto).toList();
    }

    @Transactional(readOnly = true)
    public CategoryDto findById(Long id) {
        return DtoMapper.toDto(get(id));
    }

    @Transactional
    public CategoryDto create(CategoryDto dto) {
        if (categories.existsByNameIgnoreCase(dto.name().trim())) {
            throw new BusinessException("«" + dto.name() + "» санаты бұрыннан бар");
        }
        return DtoMapper.toDto(categories.save(new Category(dto.name().trim(), dto.description())));
    }

    @Transactional
    public CategoryDto update(Long id, CategoryDto dto) {
        Category c = get(id);
        c.setName(dto.name().trim());
        c.setDescription(dto.description());
        return DtoMapper.toDto(categories.saveAndFlush(c));
    }

    @Transactional
    public void delete(Long id) {
        Category c = get(id);
        if (!c.getProducts().isEmpty()) {
            throw new BusinessException("Санатта " + c.getProducts().size() + " тауар бар, оны жоюға болмайды");
        }
        categories.delete(c);
    }

    private Category get(Long id) {
        return categories.findById(id).orElseThrow(() -> new NotFoundException("Санат", id));
    }
}
