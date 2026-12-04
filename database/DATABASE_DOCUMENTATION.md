# PANELCO III VISTA — Relational Database Architecture, ERD & Data Dictionary

**Database Name:** `panelco_vista_db`  
**RDBMS:** MySQL 8.0+ (InnoDB Engine, `utf8mb4` / `utf8mb4_unicode_ci`)  
**Timezone Standard:** `+08:00` (`Asia/Manila`)

---

## Deliverable 1: Database Architecture

### 1.1 Overall Structure & Normalization (3NF)

`panelco_vista_db` is a **36-table, Third Normal Form (3NF)** relational database designed across eight functional modules (**A–H**) to support the daily fleet operations of **PANELCO III VISTA** (Vehicle Information, Scheduling, Tracking, and Administration).

Key architectural principles applied:
1. **Strict 3NF Normalization**:
   - Repeating groups (e.g., fuel checkboxes/liters on the Daily Driver's Trip Ticket, 27 inspection checklist items, 4-view sketch damage marks, replaced maintenance parts, dual gate passes) are extracted into child tables rather than flattened columns or JSON blobs.
   - Lookup attributes (`departments`, `roles`, `permissions`, `vehicle_categories`, `inspection_checklist_items`, `maintenance_types`, `service_providers`) are centralized in reference tables with surrogate `BIGINT UNSIGNED` primary keys and unique business codes.
   - Calculated fields (`distance_traveled_km`, `parts_cost`, `total_cost`, `is_currently_overdue`) are **not stored redundantly**; they are computed dynamically in reporting views (`vw_active_and_overdue_trips`, `vw_maintenance_history`).
2. **Separation of Identity (`employees`) and Authentication (`users`)**:
   - Employees (such as company drivers or approving supervisors) may exist without login credentials, while system accounts (`users`) hold Argon2id/bcrypt password hashes and lockout telemetry in a `1:0..1` relationship (`users.employee_id` UNIQUE FK).
3. **Document Header + Typed Detail Pattern (Module E & F)**:
   - `trip_documents` tracks shared document control numbers, template codes (`PANELCO3-DDTT-V1`, `PANELCO3-DVIC-V1`, `PANELCO3-4VIEW-V1`, `PANELCO3-GP-V1`), completion status, and print counts.
   - Structured relational tables (`trip_tickets`, `trip_ticket_fuel_entries`, `gate_passes`, `vehicle_inspections`, `vehicle_inspection_results`, `vehicle_four_view_sketches`, `vehicle_sketch_damage_marks`) store individual form fields so documents can be regenerated, queried, and printed cleanly without storing entire documents as opaque images.
4. **Concurrency-Safe Overlap Prevention & Transactional Workflows**:
   - `BEFORE INSERT` and `BEFORE UPDATE` triggers on `reservations` block overlapping `'Approved'` or `'Scheduled'` time windows for the same vehicle (`SQLSTATE '45000'`), as well as reservations on `'Out of Service'` vehicles.
   - Stored procedures (`sp_create_reservation`, `sp_dispatch_trip`, `sp_complete_trip`) wrap multi-table updates in `START TRANSACTION` / `COMMIT` with `SELECT ... FOR UPDATE` row-level locking on `vehicles` and `trips` to prevent race conditions.
5. **Documented Assumptions**:
   - **Time Zone**: All `DATETIME` values represent `Asia/Manila` (`UTC+08:00`) operational wall time, matching the frontend `timeSync.ts` synchronization.
   - **Reservation Overlap Policy**: Multiple `'Pending'` requests may target the same time window, but only one can transition to `'Approved'` or `'Scheduled'` (first-approved wins; subsequent overlapping approvals raise `SQLSTATE '45000'`). Back-to-back reservations where `new_departure == existing_return` are permitted (`<` / `>` strict interval overlap).
   - **Dual Gate Passes**: Matching `TripTicketForm.tsx`, a single trip/reservation may generate up to two Gate Pass slots (`slot_number IN (1, 2)`), each tracked under its own `trip_documents` control record.
   - **Signature Storage**: Signatures are stored as file/object-storage references (`*_signature_ref` + printed name) rather than binary BLOBs inside InnoDB.

---

### 1.2 Complete Table Inventory (36 Tables)

| # | Module | Table Name | Primary Key | Foreign Keys | Purpose |
|---|--------|-----------|-------------|--------------|---------|
| 1 | A | `departments` | `department_id` | — | PANELCO III departments and office locations |
| 2 | A | `employees` | `employee_id` | `department_id` → `departments` | Employee master records and driver licensing metadata |
| 3 | A | `users` | `user_id` | `employee_id` → `employees` | Authentication credentials, account/lockout state |
| 4 | A | `roles` | `role_id` | — | Extensible RBAC roles (`SYSTEM_ADMIN`, `REQUESTING_PERSONNEL`, etc.) |
| 5 | A | `permissions` | `permission_id` | — | Granular module-level capability definitions |
| 6 | A | `role_permissions` | `(role_id, permission_id)` | `role_id` → `roles`, `permission_id` → `permissions`, `granted_by` → `users` | M:N junction mapping permissions to roles |
| 7 | A | `user_roles` | `(user_id, role_id)` | `user_id` → `users`, `role_id` → `roles`, `assigned_by` → `users` | M:N junction assigning one or more roles to users |
| 8 | A | `user_preferences` | `user_id` | `user_id` → `users` | 1:1 user notification and reminder preferences |
| 9 | A | `login_audit_logs` | `login_log_id` | `user_id` → `users` | Login attempts, failures, lockouts, and logouts |
| 10 | B | `vehicle_categories` | `category_id` | — | Standard vehicle classifications (6 categories) |
| 11 | B | `vehicles` | `vehicle_id` | `category_id` → `vehicle_categories`, `assigned_department_id` → `departments`, `custodian_employee_id` → `employees` | Master fleet inventory, VIN, plate, specs, odometer, status |
| 12 | B | `vehicle_registrations` | `registration_id` | `vehicle_id` → `vehicles` | LTO OR/CR registration and renewal history |
| 13 | B | `vehicle_insurances` | `insurance_id` | `vehicle_id` → `vehicles` | Insurance policies (CTPL/Comprehensive) and expiry tracking |
| 14 | B | `vehicle_media` | `media_id` | `vehicle_id` → `vehicles`, `uploaded_by_user` → `users` | Photos, thumbnails, supporting docs, and 3D `.glb` references |
| 15 | B | `vehicle_status_history` | `history_id` | `vehicle_id` → `vehicles`, `changed_by_user` → `users` | Immutable timeline of vehicle status transitions |
| 16 | C | `reservations` | `reservation_id` | `vehicle_id` → `vehicles`, `requesting_user_id` → `users`, `requesting_department_id` → `departments`, `assigned_driver_id` → `employees`, `reviewed_by_user_id` → `users` | Vehicle booking requests, schedule windows, and approval state |
| 17 | C | `reservation_status_history` | `res_history_id` | `reservation_id` → `reservations`, `changed_by_user_id` → `users` | Audit trail of reservation status transitions |
| 18 | D | `trips` | `trip_id` | `reservation_id` → `reservations`, `vehicle_id` → `vehicles`, `driver_employee_id` → `employees`, `dispatched_by_user_id` → `users` | Active, scheduled, overdue, and completed trip execution records |
| 19 | D | `trip_logs` | `trip_log_id` | `trip_id` → `trips`, `recorded_by_user_id` → `users` | Chronological departure, checkpoint, overdue, and arrival logs |
| 20 | E | `trip_documents` | `document_id` | `reservation_id` → `reservations`, `trip_id` → `trips`, `prepared_by_user_id` → `users` | Document registry, template codes, status, and print tracking |
| 21 | E | `trip_tickets` | `trip_ticket_id` | `document_id` → `trip_documents`, `driver_employee_id` → `employees` | Daily Driver's Trip Ticket fields and approval signatures |
| 22 | E | `trip_ticket_fuel_entries` | `fuel_entry_id` | `trip_ticket_id` → `trip_tickets` | Normalized fuel consumption rows (Diesel, Super, Unleaded, Others) |
| 23 | E | `gate_passes` | `gate_pass_id` | `document_id` → `trip_documents`, `personnel_employee_id` → `employees` | Gate Pass header, time-out/time-in, and authorizations |
| 24 | F | `inspection_checklist_items` | `checklist_item_id` | — | Catalog of 27 standardized Daily Vehicle Inspection items |
| 25 | F | `vehicle_inspections` | `inspection_id` | `document_id` → `trip_documents`, `vehicle_id` → `vehicles`, `reservation_id` → `reservations`, `trip_id` → `trips`, `inspector_employee_id` → `employees`, `driver_employee_id` → `employees` | Pre-departure, post-trip, and periodic inspection headers |
| 26 | F | `vehicle_inspection_results` | `result_id` | `inspection_id` → `vehicle_inspections`, `checklist_item_id` → `inspection_checklist_items` | Per-item `V`/`X`/`N/A` inspection mark and defect remarks |
| 27 | F | `vehicle_four_view_sketches` | `sketch_id` | `document_id` → `trip_documents`, `inspection_id` → `vehicle_inspections`, `vehicle_id` → `vehicles`, `inspector_employee_id` → `employees` | Four-View Vehicle Sketch inspection header |
| 28 | F | `vehicle_sketch_damage_marks` | `damage_mark_id` | `sketch_id` → `vehicle_four_view_sketches` | Normalized `(x, y)` damage markers on `front`/`rear`/`left`/`right` views |
| 29 | G | `maintenance_types` | `maintenance_type_id` | — | Preventive and corrective maintenance categories and intervals |
| 30 | G | `service_providers` | `provider_id` | — | In-house motorpool and external accredited service centers |
| 31 | G | `maintenance_schedules` | `schedule_id` | `vehicle_id` → `vehicles`, `maintenance_type_id` → `maintenance_types`, `created_by_user_id` → `users` | Upcoming and overdue preventive maintenance schedule |
| 32 | G | `maintenance_records` | `maintenance_id` | `vehicle_id` → `vehicles`, `schedule_id` → `maintenance_schedules`, `maintenance_type_id` → `maintenance_types`, `service_provider_id` → `service_providers`, `recorded_by_user_id` → `users` | Completed/in-progress maintenance and repair work orders |
| 33 | G | `maintenance_parts_replaced` | `part_item_id` | `maintenance_id` → `maintenance_records` | Itemized parts replaced, quantities, unit costs, and warranties |
| 34 | H | `notifications` | `notification_id` | `recipient_user_id` → `users` | In-app alerts for bookings, overdue trips, inspections, maintenance |
| 35 | H | `user_activity_logs` | `activity_log_id` | `user_id` → `users` | High-level user operational activity stream |
| 36 | H | `system_audit_logs` | `audit_log_id` | `actor_user_id` → `users` | Forensic JSON before/after audit trail for critical mutations |

---

## Deliverable 2: Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    departments ||--o{ employees : "employs"
    departments ||--o{ vehicles : "owns/assigned"
    departments ||--o{ reservations : "requests"

    employees ||--o| users : "has account"
    employees ||--o{ vehicles : "custodian of"
    employees ||--o{ reservations : "assigned driver"
    employees ||--o{ trips : "drives"
    employees ||--o{ trip_tickets : "driver on"
    employees ||--o{ gate_passes : "issued to"
    employees ||--o{ vehicle_inspections : "inspects/drives"
    employees ||--o{ vehicle_four_view_sketches : "inspects"

    users ||--o{ user_roles : "holds"
    roles ||--o{ user_roles : "assigned to"
    roles ||--o{ role_permissions : "grants"
    permissions ||--o{ role_permissions : "included in"
    users ||--|| user_preferences : "configures"
    users ||--o{ login_audit_logs : "authenticates"
    users ||--o{ reservations : "submits/reviews"
    users ||--o{ notifications : "receives"
    users ||--o{ user_activity_logs : "performs"
    users ||--o{ system_audit_logs : "actors"

    vehicle_categories ||--o{ vehicles : "classifies"
    vehicles ||--o{ vehicle_registrations : "registered via"
    vehicles ||--o{ vehicle_insurances : "insured by"
    vehicles ||--o{ vehicle_media : "has assets"
    vehicles ||--o{ vehicle_status_history : "logs status"
    vehicles ||--o{ reservations : "booked in"
    vehicles ||--o{ trips : "used in"
    vehicles ||--o{ vehicle_inspections : "inspected in"
    vehicles ||--o{ vehicle_four_view_sketches : "sketched in"
    vehicles ||--o{ maintenance_schedules : "scheduled for"
    vehicles ||--o{ maintenance_records : "serviced in"

    reservations ||--o{ reservation_status_history : "tracks"
    reservations ||--o| trips : "fulfills"
    reservations ||--o{ trip_documents : "requires"
    reservations ||--o{ vehicle_inspections : "linked to"

    trips ||--o{ trip_logs : "records events"
    trips ||--o{ trip_documents : "references"
    trips ||--o{ vehicle_inspections : "associated with"

    trip_documents ||--o| trip_tickets : "detail"
    trip_documents ||--o| gate_passes : "detail"
    trip_documents ||--o| vehicle_inspections : "detail"
    trip_documents ||--o| vehicle_four_view_sketches : "detail"

    trip_tickets ||--o{ trip_ticket_fuel_entries : "logs fuel"

    vehicle_inspections ||--o{ vehicle_inspection_results : "records items"
    inspection_checklist_items ||--o{ vehicle_inspection_results : "evaluated in"
    vehicle_inspections ||--o{ vehicle_four_view_sketches : "links sketch"
    vehicle_four_view_sketches ||--o{ vehicle_sketch_damage_marks : "plots marks"

    maintenance_types ||--o{ maintenance_schedules : "defines"
    maintenance_types ||--o{ maintenance_records : "categorizes"
    service_providers ||--o{ maintenance_records : "performs"
    maintenance_schedules ||--o{ maintenance_records : "realizes"
    maintenance_records ||--o{ maintenance_parts_replaced : "consumes"
```

### Cardinality Summary
- **1:1 (One-to-One)**:
  - `employees` (1) ↔ `users` (0..1) via `UNIQUE(employee_id)`
  - `users` (1) ↔ `user_preferences` (1) via `PK/FK(user_id)`
  - `reservations` (1) ↔ `trips` (0..1) via `UNIQUE(reservation_id)`
  - `trip_documents` (1) ↔ `trip_tickets` / `gate_passes` / `vehicle_inspections` / `vehicle_four_view_sketches` (0..1) via `UNIQUE(document_id)`
- **1:N (One-to-Many)**:
  - `departments` → `employees`, `vehicles`, `reservations`
  - `vehicles` → `vehicle_registrations`, `vehicle_insurances`, `vehicle_media`, `vehicle_status_history`, `reservations`, `trips`, `vehicle_inspections`, `maintenance_schedules`, `maintenance_records`
  - `trips` → `trip_logs`; `trip_tickets` → `trip_ticket_fuel_entries`; `vehicle_four_view_sketches` → `vehicle_sketch_damage_marks`; `maintenance_records` → `maintenance_parts_replaced`
- **M:N (Many-to-Many via Junctions)**:
  - `users` ↔ `roles` via `user_roles`
  - `roles` ↔ `permissions` via `role_permissions`
  - `vehicle_inspections` ↔ `inspection_checklist_items` via `vehicle_inspection_results`

---

## Deliverable 5: Data Dictionary & Constraints Reference

### Module A — User Management

#### `departments`
Stores organizational units within PANELCO III.
- `department_id` (`BIGINT UNSIGNED`, PK, `AUTO_INCREMENT`): Surrogate key.
- `department_code` (`VARCHAR(20)`, `NOT NULL`, `UNIQUE`): Short code (`GENSRV`, `OPR`, `ENG`, etc.).
- `department_name` (`VARCHAR(120)`, `NOT NULL`, `UNIQUE`): Official department name.
- `office_location` (`VARCHAR(160)`, `NOT NULL`): Building/site address.
- `contact_extension` (`VARCHAR(30)`, `NULL`): Internal telephone extension.
- `is_active` (`TINYINT(1)`, `NOT NULL`, `DEFAULT 1`): Active flag.
- `created_at`, `updated_at` (`DATETIME`): Audit timestamps.

#### `employees`
Master employee roster, including drivers and approving officers who may not have system logins.
- `employee_id` (`BIGINT UNSIGNED`, PK, `AUTO_INCREMENT`): Surrogate key.
- `employee_code` (`VARCHAR(30)`, `NOT NULL`, `UNIQUE`): HR employee ID (e.g., `P3-00218`).
- `department_id` (`BIGINT UNSIGNED`, `NOT NULL`, FK → `departments.department_id`, `ON UPDATE CASCADE ON DELETE RESTRICT`).
- `first_name`, `middle_name`, `last_name` (`VARCHAR(80)`): Employee name components.
- `position_title` (`VARCHAR(120)`, `NOT NULL`): Job title.
- `division_name` (`VARCHAR(120)`, `NULL`): Division name (printed on Gate Pass).
- `work_email` (`VARCHAR(160)`, `NOT NULL`, `UNIQUE`): Corporate email.
- `mobile_number` (`VARCHAR(30)`, `NULL`): Contact mobile number.
- `employment_status` (`ENUM('Active','On Leave','Inactive','Separated')`, `DEFAULT 'Active'`).
- `is_licensed_driver` (`TINYINT(1)`, `DEFAULT 0`): Eligible driver flag.
- `driver_license_no` (`VARCHAR(40)`, `NULL`, `UNIQUE`): LTO driver's license number (`CHECK` enforces non-null when `is_licensed_driver = 1`).
- `driver_license_expiry` (`DATE`, `NULL`): License expiration date.
- `created_at`, `updated_at` (`DATETIME`).

#### `users`
Application login accounts and security state (`1:0..1` with `employees`).
- `user_id` (`BIGINT UNSIGNED`, PK, `AUTO_INCREMENT`).
- `employee_id` (`BIGINT UNSIGNED`, `NOT NULL`, `UNIQUE`, FK → `employees.employee_id`, `ON UPDATE CASCADE ON DELETE RESTRICT`).
- `username` (`VARCHAR(60)`, `NOT NULL`, `UNIQUE`): Login identifier (ID number).
- `password_hash` (`VARCHAR(255)`, `NOT NULL`): Argon2id/bcrypt hash (`CHECK CHAR_LENGTH >= 32`).
- `hash_algorithm` (`ENUM('argon2id','bcrypt')`, `DEFAULT 'argon2id'`).
- `must_change_password` (`TINYINT(1)`, `DEFAULT 1`): Forces password change on first login.
- `account_status` (`ENUM('Active','Pending','Suspended','Locked','Deactivated')`, `DEFAULT 'Pending'`).
- `online_status` (`ENUM('Online','Offline','Away')`, `DEFAULT 'Offline'`).
- `failed_login_attempts` (`TINYINT UNSIGNED`, `DEFAULT 0`), `locked_until` (`DATETIME`, `NULL`), `last_login_at` (`DATETIME`, `NULL`), `password_changed_at` (`DATETIME`, `NULL`).
- `created_at`, `updated_at` (`DATETIME`).

#### `roles`, `permissions`, `role_permissions`, `user_roles`
Extensible RBAC model.
- `roles`: `role_id` (PK), `role_code` (`UNIQUE`), `role_name` (`UNIQUE`), `description`, `is_system_role`, `is_active`, `created_at`, `updated_at`.
- `permissions`: `permission_id` (PK), `permission_code` (`UNIQUE`), `module_name`, `action_name`, `description`, `created_at`, `updated_at`.
- `role_permissions`: Composite PK `(role_id, permission_id)` with FKs (`ON DELETE CASCADE`), `granted_by` (FK → `users.user_id`, `ON DELETE SET NULL`), `granted_at`.
- `user_roles`: Composite PK `(user_id, role_id)` with FKs (`user_id` `ON DELETE CASCADE`, `role_id` `ON DELETE RESTRICT`), `is_primary`, `assigned_by` (FK → `users.user_id`, `ON DELETE SET NULL`), `assigned_at`.

#### `user_preferences` & `login_audit_logs`
- `user_preferences`: `user_id` (PK/FK → `users.user_id`), `email_notifications_enabled`, `maintenance_reminders_enabled`, `trip_reminders_enabled`, `overdue_alerts_enabled`, `updated_at`.
- `login_audit_logs`: `login_log_id` (PK), `user_id` (FK → `users.user_id`, `ON DELETE SET NULL`), `attempted_username`, `login_result` (`ENUM`), `ip_address` (`VARCHAR(45)` IPv4/IPv6), `user_agent`, `failure_reason`, `occurred_at`.

---

### Module B — Vehicle Management

#### `vehicle_categories`
- `category_id` (PK), `category_code` (`UNIQUE`), `category_name` (`UNIQUE`), `description`, `is_active`, `created_at`, `updated_at`.

#### `vehicles`
- `vehicle_id` (PK), `asset_code` (`UNIQUE`), `vin` (`UNIQUE`), `plate_number` (`UNIQUE`), `body_number` (`VARCHAR(30)`).
- `make` (`VARCHAR(60)`), `model` (`VARCHAR(80)`), `year_model` (`SMALLINT UNSIGNED`, `CHECK 1980..2100`), `color` (`VARCHAR(40)`).
- `category_id` (FK → `vehicle_categories`, `ON DELETE RESTRICT`), `assigned_department_id` (FK → `departments`, `ON DELETE RESTRICT`), `custodian_employee_id` (FK → `employees`, `ON DELETE SET NULL`).
- `fuel_type` (`ENUM('Diesel','Unleaded','Super','Premium','Electric','Hybrid','Other')`), `seating_capacity` (`SMALLINT UNSIGNED`, `CHECK >= 1`), `transmission_type` (`ENUM`), `engine_displacement_cc` (`SMALLINT UNSIGNED`).
- `current_odometer_km` (`DECIMAL(10,1)`, `CHECK >= 0.0`), `operational_status` (`ENUM('Available','Reserved','In Use','Under Maintenance','Out of Service')`), `condition_rating` (`ENUM`), `remarks`, `is_active`, `created_at`, `updated_at`.

#### `vehicle_registrations`, `vehicle_insurances`, `vehicle_media`, `vehicle_status_history`
- `vehicle_registrations`: `registration_id` (PK), `vehicle_id` (FK `CASCADE`), `lto_cr_number`, `lto_or_number` (`UNIQUE`), `registration_date`, `expiration_date` (`CHECK expiration > registration`), `is_current`, `document_file_path`.
- `vehicle_insurances`: `insurance_id` (PK), `vehicle_id` (FK `CASCADE`), `provider_name`, `policy_number` (`UNIQUE`), `coverage_type`, `effective_date`, `expiration_date` (`CHECK expiration > effective`), `is_current`, `document_file_path`.
- `vehicle_media`: `media_id` (PK), `vehicle_id` (FK `CASCADE`), `media_type` (`Thumbnail`, `Exterior_Photo`, `Four_View_Template`, `Model_3D_GLB`, `Supporting_Document`), `title`, `file_url`, `mime_type`, `is_primary`, `uploaded_by_user` (FK `SET NULL`).
- `vehicle_status_history`: `history_id` (PK), `vehicle_id` (FK `RESTRICT`), `previous_status`, `new_status`, `change_reason`, `reference_type`, `reference_id`, `changed_by_user` (FK `SET NULL`), `changed_at`.

---

### Module C & D — Reservations & Trip Monitoring

#### `reservations` & `reservation_status_history`
- `reservations`: `reservation_id` (PK), `reservation_code` (`UNIQUE`), `vehicle_id` (FK `RESTRICT`), `requesting_user_id` (FK `RESTRICT`), `requesting_department_id` (FK `RESTRICT`), `assigned_driver_id` (FK `SET NULL`), `destination`, `purpose_of_travel`, `passenger_list`, `passenger_count` (`CHECK >= 1`), `scheduled_departure_at`, `scheduled_return_at` (`CHECK return > departure`), `reservation_status` (`Pending`, `Approved`, `Rejected`, `Cancelled`, `Scheduled`, `Completed`), `reviewed_by_user_id` (FK `SET NULL`), `reviewed_at`, `approval_remarks`, `rejection_or_cancellation_reason`.
- `reservation_status_history`: `res_history_id` (PK), `reservation_id` (FK `CASCADE`), `previous_status`, `new_status`, `changed_by_user_id` (FK `SET NULL`), `remarks`, `changed_at`.

#### `trips` & `trip_logs`
- `trips`: `trip_id` (PK), `trip_code` (`UNIQUE`), `reservation_id` (`UNIQUE`, FK `RESTRICT`), `vehicle_id` (FK `RESTRICT`), `driver_employee_id` (FK `RESTRICT`), `dispatched_by_user_id` (FK `SET NULL`), `destination`, `scheduled_departure_at`, `expected_return_at`, `actual_departure_at`, `actual_return_at`, `odometer_start_km`, `odometer_end_km` (`CHECK end >= start`), `trip_status` (`Scheduled`, `Departed`, `Returned`, `Completed`, `Overdue`, `Cancelled`), `notes`.
- `trip_logs`: `trip_log_id` (PK), `trip_id` (FK `CASCADE`), `log_event_type`, `event_timestamp`, `odometer_km`, `location_name`, `fuel_level_note`, `remarks`, `recorded_by_user_id` (FK `SET NULL`).

---

### Module E & F — Trip Documentation & Vehicle Inspections

- `trip_documents`: `document_id` (PK), `reservation_id` (FK `RESTRICT`), `trip_id` (FK `SET NULL`), `document_type` (`Daily_Trip_Ticket`, `Vehicle_Inspection_Checklist`, `Four_View_Sketch`, `Gate_Pass`), `control_number` (`UNIQUE`), `template_code`, `document_status` (`Draft`, `Ready`, `Printed`, `Signed`, `Archived`, `Voided`), `prepared_by_user_id` (FK `SET NULL`), `prepared_at`, `last_printed_at`, `print_count`.
- `trip_tickets`: `trip_ticket_id` (PK), `document_id` (`UNIQUE` FK `CASCADE`), `driver_employee_id` (FK `SET NULL`), `driver_name_snapshot`, `trip_date`, `destination`, `vehicle_label_snapshot`, `purpose`, `passengers`, `km_reading_departure`, `time_departure`, `km_reading_arrived`, `time_arrived` (`CHECK arrived_km >= departure_km`), `conforme_name`, `driver_signature_ref`, `released_by_name`, `released_by_signature_ref`, `noted_by_name`, `noted_by_signature_ref`, `approved_by_name`, `approved_by_signature_ref`.
- `trip_ticket_fuel_entries`: `fuel_entry_id` (PK), `trip_ticket_id` (FK `CASCADE`), `fuel_category` (`Diesel`, `Super`, `Unleaded`, `Others`), `is_checked`, `liters` (`CHECK >= 0.00`), `other_fuel_specify`, `UNIQUE(trip_ticket_id, fuel_category)`.
- `gate_passes`: `gate_pass_id` (PK), `document_id` (`UNIQUE` FK `CASCADE`), `slot_number` (`CHECK IN (1, 2)`), `control_no` (`UNIQUE`), `pass_date`, `time_out`, `time_in`, `personnel_employee_id` (FK `SET NULL`), `personnel_name`, `position_title`, `division_name`, `destination`, `purpose`, `employee_signature_ref`, `responsible_person_name`, `responsible_signature_ref`, `approved_by_name`, `approved_signature_ref`.
- `inspection_checklist_items`: `checklist_item_id` (PK), `item_number`, `item_code` (`UNIQUE`), `item_label`, `category_group`, `requires_status_mark`, `sort_order` (`UNIQUE`), `is_active`.
- `vehicle_inspections`: `inspection_id` (PK), `document_id` (`UNIQUE` FK `SET NULL`), `vehicle_id` (FK `RESTRICT`), `reservation_id` (FK `SET NULL`), `trip_id` (FK `SET NULL`), `inspection_stage` (`Pre_Departure`, `Post_Trip`, `Periodic_Audit`), `inspector_employee_id` (FK `SET NULL`), `driver_employee_id` (FK `SET NULL`), `driver_name_snapshot`, `driver_cellphone`, `plate_or_body_no`, `dispatched_at`, `odometer_km`, `car_washed`, `overall_condition`, `general_remarks`, `checked_by_name`, `checked_by_signature_ref`, `approved_by_name`, `approved_by_signature_ref`, `inspected_at`.
- `vehicle_inspection_results`: `result_id` (PK), `inspection_id` (FK `CASCADE`), `checklist_item_id` (FK `RESTRICT`), `status_mark` (`V`, `X`, `N/A`), `remarks`, `defect_reported`, `UNIQUE(inspection_id, checklist_item_id)`.
- `vehicle_four_view_sketches`: `sketch_id` (PK), `document_id` (`UNIQUE` FK `CASCADE`), `inspection_id` (FK `SET NULL`), `vehicle_id` (FK `RESTRICT`), `inspector_employee_id` (FK `SET NULL`), `inspected_at`, `overall_notes`, `inspector_signature_ref`.
- `vehicle_sketch_damage_marks`: `damage_mark_id` (PK), `sketch_id` (FK `CASCADE`), `mark_uuid` (`CHAR(36)` `UNIQUE`), `vehicle_view` (`front`, `rear`, `left`, `right`), `coord_x` (`DECIMAL(6,4)` `CHECK 0..1`), `coord_y` (`DECIMAL(6,4)` `CHECK 0..1`), `damage_type`, `severity`, `description`.

---

### Module G & H — Maintenance, Notifications & Audit Trails

- `maintenance_types`: `maintenance_type_id` (PK), `type_code` (`UNIQUE`), `type_name` (`UNIQUE`), `is_preventive`, `default_interval_days`, `default_interval_km`, `description`, `is_active`.
- `service_providers`: `provider_id` (PK), `provider_name` (`UNIQUE`), `contact_person`, `phone_number`, `email`, `address`, `is_in_house`, `is_active`.
- `maintenance_schedules`: `schedule_id` (PK), `vehicle_id` (FK `RESTRICT`), `maintenance_type_id` (FK `RESTRICT`), `scheduled_date`, `target_odometer_km`, `schedule_status`, `notes`, `created_by_user_id` (FK `SET NULL`).
- `maintenance_records`: `maintenance_id` (PK), `vehicle_id` (FK `RESTRICT`), `schedule_id` (FK `SET NULL`), `maintenance_type_id` (FK `RESTRICT`), `service_provider_id` (FK `RESTRICT`), `recorded_by_user_id` (FK `SET NULL`), `maintenance_date`, `completion_date`, `odometer_at_service_km`, `labor_cost`, `other_cost`, `next_maintenance_date`, `next_maintenance_odometer_km`, `maintenance_status`, `invoice_reference`, `remarks`.
- `maintenance_parts_replaced`: `part_item_id` (PK), `maintenance_id` (FK `CASCADE`), `part_name`, `part_number`, `quantity` (`CHECK > 0`), `unit_cost` (`CHECK >= 0`), `warranty_months`, `notes`.
- `notifications`: `notification_id` (PK), `recipient_user_id` (FK `CASCADE`), `notification_type`, `title`, `message`, `related_entity_type`, `related_entity_id`, `is_read`, `read_at`, `created_at`.
- `user_activity_logs`: `activity_log_id` (PK), `user_id` (FK `SET NULL`), `activity_type`, `module_name`, `description`, `target_entity_type`, `target_entity_id`, `ip_address`, `created_at`.
- `system_audit_logs`: `audit_log_id` (PK), `actor_user_id` (FK `SET NULL`), `action_type`, `table_name`, `record_pk`, `old_values_json` (`JSON`), `new_values_json` (`JSON`), `change_reason`, `ip_address`, `created_at`.

---

## Importing into MySQL Workbench

Execute the SQL scripts in numeric order (`File → Run SQL Script...`):
1. `database/01_schema_panelco_vista_db.sql`
2. `database/02_seed_reference_and_sample_data.sql`
3. `database/03_security_and_views.sql`
4. `database/04_testing_and_validation.sql`
