package com.parksphere.backend.dtos;

import java.time.LocalDateTime;

public class RoleRequestDTO {
    private Long id;
    private Long userId;
    private String userName;
    private String requestedRole;
    private String companyName;
    private String businessDescription;
    private LocalDateTime requestedAt;
    private String status;

    // Standard constructor, getters, setters
    public RoleRequestDTO(Long id, Long userId, String userName, String requestedRole, String companyName, String businessDescription, LocalDateTime requestedAt, String status) {
        this.id = id;
        this.userId = userId;
        this.userName = userName;
        this.requestedRole = requestedRole;
        this.companyName = companyName;
        this.businessDescription = businessDescription;
        this.requestedAt = requestedAt;
        this.status = status;
    }

    public Long getId() { return id; }
    public Long getUserId() { return userId; }
    public String getUserName() { return userName; }
    public String getRequestedRole() { return requestedRole; }
    public String getCompanyName() { return companyName; }
    public String getBusinessDescription() { return businessDescription; }
    public LocalDateTime getRequestedAt() { return requestedAt; }
    public String getStatus() { return status; }
}
