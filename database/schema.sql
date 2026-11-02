-- ====================================================================
-- SKEMA BASIS DATA EKOSISTEM ECOBIN (POSTGRESQL DDL)
-- Universitas Islam Madura (UIM) - Smart Waste Monitoring System
-- ====================================================================

-- 1. Inisialisasi Ekstensi (UUID & PostGIS jika diperlukan)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. ENUM TYPES
DO $$ BEGIN
    CREATE TYPE user_role AS ENUM ('ADMIN', 'DRIVER', 'CITIZEN');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE shift_status AS ENUM ('AKTIF', 'NONAKTIF');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE bin_status AS ENUM ('AMAN', 'PERLU_DIPANTAU', 'KRITIS');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE task_status AS ENUM ('WAITING', 'LOCKED', 'COMPLETED');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE task_priority AS ENUM ('NORMAL', 'WARNING', 'URGENT');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- ====================================================================
-- 3. TABEL: USERS
-- Menyimpan kredensial dan profil Admin, Petugas Lapangan, & Warga
-- ====================================================================
CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(50) PRIMARY KEY, -- e.g. 'PTG-01', 'PTG-02', 'ADM-01'
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role user_role NOT NULL DEFAULT 'DRIVER',
    shift_status shift_status NOT NULL DEFAULT 'NONAKTIF',
    shift_start TIME DEFAULT '06:00:00',
    shift_end TIME DEFAULT '14:00:00',
    points INT NOT NULL DEFAULT 0,
    avatar_url VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ====================================================================
-- 4. TABEL: SMART_BINS
-- Master data 12 tempat sampah cerdas di seluruh Kampus UIM
-- ====================================================================
CREATE TABLE IF NOT EXISTS smart_bins (
    id VARCHAR(50) PRIMARY KEY, -- e.g. 'TS-001' s/d 'TS-012'
    code_name VARCHAR(100) NOT NULL, -- e.g. 'Kantin Utama – Area Barat', 'Tong TB-04'
    building VARCHAR(100) NOT NULL, -- e.g. 'Kantin Barat', 'Gedung Rektorat Lt. 1, UIM'
    location_detail VARCHAR(150) NOT NULL, -- e.g. 'Dekat Meja Utama', 'Lobby Depan'
    latitude NUMERIC(10, 7) NOT NULL,
    longitude NUMERIC(10, 7) NOT NULL,
    capacity_liter INT NOT NULL DEFAULT 120,
    current_volume_liter NUMERIC(6, 2) NOT NULL DEFAULT 0,
    fill_percentage INT NOT NULL DEFAULT 0, -- 0 - 100%
    category VARCHAR(50) NOT NULL DEFAULT 'Anorganik & Plastik', -- 'Organik', 'Anorganik & Plastik', 'Kertas & Plastik'
    status bin_status NOT NULL DEFAULT 'AMAN',
    raw_distance_cm INT DEFAULT 100, -- Nilai sensor ultrasonik HC-SR04
    battery_level INT NOT NULL DEFAULT 95, -- Baterai node ESP32
    is_online BOOLEAN NOT NULL DEFAULT true,
    last_emptied_at TIMESTAMP WITH TIME ZONE,
    last_telemetry_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ====================================================================
-- 5. TABEL: TASKS
-- Penugasan pengosongan tempat sampah berbasis Atomic Lock
-- ====================================================================
CREATE TABLE IF NOT EXISTS tasks (
    id VARCHAR(50) PRIMARY KEY, -- e.g. 'TSK-20261021-001'
    bin_id VARCHAR(50) NOT NULL REFERENCES smart_bins(id) ON DELETE CASCADE,
    driver_id VARCHAR(50) REFERENCES users(id) ON DELETE SET NULL,
    status task_status NOT NULL DEFAULT 'WAITING',
    priority task_priority NOT NULL DEFAULT 'NORMAL',
    note TEXT,
    locked_at TIMESTAMP WITH TIME ZONE,
    lock_expires_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ====================================================================
-- 6. TABEL: TELEMETRY_LOGS
-- Riwayat telemetri jarak & volume dari sensor ultrasonik IoT
-- ====================================================================
CREATE TABLE IF NOT EXISTS telemetry_logs (
    id BIGSERIAL PRIMARY KEY,
    bin_id VARCHAR(50) NOT NULL REFERENCES smart_bins(id) ON DELETE CASCADE,
    raw_distance_cm INT NOT NULL,
    fill_percentage INT NOT NULL,
    battery_level INT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ====================================================================
-- 7. TABEL: FLEET_LOCATIONS
-- Riwayat pergerakan GPS smartphone petugas kebersihan (Live Tracking)
-- ====================================================================
CREATE TABLE IF NOT EXISTS fleet_locations (
    id BIGSERIAL PRIMARY KEY,
    driver_id VARCHAR(50) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    latitude NUMERIC(10, 7) NOT NULL,
    longitude NUMERIC(10, 7) NOT NULL,
    heading NUMERIC(5, 2) DEFAULT 0, -- Derajat rotasi arah (0-360)
    speed_kmh NUMERIC(5, 2) DEFAULT 0,
    battery_level INT DEFAULT 100,
    is_charging BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ====================================================================
-- 8. TABEL: SYNC_AUDIT_LOGS
-- Log audit sinkronisasi luring (Store-and-Forward / LWW Resolution)
-- ====================================================================
CREATE TABLE IF NOT EXISTS sync_audit_logs (
    id BIGSERIAL PRIMARY KEY,
    device_id VARCHAR(100) NOT NULL,
    driver_id VARCHAR(50) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    action_type VARCHAR(50) NOT NULL, -- 'CLAIM_TASK', 'COMPLETE_TASK', 'BREADCRUMB_GPS'
    payload JSONB NOT NULL,
    device_timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    server_timestamp TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL DEFAULT 'SUCCESS'
);

-- ====================================================================
-- 9. INDEKS UNTUK OPTIMASI PERFORMA QUERY
-- ====================================================================
CREATE INDEX IF NOT EXISTS idx_smart_bins_status ON smart_bins(status);
CREATE INDEX IF NOT EXISTS idx_smart_bins_fill ON smart_bins(fill_percentage);
CREATE INDEX IF NOT EXISTS idx_tasks_bin_id ON tasks(bin_id);
CREATE INDEX IF NOT EXISTS idx_tasks_driver_id ON tasks(driver_id);
CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status);
CREATE INDEX IF NOT EXISTS idx_telemetry_bin_created ON telemetry_logs(bin_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_fleet_driver_created ON fleet_locations(driver_id, created_at DESC);

-- ====================================================================
-- 10. TRIGGER AUTO UPDATE `updated_at`
-- ====================================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

DROP TRIGGER IF EXISTS trg_users_updated_at ON users;
CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

DROP TRIGGER IF EXISTS trg_smart_bins_updated_at ON smart_bins;
CREATE TRIGGER trg_smart_bins_updated_at BEFORE UPDATE ON smart_bins FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

DROP TRIGGER IF EXISTS trg_tasks_updated_at ON tasks;
CREATE TRIGGER trg_tasks_updated_at BEFORE UPDATE ON tasks FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();
