package com.parksphere.backend.repository;

import com.parksphere.backend.entity.ParkingSlot;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import jakarta.persistence.LockModeType;
import java.util.List;

public interface ParkingSlotRepository extends JpaRepository<ParkingSlot, Long> {
    List<ParkingSlot> findByCompanyId(Long companyId);
    List<ParkingSlot> findByLocationId(Long locationId);
    List<ParkingSlot> findByCompanyIdAndVehicleType(Long companyId, String vehicleType);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    ParkingSlot findWithLockById(Long id);
    List<ParkingSlot> findByCompanyIdAndStatus(Long companyId, String status);
    List<ParkingSlot> findByVehicleTypeAndStatus(String vehicleType, String status);
    List<ParkingSlot> findByCompanyIdAndVehicleTypeAndStatus(Long companyId, String vehicleType, String status);
    List<ParkingSlot> findByStatus(String status);}
