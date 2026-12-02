package com.parksphere.backend.controller;

import com.parksphere.backend.entity.*;
import com.parksphere.backend.repository.*;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;

@RestController
@RequestMapping("/api/super-admin")
public class SuperAdminController {
    private final CompanyRepository companyRepository;
    private final UserRepository userRepository;
    private final BookingRepository bookingRepository;
    private final PaymentTransactionRepository paymentRepository;
    private final ParkingLocationRepository locationRepository;
    private final ParkingSlotRepository slotRepository;
    private final PasswordEncoder passwordEncoder;

    public SuperAdminController(CompanyRepository companyRepository,
                                UserRepository userRepository,
                                BookingRepository bookingRepository,
                                PaymentTransactionRepository paymentRepository,
                                ParkingLocationRepository locationRepository,
                                ParkingSlotRepository slotRepository,
                                PasswordEncoder passwordEncoder) {
        this.companyRepository = companyRepository;
        this.userRepository = userRepository;
        this.bookingRepository = bookingRepository;
        this.paymentRepository = paymentRepository;
        this.locationRepository = locationRepository;
        this.slotRepository = slotRepository;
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
    }    @GetMapping("/dashboard")
    public Map<String, Object> getDashboard() {
        List<Company> companies = companyRepository.findAll();
        List<User> users = userRepository.findAll();
        List<Booking> bookings = bookingRepository.findAllByOrderByIdDesc();
        List<PaymentTransaction> transactions = paymentRepository.findAllByOrderByIdDesc();

        BigDecimal totalGrossRevenue = BigDecimal.ZERO;
        BigDecimal totalPlatformCommission = BigDecimal.ZERO;

        Map<Long, BigDecimal> companyGrossMap = new HashMap<>();
        Map<Long, BigDecimal> companyCommMap = new HashMap<>();

        for (PaymentTransaction tx : transactions) {
            if ("VERIFIED".equalsIgnoreCase(tx.getStatus()) || "REFUNDED".equalsIgnoreCase(tx.getStatus())) {
                BigDecimal amt = tx.getFinalAmount() != null ? tx.getFinalAmount() : BigDecimal.ZERO;
                BigDecimal comm = tx.getPlatformCommission() != null && tx.getPlatformCommission().compareTo(BigDecimal.ZERO) != 0
                        ? tx.getPlatformCommission()
                        : amt.multiply(new BigDecimal("0.01")).setScale(2, RoundingMode.HALF_UP);

                totalGrossRevenue = totalGrossRevenue.add(amt);
                totalPlatformCommission = totalPlatformCommission.add(comm);

                if (tx.getCompanyId() != null) {
                    companyGrossMap.merge(tx.getCompanyId(), amt, BigDecimal::add);
                    companyCommMap.merge(tx.getCompanyId(), comm, BigDecimal::add);
                }
            }
        }

        List<Map<String, Object>> companyRevenueBreakdown = new ArrayList<>();
        for (Company c : companies) {
            BigDecimal gross = companyGrossMap.getOrDefault(c.getId(), BigDecimal.ZERO);
            BigDecimal comm = companyCommMap.getOrDefault(c.getId(), BigDecimal.ZERO);
            BigDecimal net = gross.subtract(comm);
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("companyId", c.getId());
            row.put("companyName", c.getName());
            row.put("status", c.getStatus());
            row.put("totalSpaces", c.getTotalSpaces());
            row.put("carSpaces", c.getCarSpaces());
            row.put("motorcycleSpaces", c.getMotorcycleSpaces());
            row.put("suvSpaces", c.getSuvSpaces());
            row.put("vanSpaces", c.getVanSpaces());
            row.put("otherSpaces", c.getOtherSpaces());
            row.put("grossIncome", gross);
            row.put("platformCommission1Percent", comm);
            row.put("companyNetIncome", net);
            companyRevenueBreakdown.add(row);
        }

        Map<String, Object> res = new LinkedHashMap<>();
        res.put("totalCompanies", companies.size());
        res.put("totalUsers", users.size());
        res.put("totalBookings", bookings.size());
        res.put("totalGrossRevenue", totalGrossRevenue);
        res.put("totalPlatformCommission", totalPlatformCommission);
        res.put("companyRevenueBreakdown", companyRevenueBreakdown);
        res.put("companies", companies);
        res.put("users", users);
        res.put("bookings", bookings);
        res.put("transactions", transactions);
        List<ParkingSlot> allSlots = slotRepository.findAll();
        res.putAll(DashboardMetrics.occupancy(allSlots));
        res.put("revenueSummary", DashboardMetrics.revenue(transactions));
        return res;
    }

    @PostMapping("/companies")
    public ResponseEntity<?> createCompany(@RequestBody Map<String, Object> body) {
        String name = safeString(body.get("name"));
        String contactPerson = safeString(body.get("contactPerson"));
        String email = safeString(body.get("email"));
        String phone = safeString(body.get("phone"));
        String address = safeString(body.get("address"));
        String adminPassword = safeString(body.get("adminPassword"));
        if (adminPassword.length() < 8 || adminPassword.matches("\\d+")) {
            return ResponseEntity.badRequest().body(Map.of("message", "Admin password must be at least 8 characters and cannot contain only numbers"));
        }
        String city = body.get("city") == null ? "" : body.get("city").toString().trim();
        if (city.isBlank() || address == null || address.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company location and address are required"));
        }

        if (companyRepository.existsByName(name) || companyRepository.existsByEmail(email)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company name or email already exists"));
        }

        int carSpaces = parseInt(body.get("carSpaces"), 0);
        int bikeSpaces = parseInt(body.get("motorcycleSpaces"), 0);
        int suvSpaces = parseInt(body.get("suvSpaces"), 0);
        int vanSpaces = parseInt(body.get("vanSpaces"), 0);
        int otherSpaces = parseInt(body.get("otherSpaces"), 0);
        int totalSpaces = carSpaces + bikeSpaces + suvSpaces + vanSpaces + otherSpaces;

        Company c = new Company();
        c.setName(name);
        c.setContactPerson(contactPerson);
        c.setEmail(email);
        c.setPhone(phone);
        c.setAddress(address);
        c.setCarSpaces(carSpaces);
        c.setMotorcycleSpaces(bikeSpaces);
        c.setSuvSpaces(suvSpaces);
        c.setVanSpaces(vanSpaces);
        c.setOtherSpaces(otherSpaces);
        c.setTotalSpaces(totalSpaces);
        c.setStatus("APPROVED");
        c = companyRepository.save(c);

        ParkingLocation loc = new ParkingLocation();
        loc.setCompanyId(c.getId());
        loc.setName(name + " - Central Garage");
        loc.setAddress(address);
        loc.setCity(city);
        loc.setContactNumber(phone);
        loc = locationRepository.save(loc);

        generateSlots(c.getId(), loc.getId(), "CAR", "C", carSpaces, parseDouble(body.get("carPerMinRate"), 2.0));
        generateSlots(c.getId(), loc.getId(), "MOTORCYCLE", "M", bikeSpaces, parseDouble(body.get("motorcyclePerMinRate"), 1.0));
        generateSlots(c.getId(), loc.getId(), "SUV", "S", suvSpaces, parseDouble(body.get("suvPerMinRate"), 3.0));
        generateSlots(c.getId(), loc.getId(), "VAN", "V", vanSpaces, parseDouble(body.get("vanPerMinRate"), 3.5));
        generateSlots(c.getId(), loc.getId(), "OTHER", "O", otherSpaces, parseDouble(body.get("otherPerMinRate"), 2.5));

        if (!userRepository.existsByEmail(email)) {
            User admin = new User();
            admin.setName(contactPerson);
            admin.setEmail(email);
            admin.setPhone(phone);
            admin.setPassword(passwordEncoder.encode(adminPassword));
            admin.setRole("COMPANY_ADMIN");
            admin.setStatus("APPROVED");
            admin.setActive(true);
            admin.setCompanyId(c.getId());
            userRepository.save(admin);
        }

        return ResponseEntity.ok(Map.of("message", "Company created with " + totalSpaces + " categorized spaces", "company", c));
    }

    @PutMapping("/companies/{id}/approve")
    public ResponseEntity<?> approveCompany(@PathVariable Long id) {
        Company c = companyRepository.findById(id).orElse(null);
        if (c == null) {
            return ResponseEntity.status(404).body(Map.of("message", "Company not found"));
        }
        if (!"PENDING".equalsIgnoreCase(c.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company cannot be approved: only PENDING companies are eligible for approval."));
        }
        c.setStatus("APPROVED");
        companyRepository.save(c);
        userRepository.findByCompanyId(id).forEach(u -> {
            if ("COMPANY_ADMIN".equals(u.getRole())) {
                u.setStatus("APPROVED");
                u.setActive(true);
                userRepository.save(u);
            }
        });
        return ResponseEntity.ok(Map.of("message", "Company and Company Admin approved"));
    }

    @PutMapping("/companies/{id}/reject")
    public ResponseEntity<?> rejectCompany(@PathVariable Long id) {
        Company c = companyRepository.findById(id).orElse(null);
        if (c == null) {
            return ResponseEntity.status(404).body(Map.of("message", "Company not found"));
        }
        if (!"PENDING".equalsIgnoreCase(c.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company cannot be rejected: only PENDING companies are eligible for rejection."));
        }
        c.setStatus("REJECTED");
        companyRepository.save(c);
        deactivateCompanyStaff(id, "REJECTED");
        return ResponseEntity.ok(Map.of("message", "Company and associated staff rejected."));
    }

    @PutMapping("/companies/{id}/remove")
    public ResponseEntity<?> removeCompany(@PathVariable Long id) {
        Company c = companyRepository.findById(id).orElse(null);
        if (c == null) {
            return ResponseEntity.status(404).body(Map.of("message", "Company not found"));
        }
        if ("REMOVED".equalsIgnoreCase(c.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company is already removed."));
        }
        if (!"APPROVED".equalsIgnoreCase(c.getStatus()) && !"REJECTED".equalsIgnoreCase(c.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Company cannot be removed: only APPROVED or REJECTED companies are eligible for removal."));
        }
        c.setStatus("REMOVED");
        companyRepository.save(c);
        deactivateCompanyStaff(id, "REMOVED");
        return ResponseEntity.ok(Map.of("message", "Company and associated staff marked as removed."));
    }

    private void deactivateCompanyStaff(Long companyId, String status) {
        userRepository.findByCompanyId(companyId).forEach(u -> {
            if (u.getRole() != null && List.of("COMPANY_ADMIN", "MANAGER", "WORKER").contains(u.getRole().toUpperCase())) {
                u.setStatus(status);
                u.setActive(false);
                userRepository.save(u);
            }
        });
    }

    @PutMapping("/users/{id}/approve")
    public ResponseEntity<?> approveUser(@PathVariable Long id) {
        User u = userRepository.findById(id).orElseThrow();
        u.setStatus("APPROVED");
        u.setActive(true);
        userRepository.save(u);
        return ResponseEntity.ok(Map.of("message", "User approved"));
    }

    @DeleteMapping("/users/{id}")
    public ResponseEntity<?> deleteUser(@PathVariable Long id) {
        userRepository.deleteById(id);
        return ResponseEntity.ok(Map.of("message", "User deleted"));
    }

    private void generateSlots(Long companyId, Long locId, String type, String prefix, int count, double perMinRate) {
        for (int i = 1; i <= count; i++) {
            ParkingSlot s = new ParkingSlot();
            s.setCompanyId(companyId);
            s.setLocationId(locId);
            s.setSlotNumber(String.format("%s-%03d", prefix, i));
            s.setFloor("Ground");
            s.setVehicleType(type);
            s.setPerMinuteRate(BigDecimal.valueOf(perMinRate));
            s.setHourlyRate(BigDecimal.valueOf(perMinRate * 60));
            s.setOvertimeMultiplier(1.5);
            s.setOccupied(false);
            s.setStatus("AVAILABLE");
            slotRepository.save(s);
        }
    }

    private int parseInt(Object v, int def) {
        if (v == null) return def;
        try { return Integer.parseInt(v.toString()); } catch (Exception e) { return def; }
    }

    private double parseDouble(Object v, double def) {
        if (v == null) return def;
        try { return Double.parseDouble(v.toString()); } catch (Exception e) { return def; }
    }
}


