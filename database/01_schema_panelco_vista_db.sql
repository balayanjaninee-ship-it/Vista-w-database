-- ============================================================================
-- PANELCO III VISTA (Vehicle Information, Scheduling, Tracking, & Admin)
-- File: 01_schema_panelco_vista_db.sql
-- Target RDBMS: MySQL 8.0+ (InnoDB, utf8mb4_unicode_ci)
-- Purpose: Complete 3NF normalized database schema, constraints, indexes,
--          overlap-prevention triggers, and transactional stored procedures.
-- ============================================================================

SET NAMES utf8mb4;
SET TIME_ZONE = '+08:00'; -- Asia/Manila (PANELCO III local operational timezone)

CREATE DATABASE IF NOT EXISTS `panelco_vista_db`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `panelco_vista_db`;

-- ============================================================================
-- MODULE A: USER MANAGEMENT, DEPARTMENTS, RBAC & LOGIN AUDITING
-- ============================================================================

CREATE TABLE `departments` (
  `department_id`     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `department_code`   VARCHAR(20)     NOT NULL,
  `department_name`   VARCHAR(120)    NOT NULL,
  `office_location`   VARCHAR(160)    NOT NULL DEFAULT 'Main Office - Nancayasan, Urdaneta City',
  `contact_extension` VARCHAR(30)     NULL,
  `is_active`         TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`department_id`),
  UNIQUE KEY `uq_departments_code` (`department_code`),
  UNIQUE KEY `uq_departments_name` (`department_name`),
  KEY `idx_departments_active` (`is_active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `employees` (
  `employee_id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `employee_code`         VARCHAR(30)     NOT NULL,
  `department_id`         BIGINT UNSIGNED NOT NULL,
  `first_name`            VARCHAR(80)     NOT NULL,
  `middle_name`           VARCHAR(80)     NULL,
  `last_name`             VARCHAR(80)     NOT NULL,
  `position_title`        VARCHAR(120)    NOT NULL,
  `division_name`         VARCHAR(120)    NULL,
  `work_email`            VARCHAR(160)    NOT NULL,
  `mobile_number`         VARCHAR(30)     NULL,
  `employment_status`     ENUM('Active','On Leave','Inactive','Separated') NOT NULL DEFAULT 'Active',
  `is_licensed_driver`    TINYINT(1)      NOT NULL DEFAULT 0,
  `driver_license_no`     VARCHAR(40)     NULL,
  `driver_license_expiry` DATE            NULL,
  `created_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`employee_id`),
  UNIQUE KEY `uq_employees_code` (`employee_code`),
  UNIQUE KEY `uq_employees_email` (`work_email`),
  UNIQUE KEY `uq_employees_license_no` (`driver_license_no`),
  KEY `idx_employees_dept` (`department_id`),
  KEY `idx_employees_driver` (`is_licensed_driver`, `employment_status`),
  KEY `idx_employees_name` (`last_name`, `first_name`),
  CONSTRAINT `fk_employees_department`
    FOREIGN KEY (`department_id`) REFERENCES `departments` (`department_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `chk_employees_driver_license`
    CHECK (`is_licensed_driver` = 0 OR `driver_license_no` IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `users` (
  `user_id`               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `employee_id`           BIGINT UNSIGNED NOT NULL,
  `username`              VARCHAR(60)     NOT NULL,
  `password_hash`         VARCHAR(255)    NOT NULL COMMENT 'Argon2id or bcrypt hash generated application-side',
  `hash_algorithm`        ENUM('argon2id','bcrypt') NOT NULL DEFAULT 'argon2id',
  `must_change_password`  TINYINT(1)      NOT NULL DEFAULT 1,
  `account_status`        ENUM('Active','Pending','Suspended','Locked','Deactivated') NOT NULL DEFAULT 'Pending',
  `online_status`         ENUM('Online','Offline','Away') NOT NULL DEFAULT 'Offline',
  `failed_login_attempts` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `locked_until`          DATETIME        NULL,
  `last_login_at`         DATETIME        NULL,
  `password_changed_at`   DATETIME        NULL,
  `created_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `uq_users_employee` (`employee_id`),
  UNIQUE KEY `uq_users_username` (`username`),
  KEY `idx_users_status` (`account_status`),
  CONSTRAINT `fk_users_employee`
    FOREIGN KEY (`employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `chk_users_password_hash_len`
    CHECK (CHAR_LENGTH(`password_hash`) >= 32)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `roles` (
  `role_id`        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `role_code`      VARCHAR(40)     NOT NULL,
  `role_name`      VARCHAR(80)     NOT NULL,
  `description`    VARCHAR(300)    NULL,
  `is_system_role` TINYINT(1)      NOT NULL DEFAULT 0,
  `is_active`      TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`role_id`),
  UNIQUE KEY `uq_roles_code` (`role_code`),
  UNIQUE KEY `uq_roles_name` (`role_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `permissions` (
  `permission_id`   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `permission_code` VARCHAR(80)     NOT NULL,
  `module_name`     VARCHAR(60)     NOT NULL,
  `action_name`     VARCHAR(40)     NOT NULL,
  `description`     VARCHAR(255)    NULL,
  `created_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`permission_id`),
  UNIQUE KEY `uq_permissions_code` (`permission_code`),
  KEY `idx_permissions_module` (`module_name`, `action_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `role_permissions` (
  `role_id`       BIGINT UNSIGNED NOT NULL,
  `permission_id` BIGINT UNSIGNED NOT NULL,
  `granted_by`    BIGINT UNSIGNED NULL,
  `granted_at`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`role_id`, `permission_id`),
  KEY `idx_rp_permission` (`permission_id`),
  CONSTRAINT `fk_rp_role`
    FOREIGN KEY (`role_id`) REFERENCES `roles` (`role_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_rp_permission`
    FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`permission_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_rp_granted_by`
    FOREIGN KEY (`granted_by`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `user_roles` (
  `user_id`     BIGINT UNSIGNED NOT NULL,
  `role_id`     BIGINT UNSIGNED NOT NULL,
  `is_primary`  TINYINT(1)      NOT NULL DEFAULT 0,
  `assigned_by` BIGINT UNSIGNED NULL,
  `assigned_at` DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`, `role_id`),
  KEY `idx_ur_role` (`role_id`),
  CONSTRAINT `fk_ur_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_ur_role`
    FOREIGN KEY (`role_id`) REFERENCES `roles` (`role_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_ur_assigned_by`
    FOREIGN KEY (`assigned_by`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `user_preferences` (
  `user_id`                        BIGINT UNSIGNED NOT NULL,
  `email_notifications_enabled`    TINYINT(1)      NOT NULL DEFAULT 1,
  `maintenance_reminders_enabled`  TINYINT(1)      NOT NULL DEFAULT 1,
  `trip_reminders_enabled`         TINYINT(1)      NOT NULL DEFAULT 1,
  `overdue_alerts_enabled`         TINYINT(1)      NOT NULL DEFAULT 1,
  `updated_at`                     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`),
  CONSTRAINT `fk_user_prefs_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `login_audit_logs` (
  `login_log_id`       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`            BIGINT UNSIGNED NULL,
  `attempted_username` VARCHAR(60)     NOT NULL,
  `login_result`       ENUM('Success','Invalid_Credentials','Account_Locked','Account_Inactive','Logout') NOT NULL,
  `ip_address`         VARCHAR(45)     NULL,
  `user_agent`         VARCHAR(512)    NULL,
  `failure_reason`     VARCHAR(255)    NULL,
  `occurred_at`        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`login_log_id`),
  KEY `idx_login_user_time` (`user_id`, `occurred_at`),
  KEY `idx_login_username_time` (`attempted_username`, `occurred_at`),
  CONSTRAINT `fk_login_audit_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- MODULE B: VEHICLE MANAGEMENT, COMPLIANCE, MEDIA & STATUS HISTORY
-- ============================================================================

CREATE TABLE `vehicle_categories` (
  `category_id`   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `category_code` VARCHAR(30)     NOT NULL,
  `category_name` VARCHAR(80)     NOT NULL,
  `description`   VARCHAR(300)    NULL,
  `is_active`     TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`category_id`),
  UNIQUE KEY `uq_vcat_code` (`category_code`),
  UNIQUE KEY `uq_vcat_name` (`category_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicles` (
  `vehicle_id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `asset_code`             VARCHAR(30)     NOT NULL,
  `vin`                    VARCHAR(30)     NOT NULL,
  `plate_number`           VARCHAR(20)     NOT NULL,
  `body_number`            VARCHAR(30)     NULL,
  `make`                   VARCHAR(60)     NOT NULL,
  `model`                  VARCHAR(80)     NOT NULL,
  `year_model`             SMALLINT UNSIGNED NOT NULL,
  `color`                  VARCHAR(40)     NOT NULL,
  `category_id`            BIGINT UNSIGNED NOT NULL,
  `assigned_department_id` BIGINT UNSIGNED NOT NULL,
  `custodian_employee_id`  BIGINT UNSIGNED NULL,
  `fuel_type`              ENUM('Diesel','Unleaded','Super','Premium','Electric','Hybrid','Other') NOT NULL DEFAULT 'Diesel',
  `seating_capacity`       SMALLINT UNSIGNED NOT NULL DEFAULT 5,
  `transmission_type`      ENUM('Manual','Automatic','CVT') NOT NULL DEFAULT 'Manual',
  `engine_displacement_cc` SMALLINT UNSIGNED NULL,
  `current_odometer_km`    DECIMAL(10,1)   NOT NULL DEFAULT 0.0,
  `operational_status`     ENUM('Available','Reserved','In Use','Under Maintenance','Out of Service') NOT NULL DEFAULT 'Available',
  `condition_rating`       ENUM('Excellent','Good','Fair','Needs Attention','Damaged') NOT NULL DEFAULT 'Good',
  `remarks`                TEXT            NULL,
  `is_active`              TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`             DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`             DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`vehicle_id`),
  UNIQUE KEY `uq_vehicles_asset_code` (`asset_code`),
  UNIQUE KEY `uq_vehicles_vin` (`vin`),
  UNIQUE KEY `uq_vehicles_plate` (`plate_number`),
  KEY `idx_vehicles_category` (`category_id`),
  KEY `idx_vehicles_dept` (`assigned_department_id`),
  KEY `idx_vehicles_status` (`operational_status`, `is_active`),
  KEY `idx_vehicles_custodian` (`custodian_employee_id`),
  CONSTRAINT `fk_vehicles_category`
    FOREIGN KEY (`category_id`) REFERENCES `vehicle_categories` (`category_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_vehicles_department`
    FOREIGN KEY (`assigned_department_id`) REFERENCES `departments` (`department_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_vehicles_custodian`
    FOREIGN KEY (`custodian_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_vehicles_year` CHECK (`year_model` BETWEEN 1980 AND 2100),
  CONSTRAINT `chk_vehicles_seats` CHECK (`seating_capacity` >= 1),
  CONSTRAINT `chk_vehicles_odo` CHECK (`current_odometer_km` >= 0.0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_registrations` (
  `registration_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `vehicle_id`         BIGINT UNSIGNED NOT NULL,
  `lto_cr_number`      VARCHAR(60)     NOT NULL,
  `lto_or_number`      VARCHAR(60)     NOT NULL,
  `registration_date`  DATE            NOT NULL,
  `expiration_date`    DATE            NOT NULL,
  `is_current`         TINYINT(1)      NOT NULL DEFAULT 1,
  `document_file_path` VARCHAR(255)    NULL,
  `created_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`registration_id`),
  UNIQUE KEY `uq_vreg_or_number` (`lto_or_number`),
  KEY `idx_vreg_vehicle_current` (`vehicle_id`, `is_current`),
  KEY `idx_vreg_expiry` (`expiration_date`),
  CONSTRAINT `fk_vreg_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `chk_vreg_dates` CHECK (`expiration_date` > `registration_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_insurances` (
  `insurance_id`       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `vehicle_id`         BIGINT UNSIGNED NOT NULL,
  `provider_name`      VARCHAR(120)    NOT NULL,
  `policy_number`      VARCHAR(80)     NOT NULL,
  `coverage_type`      ENUM('CTPL','Comprehensive','Third-Party') NOT NULL DEFAULT 'Comprehensive',
  `effective_date`     DATE            NOT NULL,
  `expiration_date`    DATE            NOT NULL,
  `is_current`         TINYINT(1)      NOT NULL DEFAULT 1,
  `document_file_path` VARCHAR(255)    NULL,
  `created_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`insurance_id`),
  UNIQUE KEY `uq_vins_policy` (`policy_number`),
  KEY `idx_vins_vehicle_current` (`vehicle_id`, `is_current`),
  KEY `idx_vins_expiry` (`expiration_date`),
  CONSTRAINT `fk_vins_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `chk_vins_dates` CHECK (`expiration_date` > `effective_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_media` (
  `media_id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `vehicle_id`       BIGINT UNSIGNED NOT NULL,
  `media_type`       ENUM('Thumbnail','Exterior_Photo','Four_View_Template','Model_3D_GLB','Supporting_Document') NOT NULL,
  `title`            VARCHAR(140)    NOT NULL,
  `file_url`         VARCHAR(255)    NOT NULL,
  `mime_type`        VARCHAR(80)     NULL,
  `is_primary`       TINYINT(1)      NOT NULL DEFAULT 0,
  `uploaded_by_user` BIGINT UNSIGNED NULL,
  `created_at`       DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`       DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`media_id`),
  KEY `idx_vmedia_vehicle_type` (`vehicle_id`, `media_type`),
  CONSTRAINT `fk_vmedia_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_vmedia_uploader`
    FOREIGN KEY (`uploaded_by_user`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_status_history` (
  `history_id`       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `vehicle_id`       BIGINT UNSIGNED NOT NULL,
  `previous_status`  ENUM('Available','Reserved','In Use','Under Maintenance','Out of Service') NULL,
  `new_status`       ENUM('Available','Reserved','In Use','Under Maintenance','Out of Service') NOT NULL,
  `change_reason`    VARCHAR(255)    NULL,
  `reference_type`   ENUM('Reservation','Trip','Maintenance','Inspection','Manual_Update') NOT NULL DEFAULT 'Manual_Update',
  `reference_id`     BIGINT UNSIGNED NULL,
  `changed_by_user`  BIGINT UNSIGNED NULL,
  `changed_at`       DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`history_id`),
  KEY `idx_vsh_vehicle_time` (`vehicle_id`, `changed_at`),
  CONSTRAINT `fk_vsh_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_vsh_user`
    FOREIGN KEY (`changed_by_user`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- MODULE C: VEHICLE AVAILABILITY AND RESERVATION
-- ============================================================================

CREATE TABLE `reservations` (
  `reservation_id`                   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `reservation_code`                 VARCHAR(32)     NOT NULL,
  `vehicle_id`                       BIGINT UNSIGNED NOT NULL,
  `requesting_user_id`               BIGINT UNSIGNED NOT NULL,
  `requesting_department_id`         BIGINT UNSIGNED NOT NULL,
  `assigned_driver_id`               BIGINT UNSIGNED NULL,
  `destination`                      VARCHAR(255)    NOT NULL,
  `purpose_of_travel`                VARCHAR(500)    NOT NULL,
  `passenger_list`                   TEXT            NULL,
  `passenger_count`                  SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  `scheduled_departure_at`           DATETIME        NOT NULL,
  `scheduled_return_at`              DATETIME        NOT NULL,
  `reservation_status`               ENUM('Pending','Approved','Rejected','Cancelled','Scheduled','Completed') NOT NULL DEFAULT 'Pending',
  `reviewed_by_user_id`              BIGINT UNSIGNED NULL,
  `reviewed_at`                      DATETIME        NULL,
  `approval_remarks`                 VARCHAR(500)    NULL,
  `rejection_or_cancellation_reason` VARCHAR(500)    NULL,
  `created_at`                       DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`                       DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`reservation_id`),
  UNIQUE KEY `uq_reservations_code` (`reservation_code`),
  KEY `idx_res_vehicle_window` (`vehicle_id`, `reservation_status`, `scheduled_departure_at`, `scheduled_return_at`),
  KEY `idx_res_requester` (`requesting_user_id`, `reservation_status`),
  KEY `idx_res_department` (`requesting_department_id`),
  KEY `idx_res_driver` (`assigned_driver_id`),
  KEY `idx_res_reviewer` (`reviewed_by_user_id`),
  CONSTRAINT `fk_res_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_res_requester`
    FOREIGN KEY (`requesting_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_res_department`
    FOREIGN KEY (`requesting_department_id`) REFERENCES `departments` (`department_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_res_driver`
    FOREIGN KEY (`assigned_driver_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_res_reviewer`
    FOREIGN KEY (`reviewed_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_res_schedule_window`
    CHECK (`scheduled_return_at` > `scheduled_departure_at`),
  CONSTRAINT `chk_res_passenger_count`
    CHECK (`passenger_count` >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `reservation_status_history` (
  `res_history_id`     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `reservation_id`     BIGINT UNSIGNED NOT NULL,
  `previous_status`    ENUM('Pending','Approved','Rejected','Cancelled','Scheduled','Completed') NULL,
  `new_status`         ENUM('Pending','Approved','Rejected','Cancelled','Scheduled','Completed') NOT NULL,
  `changed_by_user_id` BIGINT UNSIGNED NULL,
  `remarks`            VARCHAR(500)    NULL,
  `changed_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`res_history_id`),
  KEY `idx_rsh_reservation_time` (`reservation_id`, `changed_at`),
  CONSTRAINT `fk_rsh_reservation`
    FOREIGN KEY (`reservation_id`) REFERENCES `reservations` (`reservation_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_rsh_user`
    FOREIGN KEY (`changed_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- MODULE D: VEHICLE MONITORING (TRIPS & DEPARTURE/ARRIVAL LOGS)
-- ============================================================================

CREATE TABLE `trips` (
  `trip_id`                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `trip_code`              VARCHAR(32)     NOT NULL,
  `reservation_id`         BIGINT UNSIGNED NULL,
  `vehicle_id`             BIGINT UNSIGNED NOT NULL,
  `driver_employee_id`     BIGINT UNSIGNED NOT NULL,
  `dispatched_by_user_id`  BIGINT UNSIGNED NULL,
  `destination`            VARCHAR(255)    NOT NULL,
  `scheduled_departure_at` DATETIME        NOT NULL,
  `expected_return_at`     DATETIME        NOT NULL,
  `actual_departure_at`    DATETIME        NULL,
  `actual_return_at`       DATETIME        NULL,
  `odometer_start_km`      DECIMAL(10,1)   NULL,
  `odometer_end_km`        DECIMAL(10,1)   NULL,
  `trip_status`            ENUM('Scheduled','Departed','Returned','Completed','Overdue','Cancelled') NOT NULL DEFAULT 'Scheduled',
  `notes`                  TEXT            NULL,
  `created_at`             DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`             DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`trip_id`),
  UNIQUE KEY `uq_trips_code` (`trip_code`),
  UNIQUE KEY `uq_trips_reservation` (`reservation_id`),
  KEY `idx_trips_status_return` (`trip_status`, `expected_return_at`),
  KEY `idx_trips_vehicle_time` (`vehicle_id`, `scheduled_departure_at`),
  KEY `idx_trips_driver` (`driver_employee_id`),
  CONSTRAINT `fk_trips_reservation`
    FOREIGN KEY (`reservation_id`) REFERENCES `reservations` (`reservation_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_trips_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_trips_driver`
    FOREIGN KEY (`driver_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_trips_dispatcher`
    FOREIGN KEY (`dispatched_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_trips_expected_window`
    CHECK (`expected_return_at` > `scheduled_departure_at`),
  CONSTRAINT `chk_trips_actual_window`
    CHECK (`actual_return_at` IS NULL OR `actual_departure_at` IS NULL OR `actual_return_at` >= `actual_departure_at`),
  CONSTRAINT `chk_trips_odometer`
    CHECK (`odometer_end_km` IS NULL OR `odometer_start_km` IS NULL OR `odometer_end_km` >= `odometer_start_km`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `trip_logs` (
  `trip_log_id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `trip_id`             BIGINT UNSIGNED NOT NULL,
  `log_event_type`      ENUM('Scheduled','Pre_Departure_Cleared','Departed','Checkpoint_Update','Delay_Reported','Overdue_Flagged','Returned','Completed','Cancelled') NOT NULL,
  `event_timestamp`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `odometer_km`         DECIMAL(10,1)   NULL,
  `location_name`       VARCHAR(200)    NULL,
  `fuel_level_note`     VARCHAR(60)     NULL,
  `remarks`             TEXT            NULL,
  `recorded_by_user_id` BIGINT UNSIGNED NULL,
  `created_at`          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`trip_log_id`),
  KEY `idx_triplogs_trip_time` (`trip_id`, `event_timestamp`),
  KEY `idx_triplogs_event` (`log_event_type`),
  CONSTRAINT `fk_triplogs_trip`
    FOREIGN KEY (`trip_id`) REFERENCES `trips` (`trip_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_triplogs_user`
    FOREIGN KEY (`recorded_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- MODULE E & F: TRIP DOCUMENTATION & VEHICLE INSPECTION
-- ============================================================================

CREATE TABLE `trip_documents` (
  `document_id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `reservation_id`      BIGINT UNSIGNED NOT NULL,
  `trip_id`             BIGINT UNSIGNED NULL,
  `document_type`       ENUM('Daily_Trip_Ticket','Vehicle_Inspection_Checklist','Four_View_Sketch','Gate_Pass') NOT NULL,
  `control_number`      VARCHAR(40)     NOT NULL,
  `template_code`       VARCHAR(40)     NOT NULL,
  `document_status`     ENUM('Draft','Ready','Printed','Signed','Archived','Voided') NOT NULL DEFAULT 'Draft',
  `prepared_by_user_id` BIGINT UNSIGNED NULL,
  `prepared_at`         DATETIME        NULL,
  `last_printed_at`     DATETIME        NULL,
  `print_count`         INT UNSIGNED    NOT NULL DEFAULT 0,
  `created_at`          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`document_id`),
  UNIQUE KEY `uq_trip_docs_control` (`control_number`),
  KEY `idx_trip_docs_res_type` (`reservation_id`, `document_type`),
  KEY `idx_trip_docs_trip` (`trip_id`),
  CONSTRAINT `fk_tdocs_reservation`
    FOREIGN KEY (`reservation_id`) REFERENCES `reservations` (`reservation_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_tdocs_trip`
    FOREIGN KEY (`trip_id`) REFERENCES `trips` (`trip_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_tdocs_prepared_by`
    FOREIGN KEY (`prepared_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `trip_tickets` (
  `trip_ticket_id`            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `document_id`               BIGINT UNSIGNED NOT NULL,
  `driver_employee_id`        BIGINT UNSIGNED NULL,
  `driver_name_snapshot`      VARCHAR(150)    NOT NULL,
  `trip_date`                 DATE            NOT NULL,
  `destination`               VARCHAR(255)    NOT NULL,
  `vehicle_label_snapshot`    VARCHAR(150)    NOT NULL,
  `purpose`                   VARCHAR(500)    NOT NULL,
  `passengers`                TEXT            NULL,
  `km_reading_departure`      DECIMAL(10,1)   NULL,
  `time_departure`            TIME            NULL,
  `km_reading_arrived`        DECIMAL(10,1)   NULL,
  `time_arrived`              TIME            NULL,
  `conforme_name`             VARCHAR(150)    NULL,
  `driver_signature_ref`      VARCHAR(255)    NULL,
  `released_by_name`          VARCHAR(150)    NULL,
  `released_by_signature_ref` VARCHAR(255)    NULL,
  `noted_by_name`             VARCHAR(150)    NULL,
  `noted_by_signature_ref`    VARCHAR(255)    NULL,
  `approved_by_name`          VARCHAR(150)    NULL,
  `approved_by_signature_ref` VARCHAR(255)    NULL,
  `created_at`                DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`                DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`trip_ticket_id`),
  UNIQUE KEY `uq_tt_document` (`document_id`),
  KEY `idx_tt_driver_date` (`driver_employee_id`, `trip_date`),
  CONSTRAINT `fk_tt_document`
    FOREIGN KEY (`document_id`) REFERENCES `trip_documents` (`document_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_tt_driver`
    FOREIGN KEY (`driver_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_tt_km`
    CHECK (`km_reading_arrived` IS NULL OR `km_reading_departure` IS NULL OR `km_reading_arrived` >= `km_reading_departure`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `trip_ticket_fuel_entries` (
  `fuel_entry_id`      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `trip_ticket_id`     BIGINT UNSIGNED NOT NULL,
  `fuel_category`      ENUM('Diesel','Super','Unleaded','Others') NOT NULL,
  `is_checked`         TINYINT(1)      NOT NULL DEFAULT 0,
  `liters`             DECIMAL(8,2)    NOT NULL DEFAULT 0.00,
  `other_fuel_specify` VARCHAR(80)     NULL,
  `created_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`fuel_entry_id`),
  UNIQUE KEY `uq_ttfe_ticket_cat` (`trip_ticket_id`, `fuel_category`),
  CONSTRAINT `fk_ttfe_ticket`
    FOREIGN KEY (`trip_ticket_id`) REFERENCES `trip_tickets` (`trip_ticket_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `chk_ttfe_liters` CHECK (`liters` >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `gate_passes` (
  `gate_pass_id`               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `document_id`                BIGINT UNSIGNED NOT NULL,
  `slot_number`                TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1 or 2 for dual gate pass sheet',
  `control_no`                 VARCHAR(40)     NOT NULL,
  `pass_date`                  DATE            NOT NULL,
  `time_out`                   TIME            NULL,
  `time_in`                    TIME            NULL,
  `personnel_employee_id`      BIGINT UNSIGNED NULL,
  `personnel_name`             VARCHAR(150)    NOT NULL,
  `position_title`             VARCHAR(120)    NULL,
  `division_name`              VARCHAR(120)    NULL,
  `destination`                VARCHAR(255)    NOT NULL,
  `purpose`                    VARCHAR(500)    NOT NULL,
  `employee_signature_ref`     VARCHAR(255)    NULL,
  `responsible_person_name`    VARCHAR(150)    NULL,
  `responsible_signature_ref`  VARCHAR(255)    NULL,
  `approved_by_name`           VARCHAR(150)    NULL,
  `approved_signature_ref`     VARCHAR(255)    NULL,
  `created_at`                 DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`                 DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`gate_pass_id`),
  UNIQUE KEY `uq_gp_document` (`document_id`),
  UNIQUE KEY `uq_gp_control_no` (`control_no`),
  KEY `idx_gp_date` (`pass_date`),
  KEY `idx_gp_personnel` (`personnel_employee_id`),
  CONSTRAINT `fk_gp_document`
    FOREIGN KEY (`document_id`) REFERENCES `trip_documents` (`document_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_gp_personnel`
    FOREIGN KEY (`personnel_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_gp_slot` CHECK (`slot_number` IN (1, 2))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `inspection_checklist_items` (
  `checklist_item_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `item_number`          TINYINT UNSIGNED NULL,
  `item_code`            VARCHAR(30)     NOT NULL,
  `item_label`           VARCHAR(150)    NOT NULL,
  `category_group`       ENUM('Safety_Mechanical','Lighting_Electrical','Fluids_Engine','Body_Glass','Accessories_Documents','Cleanliness') NOT NULL,
  `requires_status_mark` TINYINT(1)      NOT NULL DEFAULT 1,
  `sort_order`           SMALLINT UNSIGNED NOT NULL,
  `is_active`            TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`           DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`           DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`checklist_item_id`),
  UNIQUE KEY `uq_ici_code` (`item_code`),
  UNIQUE KEY `uq_ici_sort` (`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_inspections` (
  `inspection_id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `document_id`               BIGINT UNSIGNED NULL,
  `vehicle_id`                BIGINT UNSIGNED NOT NULL,
  `reservation_id`            BIGINT UNSIGNED NULL,
  `trip_id`                   BIGINT UNSIGNED NULL,
  `inspection_stage`          ENUM('Pre_Departure','Post_Trip','Periodic_Audit') NOT NULL DEFAULT 'Pre_Departure',
  `inspector_employee_id`     BIGINT UNSIGNED NULL,
  `driver_employee_id`        BIGINT UNSIGNED NULL,
  `driver_name_snapshot`      VARCHAR(150)    NOT NULL,
  `driver_cellphone`          VARCHAR(30)     NULL,
  `plate_or_body_no`          VARCHAR(40)     NOT NULL,
  `dispatched_at`             DATETIME        NULL,
  `odometer_km`               DECIMAL(10,1)   NULL,
  `car_washed`                ENUM('Yes','No','N/A') NOT NULL DEFAULT 'N/A',
  `overall_condition`         ENUM('Operational','Operational_With_Minor_Remarks','Defective_Needs_Attention','Unsafe_Hold') NOT NULL DEFAULT 'Operational',
  `general_remarks`           TEXT            NULL,
  `checked_by_name`           VARCHAR(150)    NULL,
  `checked_by_signature_ref`  VARCHAR(255)    NULL,
  `approved_by_name`          VARCHAR(150)    NULL,
  `approved_by_signature_ref` VARCHAR(255)    NULL,
  `inspected_at`              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at`                DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`                DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`inspection_id`),
  UNIQUE KEY `uq_vinsp_document` (`document_id`),
  KEY `idx_vinsp_vehicle_time` (`vehicle_id`, `inspected_at`),
  KEY `idx_vinsp_reservation` (`reservation_id`),
  KEY `idx_vinsp_trip` (`trip_id`),
  KEY `idx_vinsp_stage_cond` (`inspection_stage`, `overall_condition`),
  CONSTRAINT `fk_vinsp_document`
    FOREIGN KEY (`document_id`) REFERENCES `trip_documents` (`document_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_vinsp_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_vinsp_reservation`
    FOREIGN KEY (`reservation_id`) REFERENCES `reservations` (`reservation_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_vinsp_trip`
    FOREIGN KEY (`trip_id`) REFERENCES `trips` (`trip_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_vinsp_inspector`
    FOREIGN KEY (`inspector_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_vinsp_driver`
    FOREIGN KEY (`driver_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_vinsp_odo` CHECK (`odometer_km` IS NULL OR `odometer_km` >= 0.0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_inspection_results` (
  `result_id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `inspection_id`     BIGINT UNSIGNED NOT NULL,
  `checklist_item_id` BIGINT UNSIGNED NOT NULL,
  `status_mark`       ENUM('V','X','N/A') NULL COMMENT 'V = Operational, X = Defective/Missing/Needs Attention',
  `remarks`           VARCHAR(255)    NULL,
  `defect_reported`   TINYINT(1)      NOT NULL DEFAULT 0,
  `created_at`        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`result_id`),
  UNIQUE KEY `uq_vir_insp_item` (`inspection_id`, `checklist_item_id`),
  KEY `idx_vir_defect` (`defect_reported`),
  CONSTRAINT `fk_vir_inspection`
    FOREIGN KEY (`inspection_id`) REFERENCES `vehicle_inspections` (`inspection_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_vir_item`
    FOREIGN KEY (`checklist_item_id`) REFERENCES `inspection_checklist_items` (`checklist_item_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_four_view_sketches` (
  `sketch_id`               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `document_id`             BIGINT UNSIGNED NOT NULL,
  `inspection_id`           BIGINT UNSIGNED NULL,
  `vehicle_id`              BIGINT UNSIGNED NOT NULL,
  `inspector_employee_id`   BIGINT UNSIGNED NULL,
  `inspected_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `overall_notes`           TEXT            NULL,
  `inspector_signature_ref` VARCHAR(255)    NULL,
  `created_at`              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`sketch_id`),
  UNIQUE KEY `uq_fvsketch_document` (`document_id`),
  KEY `idx_fvsketch_vehicle_time` (`vehicle_id`, `inspected_at`),
  KEY `idx_fvsketch_inspection` (`inspection_id`),
  CONSTRAINT `fk_fvsketch_document`
    FOREIGN KEY (`document_id`) REFERENCES `trip_documents` (`document_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `fk_fvsketch_inspection`
    FOREIGN KEY (`inspection_id`) REFERENCES `vehicle_inspections` (`inspection_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_fvsketch_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_fvsketch_inspector`
    FOREIGN KEY (`inspector_employee_id`) REFERENCES `employees` (`employee_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vehicle_sketch_damage_marks` (
  `damage_mark_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `sketch_id`      BIGINT UNSIGNED NOT NULL,
  `mark_uuid`      CHAR(36)        NOT NULL,
  `vehicle_view`   ENUM('front','rear','left','right') NOT NULL,
  `coord_x`        DECIMAL(6,4)    NOT NULL,
  `coord_y`        DECIMAL(6,4)    NOT NULL,
  `damage_type`    ENUM('Scratch','Dent','Crack','Missing_Part','Paint_Chip','Other') NOT NULL DEFAULT 'Other',
  `severity`       ENUM('Minor','Moderate','Major') NOT NULL DEFAULT 'Minor',
  `description`    VARCHAR(255)    NULL,
  `created_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`damage_mark_id`),
  UNIQUE KEY `uq_vsdm_uuid` (`mark_uuid`),
  KEY `idx_vsdm_sketch_view` (`sketch_id`, `vehicle_view`),
  CONSTRAINT `fk_vsdm_sketch`
    FOREIGN KEY (`sketch_id`) REFERENCES `vehicle_four_view_sketches` (`sketch_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `chk_vsdm_x` CHECK (`coord_x` BETWEEN 0.0000 AND 1.0000),
  CONSTRAINT `chk_vsdm_y` CHECK (`coord_y` BETWEEN 0.0000 AND 1.0000)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- MODULE G: VEHICLE MAINTENANCE AND REPAIR
-- ============================================================================

CREATE TABLE `maintenance_types` (
  `maintenance_type_id`   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `type_code`             VARCHAR(30)     NOT NULL,
  `type_name`             VARCHAR(100)    NOT NULL,
  `is_preventive`         TINYINT(1)      NOT NULL DEFAULT 1,
  `default_interval_days` INT UNSIGNED    NULL,
  `default_interval_km`   INT UNSIGNED    NULL,
  `description`           VARCHAR(300)    NULL,
  `is_active`             TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`            DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`maintenance_type_id`),
  UNIQUE KEY `uq_mtype_code` (`type_code`),
  UNIQUE KEY `uq_mtype_name` (`type_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `service_providers` (
  `provider_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `provider_name`  VARCHAR(150)    NOT NULL,
  `contact_person` VARCHAR(120)    NULL,
  `phone_number`   VARCHAR(30)     NULL,
  `email`          VARCHAR(160)    NULL,
  `address`        VARCHAR(255)    NULL,
  `is_in_house`    TINYINT(1)      NOT NULL DEFAULT 0,
  `is_active`      TINYINT(1)      NOT NULL DEFAULT 1,
  `created_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`provider_id`),
  UNIQUE KEY `uq_sprov_name` (`provider_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `maintenance_schedules` (
  `schedule_id`         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `vehicle_id`          BIGINT UNSIGNED NOT NULL,
  `maintenance_type_id` BIGINT UNSIGNED NOT NULL,
  `scheduled_date`      DATE            NOT NULL,
  `target_odometer_km`  DECIMAL(10,1)   NULL,
  `schedule_status`     ENUM('Scheduled','Due_Soon','Overdue','In_Progress','Completed','Cancelled') NOT NULL DEFAULT 'Scheduled',
  `notes`               VARCHAR(400)    NULL,
  `created_by_user_id`  BIGINT UNSIGNED NULL,
  `created_at`          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`schedule_id`),
  KEY `idx_msched_vehicle_date` (`vehicle_id`, `scheduled_date`),
  KEY `idx_msched_status` (`schedule_status`, `scheduled_date`),
  CONSTRAINT `fk_msched_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_msched_type`
    FOREIGN KEY (`maintenance_type_id`) REFERENCES `maintenance_types` (`maintenance_type_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_msched_user`
    FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `maintenance_records` (
  `maintenance_id`              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `vehicle_id`                  BIGINT UNSIGNED NOT NULL,
  `schedule_id`                 BIGINT UNSIGNED NULL,
  `maintenance_type_id`         BIGINT UNSIGNED NOT NULL,
  `service_provider_id`         BIGINT UNSIGNED NOT NULL,
  `recorded_by_user_id`         BIGINT UNSIGNED NULL,
  `maintenance_date`            DATE            NOT NULL,
  `completion_date`             DATE            NULL,
  `odometer_at_service_km`      DECIMAL(10,1)   NULL,
  `labor_cost`                  DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  `other_cost`                  DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  `next_maintenance_date`       DATE            NULL,
  `next_maintenance_odometer_km` DECIMAL(10,1)  NULL,
  `maintenance_status`          ENUM('Pending','In_Progress','Completed','Cancelled') NOT NULL DEFAULT 'Pending',
  `invoice_reference`           VARCHAR(80)     NULL,
  `remarks`                     TEXT            NULL,
  `created_at`                  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at`                  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`maintenance_id`),
  KEY `idx_mrec_vehicle_date` (`vehicle_id`, `maintenance_date`),
  KEY `idx_mrec_status` (`maintenance_status`),
  KEY `idx_mrec_next_date` (`next_maintenance_date`),
  CONSTRAINT `fk_mrec_vehicle`
    FOREIGN KEY (`vehicle_id`) REFERENCES `vehicles` (`vehicle_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_mrec_schedule`
    FOREIGN KEY (`schedule_id`) REFERENCES `maintenance_schedules` (`schedule_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `fk_mrec_type`
    FOREIGN KEY (`maintenance_type_id`) REFERENCES `maintenance_types` (`maintenance_type_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_mrec_provider`
    FOREIGN KEY (`service_provider_id`) REFERENCES `service_providers` (`provider_id`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_mrec_user`
    FOREIGN KEY (`recorded_by_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT `chk_mrec_costs` CHECK (`labor_cost` >= 0.00 AND `other_cost` >= 0.00),
  CONSTRAINT `chk_mrec_dates` CHECK (`completion_date` IS NULL OR `completion_date` >= `maintenance_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `maintenance_parts_replaced` (
  `part_item_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `maintenance_id`  BIGINT UNSIGNED NOT NULL,
  `part_name`       VARCHAR(150)    NOT NULL,
  `part_number`     VARCHAR(80)     NULL,
  `quantity`        DECIMAL(8,2)    NOT NULL DEFAULT 1.00,
  `unit_cost`       DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  `warranty_months` SMALLINT UNSIGNED NULL,
  `notes`           VARCHAR(255)    NULL,
  `created_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`part_item_id`),
  KEY `idx_mparts_maint` (`maintenance_id`),
  CONSTRAINT `fk_mparts_maintenance`
    FOREIGN KEY (`maintenance_id`) REFERENCES `maintenance_records` (`maintenance_id`)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT `chk_mparts_qty_cost` CHECK (`quantity` > 0 AND `unit_cost` >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- MODULE H: NOTIFICATIONS, ACTIVITY LOGS & SYSTEM AUDIT TRAILS
-- ============================================================================

CREATE TABLE `notifications` (
  `notification_id`     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `recipient_user_id`   BIGINT UNSIGNED NOT NULL,
  `notification_type`   ENUM(
                          'Reservation_Submitted',
                          'Reservation_Approved',
                          'Reservation_Rejected',
                          'Reservation_Cancelled',
                          'Trip_Upcoming_Reminder',
                          'Trip_Overdue_Return',
                          'Inspection_Reminder',
                          'Maintenance_Reminder',
                          'System_Alert'
                        ) NOT NULL,
  `title`               VARCHAR(160)    NOT NULL,
  `message`             TEXT            NOT NULL,
  `related_entity_type` VARCHAR(50)     NULL,
  `related_entity_id`   BIGINT UNSIGNED NULL,
  `is_read`             TINYINT(1)      NOT NULL DEFAULT 0,
  `read_at`             DATETIME        NULL,
  `created_at`          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`notification_id`),
  KEY `idx_notif_recipient_read` (`recipient_user_id`, `is_read`, `created_at`),
  CONSTRAINT `fk_notif_user`
    FOREIGN KEY (`recipient_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `user_activity_logs` (
  `activity_log_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`            BIGINT UNSIGNED NULL,
  `activity_type`      VARCHAR(80)     NOT NULL,
  `module_name`        VARCHAR(60)     NOT NULL,
  `description`        VARCHAR(500)    NOT NULL,
  `target_entity_type` VARCHAR(50)     NULL,
  `target_entity_id`   BIGINT UNSIGNED NULL,
  `ip_address`         VARCHAR(45)     NULL,
  `created_at`         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`activity_log_id`),
  KEY `idx_ual_user_time` (`user_id`, `created_at`),
  KEY `idx_ual_module_time` (`module_name`, `created_at`),
  CONSTRAINT `fk_ual_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `system_audit_logs` (
  `audit_log_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `actor_user_id`   BIGINT UNSIGNED NULL,
  `action_type`     ENUM('INSERT','UPDATE','DELETE','STATUS_CHANGE','ACCESS_DENIED','PRINT') NOT NULL,
  `table_name`      VARCHAR(80)     NOT NULL,
  `record_pk`       VARCHAR(80)     NOT NULL,
  `old_values_json` JSON            NULL,
  `new_values_json` JSON            NULL,
  `change_reason`   VARCHAR(255)    NULL,
  `ip_address`      VARCHAR(45)     NULL,
  `created_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`audit_log_id`),
  KEY `idx_sal_table_pk` (`table_name`, `record_pk`),
  KEY `idx_sal_actor_time` (`actor_user_id`, `created_at`),
  CONSTRAINT `fk_sal_actor`
    FOREIGN KEY (`actor_user_id`) REFERENCES `users` (`user_id`)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TRIGGERS: OVERLAP PREVENTION & RESERVATION AUDIT INTEGRITY
-- ============================================================================

DELIMITER $$

CREATE TRIGGER `trg_reservations_prevent_overlap_ins`
BEFORE INSERT ON `reservations`
FOR EACH ROW
BEGIN
  DECLARE v_overlap_count INT DEFAULT 0;
  DECLARE v_vehicle_status VARCHAR(30);

  SELECT `operational_status`
    INTO v_vehicle_status
    FROM `vehicles`
   WHERE `vehicle_id` = NEW.`vehicle_id`;

  IF v_vehicle_status = 'Out of Service' AND NEW.`reservation_status` IN ('Pending', 'Approved', 'Scheduled') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Cannot create reservation: selected vehicle is Out of Service.';
  END IF;

  IF NEW.`reservation_status` IN ('Approved', 'Scheduled') THEN
    SELECT COUNT(*)
      INTO v_overlap_count
      FROM `reservations` r
     WHERE r.`vehicle_id` = NEW.`vehicle_id`
       AND r.`reservation_status` IN ('Approved', 'Scheduled')
       AND NEW.`scheduled_departure_at` < r.`scheduled_return_at`
       AND NEW.`scheduled_return_at` > r.`scheduled_departure_at`;

    IF v_overlap_count > 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation conflict: vehicle already has an overlapping approved or scheduled reservation.';
    END IF;
  END IF;
END$$

CREATE TRIGGER `trg_reservations_prevent_overlap_upd`
BEFORE UPDATE ON `reservations`
FOR EACH ROW
BEGIN
  DECLARE v_overlap_count INT DEFAULT 0;
  DECLARE v_vehicle_status VARCHAR(30);

  SELECT `operational_status`
    INTO v_vehicle_status
    FROM `vehicles`
   WHERE `vehicle_id` = NEW.`vehicle_id`;

  IF v_vehicle_status = 'Out of Service' AND NEW.`reservation_status` IN ('Approved', 'Scheduled') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Cannot approve or schedule reservation: selected vehicle is Out of Service.';
  END IF;

  IF NEW.`reservation_status` IN ('Approved', 'Scheduled') THEN
    SELECT COUNT(*)
      INTO v_overlap_count
      FROM `reservations` r
     WHERE r.`vehicle_id` = NEW.`vehicle_id`
       AND r.`reservation_id` <> NEW.`reservation_id`
       AND r.`reservation_status` IN ('Approved', 'Scheduled')
       AND NEW.`scheduled_departure_at` < r.`scheduled_return_at`
       AND NEW.`scheduled_return_at` > r.`scheduled_departure_at`;

    IF v_overlap_count > 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation conflict: vehicle already has an overlapping approved or scheduled reservation.';
    END IF;
  END IF;
END$$

-- ============================================================================
-- STORED PROCEDURES: TRANSACTIONAL WORKFLOWS (CONCURRENCY-SAFE)
-- ============================================================================

CREATE PROCEDURE `sp_create_reservation`(
  IN  p_reservation_code         VARCHAR(32),
  IN  p_vehicle_id               BIGINT UNSIGNED,
  IN  p_requesting_user_id       BIGINT UNSIGNED,
  IN  p_requesting_department_id BIGINT UNSIGNED,
  IN  p_assigned_driver_id       BIGINT UNSIGNED,
  IN  p_destination              VARCHAR(255),
  IN  p_purpose_of_travel        VARCHAR(500),
  IN  p_passenger_list           TEXT,
  IN  p_passenger_count          SMALLINT UNSIGNED,
  IN  p_scheduled_departure_at   DATETIME,
  IN  p_scheduled_return_at      DATETIME,
  IN  p_initial_status           VARCHAR(20),
  OUT p_new_reservation_id       BIGINT UNSIGNED
)
BEGIN
  DECLARE v_vehicle_status VARCHAR(30);
  DECLARE v_is_active TINYINT(1);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  -- Lock vehicle row to serialize concurrent reservations for the same vehicle
  SELECT `operational_status`, `is_active`
    INTO v_vehicle_status, v_is_active
    FROM `vehicles`
   WHERE `vehicle_id` = p_vehicle_id
   FOR UPDATE;

  IF v_is_active IS NULL OR v_is_active = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Selected vehicle does not exist or is inactive.';
  END IF;

  INSERT INTO `reservations` (
    `reservation_code`, `vehicle_id`, `requesting_user_id`, `requesting_department_id`,
    `assigned_driver_id`, `destination`, `purpose_of_travel`, `passenger_list`,
    `passenger_count`, `scheduled_departure_at`, `scheduled_return_at`, `reservation_status`
  ) VALUES (
    p_reservation_code, p_vehicle_id, p_requesting_user_id, p_requesting_department_id,
    p_assigned_driver_id, p_destination, p_purpose_of_travel, p_passenger_list,
    p_passenger_count, p_scheduled_departure_at, p_scheduled_return_at, p_initial_status
  );

  SET p_new_reservation_id = LAST_INSERT_ID();

  INSERT INTO `reservation_status_history` (
    `reservation_id`, `previous_status`, `new_status`, `changed_by_user_id`, `remarks`
  ) VALUES (
    p_new_reservation_id, NULL, p_initial_status, p_requesting_user_id, 'Reservation created via sp_create_reservation'
  );

  INSERT INTO `system_audit_logs` (
    `actor_user_id`, `action_type`, `table_name`, `record_pk`, `new_values_json`, `change_reason`
  ) VALUES (
    p_requesting_user_id, 'INSERT', 'reservations', CAST(p_new_reservation_id AS CHAR),
    JSON_OBJECT('reservation_code', p_reservation_code, 'vehicle_id', p_vehicle_id, 'status', p_initial_status),
    'Reservation submitted'
  );

  COMMIT;
END$$

CREATE PROCEDURE `sp_dispatch_trip`(
  IN p_trip_id               BIGINT UNSIGNED,
  IN p_dispatched_by_user_id BIGINT UNSIGNED,
  IN p_odometer_start_km     DECIMAL(10,1),
  IN p_location_name         VARCHAR(200),
  IN p_remarks               TEXT
)
BEGIN
  DECLARE v_vehicle_id BIGINT UNSIGNED;
  DECLARE v_prev_v_status VARCHAR(30);
  DECLARE v_now DATETIME;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_now = NOW();

  START TRANSACTION;

  SELECT `vehicle_id`
    INTO v_vehicle_id
    FROM `trips`
   WHERE `trip_id` = p_trip_id
   FOR UPDATE;

  IF v_vehicle_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trip not found.';
  END IF;

  SELECT `operational_status`
    INTO v_prev_v_status
    FROM `vehicles`
   WHERE `vehicle_id` = v_vehicle_id
   FOR UPDATE;

  UPDATE `trips`
     SET `dispatched_by_user_id` = p_dispatched_by_user_id,
         `actual_departure_at`   = v_now,
         `odometer_start_km`     = p_odometer_start_km,
         `trip_status`           = 'Departed'
   WHERE `trip_id` = p_trip_id;

  UPDATE `vehicles`
     SET `operational_status`  = 'In Use',
         `current_odometer_km` = GREATEST(`current_odometer_km`, p_odometer_start_km)
   WHERE `vehicle_id` = v_vehicle_id;

  INSERT INTO `vehicle_status_history` (
    `vehicle_id`, `previous_status`, `new_status`, `change_reason`, `reference_type`, `reference_id`, `changed_by_user`
  ) VALUES (
    v_vehicle_id, v_prev_v_status, 'In Use', 'Vehicle dispatched for trip', 'Trip', p_trip_id, p_dispatched_by_user_id
  );

  INSERT INTO `trip_logs` (
    `trip_id`, `log_event_type`, `event_timestamp`, `odometer_km`, `location_name`, `remarks`, `recorded_by_user_id`
  ) VALUES (
    p_trip_id, 'Departed', v_now, p_odometer_start_km, p_location_name, p_remarks, p_dispatched_by_user_id
  );

  COMMIT;
END$$

CREATE PROCEDURE `sp_complete_trip`(
  IN p_trip_id              BIGINT UNSIGNED,
  IN p_completed_by_user_id BIGINT UNSIGNED,
  IN p_odometer_end_km      DECIMAL(10,1),
  IN p_location_name        VARCHAR(200),
  IN p_remarks              TEXT
)
BEGIN
  DECLARE v_vehicle_id BIGINT UNSIGNED;
  DECLARE v_reservation_id BIGINT UNSIGNED;
  DECLARE v_prev_v_status VARCHAR(30);
  DECLARE v_now DATETIME;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_now = NOW();

  START TRANSACTION;

  SELECT `vehicle_id`, `reservation_id`
    INTO v_vehicle_id, v_reservation_id
    FROM `trips`
   WHERE `trip_id` = p_trip_id
   FOR UPDATE;

  IF v_vehicle_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trip not found.';
  END IF;

  SELECT `operational_status`
    INTO v_prev_v_status
    FROM `vehicles`
   WHERE `vehicle_id` = v_vehicle_id
   FOR UPDATE;

  UPDATE `trips`
     SET `actual_return_at` = v_now,
         `odometer_end_km`  = p_odometer_end_km,
         `trip_status`      = 'Completed'
   WHERE `trip_id` = p_trip_id;

  UPDATE `vehicles`
     SET `operational_status`  = 'Available',
         `current_odometer_km` = GREATEST(`current_odometer_km`, p_odometer_end_km)
   WHERE `vehicle_id` = v_vehicle_id;

  IF v_reservation_id IS NOT NULL THEN
    UPDATE `reservations`
       SET `reservation_status` = 'Completed'
     WHERE `reservation_id` = v_reservation_id;

    INSERT INTO `reservation_status_history` (
      `reservation_id`, `previous_status`, `new_status`, `changed_by_user_id`, `remarks`
    ) VALUES (
      v_reservation_id, 'Scheduled', 'Completed', p_completed_by_user_id, 'Trip returned and completed'
    );
  END IF;

  INSERT INTO `vehicle_status_history` (
    `vehicle_id`, `previous_status`, `new_status`, `change_reason`, `reference_type`, `reference_id`, `changed_by_user`
  ) VALUES (
    v_vehicle_id, v_prev_v_status, 'Available', 'Trip completed and vehicle returned', 'Trip', p_trip_id, p_completed_by_user_id
  );

  INSERT INTO `trip_logs` (
    `trip_id`, `log_event_type`, `event_timestamp`, `odometer_km`, `location_name`, `remarks`, `recorded_by_user_id`
  ) VALUES (
    p_trip_id, 'Completed', v_now, p_odometer_end_km, p_location_name, p_remarks, p_completed_by_user_id
  );

  COMMIT;
END$$

DELIMITER ;
