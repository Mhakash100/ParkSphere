package com.parksphere.backend.controller;

import com.parksphere.backend.entity.*;
import com.parksphere.backend.repository.*;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;
import java.util.List;
import java.time.LocalDateTime;
import java.math.BigDecimal;

@RestController
@RequestMapping("/api/manager")
public class ManagerController {
    private final ParkingSlotRepository slotRepository;
    private final BookingRepository bookingRepository;
    private final UserRepository userRepository;
    private final PaymentTransactionRepository paymentRepository;

    public ManagerController(ParkingSlotRepository slotRepository,
                             BookingRepository bookingRepository,
                             UserRepository userRepository,
                             PaymentTransactionRepository paymentRepository) {
        this.slotRepository = slotRepository;
        this.bookingRepository = bookingRepository;
        this.userRepository = userRepository;
        this.paymentRepository = paymentRepository;
    }

    @GetMapping("/dashboard")
    public Map<String, Object> getDashboard(@AuthenticationPrincipal User currentUser) {
        Long companyId = currentUser.getCompanyId();
        List<ParkingSlot> slots = companyId != null ? slotRepository.findByCompanyId(companyId) : slotRepository.findAll();
        List<Booking> bookings = companyId != null ? bookingRepository.findByCompanyIdOrderByIdDesc(companyId) : bookingRepository.findAllByOrderByIdDesc();
        List<User> customers = userRepository.findByRole("CUSTOMER");
        List<PaymentTransaction> transactions = companyId != null ? paymentRepository.findByCompanyIdOrderByIdDesc(companyId) : paymentRepository.findAllByOrderByIdDesc();

        Map<String, Object> res = new LinkedHashMap<>();
        res.put("slots", slots);
        res.put("bookings", bookings);
        res.put("customers", customers);
        res.put("transactions", transactions);
        res.putAll(DashboardMetrics.occupancy(slots));
        res.put("revenueSummary", DashboardMetrics.revenue(transactions));
        res.put("bookingSummary", DashboardMetrics.bookings(bookings));
        BigDecimal overtimeTotal = bookings.stream().map(b -> b.getOvertimeCharge() == null ? BigDecimal.ZERO : b.getOvertimeCharge()).reduce(BigDecimal.ZERO, BigDecimal::add);
        res.put("totalOvertimeCharges", overtimeTotal);
        return res;
    }

    @PutMapping("/users/{id}/approve")
    public ResponseEntity<?> approveCustomer(@PathVariable Long id) {
        User target = userRepository.findById(id).orElseThrow();
        if (!"CUSTOMER".equalsIgnoreCase(target.getRole())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Managers can only approve Customer accounts"));
        }
        target.setStatus("APPROVED");
        target.setActive(true);
        userRepository.save(target);
        return ResponseEntity.ok(Map.of("message", "Customer approved successfully"));
    }

    @DeleteMapping("/users/{id}")
    public ResponseEntity<?> removeCustomer(@PathVariable Long id) {
        User target = userRepository.findById(id).orElseThrow();
        if (!"CUSTOMER".equalsIgnoreCase(target.getRole())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Managers can only remove Customer accounts"));
        }
        userRepository.deleteById(id);
        return ResponseEntity.ok(Map.of("message", "Customer removed successfully"));
    }

    @PutMapping("/bookings/{id}/force-checkout")
    public ResponseEntity<?> forceCheckout(@AuthenticationPrincipal User currentUser, @PathVariable Long id) {
        Booking booking = bookingRepository.findById(id).orElseThrow();
        if (currentUser.getCompanyId() != null && !booking.getCompanyId().equals(currentUser.getCompanyId())) {
            return ResponseEntity.badRequest().body(Map.of("message", "You can only manage bookings for your company"));
        }
        if (!List.of("ACTIVE", "OVERDUE").contains(booking.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Cannot force checkout booking with status: " + booking.getStatus()));
        }

        java.time.LocalDateTime now = java.time.LocalDateTime.now();
        booking.setExitTime(now);
        booking.setStatus("COMPLETED");
        bookingRepository.save(booking);

        ParkingSlot slot = slotRepository.findWithLockById(booking.getSlotId());
        slot.setOccupied(false);
        slot.setStatus("AVAILABLE");
        slot.setCurrentVehicleNumber(null);
        slot.setEntryTime(null);
        slot.setExpectedExitTime(null);
        slotRepository.save(slot);

        return ResponseEntity.ok(Map.of("message", "Force checkout completed", "booking", booking));
    }

    @PutMapping("/bookings/{id}/mark-no-show")
    public ResponseEntity<?> markNoShow(@AuthenticationPrincipal User currentUser, @PathVariable Long id) {
        Booking booking = bookingRepository.findById(id).orElseThrow();
        if (currentUser.getCompanyId() != null && !booking.getCompanyId().equals(currentUser.getCompanyId())) {
            return ResponseEntity.badRequest().body(Map.of("message", "You can only manage bookings for your company"));
        }
        if (!"PRE_BOOKED".equalsIgnoreCase(booking.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Only pre-booked reservations can be marked as no-show"));
        }

        booking.setStatus("NO_SHOW");
        bookingRepository.save(booking);

        ParkingSlot slot = slotRepository.findWithLockById(booking.getSlotId());
        slot.setOccupied(false);
        slot.setStatus("AVAILABLE");
        slot.setCurrentVehicleNumber(null);
        slot.setEntryTime(null);
        slot.setExpectedExitTime(null);
        slotRepository.save(slot);

        return ResponseEntity.ok(Map.of("message", "Booking marked as no-show", "booking", booking));
    }}
