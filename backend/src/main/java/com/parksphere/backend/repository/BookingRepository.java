package com.parksphere.backend.repository;

import com.parksphere.backend.entity.Booking;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface BookingRepository extends JpaRepository<Booking, Long> {
    List<Booking> findByCompanyIdOrderByIdDesc(Long companyId);
    List<Booking> findByCustomerIdOrderByIdDesc(Long customerId);
    List<Booking> findAllByOrderByIdDesc();
    List<Booking> findByCompanyIdAndRefundStatus(Long companyId, String refundStatus);
    List<Booking> findByCompanyIdAndStatus(Long companyId, String status);
}
