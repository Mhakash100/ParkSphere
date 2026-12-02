package com.parksphere.backend.controller;

import com.parksphere.backend.entity.*;
import com.parksphere.backend.repository.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.*;

@RestController
@RequestMapping("/api/bookings")
public class BookingController {
    private final BookingRepository bookingRepository;
    private final ParkingSlotRepository slotRepository;
    private final UserSubscriptionRepository subscriptionRepository;
    private final PaymentTransactionRepository paymentRepository;
    private final CompanyRepository companyRepository;
    private final VehicleRepository vehicleRepository;
    private final MembershipPlanRepository planRepository;
    private final UserRepository userRepository;

    public BookingController(BookingRepository bookingRepository,
                             ParkingSlotRepository slotRepository,
                             UserSubscriptionRepository subscriptionRepository,
                             PaymentTransactionRepository paymentRepository,
                             CompanyRepository companyRepository,
                             VehicleRepository vehicleRepository,
                             MembershipPlanRepository planRepository,
                             UserRepository userRepository) {
        this.bookingRepository = bookingRepository;
        this.slotRepository = slotRepository;
        this.subscriptionRepository = subscriptionRepository;
        this.paymentRepository = paymentRepository;
        this.companyRepository = companyRepository;
        this.vehicleRepository = vehicleRepository;
        this.planRepository = planRepository;
        this.userRepository = userRepository;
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
    }    @GetMapping("/customer-data")
    public Map<String, Object> getCustomerData(@AuthenticationPrincipal User currentUser) {
        List<Company> companies = companyRepository.findByStatus("APPROVED");
        Set<Long> approvedCompanyIds = new HashSet<>();
        for (Company c : companies) {
            approvedCompanyIds.add(c.getId());
        }
        List<ParkingSlot> slots = slotRepository.findAll().stream()
                .filter(s -> s.getCompanyId() != null && approvedCompanyIds.contains(s.getCompanyId()))
                .toList();
        List<Vehicle> vehicles = vehicleRepository.findByUserId(currentUser.getId());
        List<Booking> bookings = bookingRepository.findByCustomerIdOrderByIdDesc(currentUser.getId());
        List<UserSubscription> subs = subscriptionRepository.findByUserId(currentUser.getId());
        List<MembershipPlan> plans = planRepository.findByActiveTrue().stream()
                .filter(p -> p.getCompanyId() != null && approvedCompanyIds.contains(p.getCompanyId()))
                .toList();
        List<PaymentTransaction> payments = paymentRepository.findByUserIdOrderByIdDesc(currentUser.getId());

        LocalDateTime now = LocalDateTime.now();
        for (Booking b : bookings) {
            if ("ACTIVE".equals(b.getStatus()) || "OVERDUE".equals(b.getStatus())) {
                recalculateLiveCharges(b, now);
            }
        }

        Map<String, Object> res = new LinkedHashMap<>();
        res.put("companies", companies);
        res.put("slots", slots);
        res.put("vehicles", vehicles);
        res.put("bookings", bookings);
        res.put("subscriptions", subs);
        res.put("plans", plans);
        res.put("payments", payments);
        return res;
    }

    @GetMapping("/recommendations")
    public ResponseEntity<List<ParkingSlot>> getRecommendations(@AuthenticationPrincipal User currentUser) {
        Long companyId = currentUser.getCompanyId();
        String preferredVehicleType = currentUser.getPreferredVehicleType();
        Double maxPricePerMinute = currentUser.getMaxPricePerMinute();

        List<ParkingSlot> slots;
        if (companyId != null && preferredVehicleType != null) {
            slots = slotRepository.findByCompanyIdAndVehicleType(companyId, preferredVehicleType);
        } else if (companyId != null) {
            slots = slotRepository.findByCompanyId(companyId);
        } else {
            slots = slotRepository.findAll();
        }

        if (maxPricePerMinute != null) {
            slots = slots.stream()
                    .filter(s -> s.getPerMinuteRate().compareTo(BigDecimal.valueOf(maxPricePerMinute)) <= 0)
                    .toList();
        }

        List<ParkingSlot> availableSlots = slots.stream()
                .filter(s -> "AVAILABLE".equalsIgnoreCase(s.getStatus()) && !Boolean.TRUE.equals(s.getOccupied()))
                .toList();

        return ResponseEntity.ok(availableSlots);
    }

    @PostMapping("/vehicles")
    public ResponseEntity<?> addVehicle(@AuthenticationPrincipal User currentUser, @RequestBody Map<String, String> body) {
        Vehicle v = new Vehicle();
        v.setUserId(currentUser.getId());
        String plateNumber = safeString(body.get("plateNumber"));
        String vehicleType = safeString(body.get("vehicleType"));
        v.setModel(body.getOrDefault("model", ""));
        v.setColor(body.getOrDefault("color", ""));
        vehicleRepository.save(v);
        return ResponseEntity.ok(Map.of("message", "Vehicle added", "vehicle", v));
    }

    @Transactional
    @PostMapping("/create")
    public ResponseEntity<?> createBooking(@AuthenticationPrincipal User currentUser, @RequestBody Map<String, Object> body) {
        Long slotId = safeLong(body.get("slotId"));
        ParkingSlot slot = slotRepository.findWithLockById(slotId);

        if (!"AVAILABLE".equalsIgnoreCase(slot.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Selected slot is not available"));
        }
        Long requestedCompanyId = safeLong(body.get("companyId"));
        if (requestedCompanyId == null || !requestedCompanyId.equals(slot.getCompanyId())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Select the company that owns this parking slot"));
        }
        Company selectedCompany = companyRepository.findById(requestedCompanyId).orElse(null);
        if (selectedCompany == null || !"APPROVED".equalsIgnoreCase(selectedCompany.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Selected company is not available for booking"));
        }

        String bookingType = safeString(body.get("bookingType"));
        String vehicleNumber = safeString(body.get("vehicleNumber"));
        Integer durationMinutes = safeInt(body.get("expectedDurationMinutes"));

        LocalDateTime entryTime = LocalDateTime.now();
        if ("PRE_BOOKING".equals(bookingType) && body.get("scheduledEntryTime") != null) {
            entryTime = LocalDateTime.parse(body.get("scheduledEntryTime").toString());
        }
        LocalDateTime expectedExit = entryTime.plusMinutes(durationMinutes);

        double discountPercent = 0.0;
        List<UserSubscription> activeSubs = subscriptionRepository.findByUserIdAndCompanyIdAndStatus(
                currentUser.getId(), slot.getCompanyId(), "ACTIVE");
        if (!activeSubs.isEmpty()) {
            discountPercent = activeSubs.get(0).getDiscountPercent();
        }

        BigDecimal perMin = slot.getPerMinuteRate();
        BigDecimal baseAmount = perMin.multiply(BigDecimal.valueOf(durationMinutes)).setScale(2, RoundingMode.HALF_UP);
        BigDecimal discountAmount = baseAmount.multiply(BigDecimal.valueOf(discountPercent / 100.0)).setScale(2, RoundingMode.HALF_UP);
        BigDecimal expectedAmount = baseAmount.subtract(discountAmount);

        Booking booking = new Booking();
        booking.setCompanyId(slot.getCompanyId());
        booking.setLocationId(slot.getLocationId());
        booking.setSlotId(slot.getId());
        booking.setCustomerId(currentUser.getId());
        booking.setVehicleNumber(vehicleNumber);
        booking.setVehicleType(slot.getVehicleType());
        booking.setBookingType(bookingType);
        booking.setBillingMode("PER_MINUTE");
        booking.setExpectedDurationMinutes(durationMinutes);
        booking.setEntryTime(entryTime);
        booking.setExpectedExitTime(expectedExit);
        booking.setHourlyRate(slot.getHourlyRate());
        booking.setPerMinuteRate(perMin);
        booking.setBaseAmount(baseAmount);
        booking.setExpectedAmount(expectedAmount);
        booking.setDiscountPercent(discountPercent);
        booking.setDiscountAmount(discountAmount);
        booking.setFinalAmount(expectedAmount);
        booking.setPaymentStatus("PENDING");
        booking.setRefundStatus("NONE");

        if ("PRE_BOOKING".equals(bookingType)) {
            booking.setStatus("PRE_BOOKED");
            slot.setStatus("RESERVED");
            slot.setOccupied(false);
        } else {
            booking.setStatus("ACTIVE");
            slot.setStatus("OCCUPIED");
            slot.setOccupied(true);
        }
        slot.setCurrentVehicleNumber(vehicleNumber);
        slot.setEntryTime(entryTime);
        slot.setExpectedExitTime(expectedExit);
        slotRepository.save(slot);
        bookingRepository.save(booking);

        return ResponseEntity.ok(Map.of(
                "message", ("PRE_BOOKING".equals(bookingType) ? "Pre-booking confirmed" : "Parking started") + " on slot " + slot.getSlotNumber(),
                "booking", booking
        ));
    }

    @Transactional
    @PutMapping("/{id}/check-in")
    public ResponseEntity<?> checkInPreBooking(@PathVariable Long id) {
        Booking booking = bookingRepository.findById(id).orElseThrow();
        if (!"PRE_BOOKED".equalsIgnoreCase(booking.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Only pre-booked reservations can be checked in"));
        }
        LocalDateTime now = LocalDateTime.now();
        booking.setEntryTime(now);
        booking.setExpectedExitTime(now.plusMinutes(booking.getExpectedDurationMinutes()));
        booking.setStatus("ACTIVE");
        bookingRepository.save(booking);

        ParkingSlot slot = slotRepository.findWithLockById(booking.getSlotId());
        slot.setStatus("OCCUPIED");
        slot.setOccupied(true);
        slot.setEntryTime(now);
        slot.setExpectedExitTime(booking.getExpectedExitTime());
        slotRepository.save(slot);

        return ResponseEntity.ok(Map.of("message", "Vehicle checked in! Active parking timer started.", "booking", booking));
    }

    @Transactional
    @PutMapping("/{id}/checkout")
    public ResponseEntity<?> checkoutBooking(@PathVariable Long id) {
        Booking booking = bookingRepository.findById(id).orElseThrow();
        LocalDateTime now = LocalDateTime.now();
        recalculateLiveCharges(booking, now);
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

        return ResponseEntity.ok(Map.of(
                "message", "Checked out! Total: ৳" + booking.getFinalAmount() + " (Overtime Extra: ৳" + booking.getOvertimeCharge() + ")",
                "booking", booking
        ));
    }

    @PostMapping("/{id}/pay")
    public ResponseEntity<?> payBooking(@AuthenticationPrincipal User currentUser,
                                        @PathVariable Long id,
                                        @RequestBody Map<String, String> body) {
        Booking booking = bookingRepository.findById(id).orElseThrow();
        if ("ACTIVE".equals(booking.getStatus()) || "OVERDUE".equals(booking.getStatus())) {
            recalculateLiveCharges(booking, LocalDateTime.now());
        }

        String method = safeString(body.get("paymentMethod"));
        String txnRef = "TXN-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();

        BigDecimal finalAmt = booking.getFinalAmount();
        BigDecimal commission1Percent = finalAmt.multiply(new BigDecimal("0.01")).setScale(2, RoundingMode.HALF_UP);
        BigDecimal companyNet = finalAmt.subtract(commission1Percent);

        booking.setPaymentStatus("VERIFIED");
        booking.setPaymentMethod(method);
        booking.setTransactionRef(txnRef);
        bookingRepository.save(booking);

        PaymentTransaction tx = new PaymentTransaction();
        tx.setTransactionId(txnRef);
        tx.setUserId(booking.getCustomerId() != null ? booking.getCustomerId() : currentUser.getId());
        tx.setCompanyId(booking.getCompanyId());
        tx.setBookingId(booking.getId());
        tx.setPaymentType("PARKING_FEE");
        tx.setOriginalAmount(booking.getBaseAmount().add(booking.getOvertimeCharge()));
        tx.setDiscountAmount(booking.getDiscountAmount());
        tx.setFinalAmount(finalAmt);
        tx.setPlatformCommission(commission1Percent);
        tx.setCompanyNetAmount(companyNet);
        tx.setPaymentMethod(method);
        tx.setStatus("VERIFIED");
        tx.setVerified(true);
        paymentRepository.save(tx);

        return ResponseEntity.ok(Map.of("message", "Payment of ৳" + finalAmt + " verified! Ref: " + txnRef, "transaction", tx));
    }

    @PostMapping("/{id}/request-refund")
    public ResponseEntity<?> requestRefund(@PathVariable Long id, @RequestBody Map<String, String> body) {
        Booking booking = bookingRepository.findById(id).orElseThrow();
        if ("REFUNDED".equalsIgnoreCase(booking.getPaymentStatus()) || "REQUESTED".equalsIgnoreCase(booking.getRefundStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Refund already requested or processed"));
        }
        String reason = safeString(body.get("reason"));
        booking.setRefundStatus("REQUESTED");
        booking.setRefundReason(reason);
        booking.setRefundAmount(booking.getFinalAmount());
        bookingRepository.save(booking);

        return ResponseEntity.ok(Map.of("message", "Refund request submitted for ৳" + booking.getFinalAmount()));
    }

    @PutMapping("/{id}/process-refund")
    public ResponseEntity<?> processRefund(@AuthenticationPrincipal User currentUser,
                                           @PathVariable Long id,
                                           @RequestBody Map<String, Object> body) {
        if (currentUser == null || currentUser.getRole() == null
                || !List.of("COMPANY_ADMIN", "MANAGER", "SUPER_ADMIN").contains(currentUser.getRole().toUpperCase())) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Only authorized company staff can process refunds"));
        }
        Booking booking = bookingRepository.findById(id).orElse(null);
        if (booking == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Booking not found"));
        }
        if (!"SUPER_ADMIN".equalsIgnoreCase(currentUser.getRole())) {
            if (currentUser.getCompanyId() == null || !currentUser.getCompanyId().equals(booking.getCompanyId())) {
                return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Access denied: booking belongs to another company"));
            }
        }
        boolean approve = Boolean.parseBoolean(body.getOrDefault("approve", "true").toString());

        if (!approve) {
            booking.setRefundStatus("REJECTED");
            bookingRepository.save(booking);
            return ResponseEntity.ok(Map.of("message", "Refund request rejected"));
        }

        BigDecimal refundAmt = safeDouble(body.get("refundAmount")) != null
                ? new BigDecimal(body.get("refundAmount").toString())
                : booking.getFinalAmount();

        boolean wasPaid = "VERIFIED".equalsIgnoreCase(booking.getPaymentStatus()) || "PAID".equalsIgnoreCase(booking.getPaymentStatus());
        booking.setRefundStatus("APPROVED");
        booking.setRefundAmount(refundAmt);
        booking.setStatus("CANCELLED");
        if (wasPaid) {
            booking.setPaymentStatus("REFUNDED");
        }
        bookingRepository.save(booking);

        slotRepository.findById(booking.getSlotId()).ifPresent(slot -> {
            if (booking.getVehicleNumber().equalsIgnoreCase(slot.getCurrentVehicleNumber())) {
                slot.setOccupied(false);
                slot.setStatus("AVAILABLE");
                slot.setCurrentVehicleNumber(null);
                slot.setEntryTime(null);
                slot.setExpectedExitTime(null);
                slotRepository.save(slot);
            }
        });

        if (wasPaid && refundAmt.compareTo(BigDecimal.ZERO) > 0) {
            BigDecimal negAmt = refundAmt.negate();
            BigDecimal negComm = negAmt.multiply(new BigDecimal("0.01")).setScale(2, RoundingMode.HALF_UP);
            PaymentTransaction refundTx = new PaymentTransaction();
            refundTx.setTransactionId("RFD-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase());
            refundTx.setUserId(booking.getCustomerId() != null ? booking.getCustomerId() : currentUser.getId());
            refundTx.setCompanyId(booking.getCompanyId());
            refundTx.setBookingId(booking.getId());
            refundTx.setPaymentType("REFUND");
            refundTx.setOriginalAmount(negAmt);
            refundTx.setDiscountAmount(BigDecimal.ZERO);
            refundTx.setFinalAmount(negAmt);
            refundTx.setPlatformCommission(negComm);
            refundTx.setCompanyNetAmount(negAmt.subtract(negComm));
            refundTx.setPaymentMethod("REFUND_WALLET");
            refundTx.setStatus("REFUNDED");
            refundTx.setVerified(true);
            paymentRepository.save(refundTx);
        }

        return ResponseEntity.ok(Map.of("message", "Refund of ৳" + refundAmt + " approved and processed"));
    }

    @PostMapping("/subscribe/{planId}")
    public ResponseEntity<?> subscribePlan(@AuthenticationPrincipal User currentUser,
                                           @PathVariable Long planId,
                                           @RequestBody Map<String, String> body) {
        MembershipPlan plan = planRepository.findById(planId).orElse(null);
        if (plan == null || !Boolean.TRUE.equals(plan.getActive())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Membership plan is not available"));
        }
        Company company = companyRepository.findById(plan.getCompanyId()).orElse(null);
        if (company == null || !"APPROVED".equalsIgnoreCase(company.getStatus())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Selected company is not available for subscription"));
        }
        String method = safeString(body.get("paymentMethod"));

        UserSubscription sub = new UserSubscription();
        sub.setUserId(currentUser.getId());
        sub.setPlanId(plan.getId());
        sub.setCompanyId(plan.getCompanyId());
        sub.setPlanName(plan.getName());
        sub.setDiscountPercent(plan.getDiscountPercent());
        sub.setAmountPaid(plan.getPrice());
        sub.setStartDate(LocalDateTime.now());
        sub.setEndDate(LocalDateTime.now().plusDays(plan.getDurationDays()));
        sub.setStatus("ACTIVE");
        sub = subscriptionRepository.save(sub);

        BigDecimal amt = plan.getPrice();
        BigDecimal comm = amt.multiply(new BigDecimal("0.01")).setScale(2, RoundingMode.HALF_UP);
        PaymentTransaction tx = new PaymentTransaction();
        tx.setTransactionId("SUB-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase());
        tx.setUserId(currentUser.getId());
        tx.setCompanyId(plan.getCompanyId());
        tx.setSubscriptionId(sub.getId());
        tx.setPaymentType("MEMBERSHIP");
        tx.setOriginalAmount(amt);
        tx.setDiscountAmount(BigDecimal.ZERO);
        tx.setFinalAmount(amt);
        tx.setPlatformCommission(comm);
        tx.setCompanyNetAmount(amt.subtract(comm));
        tx.setPaymentMethod(method);
        tx.setStatus("VERIFIED");
        tx.setVerified(true);
        paymentRepository.save(tx);

        return ResponseEntity.ok(Map.of("message", "Subscribed to " + plan.getName() + " for ৳" + amt));
    }

    private void recalculateLiveCharges(Booking b, LocalDateTime now) {
        if (b.getEntryTime() == null || now.isBefore(b.getEntryTime())) return;
        long actualMins = Math.max(1, Duration.between(b.getEntryTime(), now).toMinutes());
        long expectedMins = b.getExpectedDurationMinutes() != null ? b.getExpectedDurationMinutes() : 60;
        long overtimeMins = Math.max(0, actualMins - expectedMins);

        ParkingSlot slot = slotRepository.findById(b.getSlotId()).orElse(null);
        double mult = (slot != null && slot.getOvertimeMultiplier() != null) ? slot.getOvertimeMultiplier() : 1.5;

        BigDecimal perMin = b.getPerMinuteRate() != null ? b.getPerMinuteRate() : new BigDecimal("2.0");
        long regularMins = Math.min(actualMins, expectedMins);

        BigDecimal base = perMin.multiply(BigDecimal.valueOf(regularMins)).setScale(2, RoundingMode.HALF_UP);
        BigDecimal overtimeExtra = perMin.multiply(BigDecimal.valueOf(overtimeMins))
                .multiply(BigDecimal.valueOf(mult)).setScale(2, RoundingMode.HALF_UP);

        BigDecimal gross = base.add(overtimeExtra);
        double discPct = b.getDiscountPercent() != null ? b.getDiscountPercent() : 0.0;
        BigDecimal discAmt = gross.multiply(BigDecimal.valueOf(discPct / 100.0)).setScale(2, RoundingMode.HALF_UP);
        BigDecimal finalAmt = gross.subtract(discAmt);

        b.setActualDurationMinutes(actualMins);
        b.setOvertimeMinutes(overtimeMins);
        b.setBaseAmount(base);
        b.setOvertimeCharge(overtimeExtra);
        b.setDiscountAmount(discAmt);
        b.setFinalAmount(finalAmt);
        if (overtimeMins > 0 && "ACTIVE".equals(b.getStatus())) {
            b.setStatus("OVERDUE");
        }
    }
}
