-- UrbanFix Professional Database Schema (SQLite)
-- Designed for scalability, normalization, and future Supabase/PostgreSQL migration.

PRAGMA foreign_keys = ON;

-- 1. DISTRICTS
CREATE TABLE IF NOT EXISTS districts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 2. CATEGORIES
CREATE TABLE IF NOT EXISTS categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    priority_level TEXT NOT NULL CHECK (priority_level IN ('low', 'medium', 'high', 'critical')),
    sla_hours INTEGER NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 3. USERS
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL,
    national_id TEXT NOT NULL UNIQUE,
    role TEXT NOT NULL CHECK (role IN ('citizen', 'manager', 'technician', 'governor')),
    district_id INTEGER,
    phone TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (district_id) REFERENCES districts(id) ON DELETE SET NULL
);

-- 4. REPORTS
CREATE TABLE IF NOT EXISTS reports (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    citizen_id INTEGER NOT NULL,
    category_id INTEGER NOT NULL,
    district_id INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'in_progress', 'resolved', 'rejected')),
    urgency TEXT NOT NULL CHECK (urgency IN ('low', 'medium', 'high', 'critical')),
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    address_description TEXT NOT NULL,
    description TEXT NOT NULL,
    before_image_url TEXT NOT NULL,
    after_image_url TEXT,
    assigned_to INTEGER,
    rejection_reason TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME,
    FOREIGN KEY (citizen_id) REFERENCES users(id),
    FOREIGN KEY (category_id) REFERENCES categories(id),
    FOREIGN KEY (district_id) REFERENCES districts(id),
    FOREIGN KEY (assigned_to) REFERENCES users(id)
);

-- 5. REPORT_FOLLOWERS
CREATE TABLE IF NOT EXISTS report_followers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    report_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(report_id, user_id),
    FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 6. NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('status_update', 'assignment', 'reassignment', 'sla_breach')),
    message TEXT NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT 0,
    report_id INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE SET NULL
);

-- 7. ASSIGNMENTS_HISTORY
CREATE TABLE IF NOT EXISTS assignments_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    report_id INTEGER NOT NULL,
    assigned_from INTEGER,
    assigned_to INTEGER NOT NULL,
    reason TEXT NOT NULL CHECK (reason IN ('initial_assignment', 'reassignment')),
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_from) REFERENCES users(id),
    FOREIGN KEY (assigned_to) REFERENCES users(id)
);

-- ============================================================================
-- INDEXES
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_reports_dedupe ON reports (category_id, latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_reports_status_district ON reports (status, district_id);
CREATE INDEX IF NOT EXISTS idx_reports_created_at ON reports (created_at);
CREATE INDEX IF NOT EXISTS idx_reports_resolved_at ON reports (resolved_at);
CREATE INDEX IF NOT EXISTS idx_users_district ON users (district_id);
CREATE INDEX IF NOT EXISTS idx_reports_assigned_to ON reports (assigned_to);

-- ============================================================================
-- SEED DATA
-- ============================================================================

-- Districts
INSERT OR IGNORE INTO districts (name) VALUES ('East District'), ('West District'), ('Central District');

-- Categories
INSERT OR IGNORE INTO categories (name, priority_level, sla_hours) VALUES 
('Roads', 'high', 48), 
('Electricity', 'critical', 4), 
('Water', 'medium', 24);

-- Users (Password is 'pass123' for all in this demo)
INSERT OR IGNORE INTO users (full_name, national_id, role, district_id, phone, password_hash) VALUES 
('Governor Sarah', 'GOV-001', 'governor', NULL, '0100000001', 'pass123'),
('Manager Ahmed', 'MGR-001', 'manager', 1, '0100000002', 'pass123'),
('Manager Laila', 'MGR-002', 'manager', 2, '0100000003', 'pass123'),
('Tech Samy', 'TCH-001', 'technician', 1, '0100000004', 'pass123'),
('Tech Omar', 'TCH-002', 'technician', 1, '0100000005', 'pass123'),
('Tech Nadia', 'TCH-003', 'technician', 2, '0100000006', 'pass123');

-- Sample Reports
INSERT INTO reports (citizen_id, category_id, district_id, status, urgency, latitude, longitude, address_description, description, before_image_url) VALUES 
(4, 1, 1, 'pending', 'high', 30.0444, 31.2357, 'Tahrir Square', 'Large pothole blocking traffic', 'img1.jpg'),
(4, 2, 1, 'in_progress', 'critical', 30.0450, 31.2360, 'El Kasr St', 'Power line down', 'img2.jpg'),
(5, 3, 2, 'resolved', 'medium', 30.0500, 31.2400, 'Zamalek', 'Water leakage from main pipe', 'img3.jpg');
