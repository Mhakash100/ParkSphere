package com.parksphere.backend.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "parking_slots")
public class ParkingSlot {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "company_id", nullable = false)
    private Long companyId;

    @Column(name = "location_id")
    private Long locationId;

    @Column(name = "slot_number", nullable = false)
    private String slotNumber;

    private String floor = "Ground";

    @Column(name = "vehicle_type")
    private String vehicleType = "CAR";

    @Column(name = "hourly_rate", nullable = false)
    private BigDecimal hourlyRate = new BigDecimal("120.00");

    @Column(name = "per_minute_rate", nullable = false)
    private BigDecimal perMinuteRate = new BigDecimal("2.0000");

    @Column(name = "overtime_multiplier", nullable = false)
    private Double overtimeMultiplier = 1.5;

    @Column(nullable = false)
    private Boolean occupied = false;

    @Column(nullable = false)
    private String status = "AVAILABLE";

    @Column(name = "current_vehicle_number")
    private String currentVehicleNumber;

    @Column(name = "entry_time")
    private LocalDateTime entryTime;

    @Column(name = "expected_exit_time")
    private LocalDateTime expectedExitTime;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getCompanyId() { return companyId; }
    public void setCompanyId(Long companyId) { this.companyId = companyId; }
    public Long getLocationId() { return locationId; }
    public void setLocationId(Long locationId) { this.locationId = locationId; }
    public String getSlotNumber() { return slotNumber; }
    public void setSlotNumber(String slotNumber) { this.slotNumber = slotNumber; }
    public String getFloor() { return floor; }
    public void setFloor(String floor) { this.floor = floor; }
    public String getVehicleType() { return vehicleType; }
    public void setVehicleType(String vehicleType) { this.vehicleType = vehicleType; }
    public BigDecimal getHourlyRate() { return hourlyRate; }
    public void setHourlyRate(BigDecimal hourlyRate) { this.hourlyRate = hourlyRate; }
    public BigDecimal getPerMinuteRate() { return perMinuteRate; }
    public void setPerMinuteRate(BigDecimal perMinuteRate) { this.perMinuteRate = perMinuteRate; }
    public Double getOvertimeMultiplier() { return overtimeMultiplier; }
    public void setOvertimeMultiplier(Double overtimeMultiplier) { this.overtimeMultiplier = overtimeMultiplier; }
    public Boolean getOccupied() { return occupied; }
    public void setOccupied(Boolean occupied) { this.occupied = occupied; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getCurrentVehicleNumber() { return currentVehicleNumber; }
    public void setCurrentVehicleNumber(String currentVehicleNumber) { this.currentVehicleNumber = currentVehicleNumber; }
    public LocalDateTime getEntryTime() { return entryTime; }
    public void setEntryTime(LocalDateTime entryTime) { this.entryTime = entryTime; }
    public LocalDateTime getExpectedExitTime() { return expectedExitTime; }
    public void setExpectedExitTime(LocalDateTime expectedExitTime) { this.expectedExitTime = expectedExitTime; }
}
