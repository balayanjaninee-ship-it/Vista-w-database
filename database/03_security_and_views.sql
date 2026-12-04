-- ============================================================================
-- PANELCO III VISTA (Vehicle Information, Scheduling, Tracking, & Admin)
-- File: 03_security_and_views.sql
-- Target RDBMS: MySQL 8.0+
-- Purpose: Operational/reporting views (omitting sensitive credentials/PII)
--          and least-privilege MySQL 8.0 database roles.
-- ============================================================================

USE `panelco_vista_db`;
SET NAMES utf8mb4;

-- ============================================================================
-- 1. NON-SENSITIVE OPERATIONAL & REPORTING VIEWS
-- ============================================================================

-- Exposes user/employee directory without password_hash or security lockout fields
CREATE OR REPLACE VIEW `vw_user_directory` AS
SELECT
  u.`user_id`,
  u.`username`,
  e.`employee_id`,
  e.`employee_code`,
  CONCAT(e.`first_name`, ' ', COALESCE(CONCAT(e.`middle_name`, ' '), ''), e.`last_name`) AS `full_name`,
  e.`position_title`,
  d.`department_code`,
  d.`department_name`,
  e.`work_email`,
  e.`is_licensed_driver`,
  r.`role_code`   AS `primary_role_code`,
  r.`role_name`   AS `primary_role_name`,
  u.`account_status`,
  u.`online_status`,
  u.`last_login_at`
FROM `users` u
INNER JOIN `employees` e    ON e.`employee_id` = u.`employee_id`
INNER JOIN `departments` d  ON d.`department_id` = e.`department_id`
LEFT JOIN `user_roles` ur   ON ur.`user_id` = u.`user_id` AND ur.`is_primary` = 1
LEFT JOIN `roles` r         ON r.`role_id` = ur.`role_id`;

-- Complete vehicle inventory with current registration, insurance, and category
CREATE OR REPLACE VIEW `vw_vehicle_fleet_summary` AS
SELECT
  v.`vehicle_id`,
  v.`asset_code`,
  v.`vin`,
  v.`plate_number`,
  v.`body_number`,
  CONCAT(v.`make`, ' ', v.`model`) AS `vehicle_name`,
  v.`year_model`,
  v.`color`,
  vc.`category_name`,
  d.`department_name` AS `assigned_department`,
  CONCAT(c.`first_name`, ' ', c.`last_name`) AS `custodian_name`,
  v.`fuel_type`,
  v.`seating_capacity`,
  v.`current_odometer_km`,
  v.`operational_status`,
  v.`condition_rating`,
  vr.`expiration_date` AS `registration_expiry`,
  vi.`expiration_date` AS `insurance_expiry`,
  vm.`file_url`        AS `primary_model_or_image_url`,
  v.`is_active`
FROM `vehicles` v
INNER JOIN `vehicle_categories` vc ON vc.`category_id` = v.`category_id`
INNER JOIN `departments` d         ON d.`department_id` = v.`assigned_department_id`
LEFT JOIN `employees` c            ON c.`employee_id` = v.`custodian_employee_id`
LEFT JOIN `vehicle_registrations` vr ON vr.`vehicle_id` = v.`vehicle_id` AND vr.`is_current` = 1
LEFT JOIN `vehicle_insurances` vi    ON vi.`vehicle_id` = v.`vehicle_id` AND vi.`is_current` = 1
LEFT JOIN `vehicle_media` vm         ON vm.`vehicle_id` = v.`vehicle_id` AND vm.`is_primary` = 1;

-- Active & overdue trip monitoring with dynamically computed overdue flag and distance
CREATE OR REPLACE VIEW `vw_active_and_overdue_trips` AS
SELECT
  t.`trip_id`,
  t.`trip_code`,
  t.`reservation_id`,
  v.`plate_number`,
  CONCAT(v.`make`, ' ', v.`model`) AS `vehicle_name`,
  CONCAT(drv.`first_name`, ' ', drv.`last_name`) AS `driver_name`,
  t.`destination`,
  t.`scheduled_departure_at`,
  t.`expected_return_at`,
  t.`actual_departure_at`,
  t.`actual_return_at`,
  t.`odometer_start_km`,
  t.`odometer_end_km`,
  CASE
    WHEN t.`odometer_end_km` IS NOT NULL AND t.`odometer_start_km` IS NOT NULL
      THEN (t.`odometer_end_km` - t.`odometer_start_km`)
    ELSE NULL
  END AS `distance_traveled_km`,
  t.`trip_status`,
  CASE
    WHEN t.`trip_status` IN ('Departed', 'Overdue') AND NOW() > t.`expected_return_at` THEN 1
    ELSE 0
  END AS `is_currently_overdue`
FROM `trips` t
INNER JOIN `vehicles` v    ON v.`vehicle_id` = t.`vehicle_id`
INNER JOIN `employees` drv ON drv.`employee_id` = t.`driver_employee_id`;

-- Maintenance history with dynamically aggregated parts cost and total cost (no stored redundancy)
CREATE OR REPLACE VIEW `vw_maintenance_history` AS
SELECT
  mr.`maintenance_id`,
  v.`plate_number`,
  CONCAT(v.`make`, ' ', v.`model`) AS `vehicle_name`,
  mt.`type_name`       AS `maintenance_type`,
  mt.`is_preventive`,
  sp.`provider_name`   AS `service_provider`,
  mr.`maintenance_date`,
  mr.`completion_date`,
  mr.`odometer_at_service_km`,
  mr.`labor_cost`,
  mr.`other_cost`,
  COALESCE(SUM(mpr.`quantity` * mpr.`unit_cost`), 0.00) AS `parts_cost`,
  (mr.`labor_cost` + mr.`other_cost` + COALESCE(SUM(mpr.`quantity` * mpr.`unit_cost`), 0.00)) AS `total_cost`,
  mr.`next_maintenance_date`,
  mr.`next_maintenance_odometer_km`,
  mr.`maintenance_status`,
  mr.`invoice_reference`,
  mr.`remarks`
FROM `maintenance_records` mr
INNER JOIN `vehicles` v           ON v.`vehicle_id` = mr.`vehicle_id`
INNER JOIN `maintenance_types` mt ON mt.`maintenance_type_id` = mr.`maintenance_type_id`
INNER JOIN `service_providers` sp ON sp.`provider_id` = mr.`service_provider_id`
LEFT JOIN `maintenance_parts_replaced` mpr ON mpr.`maintenance_id` = mr.`maintenance_id`
GROUP BY
  mr.`maintenance_id`, v.`plate_number`, v.`make`, v.`model`, mt.`type_name`, mt.`is_preventive`,
  sp.`provider_name`, mr.`maintenance_date`, mr.`completion_date`, mr.`odometer_at_service_km`,
  mr.`labor_cost`, mr.`other_cost`, mr.`next_maintenance_date`, mr.`next_maintenance_odometer_km`,
  mr.`maintenance_status`, mr.`invoice_reference`, mr.`remarks`;

-- Reservation schedule & conflict-checking view
CREATE OR REPLACE VIEW `vw_reservation_calendar` AS
SELECT
  r.`reservation_id`,
  r.`reservation_code`,
  v.`vehicle_id`,
  v.`plate_number`,
  CONCAT(v.`make`, ' ', v.`model`) AS `vehicle_name`,
  d.`department_name` AS `requesting_department`,
  CONCAT(req_emp.`first_name`, ' ', req_emp.`last_name`) AS `requested_by`,
  CONCAT(drv.`first_name`, ' ', drv.`last_name`)         AS `assigned_driver`,
  r.`destination`,
  r.`purpose_of_travel`,
  r.`scheduled_departure_at`,
  r.`scheduled_return_at`,
  r.`reservation_status`
FROM `reservations` r
INNER JOIN `vehicles` v        ON v.`vehicle_id` = r.`vehicle_id`
INNER JOIN `departments` d     ON d.`department_id` = r.`requesting_department_id`
INNER JOIN `users` req_u       ON req_u.`user_id` = r.`requesting_user_id`
INNER JOIN `employees` req_emp ON req_emp.`employee_id` = req_u.`employee_id`
LEFT JOIN `employees` drv      ON drv.`employee_id` = r.`assigned_driver_id`;

-- ============================================================================
-- 2. LEAST-PRIVILEGE MYSQL 8.0 ROLES (NO HARDCODED CREDENTIALS)
-- ============================================================================
-- Assign these roles to application service accounts provisioned by the DBA:
--   CREATE USER 'vista_api'@'10.%' IDENTIFIED BY '<strong-secret-from-vault>';
--   GRANT 'vista_role_app' TO 'vista_api'@'10.%';
--   SET DEFAULT ROLE 'vista_role_app' TO 'vista_api'@'10.%';

CREATE ROLE IF NOT EXISTS 'vista_role_app';
CREATE ROLE IF NOT EXISTS 'vista_role_readonly';
CREATE ROLE IF NOT EXISTS 'vista_role_auditor';

-- Application service role: DML + Execute routines only (no DDL/DROP/ALTER)
GRANT SELECT, INSERT, UPDATE ON `panelco_vista_db`.* TO 'vista_role_app';
GRANT DELETE ON `panelco_vista_db`.`vehicle_sketch_damage_marks` TO 'vista_role_app';
GRANT DELETE ON `panelco_vista_db`.`notifications` TO 'vista_role_app';
GRANT EXECUTE ON PROCEDURE `panelco_vista_db`.`sp_create_reservation` TO 'vista_role_app';
GRANT EXECUTE ON PROCEDURE `panelco_vista_db`.`sp_dispatch_trip`      TO 'vista_role_app';
GRANT EXECUTE ON PROCEDURE `panelco_vista_db`.`sp_complete_trip`      TO 'vista_role_app';

-- Read-only reporting role (views + non-credential tables)
GRANT SELECT ON `panelco_vista_db`.`vw_user_directory`           TO 'vista_role_readonly';
GRANT SELECT ON `panelco_vista_db`.`vw_vehicle_fleet_summary`    TO 'vista_role_readonly';
GRANT SELECT ON `panelco_vista_db`.`vw_active_and_overdue_trips` TO 'vista_role_readonly';
GRANT SELECT ON `panelco_vista_db`.`vw_maintenance_history`      TO 'vista_role_readonly';
GRANT SELECT ON `panelco_vista_db`.`vw_reservation_calendar`     TO 'vista_role_readonly';

-- Auditor role: strictly read-only on audit & login logs
GRANT SELECT ON `panelco_vista_db`.`login_audit_logs`   TO 'vista_role_auditor';
GRANT SELECT ON `panelco_vista_db`.`user_activity_logs` TO 'vista_role_auditor';
GRANT SELECT ON `panelco_vista_db`.`system_audit_logs`  TO 'vista_role_auditor';
GRANT SELECT ON `panelco_vista_db`.`vw_user_directory`  TO 'vista_role_auditor';
