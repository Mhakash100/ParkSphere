package com.parksphere.backend.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "companies")
public class Company {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private String name;

    @Column(name = "contact_person", nullable = false)
    private String contactPerson;

    @Column(nullable = false, unique = true)
    private String email;

    @Column(nullable = false)
    private String phone;

    @Column(nullable = false)
    private String address;

    @Column(name = "total_spaces", nullable = false)
    private Integer totalSpaces = 0;

    @Column(name = "car_spaces", nullable = false)
    private Integer carSpaces = 0;

    @Column(name = "motorcycle_spaces", nullable = false)
    private Integer motorcycleSpaces = 0;

    @Column(name = "suv_spaces", nullable = false)
    private Integer suvSpaces = 0;

    @Column(name = "van_spaces", nullable = false)
    private Integer vanSpaces = 0;

    @Column(name = "other_spaces", nullable = false)
    private Integer otherSpaces = 0;

    @Column(nullable = false)
    private String status = "PENDING";

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getContactPerson() { return contactPerson; }
    public void setContactPerson(String contactPerson) { this.contactPerson = contactPerson; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }
    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }
    public Integer getTotalSpaces() { return totalSpaces; }
    public void setTotalSpaces(Integer totalSpaces) { this.totalSpaces = totalSpaces; }
    public Integer getCarSpaces() { return carSpaces; }
    public void setCarSpaces(Integer carSpaces) { this.carSpaces = carSpaces; }
    public Integer getMotorcycleSpaces() { return motorcycleSpaces; }
    public void setMotorcycleSpaces(Integer motorcycleSpaces) { this.motorcycleSpaces = motorcycleSpaces; }
    public Integer getSuvSpaces() { return suvSpaces; }
    public void setSuvSpaces(Integer suvSpaces) { this.suvSpaces = suvSpaces; }
    public Integer getVanSpaces() { return vanSpaces; }
    public void setVanSpaces(Integer vanSpaces) { this.vanSpaces = vanSpaces; }
    public Integer getOtherSpaces() { return otherSpaces; }
    public void setOtherSpaces(Integer otherSpaces) { this.otherSpaces = otherSpaces; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
