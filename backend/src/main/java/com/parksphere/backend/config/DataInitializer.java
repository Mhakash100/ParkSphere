package com.parksphere.backend.config;

import com.parksphere.backend.entity.*;
import com.parksphere.backend.repository.*;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;

@Component
public class DataInitializer implements CommandLineRunner {
    private final UserRepository userRepository;
    private final CompanyRepository companyRepository;
    private final ParkingLocationRepository locationRepository;
    private final ParkingSlotRepository slotRepository;
    private final MembershipPlanRepository planRepository;
    private final PasswordEncoder passwordEncoder;

    public DataInitializer(UserRepository userRepository,
            CompanyRepository companyRepository,
            ParkingLocationRepository locationRepository,
            ParkingSlotRepository slotRepository,
            MembershipPlanRepository planRepository,
            PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.companyRepository = companyRepository;
        this.locationRepository = locationRepository;
        this.slotRepository = slotRepository;
        this.planRepository = planRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    public void run(String... args) {
        String encoded = passwordEncoder.encode("akashakash");

        userRepository.findByEmail("akash@gmail.com").ifPresentOrElse(u -> {
            u.setName("Super Admin");
            u.setRole("SUPER_ADMIN");
            u.setStatus("APPROVED");
            u.setActive(true);
            u.setPassword(encoded);
            userRepository.save(u);
        }, () -> {
            User sa = new User();
            sa.setName("Super Admin");
            sa.setEmail("akash@gmail.com");
            sa.setPhone("+8801700000000");
            sa.setPassword(encoded);
            sa.setRole("SUPER_ADMIN");
            sa.setStatus("APPROVED");
            sa.setActive(true);
            userRepository.save(sa);
        });

        for (String email : new String[] { "admin@metropark.com", "admin@skylinepark.com", "manager@metropark.com",
                "worker@metropark.com", "customer@gmail.com" }) {
            userRepository.findByEmail(email).ifPresent(u -> {
                if (u.getPassword() != null && u.getPassword().startsWith("$2a$10$gUvyNlnG1G9P3mF3")) {
                    u.setPassword(encoded);
                    userRepository.save(u);
                }
            });
        }

        if (companyRepository.count() == 0) {
            Company c1 = new Company();
            c1.setName("MetroPark Central");
            c1.setContactPerson("Mehedi Hasan");
            c1.setEmail("contact@metropark.com");
            c1.setPhone("+8801711000001");
            c1.setAddress("Gulshan Avenue, Dhaka");
            c1.setCarSpaces(2);
            c1.setMotorcycleSpaces(1);
            c1.setSuvSpaces(1);
            c1.setTotalSpaces(4);
            c1.setStatus("APPROVED");
            c1 = companyRepository.save(c1);

            ParkingLocation loc1 = new ParkingLocation();
            loc1.setCompanyId(c1.getId());
            loc1.setName("MetroPark Gulshan Tower");
            loc1.setAddress("Plot 45, Gulshan Avenue");
            loc1.setCity("Dhaka");
            loc1.setContactNumber("+8801711000011");
            loc1 = locationRepository.save(loc1);

            User ca1 = new User();
            ca1.setName("Mehedi Company Admin");
            ca1.setEmail("admin@metropark.com");
            ca1.setPhone("+8801711000001");
            ca1.setPassword(encoded);
            ca1.setRole("COMPANY_ADMIN");
            ca1.setStatus("APPROVED");
            ca1.setActive(true);
            ca1.setCompanyId(c1.getId());
            userRepository.save(ca1);

            User mgr = new User();
            mgr.setName("Rahim Manager");
            mgr.setEmail("manager@metropark.com");
            mgr.setPhone("+8801711000003");
            mgr.setPassword(encoded);
            mgr.setRole("MANAGER");
            mgr.setStatus("APPROVED");
            mgr.setActive(true);
            mgr.setCompanyId(c1.getId());
            mgr.setLocationId(loc1.getId());
            userRepository.save(mgr);

            User cust = new User();
            cust.setName("Tanvir Customer");
            cust.setEmail("customer@gmail.com");
            cust.setPhone("+8801711000005");
            cust.setPassword(encoded);
            cust.setRole("CUSTOMER");
            cust.setStatus("APPROVED");
            cust.setActive(true);
            userRepository.save(cust);

            createSlot(c1.getId(), loc1.getId(), "C-001", "CAR", 2.0);
            createSlot(c1.getId(), loc1.getId(), "C-002", "CAR", 2.0);
            createSlot(c1.getId(), loc1.getId(), "M-001", "MOTORCYCLE", 1.0);
            createSlot(c1.getId(), loc1.getId(), "S-001", "SUV", 3.0);

            MembershipPlan plan = new MembershipPlan();
            plan.setCompanyId(c1.getId());
            plan.setName("Monthly Commuter Pass (15% Off)");
            plan.setPrice(new BigDecimal("1500.00"));
            plan.setDurationDays(30);
            plan.setDiscountPercent(15.0);
            plan.setBenefitsCsv("15% automatic discount|Priority Ground Floor|24/7 Access");
            plan.setActive(true);
            planRepository.save(plan);
        }
    }

    private void createSlot(Long companyId, Long locId, String num, String type, double perMin) {
        ParkingSlot s = new ParkingSlot();
        s.setCompanyId(companyId);
        s.setLocationId(locId);
        s.setSlotNumber(num);
        s.setVehicleType(type);
        s.setPerMinuteRate(BigDecimal.valueOf(perMin));
        s.setHourlyRate(BigDecimal.valueOf(perMin * 60));
        s.setOvertimeMultiplier(1.5);
        s.setStatus("AVAILABLE");
        s.setOccupied(false);
        slotRepository.save(s);
    }
}
