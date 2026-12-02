package com.parksphere.backend.repository;

import com.parksphere.backend.entity.UserSubscription;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface UserSubscriptionRepository extends JpaRepository<UserSubscription, Long> {
    List<UserSubscription> findByUserId(Long userId);
    List<UserSubscription> findByCompanyId(Long companyId);
    List<UserSubscription> findByUserIdAndCompanyIdAndStatus(Long userId, Long companyId, String status);
}
