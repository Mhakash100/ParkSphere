package com.parksphere.backend.service;

import com.parksphere.backend.dtos.RoleRequestDTO;
import com.parksphere.backend.entity.RoleRequest;
import com.parksphere.backend.entity.User;
import com.parksphere.backend.repository.RoleRequestRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

@Service
public class RoleRequestService {

    @Autowired
    private RoleRequestRepository roleRequestRepository;

    @Transactional
    public RoleRequestDTO createRequest(User user, String requestedRole, String companyName, String businessDescription) {
        if (!"COMPANY_ADMIN".equals(requestedRole)) {
            throw new IllegalArgumentException("Only COMPANY_ADMIN role can be requested.");
        }
        if (companyName == null || companyName.trim().isEmpty()) {
            throw new IllegalArgumentException("Company name is required.");
        }
        if (businessDescription == null || businessDescription.trim().length() < 10 || businessDescription.length() > 500) {
            throw new IllegalArgumentException("Business description must be between 10 and 500 characters.");
        }

        boolean exists = roleRequestRepository.findByUserId(user.getId()).stream()
                .anyMatch(r -> "PENDING".equals(r.getStatus()) && "COMPANY_ADMIN".equals(r.getRequestedRole()));
        if (exists) {
            throw new IllegalStateException("A pending COMPANY_ADMIN request already exists for this user.");
        }

        RoleRequest request = new RoleRequest();
        request.setUser(user);
        request.setRequestedRole(requestedRole);
        request.setCompanyName(companyName);
        request.setBusinessDescription(businessDescription);
        request.setStatus("PENDING");
        request.setRequestedAt(LocalDateTime.now());

        RoleRequest saved = roleRequestRepository.save(request);
        return mapToDTO(saved);
    }

    public List<RoleRequestDTO> getPendingRequests() {
        return roleRequestRepository.findByStatus("PENDING").stream()
                .map(this::mapToDTO)
                .collect(Collectors.toList());
    }

    @Transactional
    public void processRequest(Long requestId, String status, Long adminId, String reason) {
        if (!"APPROVED".equals(status) && !"REJECTED".equals(status)) {
            throw new IllegalArgumentException("Invalid status. Allowed: APPROVED, REJECTED.");
        }

        RoleRequest request = roleRequestRepository.findById(requestId)
                .orElseThrow(() -> new RuntimeException("Request not found"));

        if (!"PENDING".equals(request.getStatus())) {
            throw new IllegalStateException("Request has already been processed");
        }

        request.setStatus(status);
        request.setReviewedBy(adminId);
        request.setReviewedAt(LocalDateTime.now());
        if ("REJECTED".equals(status)) {
            request.setRejectionReason(reason);
        }

        roleRequestRepository.save(request);
    }

    private RoleRequestDTO mapToDTO(RoleRequest req) {
        return new RoleRequestDTO(req.getId(), req.getUser().getId(), req.getUser().getName(),
                                  req.getRequestedRole(), req.getCompanyName(),
                                  req.getBusinessDescription(), req.getRequestedAt(), req.getStatus());
    }
}
