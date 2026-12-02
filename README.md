# ParkSphere Enterprise SaaS (Full-Stack Project)
Multi-Company Parking Management Platform built with **MySQL 8.0+**, **Spring Boot 3 (Java 17 + JWT)**, and **Flutter (Web / Windows / Android / iOS)**.

## Key Features Included
- **Currency:** Everything configured in **Bangladeshi Taka (`৳` BDT)**.
- **Per-Minute Pricing (`৳/min`):** Company Admins configure per-minute rates and overtime multipliers per vehicle category (`CAR`, `MOTORCYCLE`, `SUV`, `VAN`, `OTHER`) or per individual slot.
- **Separate Vehicle Spaces:** Companies specify exact parking slot capacities for `CAR`, `MOTORCYCLE`, `SUV`, `VAN`, and `OTHER` during registration or creation, automatically generating categorized slots (`C-001`, `M-001`, `S-001`, `V-001`, `O-001`).
- **Role Hierarchy (`LOCATION_ADMIN` Removed):**
  - `SUPER_ADMIN` (`akash@gmail.com` / `ParkSphere@123`): Approves companies & users, creates companies, views **1% platform commission** earned from every company's revenue.
  - `COMPANY_ADMIN`: Manages locations, slots, per-minute pricing, membership plans, **adds/approves/removes Managers, Workers, and Customers (Users)**, and processes **refunds**.
  - `MANAGER`: Supervises live floor operations, **approves or removes Customers (Users)**, checks in pre-bookings, handles checkouts, and processes **refunds**.
  - `WORKER`: Gate check-in/check-out and live slot monitoring.
  - `CUSTOMER`: Registers vehicles, **Pre-Books** or **Instant-Books** slots, tracks live **overtime extra charges**, buys memberships, pays bills (`bKash`, `Nagad`, `Card`, `Cashless Pass`), and requests **refunds**.

## Quick Start Guide
1. **Database (`parksphere_schema.sql`):**
   Import `parksphere_schema.sql` into MySQL (`localhost:3306`, user `root`).
2. **Backend (`backend/`):**
   Update `spring.datasource.password` in `backend/src/main/resources/application.properties` if needed, then run:
   ```bash
   cd backend
   mvn spring-boot:run
   ```
3. **Frontend (`frontend/`):**
   ```bash
   cd frontend
   flutter pub get
   flutter run -d chrome
   ```

## Default Credentials (Password for all: `ParkSphere@123`)
- **Super Admin:** `akash@gmail.com`
- **Company Admin (MetroPark):** `admin@metropark.com`
- **Company Admin (Skyline):** `admin@skylinepark.com`
- **Manager:** `manager@metropark.com`
- **Customer:** `customer@gmail.com`

## Recent Dashboard, Booking & Security Updates
- New passwords must be at least 8 characters and cannot consist only of digits. This is checked in the backend and registration UI.
- Company creation requires a selected city/location and a full address.
- Customers select an approved existing company and an available slot before booking. The backend verifies that the selected slot belongs to that company.
- Parking slot states drive live available, occupied, and reserved counts across the dashboards.
- Verified booking and membership payments retain the selected company ID; the company's net share is recorded separately from platform commission.
- Company Admin and Manager dashboards show daily, trailing-7-day, and current-month net income, as well as overtime/late-removal charges.
- Dashboards include KPI-style parking availability and revenue summary cards.
- Seed/demo accounts now use `ParkSphere@123` instead of the old numeric-only password.
