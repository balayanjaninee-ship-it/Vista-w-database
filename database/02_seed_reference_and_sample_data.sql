-- ============================================================================
-- PANELCO III VISTA (Vehicle Information, Scheduling, Tracking, & Admin)
-- File: 02_seed_reference_and_sample_data.sql
-- Target RDBMS: MySQL 8.0+
-- Purpose: Initial reference data and realistic PANELCO III sample records.
--          All inserts respect strict FK dependency ordering without disabling
--          FOREIGN_KEY_CHECKS.
-- Note:    Sample password hashes are Argon2id placeholders for dev/testing;
--          always generate unique salts/hashes in application code.
-- ============================================================================

USE `panelco_vista_db`;
SET NAMES utf8mb4;

-- ============================================================================
-- 1. REFERENCE DATA: DEPARTMENTS, ROLES, PERMISSIONS
-- ============================================================================

INSERT INTO `departments` (`department_id`, `department_code`, `department_name`, `office_location`, `contact_extension`, `is_active`) VALUES
(1, 'GENSRV', 'General Services',    'Main Office - Nancayasan, Urdaneta City', '101', 1),
(2, 'OPR',    'Operations',          'Operations Annex - Urdaneta City',        '201', 1),
(3, 'ENG',    'Engineering',         'Technical Building - Urdaneta City',      '301', 1),
(4, 'WHSE',   'Warehouse',           'Central Depot - Nancayasan',              '401', 1),
(5, 'ADMIN',  'Administration',      'Main Office - 2nd Floor',                 '102', 1),
(6, 'LOG',    'Logistics',           'Motorpool Compound - Urdaneta City',      '405', 1),
(7, 'SAFETY', 'Safety & Compliance', 'Main Office - Ground Floor',              '501', 1);

INSERT INTO `roles` (`role_id`, `role_code`, `role_name`, `description`, `is_system_role`, `is_active`) VALUES
(1, 'SYSTEM_ADMIN',         'System Administrator',  'Full system administration across fleet, reservations, monitoring, maintenance, users, and audit logs.', 1, 1),
(2, 'REQUESTING_PERSONNEL', 'Requesting Personnel',  'Checks vehicle availability, submits reservation requests, prepares trip documents, and manages own requests.', 1, 1),
(3, 'FLEET_SUPERVISOR',     'Fleet Supervisor',      'Reviews and approves trip requests, oversees inspections, and tracks overdue trips.', 0, 1),
(4, 'COMPANY_DRIVER',       'Company Driver',        'Assigned vehicle operator who logs departures, returns, fuel consumption, and checklists.', 0, 1);

INSERT INTO `permissions` (`permission_id`, `permission_code`, `module_name`, `action_name`, `description`) VALUES
(1,  'users.manage',          'User Management',      'manage',  'Create, update, suspend, and assign roles to user accounts'),
(2,  'users.view',            'User Management',      'view',    'View employee directory and user statuses'),
(3,  'vehicles.manage',       'Vehicle Management',   'manage',  'Add, edit, retire vehicles and compliance records'),
(4,  'vehicles.view',         'Vehicle Management',   'view',    'View vehicle catalog, specifications, and availability'),
(5,  'reservations.create',   'Reservations',         'create',  'Submit vehicle reservation requests'),
(6,  'reservations.manage_own','Reservations',        'update',  'Edit or cancel own pending reservation requests'),
(7,  'reservations.approve',  'Reservations',         'approve', 'Approve, reject, or schedule submitted reservations'),
(8,  'trips.monitor',         'Vehicle Monitoring',   'view',    'View active, scheduled, overdue, and completed trips'),
(9,  'trips.dispatch',        'Vehicle Monitoring',   'manage',  'Log trip departures, checkpoints, arrivals, and completions'),
(10, 'documents.prepare',     'Trip Documentation',   'create',  'Prepare and print Trip Tickets, Checklists, Sketches, and Gate Passes'),
(11, 'inspections.record',    'Vehicle Inspection',   'create',  'Record pre-departure and post-trip inspections and damage marks'),
(12, 'maintenance.manage',    'Vehicle Maintenance',  'manage',  'Schedule and record preventive maintenance and repairs'),
(13, 'audit.view',            'Audit & Logs',         'view',    'View login audit logs, user activity logs, and system audit trails');

-- System Administrator receives all permissions
INSERT INTO `role_permissions` (`role_id`, `permission_id`)
SELECT 1, `permission_id` FROM `permissions`;

-- Requesting Personnel permissions
INSERT INTO `role_permissions` (`role_id`, `permission_id`) VALUES
(2, 4), (2, 5), (2, 6), (2, 8), (2, 10), (2, 11);

-- Fleet Supervisor permissions
INSERT INTO `role_permissions` (`role_id`, `permission_id`) VALUES
(3, 2), (3, 4), (3, 5), (3, 7), (3, 8), (3, 9), (3, 10), (3, 11), (3, 12);

-- Company Driver permissions
INSERT INTO `role_permissions` (`role_id`, `permission_id`) VALUES
(4, 4), (4, 8), (4, 9), (4, 10), (4, 11);

-- ============================================================================
-- 2. REFERENCE DATA: VEHICLE CATEGORIES, CHECKLIST ITEMS, MAINTENANCE LOOKUPS
-- ============================================================================

INSERT INTO `vehicle_categories` (`category_id`, `category_code`, `category_name`, `description`) VALUES
(1, 'SUV_AUV',     'SUV/AUV',                    'Sport utility and Asian utility vehicles for supervisory and multi-passenger field travel.'),
(2, 'PASS_VAN',    'Passenger Van',              'Commuter vans for team deployments, meetings, and multi-passenger official trips.'),
(3, 'PICKUP',      'Pickup Truck',               '4x2 and 4x4 pickup trucks for engineering, line inspection, and rugged terrain.'),
(4, 'LIGHT_TRUCK', 'Light-Duty Truck',           'Light-duty dropside or closed vans for warehouse materials and logistics.'),
(5, 'COMM_UTIL',   'Commercial Utility Vehicle', 'Multi-purpose utility vans such as L300/service vans for field crews.'),
(6, 'SPEC_PURP',   'Special-Purpose Vehicle',    'Aerial bucket trucks, boom trucks, and specialized line maintenance units.');

INSERT INTO `inspection_checklist_items` (`checklist_item_id`, `item_number`, `item_code`, `item_label`, `category_group`, `requires_status_mark`, `sort_order`) VALUES
(1,  1,    'CHK_BRAKE',       'Hand and Foot Brake',                 'Safety_Mechanical',     1, 1),
(2,  2,    'CHK_HEADLIGHT',   'Headlights',                          'Lighting_Electrical',   1, 2),
(3,  3,    'CHK_TAILLIGHT',   'Tail Lights',                         'Lighting_Electrical',   1, 3),
(4,  4,    'CHK_SIGNALLIGHT', 'Signal Lights',                       'Lighting_Electrical',   1, 4),
(5,  5,    'CHK_ENGINE_OIL',  'Engine oil',                          'Fluids_Engine',         1, 5),
(6,  6,    'CHK_RADIATOR',    'Radiator Water',                      'Fluids_Engine',         1, 6),
(7,  7,    'CHK_BATTERY',     'Battery',                             'Lighting_Electrical',   1, 7),
(8,  8,    'CHK_AIR',         'Air',                                 'Fluids_Engine',         1, 8),
(9,  9,    'CHK_GAS',         'Gas',                                 'Fluids_Engine',         1, 9),
(10, 10,   'CHK_ENGINE',      'Engine',                              'Fluids_Engine',         1, 10),
(11, 11,   'CHK_TIRES',       'Tires',                               'Safety_Mechanical',     1, 11),
(12, 12,   'CHK_WIPER',       'Wiper Blade',                         'Body_Glass',            1, 12),
(13, 13,   'CHK_WINDSHIELD',  'Windshield',                          'Body_Glass',            1, 13),
(14, 14,   'CHK_BUMPER',      'Bumper',                              'Body_Glass',            1, 14),
(15, 15,   'CHK_HORN',        'Horn',                                'Lighting_Electrical',   1, 15),
(16, 16,   'CHK_SIDE_MIRROR', 'Side Mirror',                         'Body_Glass',            1, 16),
(17, 17,   'CHK_CTR_MIRROR',  'Center Mirror',                       'Body_Glass',            1, 17),
(18, 18,   'CHK_UPHOLSTERY',  'Upholstery',                          'Body_Glass',            1, 18),
(19, 19,   'CHK_SEATBELT',    'Seat Belt',                           'Safety_Mechanical',     1, 19),
(20, 20,   'CHK_DOORS',       'Doors',                               'Body_Glass',            1, 20),
(21, 21,   'CHK_DOOR_GLASS',  'Door Glass',                          'Body_Glass',            1, 21),
(22, 22,   'CHK_BODY',        'Body',                                'Body_Glass',            1, 22),
(23, 23,   'CHK_EWD',         'Early Warning Device',                'Accessories_Documents', 1, 23),
(24, 24,   'CHK_TOOLS',       'Tools',                               'Accessories_Documents', 1, 24),
(25, 25,   'CHK_REG_COPY',    'Photocopy of Vehicle Registration',   'Accessories_Documents', 1, 25),
(26, 26,   'CHK_OTHERS',      'Others (Specify)',                    'Accessories_Documents', 0, 26),
(27, NULL, 'CHK_CLEANLINESS', 'Cleanliness',                         'Cleanliness',           1, 27);

INSERT INTO `maintenance_types` (`maintenance_type_id`, `type_code`, `type_name`, `is_preventive`, `default_interval_days`, `default_interval_km`, `description`) VALUES
(1, 'PMS_5K',      '5,000 km Preventive Maintenance', 1, 90,   5000,  'Engine oil, oil filter, fluid top-up, and multi-point safety check.'),
(2, 'PMS_10K',     '10,000 km Major Preventive Service', 1, 180, 10000, 'Full fluid flush, air/fuel filter replacement, brake and suspension check.'),
(3, 'BRAKE_SVC',   'Brake System Service & Repair',   0, NULL, NULL,  'Brake pad/shoe replacement, rotor resurfacing, and hydraulic line bleed.'),
(4, 'TIRE_SVC',    'Tire Replacement & Alignment',    0, NULL, 40000, 'Tire replacement, wheel balancing, and camber/toe alignment.'),
(5, 'ELEC_BATT',   'Electrical & Battery Repair',     0, NULL, NULL,  'Battery replacement, alternator diagnostics, and lighting harness repair.'),
(6, 'BODY_REPAIR', 'Body & Collision Repair',         0, NULL, NULL,  'Dent removal, panel repainting, and windshield/mirror replacement.');

INSERT INTO `service_providers` (`provider_id`, `provider_name`, `contact_person`, `phone_number`, `email`, `address`, `is_in_house`) VALUES
(1, 'PANELCO III In-House Motorpool',  'Engr. Ramon Villanueva', '(075) 568-2211', 'motorpool@panelco3.org',        'Nancayasan, Urdaneta City, Pangasinan', 1),
(2, 'Toyota Pangasinan Service Center','Marites Aquino',         '(075) 522-8800', 'service@toyotapangasinan.ph',   'MacArthur Hwy, Calasiao, Pangasinan',   0),
(3, 'Isuzu Urdaneta Fleet Care',       'Dennis Soriano',         '(075) 656-4100', 'fleet@isuzuurdaneta.ph',        'Brgy. Anonas, Urdaneta City, Pangasinan',0),
(4, 'Mitsubishi Dagupan Auto Works',   'Carlo Mendoza',          '(075) 515-3920', 'service@mitsudagupan.ph',       'Tapuac District, Dagupan City',         0);

-- ============================================================================
-- 3. SAMPLE DATA: EMPLOYEES, USERS, ROLES, PREFERENCES & LOGIN LOGS
-- ============================================================================

INSERT INTO `employees` (
  `employee_id`, `employee_code`, `department_id`, `first_name`, `middle_name`, `last_name`,
  `position_title`, `division_name`, `work_email`, `mobile_number`,
  `employment_status`, `is_licensed_driver`, `driver_license_no`, `driver_license_expiry`
) VALUES
(1, 'P3-00218', 1, 'Janine',  'M.', 'Dela Cruz', 'Fleet Administrator',    'General Services Division', 'janine.delacruz@panelco3.org', '+63 917 555 0101', 'Active', 0, NULL,            NULL),
(2, 'P3-00345', 2, 'Miguel',  'R.', 'Santos',    'Transport Coordinator',  'Operations Division',       'miguel.santos@panelco3.org',   '+63 917 555 0102', 'Active', 1, 'N01-18-045210', '2028-09-15'),
(3, 'P3-00412', 6, 'Antonio', 'L.', 'Reyes',     'Company Driver',         'Logistics Division',        'antonio.reyes@panelco3.org',   '+63 917 555 0103', 'Active', 1, 'N01-14-089112', '2027-11-30'),
(4, 'P3-00489', 2, 'Rosa',    'C.', 'Bautista',  'Operations Supervisor',  'Operations Division',       'rosa.bautista@panelco3.org',   '+63 917 555 0104', 'Active', 0, NULL,            NULL),
(5, 'P3-00501', 3, 'Roberto', 'D.', 'Dela Cruz', 'Senior Field Driver',    'Engineering Division',      'roberto.delacruz@panelco3.org','+63 917 555 0105', 'Active', 1, 'N02-16-033478', '2028-04-20'),
(6, 'P3-00567', 3, 'Elena',   'V.', 'Garcia',    'Field Electrical Engr.', 'Engineering Division',      'elena.garcia@panelco3.org',    '+63 917 555 0106', 'Active', 1, 'N02-20-077412', '2029-01-12');

-- Sample Argon2id hash strings (generated app-side; never plain text)
INSERT INTO `users` (
  `user_id`, `employee_id`, `username`, `password_hash`, `hash_algorithm`,
  `must_change_password`, `account_status`, `online_status`, `last_login_at`, `password_changed_at`
) VALUES
(1, 1, '123', '$argon2id$v=19$m=65536,t=3,p=4$cGFuZWxjbzNfc2FsdF8wMDE$8Z7k9V0xK2mN5qR8pT1vW4yB6nC3jH9sL0dF2gJ4kM8', 'argon2id', 0, 'Active', 'Online',  '2026-12-03 08:05:00', '2026-01-15 09:00:00'),
(2, 2, '345', '$argon2id$v=19$m=65536,t=3,p=4$cGFuZWxjbzNfc2FsdF8wMDI$3K8mP2qW5tY9zB1cD4fG7hJ0lN6pR8sU2vX5yA7cE9', 'argon2id', 0, 'Active', 'Online',  '2026-12-03 08:12:00', '2026-02-10 10:30:00'),
(3, 3, '412', '$argon2id$v=19$m=65536,t=3,p=4$cGFuZWxjbzNfc2FsdF8wMDM$9M1nB3vC5xZ7lK9jH2gF4dS6aP8oI0uY2tR4eW6qQ8', 'argon2id', 1, 'Active', 'Offline', '2026-12-02 17:45:00', NULL),
(4, 4, '489', '$argon2id$v=19$m=65536,t=3,p=4$cGFuZWxjbzNfc2FsdF8wMDQ$4R6tY8uI0oP2aS4dF6gH8jK0lZ2xC4vB6nM8qW1eE3', 'argon2id', 0, 'Active', 'Offline', '2026-12-02 16:20:00', '2026-03-01 11:00:00'),
(5, 6, '567', '$argon2id$v=19$m=65536,t=3,p=4$cGFuZWxjbzNfc2FsdF8wMDU$7U9iO1pA3sD5fG7hJ9kL1zX3cV5bN7mQ9wE1rT3yY5', 'argon2id', 0, 'Active', 'Away',    '2026-12-03 07:50:00', '2026-05-18 14:15:00');

INSERT INTO `user_roles` (`user_id`, `role_id`, `is_primary`, `assigned_by`) VALUES
(1, 1, 1, 1), -- Janine: System Administrator
(2, 2, 1, 1), -- Miguel: Requesting Personnel
(2, 4, 0, 1), -- Miguel: also holds Company Driver capability
(3, 4, 1, 1), -- Antonio: Company Driver
(4, 3, 1, 1), -- Rosa: Fleet Supervisor
(5, 2, 1, 1); -- Elena: Requesting Personnel

INSERT INTO `user_preferences` (`user_id`, `email_notifications_enabled`, `maintenance_reminders_enabled`, `trip_reminders_enabled`, `overdue_alerts_enabled`) VALUES
(1, 1, 1, 1, 1),
(2, 1, 0, 1, 1),
(3, 0, 0, 1, 0),
(4, 1, 1, 1, 1),
(5, 1, 0, 1, 0);

INSERT INTO `login_audit_logs` (`user_id`, `attempted_username`, `login_result`, `ip_address`, `user_agent`, `failure_reason`, `occurred_at`) VALUES
(1,    '123', 'Success',             '10.20.1.15', 'Mozilla/5.0 Chrome/131.0', NULL, '2026-12-03 08:05:00'),
(2,    '345', 'Success',             '10.20.2.44', 'Mozilla/5.0 Chrome/131.0', NULL, '2026-12-03 08:12:00'),
(NULL, '999', 'Invalid_Credentials', '10.20.9.88', 'Mozilla/5.0 Firefox/132.0', 'Unknown username', '2026-12-03 08:14:22');

-- ============================================================================
-- 4. SAMPLE DATA: VEHICLES, REGISTRATIONS, INSURANCES, MEDIA, STATUS HISTORY
-- ============================================================================

INSERT INTO `vehicles` (
  `vehicle_id`, `asset_code`, `vin`, `plate_number`, `body_number`, `make`, `model`, `year_model`, `color`,
  `category_id`, `assigned_department_id`, `custodian_employee_id`, `fuel_type`, `seating_capacity`,
  `transmission_type`, `engine_displacement_cc`, `current_odometer_km`, `operational_status`, `condition_rating`, `remarks`
) VALUES
(1, 'P3-VEH-001', 'JTFST22P900018241', 'SAB 2147', 'VAN-01', 'Toyota',     'HiAce Commuter',        2022, 'Solid White', 2, 2, 2, 'Diesel', 15, 'Manual',    2755, 48230.0, 'In Use',            'Good',            'Primary operations passenger van'),
(2, 'P3-VEH-002', 'MPATFR86JMT004512', 'CBN 8342', 'PU-04',  'Isuzu',      'D-Max LS',              2023, 'Splash White',3, 3, 5, 'Diesel', 5,  'Automatic', 2999, 35894.0, 'In Use',            'Excellent',       'Equipped with tool rack for substation runs'),
(3, 'P3-VEH-003', 'MHFJW8EM702391104', 'NCP 5271', 'AUV-02', 'Toyota',     'Innova 2.8 E',          2021, 'Silver',      1, 1, 1, 'Diesel', 7,  'Automatic', 2755, 51207.0, 'Reserved',          'Good',            'Administrative & board shuttle'),
(4, 'P3-VEH-004', 'PAEL300FB00192837', 'DGT 1964', 'CUV-03', 'Mitsubishi', 'L300 FB Exceed',        2020, 'White',       5, 4, 3, 'Diesel', 17, 'Manual',    2268, 72510.0, 'Under Maintenance', 'Fair',            'Scheduled brake pad replacement at motorpool'),
(5, 'P3-VEH-005', 'MROBA3CD801122334', 'NBO 4831', 'PU-07',  'Toyota',     'Hilux 2.4 G',           2023, 'White',       3, 3, 6, 'Diesel', 5,  'Manual',    2393, 24115.0, 'Available',         'Excellent',       'Engineering line inspection unit'),
(6, 'P3-VEH-006', 'JTFNX22P500099112', 'NCR 7218', 'VAN-05', 'Toyota',     'HiAce Commuter Deluxe', 2024, 'Solid White', 2, 1, 1, 'Diesel', 15, 'Manual',    2755, 14680.0, 'Available',         'Excellent',       'Ready for regional dispatch'),
(7, 'P3-VEH-007', 'JN1TC2E26Z0044551', 'VCB 9321', 'VAN-06', 'Nissan',     'Urvan Premium',         2022, 'Pearl White', 2, 6, 3, 'Diesel', 15, 'Manual',    2488, 41200.0, 'In Use',            'Good',            'Cabanatuan route vehicle'),
(8, 'P3-VEH-008', 'JAANKR85E70007788', 'KDA 6109', 'TRK-02', 'Isuzu',      'Elf NKR Dropside',      2021, 'White',       4, 4, 3, 'Diesel', 3,  'Manual',    4570, 61900.0, 'Available',         'Good',            'Pole & transformer hardware transport'),
(9, 'P3-VEH-009', 'JALM55000L0011998', 'LNA 8810', 'SPV-01', 'Hino',       '300 Aerial Bucket Truck',2022,'Yellow/White',6, 3, 5, 'Diesel', 3,  'Manual',    4009, 29450.0, 'Available',         'Good',            'Insulated aerial boom for 69kV line maintenance');

INSERT INTO `vehicle_registrations` (`vehicle_id`, `lto_cr_number`, `lto_or_number`, `registration_date`, `expiration_date`, `is_current`) VALUES
(1, 'CR-2022-884120', 'OR-2026-100214', '2026-07-10', '2027-07-10', 1),
(2, 'CR-2023-991245', 'OR-2026-100342', '2026-02-14', '2027-02-14', 1),
(3, 'CR-2021-773011', 'OR-2026-100471', '2026-01-20', '2027-01-20', 1),
(4, 'CR-2020-661980', 'OR-2026-100564', '2026-04-05', '2027-04-05', 1),
(5, 'CR-2023-995401', 'OR-2026-100631', '2026-01-18', '2027-01-18', 1),
(6, 'CR-2024-110239', 'OR-2026-100718', '2026-08-12', '2027-08-12', 1),
(7, 'CR-2022-887310', 'OR-2026-100821', '2026-01-25', '2027-01-25', 1),
(8, 'CR-2021-774820', 'OR-2026-100909', '2026-09-02', '2027-09-02', 1),
(9, 'CR-2022-889912', 'OR-2026-101004', '2026-10-08', '2027-10-08', 1);

INSERT INTO `vehicle_insurances` (`vehicle_id`, `provider_name`, `policy_number`, `coverage_type`, `effective_date`, `expiration_date`, `is_current`) VALUES
(1, 'GSIS Motor Vehicle Insurance', 'GSIS-MV-2026-00147', 'Comprehensive', '2026-07-10', '2027-07-10', 1),
(2, 'GSIS Motor Vehicle Insurance', 'GSIS-MV-2026-00342', 'Comprehensive', '2026-02-14', '2027-02-14', 1),
(3, 'GSIS Motor Vehicle Insurance', 'GSIS-MV-2026-00271', 'Comprehensive', '2026-01-20', '2027-01-20', 1),
(4, 'Malayan Insurance Co.',        'MAL-CTPL-2026-1964', 'CTPL',          '2026-04-05', '2027-04-05', 1),
(5, 'GSIS Motor Vehicle Insurance', 'GSIS-MV-2026-00831', 'Comprehensive', '2026-01-18', '2027-01-18', 1),
(6, 'GSIS Motor Vehicle Insurance', 'GSIS-MV-2026-00218', 'Comprehensive', '2026-08-12', '2027-08-12', 1);

INSERT INTO `vehicle_media` (`vehicle_id`, `media_type`, `title`, `file_url`, `mime_type`, `is_primary`, `uploaded_by_user`) VALUES
(1, 'Model_3D_GLB', 'HiAce Commuter 3D Inspection Model', '/models/commuter-van.glb', 'model/gltf-binary', 1, 1),
(6, 'Model_3D_GLB', 'HiAce Commuter Deluxe 3D Model',     '/models/commuter-van.glb', 'model/gltf-binary', 1, 1);

INSERT INTO `vehicle_status_history` (`vehicle_id`, `previous_status`, `new_status`, `change_reason`, `reference_type`, `reference_id`, `changed_by_user`, `changed_at`) VALUES
(1, 'Available', 'In Use',            'Dispatched to San Miguel District',  'Trip',        1, 1, '2026-12-03 08:15:00'),
(2, 'Available', 'In Use',            'Dispatched to North Substation',     'Trip',        2, 1, '2026-12-03 09:40:00'),
(3, 'Available', 'Reserved',          'Scheduled Cabanatuan City official trip', 'Reservation', 3, 1, '2026-12-03 07:30:00'),
(4, 'Available', 'Under Maintenance', 'Brake service at PANELCO III Motorpool', 'Maintenance', 1, 1, '2026-12-02 13:00:00');

-- ============================================================================
-- 5. SAMPLE DATA: RESERVATIONS & STATUS HISTORY
-- ============================================================================

INSERT INTO `reservations` (
  `reservation_id`, `reservation_code`, `vehicle_id`, `requesting_user_id`, `requesting_department_id`,
  `assigned_driver_id`, `destination`, `purpose_of_travel`, `passenger_list`, `passenger_count`,
  `scheduled_departure_at`, `scheduled_return_at`, `reservation_status`,
  `reviewed_by_user_id`, `reviewed_at`, `approval_remarks`
) VALUES
(1, 'RES-2026-0001', 1, 2, 2, 2, 'San Miguel District',     'Quarterly district meter inspection and audit', 'Miguel Santos, 3 Metering Techs',     4, '2026-12-03 08:00:00', '2026-12-03 16:00:00', 'Scheduled', 1, '2026-12-02 15:00:00', 'Approved for dispatch'),
(2, 'RES-2026-0002', 2, 5, 3, 5, 'North Substation',        'Transformer load testing and thermal scan',     'Elena Garcia, Roberto Dela Cruz',     2, '2026-12-03 09:30:00', '2026-12-03 14:30:00', 'Scheduled', 4, '2026-12-02 16:10:00', 'Cleared by Engineering & Ops'),
(3, 'RES-2026-0003', 3, 2, 1, 3, 'Cabanatuan City',         'NEA Regional Coordination Meeting',             'Janine Dela Cruz, Rosa Bautista',     3, '2026-12-03 13:30:00', '2026-12-03 18:00:00', 'Approved',  1, '2026-12-03 07:30:00', 'Confirmed'),
(4, 'RES-2026-0004', 6, 5, 3, 2, 'Guimba Service Area',     'Feeder line pole inspection',                   'Elena Garcia, 2 Linemen',             3, '2026-12-04 07:30:00', '2026-12-04 17:00:00', 'Pending',   NULL, NULL, NULL),
(5, 'RES-2026-0005', 5, 2, 2, 5, 'Talavera Warehouse',      'Materials inventory transfer',                  'Miguel Santos, Warehouse Aide',       2, '2026-12-01 08:00:00', '2026-12-01 16:00:00', 'Completed', 1, '2026-11-30 14:00:00', 'Completed on time'),
(6, 'RES-2026-0006', 8, 5, 4, 3, 'Umingan Sub-Office',      'Recloser delivery (rescheduled)',               'Antonio Reyes',                       1, '2026-12-05 08:00:00', '2026-12-05 15:00:00', 'Cancelled', 1, '2026-12-02 11:00:00', 'Cancelled by requesting department');

INSERT INTO `reservation_status_history` (`reservation_id`, `previous_status`, `new_status`, `changed_by_user_id`, `remarks`, `changed_at`) VALUES
(1, NULL,       'Pending',   2, 'Submitted by Miguel Santos',     '2026-12-02 14:15:00'),
(1, 'Pending',  'Approved',  1, 'Approved by Fleet Administrator','2026-12-02 15:00:00'),
(1, 'Approved', 'Scheduled', 1, 'Assigned vehicle and driver',    '2026-12-02 15:05:00'),
(3, NULL,       'Pending',   2, 'Submitted request',              '2026-12-03 07:10:00'),
(3, 'Pending',  'Approved',  1, 'Approved for afternoon travel',  '2026-12-03 07:30:00'),
(5, 'Scheduled','Completed', 1, 'Vehicle returned at 15:45',      '2026-12-01 15:45:00');

-- ============================================================================
-- 6. SAMPLE DATA: TRIPS & TRIP LOGS
-- ============================================================================

INSERT INTO `trips` (
  `trip_id`, `trip_code`, `reservation_id`, `vehicle_id`, `driver_employee_id`, `dispatched_by_user_id`,
  `destination`, `scheduled_departure_at`, `expected_return_at`, `actual_departure_at`, `actual_return_at`,
  `odometer_start_km`, `odometer_end_km`, `trip_status`, `notes`
) VALUES
(1, 'TRP-2026-0001', 1, 1, 2, 1, 'San Miguel District', '2026-12-03 08:00:00', '2026-12-03 16:00:00', '2026-12-03 08:15:00', NULL,                 48185.0, NULL,    'Departed',  'On schedule for district inspection'),
(2, 'TRP-2026-0002', 2, 2, 5, 1, 'North Substation',    '2026-12-03 09:30:00', '2026-12-03 14:30:00', '2026-12-03 09:40:00', NULL,                 35870.0, NULL,    'Departed',  'Active substation thermal audit'),
(3, 'TRP-2026-0003', 3, 3, 3, 1, 'Cabanatuan City',     '2026-12-03 13:30:00', '2026-12-03 18:00:00', NULL,                  NULL,                 NULL,    NULL,    'Scheduled', 'Pre-departure checklist ready'),
(4, 'TRP-2026-0004', 5, 5, 5, 1, 'Talavera Warehouse',  '2026-12-01 08:00:00', '2026-12-01 16:00:00', '2026-12-01 08:05:00', '2026-12-01 15:45:00',24010.0, 24115.0, 'Completed', 'Smooth round trip'),
(5, 'TRP-2026-0005', NULL, 7, 3, 1, 'Cabanatuan City',  '2026-12-03 07:00:00', '2026-12-03 15:30:00', '2026-12-03 07:20:00', NULL,                 41140.0, NULL,    'Overdue',   'Delayed by heavy highway traffic');

INSERT INTO `trip_logs` (`trip_id`, `log_event_type`, `event_timestamp`, `odometer_km`, `location_name`, `fuel_level_note`, `remarks`, `recorded_by_user_id`) VALUES
(1, 'Pre_Departure_Cleared', '2026-12-03 08:05:00', 48185.0, 'PANELCO III Main Gate',  'Full Tank', 'Checklist and Trip Ticket cleared', 1),
(1, 'Departed',              '2026-12-03 08:15:00', 48185.0, 'PANELCO III Main Gate',  'Full Tank', 'Departed Urdaneta compound', 1),
(2, 'Departed',              '2026-12-03 09:40:00', 35870.0, 'Engineering Motorpool',  '3/4 Tank',  'En route to North Substation', 1),
(4, 'Departed',              '2026-12-01 08:05:00', 24010.0, 'PANELCO III Main Gate',  'Full Tank', 'Departed for Talavera', 1),
(4, 'Returned',              '2026-12-01 15:40:00', 24115.0, 'PANELCO III Main Gate',  '3/4 Tank',  'Returned safely', 1),
(4, 'Completed',             '2026-12-01 15:45:00', 24115.0, 'Motorpool Bay 2',        '3/4 Tank',  'Keys and trip ticket submitted', 1),
(5, 'Overdue_Flagged',       '2026-12-03 15:45:00', 41140.0, 'Cabanatuan Highway',     '1/2 Tank',  'Driver called in traffic delay', 1);

-- ============================================================================
-- 7. SAMPLE DATA: TRIP DOCUMENTS, TICKETS, GATE PASSES, INSPECTIONS, SKETCHES
-- ============================================================================

INSERT INTO `trip_documents` (`document_id`, `reservation_id`, `trip_id`, `document_type`, `control_number`, `template_code`, `document_status`, `prepared_by_user_id`, `prepared_at`, `last_printed_at`, `print_count`) VALUES
(1, 1, 1, 'Daily_Trip_Ticket',            'DDTT-2026-0001', 'PANELCO3-DDTT-V1',  'Printed', 2, '2026-12-03 07:45:00', '2026-12-03 07:55:00', 1),
(2, 1, 1, 'Vehicle_Inspection_Checklist', 'DVIC-2026-0001', 'PANELCO3-DVIC-V1',  'Signed',  2, '2026-12-03 07:50:00', '2026-12-03 07:56:00', 1),
(3, 1, 1, 'Four_View_Sketch',             '4VS-2026-0001',  'PANELCO3-4VIEW-V1', 'Ready',   2, '2026-12-03 07:52:00', NULL,                  0),
(4, 1, 1, 'Gate_Pass',                    'GP-2026-0001A',  'PANELCO3-GP-V1',    'Printed', 2, '2026-12-03 07:53:00', '2026-12-03 07:55:00', 1),
(5, 1, 1, 'Gate_Pass',                    'GP-2026-0001B',  'PANELCO3-GP-V1',    'Printed', 2, '2026-12-03 07:53:00', '2026-12-03 07:55:00', 1),
(6, 5, 4, 'Vehicle_Inspection_Checklist', 'DVIC-2026-0002', 'PANELCO3-DVIC-V1',  'Archived',5, '2026-12-01 15:50:00', '2026-12-01 15:55:00', 1);

INSERT INTO `trip_tickets` (
  `trip_ticket_id`, `document_id`, `driver_employee_id`, `driver_name_snapshot`, `trip_date`,
  `destination`, `vehicle_label_snapshot`, `purpose`, `passengers`,
  `km_reading_departure`, `time_departure`, `km_reading_arrived`, `time_arrived`,
  `conforme_name`, `released_by_name`, `noted_by_name`, `approved_by_name`
) VALUES
(1, 1, 2, 'Miguel R. Santos', '2026-12-03', 'San Miguel District', 'Toyota HiAce Commuter (SAB 2147)',
 'Quarterly district meter inspection and audit', 'Miguel Santos, 3 Metering Techs',
 48185.0, '08:15:00', NULL, NULL,
 'Miguel R. Santos', 'Janine M. Dela Cruz', 'Rosa C. Bautista', 'Janine M. Dela Cruz');

INSERT INTO `trip_ticket_fuel_entries` (`trip_ticket_id`, `fuel_category`, `is_checked`, `liters`, `other_fuel_specify`) VALUES
(1, 'Diesel',   1, 35.50, NULL),
(1, 'Super',    0, 0.00,  NULL),
(1, 'Unleaded', 0, 0.00,  NULL),
(1, 'Others',   0, 0.00,  NULL);

INSERT INTO `gate_passes` (
  `gate_pass_id`, `document_id`, `slot_number`, `control_no`, `pass_date`, `time_out`, `time_in`,
  `personnel_employee_id`, `personnel_name`, `position_title`, `division_name`,
  `destination`, `purpose`, `responsible_person_name`, `approved_by_name`
) VALUES
(1, 4, 1, 'GP-2026-0001A', '2026-12-03', '08:15:00', NULL, 2, 'Miguel R. Santos', 'Transport Coordinator', 'Operations Division', 'San Miguel District', 'District meter inspection', 'Rosa C. Bautista', 'Janine M. Dela Cruz'),
(2, 5, 2, 'GP-2026-0001B', '2026-12-03', '08:15:00', NULL, 2, 'Miguel R. Santos', 'Transport Coordinator', 'Operations Division', 'San Miguel District', 'Return gate clearance',   'Rosa C. Bautista', 'Janine M. Dela Cruz');

INSERT INTO `vehicle_inspections` (
  `inspection_id`, `document_id`, `vehicle_id`, `reservation_id`, `trip_id`, `inspection_stage`,
  `inspector_employee_id`, `driver_employee_id`, `driver_name_snapshot`, `driver_cellphone`,
  `plate_or_body_no`, `dispatched_at`, `odometer_km`, `car_washed`, `overall_condition`,
  `general_remarks`, `checked_by_name`, `approved_by_name`, `inspected_at`
) VALUES
(1, 2, 1, 1, 1, 'Pre_Departure', 1, 2, 'Miguel R. Santos', '+63 917 555 0102', 'SAB 2147 / VAN-01', '2026-12-03 08:15:00', 48185.0, 'Yes', 'Operational_With_Minor_Remarks', 'Minor scratch noted on right rear bumper', 'Janine M. Dela Cruz', 'Rosa C. Bautista', '2026-12-03 07:50:00'),
(2, 6, 5, 5, 4, 'Post_Trip',     1, 5, 'Roberto D. Dela Cruz', '+63 917 555 0105', 'NBO 4831 / PU-07', '2026-12-01 08:05:00', 24115.0, 'Yes', 'Operational', 'All items operational upon return', 'Janine M. Dela Cruz', 'Rosa C. Bautista', '2026-12-01 15:50:00');

-- Populate all 27 checklist items for Inspection #1
INSERT INTO `vehicle_inspection_results` (`inspection_id`, `checklist_item_id`, `status_mark`, `remarks`, `defect_reported`)
SELECT 1, `checklist_item_id`,
       CASE
         WHEN `checklist_item_id` = 26 THEN NULL
         WHEN `checklist_item_id` = 14 THEN 'V'
         ELSE 'V'
       END,
       CASE
         WHEN `checklist_item_id` = 14 THEN 'Minor scuff on rear corner bumper'
         WHEN `checklist_item_id` = 26 THEN 'Dashcam operational'
         ELSE NULL
       END,
       0
FROM `inspection_checklist_items`;

INSERT INTO `vehicle_four_view_sketches` (`sketch_id`, `document_id`, `inspection_id`, `vehicle_id`, `inspector_employee_id`, `inspected_at`, `overall_notes`) VALUES
(1, 3, 1, 1, 1, '2026-12-03 07:52:00', 'Pre-departure visual inspection of Toyota HiAce Commuter SAB 2147');

INSERT INTO `vehicle_sketch_damage_marks` (`sketch_id`, `mark_uuid`, `vehicle_view`, `coord_x`, `coord_y`, `damage_type`, `severity`, `description`) VALUES
(1, '550e8400-e29b-41d4-a716-446655440001', 'rear',  0.7450, 0.7820, 'Scratch',    'Minor', 'Existing light scuff on rear bumper right side'),
(1, '550e8400-e29b-41d4-a716-446655440002', 'right', 0.3120, 0.6400, 'Paint_Chip', 'Minor', 'Small paint chip near sliding door rail');

-- ============================================================================
-- 8. SAMPLE DATA: MAINTENANCE SCHEDULES, RECORDS & PARTS REPLACED
-- ============================================================================

INSERT INTO `maintenance_schedules` (`schedule_id`, `vehicle_id`, `maintenance_type_id`, `scheduled_date`, `target_odometer_km`, `schedule_status`, `notes`, `created_by_user_id`) VALUES
(1, 4, 3, '2026-12-02', 72500.0, 'In_Progress', 'Front and rear brake pad replacement', 1),
(2, 2, 1, '2026-12-04', 36000.0, 'Due_Soon',    'Approaching 36,000 km preventive maintenance interval', 1),
(3, 1, 2, '2026-12-20', 50000.0, 'Scheduled',   'Upcoming 50,000 km major PMS', 1);

INSERT INTO `maintenance_records` (
  `maintenance_id`, `vehicle_id`, `schedule_id`, `maintenance_type_id`, `service_provider_id`, `recorded_by_user_id`,
  `maintenance_date`, `completion_date`, `odometer_at_service_km`, `labor_cost`, `other_cost`,
  `next_maintenance_date`, `next_maintenance_odometer_km`, `maintenance_status`, `invoice_reference`, `remarks`
) VALUES
(1, 4, 1, 3, 1, 1, '2026-12-02', NULL,         72510.0, 2500.00, 350.00, '2027-03-02', 77500.0, 'In_Progress', 'MP-2026-119', 'In-house brake overhaul in progress'),
(2, 5, NULL, 1, 2, 1, '2026-11-15', '2026-11-15', 23500.0, 1800.00, 200.00, '2027-02-15', 28500.0, 'Completed',   'TOY-INV-8834', '5K PMS completed with synthetic oil');

INSERT INTO `maintenance_parts_replaced` (`maintenance_id`, `part_name`, `part_number`, `quantity`, `unit_cost`, `warranty_months`, `notes`) VALUES
(1, 'Front Brake Pad Set', 'MIT-BP-L300F', 1.00, 2850.00, 12, 'OEM replacement'),
(1, 'DOT-4 Brake Fluid (1L)', 'BF-DOT4-1L', 1.00, 480.00, NULL, 'Full system flush'),
(2, 'Fully Synthetic Diesel Oil (1L)', 'TOY-OIL-5W30', 7.00, 620.00, NULL, '7 liters'),
(2, 'Genuine Oil Filter', 'TOY-OF-90915', 1.00, 580.00, 6, NULL);

-- ============================================================================
-- 9. SAMPLE DATA: NOTIFICATIONS & ACTIVITY / AUDIT LOGS
-- ============================================================================

INSERT INTO `notifications` (`recipient_user_id`, `notification_type`, `title`, `message`, `related_entity_type`, `related_entity_id`, `is_read`) VALUES
(1, 'Reservation_Submitted', 'New booking request', 'Engineering submitted reservation RES-2026-0004 for Toyota HiAce Commuter Deluxe.', 'reservations', 4, 0),
(1, 'Maintenance_Reminder',  'Maintenance due soon', 'Isuzu D-Max LS (CBN 8342) has preventive maintenance due tomorrow (2026-12-04).', 'maintenance_schedules', 2, 0),
(1, 'Trip_Overdue_Return',   'Overdue trip alert', 'Nissan Urvan Premium (VCB 9321) exceeded expected return time of 15:30.', 'trips', 5, 0),
(2, 'Reservation_Approved',  'Reservation approved', 'Your reservation RES-2026-0003 for Toyota Innova (NCP 5271) has been approved.', 'reservations', 3, 1);

INSERT INTO `user_activity_logs` (`user_id`, `activity_type`, `module_name`, `description`, `target_entity_type`, `target_entity_id`, `ip_address`) VALUES
(2, 'RESERVATION_SUBMIT', 'Reservations',       'Submitted reservation RES-2026-0001 for San Miguel District', 'reservations', 1, '10.20.2.44'),
(1, 'TRIP_DISPATCH',      'Vehicle Monitoring', 'Dispatched trip TRP-2026-0001 for SAB 2147',                   'trips',        1, '10.20.1.15'),
(2, 'DOCUMENT_PRINT',     'Trip Documentation', 'Printed Daily Driver Trip Ticket DDTT-2026-0001',              'trip_documents', 1, '10.20.2.44');

INSERT INTO `system_audit_logs` (`actor_user_id`, `action_type`, `table_name`, `record_pk`, `old_values_json`, `new_values_json`, `change_reason`, `ip_address`) VALUES
(1, 'STATUS_CHANGE', 'reservations', '1', JSON_OBJECT('reservation_status', 'Pending'), JSON_OBJECT('reservation_status', 'Approved'), 'Approved by Fleet Administrator', '10.20.1.15'),
(1, 'STATUS_CHANGE', 'vehicles',     '4', JSON_OBJECT('operational_status', 'Available'), JSON_OBJECT('operational_status', 'Under Maintenance'), 'Entered motorpool for brake repair', '10.20.1.15');
