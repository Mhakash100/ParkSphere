package com.parksphere.backend.repository;

import com.parksphere.backend.entity.Company;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface CompanyRepository extends JpaRepository<Company, Long> {
    List<Company> findByStatus(String status);
    boolean existsByEmail(String email);
    boolean existsByName(String name);
}
