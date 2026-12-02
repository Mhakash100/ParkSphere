package com.parksphere.backend.repository;

import com.parksphere.backend.entity.PaymentTransaction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface PaymentTransactionRepository extends JpaRepository<PaymentTransaction, Long> {
    List<PaymentTransaction> findByCompanyIdOrderByIdDesc(Long companyId);
    List<PaymentTransaction> findByUserIdOrderByIdDesc(Long userId);
    List<PaymentTransaction> findAllByOrderByIdDesc();
}
