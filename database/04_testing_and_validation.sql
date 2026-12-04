-- ============================================================================
-- PANELCO III VISTA (Vehicle Information, Scheduling, Tracking, & Admin)
-- File: 04_testing_and_validation.sql
-- Target RDBMS: MySQL 8.0+
-- Purpose: Executable validation & verification suite for schema, FKs,
--          transactional reservations, overlap prevention, trip monitoring,
--          inspections, maintenance history, RBAC permissions, and security.
-- Usage:   Run in MySQL Workbench after executing 01, 02, and 03 scripts.
-- ============================================================================

USE `panelco_vista_db`;
SET NAMES utf8mb4;

-- ============================================================================
-- TEST 1: DATABASE CREATION, STORAGE ENGINE (InnoDB) & CHARSET (utf8mb4)
-- ============================================================================

SELECT
  SCHEMA_NAME AS `database_name`,
  DEFAULT_CHARACTER_SET_NAME AS `charset`,
  DEFAULT_COLLATION_NAME AS `collation`
FROM `information_schema`.`SCHEMATA`
WHERE `SCHEMA_NAME` = 'panelco_vista_db';

SELECT
  TABLE_NAME,
  ENGINE,
  TABLE_COLLATION
FROM `information_schema`.`TABLES`
WHERE `TABLE_SCHEMA` = 'panelco_vista_db'
  AND `TABLE_TYPE` = 'BASE TABLE'
ORDER BY `TABLE_NAME`;

-- Verify zero non-InnoDB or non-utf8mb4 tables exist
SELECT
  COUNT(*) AS `non_compliant_tables_count`
FROM `information_schema`.`TABLES`
WHERE `TABLE_SCHEMA` = 'panelco_vista_db'
  AND `TABLE_TYPE` = 'BASE TABLE'
  AND (`ENGINE` <> 'InnoDB' OR `TABLE_COLLATION` NOT LIKE 'utf8mb4%');

-- ============================================================================
-- TEST 2: TABLE RELATIONSHIPS & FOREIGN KEY INTEGRITY CATALOG
-- ============================================================================

SELECT
  kcu.TABLE_NAME,
  kcu.COLUMN_NAME,
  kcu.CONSTRAINT_NAME,
  kcu.REFERENCED_TABLE_NAME,
  kcu.REFERENCED_COLUMN_NAME,
  rc.UPDATE_RULE,
  rc.DELETE_RULE
FROM `information_schema`.`KEY_COLUMN_USAGE` kcu
INNER JOIN `information_schema`.`REFERENTIAL_CONSTRAINTS` rc
  ON rc.CONSTRAINT_SCHEMA = kcu.TABLE_SCHEMA
 AND rc.CONSTRAINT_NAME   = kcu.CONSTRAINT_NAME
WHERE kcu.TABLE_SCHEMA = 'panelco_vista_db'
  AND kcu.REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY kcu.TABLE_NAME, kcu.COLUMN_NAME;

-- ============================================================================
-- TEST 3: SUCCESSFUL RESERVATION CREATION (TRANSACTIONAL)
-- ============================================================================

SET @res_id_ok = NULL;
CALL `sp_create_reservation`(
  'RES-2026-TEST1',
  5,                                    -- Toyota Hilux (NBO 4831)
  2,                                    -- Requesting user: Miguel Santos
  2,                                    -- Operations department
  5,                                    -- Assigned driver: Roberto Dela Cruz
  'San Carlos Substation',
  'Validation test: feeder line inspection',
  'Miguel Santos, Roberto Dela Cruz',
  2,
  '2026-12-10 08:00:00',
  '2026-12-10 16:00:00',
  'Approved',
  @res_id_ok
);

SELECT
  r.`reservation_id`,
  r.`reservation_code`,
  v.`plate_number`,
  r.`scheduled_departure_at`,
  r.`scheduled_return_at`,
  r.`reservation_status`
FROM `reservations` r
INNER JOIN `vehicles` v ON v.`vehicle_id` = r.`vehicle_id`
WHERE r.`reservation_id` = @res_id_ok;

SELECT * FROM `reservation_status_history` WHERE `reservation_id` = @res_id_ok;

-- ============================================================================
-- TEST 4: OVERLAP PREVENTION, REFERENTIAL INTEGRITY & CHECK CONSTRAINTS
-- (Wrapped in a self-contained test procedure so negative tests report PASS/FAIL
--  without aborting Workbench execution.)
-- ============================================================================

DROP PROCEDURE IF EXISTS `sp_run_negative_validation_tests`;
DELIMITER $$
CREATE PROCEDURE `sp_run_negative_validation_tests`()
BEGIN
  DECLARE v_err_msg VARCHAR(500);
  DECLARE v_test_res_id BIGINT UNSIGNED DEFAULT NULL;

  CREATE TEMPORARY TABLE IF NOT EXISTS `tmp_validation_results` (
    `test_no`     INT NOT NULL,
    `test_name`   VARCHAR(120) NOT NULL,
    `status`      ENUM('PASS','FAIL') NOT NULL,
    `detail`      VARCHAR(500) NOT NULL
  );
  TRUNCATE TABLE `tmp_validation_results`;

  -- 4A: Overlapping APPROVED reservation on same vehicle (5) within 2026-12-10 10:00..14:00 MUST FAIL
  BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
      INSERT INTO `tmp_validation_results` VALUES (1, 'Block overlapping Approved reservation', 'PASS', v_err_msg);
    END;
    CALL `sp_create_reservation`(
      'RES-2026-OVLP1', 5, 5, 3, 2, 'Dagupan City', 'Should fail overlap',
      'Elena Garcia', 1, '2026-12-10 10:00:00', '2026-12-10 14:00:00', 'Approved', v_test_res_id
    );
    INSERT INTO `tmp_validation_results` VALUES (1, 'Block overlapping Approved reservation', 'FAIL', 'Overlap was unexpectedly allowed');
  END;

  -- 4B: Pending reservation on overlapping slot allowed, then promoting to Approved MUST FAIL
  BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
      INSERT INTO `tmp_validation_results` VALUES (2, 'Block promoting overlapping Pending to Approved', 'PASS', v_err_msg);
    END;
    CALL `sp_create_reservation`(
      'RES-2026-PEND1', 5, 5, 3, 2, 'Lingayen', 'Pending overlap test',
      'Elena Garcia', 1, '2026-12-10 12:00:00', '2026-12-10 17:00:00', 'Pending', v_test_res_id
    );
    UPDATE `reservations`
       SET `reservation_status` = 'Approved',
           `reviewed_by_user_id` = 1,
           `reviewed_at` = NOW()
     WHERE `reservation_id` = v_test_res_id;
    INSERT INTO `tmp_validation_results` VALUES (2, 'Block promoting overlapping Pending to Approved', 'FAIL', 'Promotion to Approved unexpectedly succeeded');
  END;

  -- 4C: Non-overlapping time slot on the same day (16:00..19:00) MUST SUCCEED
  BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
      INSERT INTO `tmp_validation_results` VALUES (3, 'Allow back-to-back non-overlapping reservation', 'FAIL', v_err_msg);
    END;
    CALL `sp_create_reservation`(
      'RES-2026-NEXT1', 5, 2, 2, 5, 'Rosales Sub-Office', 'Back-to-back valid slot',
      'Miguel Santos', 1, '2026-12-10 16:00:00', '2026-12-10 19:00:00', 'Approved', v_test_res_id
    );
    INSERT INTO `tmp_validation_results` VALUES (3, 'Allow back-to-back non-overlapping reservation', 'PASS', CONCAT('Created reservation_id=', v_test_res_id));
  END;

  -- 4D: Referential Integrity (deleting a vehicle with reservations/trips MUST FAIL due to RESTRICT)
  BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
      INSERT INTO `tmp_validation_results` VALUES (4, 'Enforce FK ON DELETE RESTRICT on vehicles', 'PASS', v_err_msg);
    END;
    DELETE FROM `vehicles` WHERE `vehicle_id` = 1;
    INSERT INTO `tmp_validation_results` VALUES (4, 'Enforce FK ON DELETE RESTRICT on vehicles', 'FAIL', 'Vehicle deletion unexpectedly succeeded');
  END;

  -- 4E: CHECK constraint (return timestamp <= departure timestamp MUST FAIL)
  BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
      INSERT INTO `tmp_validation_results` VALUES (5, 'Enforce CHECK scheduled_return_at > scheduled_departure_at', 'PASS', v_err_msg);
    END;
    INSERT INTO `reservations` (
      `reservation_code`, `vehicle_id`, `requesting_user_id`, `requesting_department_id`,
      `destination`, `purpose_of_travel`, `scheduled_departure_at`, `scheduled_return_at`
    ) VALUES (
      'RES-2026-BADCHK', 6, 2, 2, 'Urdaneta', 'Invalid window', '2026-12-12 15:00:00', '2026-12-12 09:00:00'
    );
    INSERT INTO `tmp_validation_results` VALUES (5, 'Enforce CHECK scheduled_return_at > scheduled_departure_at', 'FAIL', 'Invalid window unexpectedly succeeded');
  END;

  SELECT * FROM `tmp_validation_results` ORDER BY `test_no`;
  DROP TEMPORARY TABLE IF EXISTS `tmp_validation_results`;
END$$
DELIMITER ;

CALL `sp_run_negative_validation_tests`();

-- Clean up test reservations created during Test 3 & Test 4
DELETE FROM `reservations` WHERE `reservation_code` IN ('RES-2026-TEST1', 'RES-2026-PEND1', 'RES-2026-NEXT1');
DELETE FROM `system_audit_logs` WHERE `table_name` = 'reservations' AND JSON_UNQUOTE(JSON_EXTRACT(`new_values_json`, '$.reservation_code')) IN ('RES-2026-TEST1', 'RES-2026-PEND1', 'RES-2026-NEXT1');
DROP PROCEDURE IF EXISTS `sp_run_negative_validation_tests`;

-- ============================================================================
-- TEST 5: TRIP MONITORING (ACTIVE, OVERDUE, DEPARTURE & ARRIVAL LOGS)
-- ============================================================================

-- Active and overdue trips summary
SELECT
  `trip_code`,
  `plate_number`,
  `vehicle_name`,
  `driver_name`,
  `destination`,
  `actual_departure_at`,
  `expected_return_at`,
  `trip_status`,
  `is_currently_overdue`
FROM `vw_active_and_overdue_trips`
ORDER BY `scheduled_departure_at` DESC;

-- Full departure/arrival timeline for Trip #1 and Trip #4
SELECT
  t.`trip_code`,
  tl.`log_event_type`,
  tl.`event_timestamp`,
  tl.`odometer_km`,
  tl.`location_name`,
  tl.`fuel_level_note`,
  tl.`remarks`
FROM `trip_logs` tl
INNER JOIN `trips` t ON t.`trip_id` = tl.`trip_id`
WHERE t.`trip_id` IN (1, 4)
ORDER BY t.`trip_id`, tl.`event_timestamp`;

-- ============================================================================
-- TEST 6: VEHICLE INSPECTION RECORDS, 27 CHECKLIST ITEMS & 4-VIEW MARKS
-- ============================================================================

SELECT
  vi.`inspection_id`,
  v.`plate_number`,
  vi.`inspection_stage`,
  vi.`overall_condition`,
  vi.`inspected_at`,
  COUNT(vir.`result_id`) AS `items_checked`,
  SUM(CASE WHEN vir.`status_mark` = 'V' THEN 1 ELSE 0 END) AS `operational_count`,
  SUM(CASE WHEN vir.`status_mark` = 'X' THEN 1 ELSE 0 END) AS `defective_count`
FROM `vehicle_inspections` vi
INNER JOIN `vehicles` v ON v.`vehicle_id` = vi.`vehicle_id`
LEFT JOIN `vehicle_inspection_results` vir ON vir.`inspection_id` = vi.`inspection_id`
GROUP BY vi.`inspection_id`, v.`plate_number`, vi.`inspection_stage`, vi.`overall_condition`, vi.`inspected_at`;

-- Four-View Damage Sketch marks linked to Inspection #1
SELECT
  fvs.`sketch_id`,
  v.`plate_number`,
  dm.`vehicle_view`,
  dm.`coord_x`,
  dm.`coord_y`,
  dm.`damage_type`,
  dm.`severity`,
  dm.`description`
FROM `vehicle_four_view_sketches` fvs
INNER JOIN `vehicles` v ON v.`vehicle_id` = fvs.`vehicle_id`
INNER JOIN `vehicle_sketch_damage_marks` dm ON dm.`sketch_id` = fvs.`sketch_id`
ORDER BY dm.`vehicle_view`;

-- ============================================================================
-- TEST 7: MAINTENANCE HISTORY, PARTS REPLACED & SCHEDULED UPCOMING SERVICE
-- ============================================================================

SELECT * FROM `vw_maintenance_history` ORDER BY `maintenance_date` DESC;

SELECT
  v.`plate_number`,
  CONCAT(v.`make`, ' ', v.`model`) AS `vehicle_name`,
  mt.`type_name`,
  ms.`scheduled_date`,
  ms.`target_odometer_km`,
  ms.`schedule_status`,
  ms.`notes`
FROM `maintenance_schedules` ms
INNER JOIN `vehicles` v ON v.`vehicle_id` = ms.`vehicle_id`
INNER JOIN `maintenance_types` mt ON mt.`maintenance_type_id` = ms.`maintenance_type_id`
WHERE ms.`schedule_status` IN ('Scheduled', 'Due_Soon', 'Overdue', 'In_Progress')
ORDER BY ms.`scheduled_date` ASC;

-- ============================================================================
-- TEST 8: USER PERMISSIONS (RBAC RESOLUTION) & PARAMETERIZED QUERY EXAMPLE
-- ============================================================================

SELECT
  u.`username`,
  CONCAT(e.`first_name`, ' ', e.`last_name`) AS `employee_name`,
  r.`role_name`,
  GROUP_CONCAT(DISTINCT p.`permission_code` ORDER BY p.`permission_code` SEPARATOR ', ') AS `effective_permissions`
FROM `users` u
INNER JOIN `employees` e          ON e.`employee_id` = u.`employee_id`
INNER JOIN `user_roles` ur        ON ur.`user_id` = u.`user_id`
INNER JOIN `roles` r              ON r.`role_id` = ur.`role_id`
INNER JOIN `role_permissions` rp  ON rp.`role_id` = r.`role_id`
INNER JOIN `permissions` p        ON p.`permission_id` = rp.`permission_id`
GROUP BY u.`user_id`, u.`username`, `employee_name`, r.`role_name`
ORDER BY u.`username`, r.`role_name`;

-- Parameterized query pattern (SQL injection safe) for availability lookup
PREPARE `stmt_check_vehicle_availability` FROM
  'SELECT v.`vehicle_id`, v.`plate_number`, v.`operational_status`
     FROM `vehicles` v
    WHERE v.`is_active` = 1
      AND v.`operational_status` <> ''Out of Service''
      AND NOT EXISTS (
        SELECT 1
          FROM `reservations` r
         WHERE r.`vehicle_id` = v.`vehicle_id`
           AND r.`reservation_status` IN (''Approved'', ''Scheduled'')
           AND ? < r.`scheduled_return_at`
           AND ? > r.`scheduled_departure_at`
      )
    ORDER BY v.`plate_number`';

SET @q_start = '2026-12-03 10:00:00';
SET @q_end   = '2026-12-03 15:00:00';
EXECUTE `stmt_check_vehicle_availability` USING @q_start, @q_end;
DEALLOCATE PREPARE `stmt_check_vehicle_availability`;
