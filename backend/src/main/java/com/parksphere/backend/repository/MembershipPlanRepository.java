package com.parksphere.backend.repository;

import com.parksphere.backend.entity.MembershipPlan;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface MembershipPlanRepository extends JpaRepository<MembershipPlan, Long> {
    List<MembershipPlan> findByCompanyId(Long companyId);
    List<MembershipPlan> findByActiveTrue();
}
