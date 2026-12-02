package com.parksphere.backend.controller;

import com.parksphere.backend.dtos.RoleRequestDTO;
import com.parksphere.backend.entity.User;
import com.parksphere.backend.service.RoleRequestService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/role-requests")
public class RoleRequestController {

    @Autowired
    private RoleRequestService roleRequestService;

    @PostMapping
    @PreAuthorize("hasRole('CUSTOMER')")
    public ResponseEntity<RoleRequestDTO> createRequest(@RequestBody Map<String, String> body) {
        User user = (User) SecurityContextHolder.getContext().getAuthentication().getPrincipal();
        return ResponseEntity.ok(roleRequestService.createRequest(
            user, body.get("requestedRole"), body.get("companyName"), body.get("businessDescription")));
    }

    @GetMapping("/pending")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<List<RoleRequestDTO>> getPendingRequests() {
        return ResponseEntity.ok(roleRequestService.getPendingRequests());
    }

    @PostMapping("/{id}/process")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<String> processRequest(
            @PathVariable Long id,
            @RequestBody Map<String, String> body) {

        User admin = (User) SecurityContextHolder.getContext().getAuthentication().getPrincipal();
        roleRequestService.processRequest(id, body.get("status"), admin.getId(), body.get("reason"));
        return ResponseEntity.ok("Request processed successfully");
    }
}
