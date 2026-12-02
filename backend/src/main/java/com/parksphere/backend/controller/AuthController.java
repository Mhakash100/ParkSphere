package com.parksphere.backend.controller;

import com.parksphere.backend.entity.*;
import com.parksphere.backend.repository.*;
import com.parksphere.backend.security.JwtUtil;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.*;

@RestController
@RequestMapping("/api")
public class AuthController {
    private final UserRepository userRepository;
    private final CompanyRepository companyRepository;
    private final ParkingLocationRepository locationRepository;
    private final ParkingSlotRepository slotRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtUtil jwtUtil;

    public AuthController(UserRepository userRepository,
                          CompanyRepository companyRepository,
                          ParkingLocationRepository locationRepository,
                          ParkingSlotRepository slotRepository,
                          PasswordEncoder passwordEncoder,
                          JwtUtil jwtUtil) {
        this.userRepository = userRepository;
        this.companyRepository = companyRepository;
        this.locationRepository = locationRepository;
        this.slotRepository = slotRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtUtil = jwtUtil;
    }

    @GetMapping("/public/companies")
    public List<Company> getApprovedCompanies() {
        return companyRepository.findByStatus("APPROVED");
    }

    @GetMapping("/public/locations/{companyId}")
    public List<ParkingLocation> getCompanyLocations(@PathVariable Long companyId) {
        return companyRepository.findById(companyId)
                .filter(c -> "APPROVED".equalsIgnoreCase(c.getStatus()))
                .map(c -> locationRepository.findByCompanyId(companyId))
                .orElse(List.of());
    }

    @PostMapping("/auth/login")
    public ResponseEntity<?> login(@RequestBody Map<String, String> body) {
        String email = body.get("email");
        String password = body.get("password");
        Optional<User> userOpt = userRepository.findByEmail(email);
        if (userOpt.isEmpty() || !passwordEncoder.matches(password, userOpt.get().getPassword())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Invalid email or password"));
        }
        User user = userOpt.get();
        if (!Boolean.TRUE.equals(user.getActive()) || !"APPROVED".equalsIgnoreCase(user.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Account is pending approval or inactive"));
        }
        if (user.getCompanyId() != null && !"CUSTOMER".equalsIgnoreCase(user.getRole()) && !"SUPER_ADMIN".equalsIgnoreCase(user.getRole())) {
            Optional<Company> companyOpt = companyRepository.findById(user.getCompanyId());
            if (companyOpt.isEmpty() || !"APPROVED".equalsIgnoreCase(companyOpt.get().getStatus())) {
                return ResponseEntity.badRequest().body(Map.of("message", "Associated company is not active"));
            }
        }
        String token = jwtUtil.generateToken(user.getEmail(), user.getRole());
        return ResponseEntity.ok(Map.of("token", token, "user", user));
    }

    @PostMapping("/auth/register")
    public ResponseEntity<?> registerCustomer(@RequestBody Map<String, Object> body) {
        String name = safeString(body.get("name"));
        String email = safeString(body.get("email"));
        String phone = safeString(body.get("phone"));
        String password = safeString(body.get("password"));
        if (name == null || email == null || password == null) {
            return ResponseEntity.badRequest().body(Map.of("message", "Name, email, and password are required"));
        }
        if (!validPassword(password)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Password must be at least 8 characters and cannot contain only numbers"));
        }
        if (userRepository.existsByEmail(email)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Email already registered"));
        }
        User user = new User();
        user.setName(name);
        user.setEmail(email);
        user.setPhone(phone);
        user.setPassword(passwordEncoder.encode(password));
        user.setRole("CUSTOMER");
        user.setStatus("APPROVED");
        user.setActive(true);
        userRepository.save(user);
        return ResponseEntity.ok(Map.of("message", "Customer account created! You can sign in now."));
    }

    @PostMapping("/auth/register-staff")
    public ResponseEntity<?> registerStaff(@RequestBody Map<String, Object> body) {
        String role = safeString(body.get("role"));
        if ("LOCATION_ADMIN".equalsIgnoreCase(role)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Location Admin role has been removed"));
        }
        String name = safeString(body.get("name"));
        String email = safeString(body.get("email"));
        String phone = safeString(body.get("phone"));
        String password = safeString(body.get("password"));

        if (userRepository.existsByEmail(email)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Email already registered"));
        }
        if (name == null || name.isBlank() || email == null || email.isBlank() || password == null || !validPassword(password)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Password must be at least 8 characters and cannot contain only numbers; name and email are required"));
        }

        if ("COMPANY_ADMIN".equalsIgnoreCase(role)) {
            String companyName = safeString(body.get("companyName"));
            String companyAddress = safeString(body.get("companyAddress"));
            String companyCity = safeString(body.get("companyCity"));
            if (companyCity == null || companyCity.isBlank()) {
                return ResponseEntity.badRequest().body(Map.of("message", "Please select or enter the company city/location"));
            }
            if (companyAddress == null || companyAddress.isBlank()) {
                return ResponseEntity.badRequest().body(Map.of("message", "Company address is required"));
            }
            if (companyName == null || companyName.isBlank()) {
                return ResponseEntity.badRequest().body(Map.of("message", "Company name is required"));
            }
            if (companyRepository.existsByName(companyName)) {
                return ResponseEntity.badRequest().body(Map.of("message", "Company name already exists"));
            }
            int carSpaces = parseInt(body.get("carSpaces"), 0);
            int bikeSpaces = parseInt(body.get("motorcycleSpaces"), 0);
            int suvSpaces = parseInt(body.get("suvSpaces"), 0);
            int vanSpaces = parseInt(body.get("vanSpaces"), 0);
            int otherSpaces = parseInt(body.get("otherSpaces"), 0);
            int total = carSpaces + bikeSpaces + suvSpaces + vanSpaces + otherSpaces;
            if (total <= 0) {
                return ResponseEntity.badRequest().body(Map.of("message", "Please allocate at least 1 parking space"));
            }

            Company comp = new Company();
            comp.setName(companyName);
            comp.setContactPerson(name);
            comp.setEmail(email);
            comp.setPhone(phone != null ? phone : "");
            comp.setAddress(companyAddress != null ? companyAddress : "Dhaka");
            comp.setCarSpaces(carSpaces);
            comp.setMotorcycleSpaces(bikeSpaces);
            comp.setSuvSpaces(suvSpaces);
            comp.setVanSpaces(vanSpaces);
            comp.setOtherSpaces(otherSpaces);
            comp.setTotalSpaces(total);
            comp.setStatus("PENDING");
            comp = companyRepository.save(comp);

            ParkingLocation mainLoc = new ParkingLocation();
            mainLoc.setCompanyId(comp.getId());
            mainLoc.setName(companyName + " - Main Hub");
            mainLoc.setAddress(comp.getAddress());
            mainLoc.setCity(companyCity.trim());
            mainLoc.setContactNumber(comp.getPhone());
            mainLoc = locationRepository.save(mainLoc);

            generateSlots(comp.getId(), mainLoc.getId(), "CAR", "C", carSpaces, parseDouble(body.get("carPerMinRate"), 2.0));
            generateSlots(comp.getId(), mainLoc.getId(), "MOTORCYCLE", "M", bikeSpaces, parseDouble(body.get("motorcyclePerMinRate"), 1.0));
            generateSlots(comp.getId(), mainLoc.getId(), "SUV", "S", suvSpaces, parseDouble(body.get("suvPerMinRate"), 3.0));
            generateSlots(comp.getId(), mainLoc.getId(), "VAN", "V", vanSpaces, parseDouble(body.get("vanPerMinRate"), 3.5));
            generateSlots(comp.getId(), mainLoc.getId(), "OTHER", "O", otherSpaces, parseDouble(body.get("otherPerMinRate"), 2.5));

            User admin = new User();
            admin.setName(name);
            admin.setEmail(email);
            admin.setPhone(phone);
            admin.setPassword(passwordEncoder.encode(password));
            admin.setRole("COMPANY_ADMIN");
            admin.setStatus("PENDING");
            admin.setActive(false);
            admin.setCompanyId(comp.getId());
            userRepository.save(admin);

            return ResponseEntity.ok(Map.of("message", "Company & Admin registered with " + total + " spaces! Awaiting Super Admin approval."));
        } else {
            Long companyId = body.get("companyId") != null ? Long.valueOf(body.get("companyId").toString()) : null;
            Long locationId = body.get("locationId") != null ? Long.valueOf(body.get("locationId").toString()) : null;
            User staff = new User();
            staff.setName(name);
            staff.setEmail(email);
            staff.setPhone(phone);
            staff.setPassword(passwordEncoder.encode(password));
            staff.setRole(role.toUpperCase());
            staff.setStatus("PENDING");
            staff.setActive(false);
            staff.setCompanyId(companyId);
            staff.setLocationId(locationId);
            userRepository.save(staff);
            return ResponseEntity.ok(Map.of("message", "Staff registration submitted! Awaiting Company Admin approval."));
        }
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
    }    private boolean validPassword(String password) {
        return password != null && password.length() >= 8 && !password.matches("\\d+");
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