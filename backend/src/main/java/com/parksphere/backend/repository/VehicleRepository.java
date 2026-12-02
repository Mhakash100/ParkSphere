package com.parksphere.backend.repository;

import com.parksphere.backend.entity.Vehicle;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface VehicleRepository extends JpaRepository<Vehicle, Long> {
    List<Vehicle> findByUserId(Long userId);
    boolean existsByUserIdAndPlateNumber(Long userId, String plateNumber);}
