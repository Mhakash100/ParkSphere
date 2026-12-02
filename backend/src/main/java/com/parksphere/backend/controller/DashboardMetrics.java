package com.parksphere.backend.controller;

import com.parksphere.backend.entity.PaymentTransaction;
import com.parksphere.backend.entity.Booking;
import com.parksphere.backend.entity.ParkingSlot;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Shared dashboard aggregates based on verified payment transactions and live slot states. */
final class DashboardMetrics {
    private DashboardMetrics() {}

    static Map<String, Object> revenue(List<PaymentTransaction> transactions) {
        LocalDate today = LocalDate.now();
        LocalDate weekStart = today.minusDays(6);
        LocalDate monthStart = today.withDayOfMonth(1);
        BigDecimal daily = BigDecimal.ZERO, weekly = BigDecimal.ZERO, monthly = BigDecimal.ZERO;
        for (PaymentTransaction tx : transactions) {
            if (!"VERIFIED".equalsIgnoreCase(tx.getStatus()) || tx.getPaidAt() == null) continue;
            LocalDate date = tx.getPaidAt().toLocalDate();
            BigDecimal amount = tx.getCompanyNetAmount() != null ? tx.getCompanyNetAmount() : BigDecimal.ZERO;
            if (date.equals(today)) daily = daily.add(amount);
            if (!date.isBefore(weekStart) && !date.isAfter(today)) weekly = weekly.add(amount);
            if (!date.isBefore(monthStart) && !date.isAfter(today)) monthly = monthly.add(amount);
        }
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("dailyIncome", daily);
        result.put("weeklyIncome", weekly);
        result.put("monthlyIncome", monthly);
        return result;
    }

    static Map<String, Object> occupancy(List<ParkingSlot> slots) {
        long occupied = slots.stream().filter(s -> "OCCUPIED".equalsIgnoreCase(s.getStatus()) || Boolean.TRUE.equals(s.getOccupied())).count();
        long reserved = slots.stream().filter(s -> "RESERVED".equalsIgnoreCase(s.getStatus())).count();
        long available = slots.stream().filter(s -> "AVAILABLE".equalsIgnoreCase(s.getStatus())).count();
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("totalSpaces", slots.size());
        result.put("availableSpaces", available);
        result.put("occupiedSpaces", occupied);
        result.put("reservedSpaces", reserved);
        return result;
    }

    static Map<String, Object> bookings(List<Booking> bookings) {
        long active = bookings.stream().filter(b -> "ACTIVE".equalsIgnoreCase(b.getStatus())).count();
        long completed = bookings.stream().filter(b -> "COMPLETED".equalsIgnoreCase(b.getStatus())).count();
        long preBooked = bookings.stream().filter(b -> "PRE_BOOKED".equalsIgnoreCase(b.getStatus())).count();
        long cancelled = bookings.stream().filter(b -> "CANCELLED".equalsIgnoreCase(b.getStatus())).count();
        long overdue = bookings.stream().filter(b -> "OVERDUE".equalsIgnoreCase(b.getStatus())).count();
        long noShow = bookings.stream().filter(b -> "NO_SHOW".equalsIgnoreCase(b.getStatus())).count();
        
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("activeBookings", active);
        result.put("completedBookings", completed);
        result.put("preBookedBookings", preBooked);
        result.put("cancelledBookings", cancelled);
        result.put("overdueBookings", overdue);
        result.put("noShowBookings", noShow);
        result.put("totalBookings", bookings.size());
        return result;
    }}
