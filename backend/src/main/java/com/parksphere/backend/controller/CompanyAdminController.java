package com.parksphere.backend.controller;

import com.parksphere.backend.entity.*;
import com.parksphere.backend.repository.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;
import java.util.List;
import java.time.LocalDateTime;

@RestController
@RequestMapping("/api/company-admin")
public class CompanyAdminController {
    private final CompanyRepository companyRepository;
    private final ParkingLocationRepository locationRepository;
    private final ParkingSlotRepository slotRepository;
    private final UserRepository userRepository;
    private final BookingRepository bookingRepository;
    private final PaymentTransactionRepository paymentRepository;
    private final MembershipPlanRepository planRepository;
    private final UserSubscriptionRepository subscriptionRepository;
    private final PasswordEncoder passwordEncoder;

    public CompanyAdminController(CompanyRepository companyRepository,
                                  ParkingLocationRepository locationRepository,
                                  ParkingSlotRepository slotRepository,
                                  UserRepository userRepository,
                                  BookingRepository bookingRepository,
                                  PaymentTransactionRepository paymentRepository,
                                  MembershipPlanRepository planRepository,
                                  UserSubscriptionRepository subscriptionRepository,
                                  PasswordEncoder passwordEncoder) {
        this.companyRepository = companyRepository;
        this.locationRepository = locationRepository;
        this.slotRepository = slotRepository;
        this.userRepository = userRepository;
        this.bookingRepository = bookingRepository;
        this.paymentRepository = paymentRepository;
        this.planRepository = planRepository;
        this.subscriptionRepository = subscriptionRepository;
        this.passwordEncoder = passwordEncoder;
    }

    private String safeString(Object val) {
        return val instanceof String ? (String) val : null;
    }

    private Long safeLong(Object val) {
        if (val == null) return null;
        try { return Long.valueOf(val.toString()); } catch (Exception e) { return null; }
    }

    private Integer safeInt(Object val) {
        if (val == null) return null;
        try { return Integer.parseInt(val.toString()); } catch (Exception e) { return null; }
    }

    private Double safeDouble(Object val) {
        if (val == null) return null;
        try { return Double.parseDouble(val.toString()); } catch (Exception e) { return null; }
    }

    private Long requireCompanyId(User currentUser) {
        if (currentUser == null || !"COMPANY_ADMIN".equalsIgnoreCase(currentUser.getRole())) {
            return null;
        }
        return currentUser.getCompanyId();
    }

    private ResponseEntity<?> forbidden(String message) {
        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", message));
    }

    private ResponseEntity<?> notFound(String message) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", message));
    }

    private boolean locationBelongsToCompany(Long locationId, Long companyId) {
        if (locationId == null || companyId == null) return false;
        return locationRepository.findById(locationId)
                .map(loc -> companyId.equals(loc.getCompanyId()))
                .orElse(false);
    }

    private boolean slotBelongsToCompany(ParkingSlot slot, Long companyId) {
        if (slot == null || companyId == null || !companyId.equals(slot.getCompanyId())) {
            return false;
        }
        return slot.getLocationId() == null || locationBelongsToCompany(slot.getLocationId(), companyId);
    }

    @GetMapping("/dashboard")
    public ResponseEntity<?> getDashboard(@AuthenticationPrincipal User currentUser) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        Company company = companyRepository.findById(companyId).orElse(null);
        if (company == null) {
            return notFound("Company not found");
        }
        List<ParkingLocation> locations = locationRepository.findByCompanyId(companyId);
        List<ParkingSlot> slots = slotRepository.findByCompanyId(companyId);
        List<User> companyStaff = userRepository.findByCompanyId(companyId);
        List<Booking> bookings = bookingRepository.findByCompanyIdOrderByIdDesc(companyId);
        List<PaymentTransaction> transactions = paymentRepository.findByCompanyIdOrderByIdDesc(companyId);
        List<MembershipPlan> plans = planRepository.findByCompanyId(companyId);

        Set<Long> companyCustomerIds = new LinkedHashSet<>();
        for (Booking b : bookings) {
            if (b.getCustomerId() != null) {
                companyCustomerIds.add(b.getCustomerId());
            }
        }
        for (UserSubscription sub : subscriptionRepository.findByCompanyId(companyId)) {
            if (sub.getUserId() != null) {
                companyCustomerIds.add(sub.getUserId());
            }
        }
        List<User> customers = companyCustomerIds.isEmpty()
                ? List.of()
                : userRepository.findAllById(companyCustomerIds).stream()
                        .filter(u -> "CUSTOMER".equalsIgnoreCase(u.getRole()))
                        .toList();

        BigDecimal grossIncome = BigDecimal.ZERO;
        BigDecimal platformFee1Percent = BigDecimal.ZERO;
        for (PaymentTransaction tx : transactions) {
            if ("VERIFIED".equalsIgnoreCase(tx.getStatus()) || "REFUNDED".equalsIgnoreCase(tx.getStatus())) {
                BigDecimal amt = tx.getFinalAmount() != null ? tx.getFinalAmount() : BigDecimal.ZERO;
                BigDecimal comm = tx.getPlatformCommission() != null
                        ? tx.getPlatformCommission()
                        : amt.multiply(new BigDecimal("0.01")).setScale(2, RoundingMode.HALF_UP);
                grossIncome = grossIncome.add(amt);
                platformFee1Percent = platformFee1Percent.add(comm);
            }
        }

        Map<String, Object> res = new LinkedHashMap<>();
        res.put("company", company);
        res.put("locations", locations);
        res.put("slots", slots);
        res.put("staff", companyStaff);
        res.put("customers", customers);
        res.put("bookings", bookings);
        res.put("transactions", transactions);
        res.put("plans", plans);
        res.put("grossIncome", grossIncome);
        res.put("platformFee1Percent", platformFee1Percent);
        res.put("netIncome", grossIncome.subtract(platformFee1Percent));
        res.putAll(DashboardMetrics.occupancy(slots));
        res.put("revenueSummary", DashboardMetrics.revenue(transactions));
        res.put("bookingSummary", DashboardMetrics.bookings(bookings));
        BigDecimal overtimeTotal = bookings.stream().map(b -> b.getOvertimeCharge() == null ? BigDecimal.ZERO : b.getOvertimeCharge()).reduce(BigDecimal.ZERO, BigDecimal::add);
        res.put("totalOvertimeCharges", overtimeTotal);
        return ResponseEntity.ok(res);
    }

    @PostMapping("/users")
    public ResponseEntity<?> addManagerOrUser(@AuthenticationPrincipal User currentUser, @RequestBody Map<String, Object> body) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        String rawRole = safeString(body.get("role"));
        String role = rawRole == null ? null : rawRole.trim().toUpperCase();
        if (role == null || !List.of("MANAGER", "WORKER").contains(role)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company Admin can only add MANAGER or WORKER accounts"));
        }
        String name = safeString(body.get("name"));
        String email = safeString(body.get("email"));
        String phone = safeString(body.get("phone"));
        String password = safeString(body.get("password"));
        if (name == null || name.isBlank() || email == null || email.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Name and email are required"));
        }
        if (password == null || password.length() < 8 || password.matches("\\d+")) {
            return ResponseEntity.badRequest().body(Map.of("message", "Password must be at least 8 characters and cannot contain only numbers"));
        }

        if (userRepository.existsByEmail(email)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Email already exists"));
        }

        Long locationId = null;
        if (body.get("locationId") != null && !body.get("locationId").toString().isBlank()) {
            locationId = safeLong(body.get("locationId"));
            if (locationId == null) {
                return ResponseEntity.badRequest().body(Map.of("message", "Invalid locationId"));
            }
            ParkingLocation location = locationRepository.findById(locationId).orElse(null);
            if (location == null) {
                return notFound("Parking location not found");
            }
            if (!companyId.equals(location.getCompanyId())) {
                return forbidden("Access denied: location belongs to another company");
            }
        }

        User user = new User();
        user.setName(name);
        user.setEmail(email);
        user.setPhone(phone);
        user.setPassword(passwordEncoder.encode(password));
        user.setRole(role);
        user.setStatus("APPROVED");
        user.setActive(true);
        user.setCompanyId(companyId);
        if (locationId != null) {
            user.setLocationId(locationId);
        }
        userRepository.save(user);
        return ResponseEntity.ok(Map.of("message", role + " added successfully", "user", user));
    }

    @PutMapping("/users/{id}/approve")
    public ResponseEntity<?> approveUser(@AuthenticationPrincipal User currentUser, @PathVariable Long id) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        User user = userRepository.findById(id).orElse(null);
        if (user == null) {
            return notFound("User not found");
        }
        if (user.getRole() == null || !List.of("MANAGER", "WORKER").contains(user.getRole().toUpperCase())) {
            return forbidden("Company Admins can only approve MANAGER or WORKER accounts");
        }
        if (!companyId.equals(user.getCompanyId())) {
            return forbidden("Access denied: user belongs to another company");
        }
        user.setStatus("APPROVED");
        user.setActive(true);
        userRepository.save(user);
        return ResponseEntity.ok(Map.of("message", user.getRole() + " approved"));
    }

    @DeleteMapping("/users/{id}")
    public ResponseEntity<?> removeUser(@AuthenticationPrincipal User currentUser, @PathVariable Long id) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        User target = userRepository.findById(id).orElse(null);
        if (target == null) {
            return notFound("User not found");
        }
        if (target.getRole() == null || !List.of("MANAGER", "WORKER").contains(target.getRole().toUpperCase())) {
            return forbidden("Company Admins can only deactivate MANAGER or WORKER accounts");
        }
        if (!companyId.equals(target.getCompanyId())) {
            return forbidden("Access denied: user belongs to another company");
        }
        target.setActive(false);
        target.setStatus("REMOVED");
        userRepository.save(target);
        return ResponseEntity.ok(Map.of("message", target.getRole() + " deactivated successfully"));
    }

    @PutMapping("/pricing")
    public ResponseEntity<?> updatePerMinutePricing(@AuthenticationPrincipal User currentUser, @RequestBody Map<String, Object> body) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        String perMinRateStr = safeString(body.get("perMinuteRate"));
        if (perMinRateStr == null || perMinRateStr.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "perMinuteRate is required"));
        }
        BigDecimal perMinRate;
        try {
            perMinRate = new BigDecimal(perMinRateStr);
        } catch (NumberFormatException e) {
            return ResponseEntity.badRequest().body(Map.of("message", "Invalid perMinuteRate"));
        }
        if (perMinRate.compareTo(BigDecimal.ZERO) <= 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "perMinuteRate must be positive"));
        }
        Double overtimeMult = safeDouble(body.get("overtimeMultiplier")) != null
                ? safeDouble(body.get("overtimeMultiplier"))
                : 1.5;

        if (body.get("slotId") != null) {
            Long slotId = safeLong(body.get("slotId"));
            if (slotId == null) {
                return ResponseEntity.badRequest().body(Map.of("message", "Invalid slotId"));
            }
            ParkingSlot slot = slotRepository.findById(slotId).orElse(null);
            if (slot == null) {
                return notFound("Parking slot not found");
            }
            if (!slotBelongsToCompany(slot, companyId)) {
                return forbidden("Access denied: parking slot belongs to another company");
            }
            slot.setPerMinuteRate(perMinRate);
            slot.setHourlyRate(perMinRate.multiply(BigDecimal.valueOf(60)));
            slot.setOvertimeMultiplier(overtimeMult);
            slotRepository.save(slot);
            return ResponseEntity.ok(Map.of("message", "Slot per-minute price updated to ৳" + perMinRate + "/min"));
        }

        String vehicleType = safeString(body.get("vehicleType"));
        if (vehicleType == null || vehicleType.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "vehicleType or slotId is required"));
        }
        List<ParkingSlot> slots = slotRepository.findByCompanyIdAndVehicleType(companyId, vehicleType).stream()
                .filter(s -> slotBelongsToCompany(s, companyId))
                .toList();
        for (ParkingSlot s : slots) {
            s.setPerMinuteRate(perMinRate);
            s.setHourlyRate(perMinRate.multiply(BigDecimal.valueOf(60)));
            s.setOvertimeMultiplier(overtimeMult);
            slotRepository.save(s);
        }
        return ResponseEntity.ok(Map.of("message", "Updated " + slots.size() + " " + vehicleType + " slots to ৳" + perMinRate + "/min"));
    }

    @PostMapping("/slots")
    public ResponseEntity<?> addSlots(@AuthenticationPrincipal User currentUser, @RequestBody Map<String, Object> body) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        Company company = companyRepository.findById(companyId).orElse(null);
        if (company == null) {
            return notFound("Company not found");
        }
        String vehicleType = safeString(body.get("vehicleType"));
        Integer count = safeInt(body.get("count"));
        String perMinRateStr = safeString(body.get("perMinuteRate"));
        if (vehicleType == null || vehicleType.isBlank() || count == null || count <= 0 || perMinRateStr == null || perMinRateStr.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Valid vehicleType, count, and perMinuteRate are required"));
        }
        BigDecimal perMinRate;
        try {
            perMinRate = new BigDecimal(perMinRateStr);
        } catch (NumberFormatException e) {
            return ResponseEntity.badRequest().body(Map.of("message", "Invalid perMinuteRate"));
        }
        Double overtimeMult = safeDouble(body.get("overtimeMultiplier")) != null ? safeDouble(body.get("overtimeMultiplier")) : 1.5;
        String floor = body.getOrDefault("floor", "Ground").toString();

        Long locId;
        if (body.get("locationId") != null && !body.get("locationId").toString().isBlank()) {
            Long requestedLocId = safeLong(body.get("locationId"));
            if (requestedLocId == null) {
                return ResponseEntity.badRequest().body(Map.of("message", "Invalid locationId"));
            }
            ParkingLocation location = locationRepository.findById(requestedLocId).orElse(null);
            if (location == null) {
                return notFound("Parking location not found");
            }
            if (!companyId.equals(location.getCompanyId())) {
                return forbidden("Access denied: location belongs to another company");
            }
            locId = location.getId();
        } else {
            List<ParkingLocation> locs = locationRepository.findByCompanyId(companyId);
            if (locs.isEmpty()) {
                return ResponseEntity.badRequest().body(Map.of("message", "No parking location configured for this company"));
            }
            locId = locs.get(0).getId();
        }

        int existing = slotRepository.findByCompanyIdAndVehicleType(companyId, vehicleType).size();
        String prefix = vehicleType.substring(0, 1);
        for (int i = 1; i <= count; i++) {
            ParkingSlot s = new ParkingSlot();
            s.setCompanyId(companyId);
            s.setLocationId(locId);
            s.setSlotNumber(String.format("%s-%03d", prefix, existing + i));
            s.setFloor(floor);
            s.setVehicleType(vehicleType);
            s.setPerMinuteRate(perMinRate);
            s.setHourlyRate(perMinRate.multiply(BigDecimal.valueOf(60)));
            s.setOvertimeMultiplier(overtimeMult);
            s.setOccupied(false);
            s.setStatus("AVAILABLE");
            slotRepository.save(s);
        }

        switch (vehicleType) {
            case "CAR" -> company.setCarSpaces(company.getCarSpaces() + count);
            case "MOTORCYCLE" -> company.setMotorcycleSpaces(company.getMotorcycleSpaces() + count);
            case "SUV" -> company.setSuvSpaces(company.getSuvSpaces() + count);
            case "VAN" -> company.setVanSpaces(company.getVanSpaces() + count);
            default -> company.setOtherSpaces(company.getOtherSpaces() + count);
        }
        company.setTotalSpaces(company.getTotalSpaces() + count);
        companyRepository.save(company);

        return ResponseEntity.ok(Map.of("message", count + " " + vehicleType + " slots added at ৳" + perMinRate + "/min"));
    }

    @PostMapping("/plans")
    public ResponseEntity<?> createPlan(@AuthenticationPrincipal User currentUser, @RequestBody Map<String, Object> body) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        String name = safeString(body.get("name"));
        String priceStr = safeString(body.get("price"));
        Integer durationDays = safeInt(body.get("durationDays"));
        Double discountPercent = safeDouble(body.get("discountPercent"));
        if (name == null || name.isBlank() || priceStr == null || priceStr.isBlank() || durationDays == null || durationDays <= 0 || discountPercent == null) {
            return ResponseEntity.badRequest().body(Map.of("message", "Valid plan name, price, durationDays, and discountPercent are required"));
        }
        MembershipPlan plan = new MembershipPlan();
        plan.setCompanyId(companyId);
        plan.setName(name);
        plan.setPrice(new BigDecimal(priceStr));
        plan.setDurationDays(durationDays);
        plan.setDiscountPercent(discountPercent);
        plan.setBenefitsCsv(body.getOrDefault("benefitsCsv", "Discounted Parking|Priority Access").toString());
        plan.setActive(true);
        planRepository.save(plan);
        return ResponseEntity.ok(Map.of("message", "Membership plan created", "plan", plan));
    }

    @GetMapping("/bookings")
    public ResponseEntity<?> getCompanyBookings(@AuthenticationPrincipal User currentUser) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        List<Booking> bookings = bookingRepository.findByCompanyIdOrderByIdDesc(companyId);
        return ResponseEntity.ok(Map.of("bookings", bookings));
    }

    @GetMapping("/bookings/overdue")
    public ResponseEntity<?> getOverdueBookings(@AuthenticationPrincipal User currentUser) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }

        List<Booking> overdueBookings = bookingRepository.findByCompanyIdAndStatus(companyId, "OVERDUE");
        return ResponseEntity.ok(Map.of("overdueBookings", overdueBookings));
    }

    @PutMapping("/bookings/{id}/force-checkout")
    public ResponseEntity<?> forceCheckout(@AuthenticationPrincipal User currentUser, @PathVariable Long id) {
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        Booking booking = bookingRepository.findById(id).orElse(null);
        if (booking == null) {
            return notFound("Booking not found");
        }
        if (!companyId.equals(booking.getCompanyId())) {
            return forbidden("You can only manage bookings for your company");
        }
        if (!List.of("ACTIVE", "OVERDUE").contains(booking.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Cannot force checkout booking with status: " + booking.getStatus()));
        }

        ParkingSlot slot = slotRepository.findWithLockById(booking.getSlotId());
        if (slot == null) {
            return notFound("Parking slot not found");
        }
        if (!slotBelongsToCompany(slot, companyId)) {
            return forbidden("Access denied: slot belongs to another company");
        }

        LocalDateTime now = LocalDateTime.now();
        booking.setExitTime(now);
        booking.setStatus("COMPLETED");
        bookingRepository.save(booking);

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
        Long companyId = requireCompanyId(currentUser);
        if (companyId == null) {
            return forbidden("Company Admin access with assigned company is required");
        }
        Booking booking = bookingRepository.findById(id).orElse(null);
        if (booking == null) {
            return notFound("Booking not found");
        }
        if (!companyId.equals(booking.getCompanyId())) {
            return forbidden("You can only manage bookings for your company");
        }
        if (!"PRE_BOOKED".equalsIgnoreCase(booking.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Only pre-booked reservations can be marked as no-show"));
        }

        ParkingSlot slot = slotRepository.findWithLockById(booking.getSlotId());
        if (slot == null) {
            return notFound("Parking slot not found");
        }
        if (!slotBelongsToCompany(slot, companyId)) {
            return forbidden("Access denied: slot belongs to another company");
        }

        booking.setStatus("NO_SHOW");
        bookingRepository.save(booking);

        slot.setOccupied(false);
        slot.setStatus("AVAILABLE");
        slot.setCurrentVehicleNumber(null);
        slot.setEntryTime(null);
        slot.setExpectedExitTime(null);
        slotRepository.save(slot);

        return ResponseEntity.ok(Map.of("message", "Booking marked as no-show", "booking", booking));
    }
}