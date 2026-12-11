package kz.university.warehouse.repository;

import kz.university.warehouse.entity.Employee;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface EmployeeRepository extends JpaRepository<Employee, Long> {

    @EntityGraph(attributePaths = "warehouse")
    List<Employee> findAllByOrderByIdAsc();
}
