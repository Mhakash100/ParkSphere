package com.parksphere.backend.repository;

import com.parksphere.backend.entity.RoleRequest;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface RoleRequestRepository extends JpaRepository<RoleRequest, Long> {
    List<RoleRequest> findByUserId(Long userId);
    List<RoleRequest> findByStatus(String status);
    Optional<RoleRequest> findTopByUserIdAndStatusOrderByRequestedAtDesc(Long userId, String status);
}
