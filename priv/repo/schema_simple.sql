-- ============================================================================
-- CAPAO DO TESOURO - DATABASE SCHEMA (Simplified without PostGIS)
-- Database: PostgreSQL 17 + TimescaleDB
-- ============================================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "timescaledb";

-- ============================================================================
-- USERS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    firebase_uid VARCHAR(128) UNIQUE NOT NULL,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    avatar_url TEXT,
    total_points INTEGER DEFAULT 0 NOT NULL CHECK (total_points >= 0),
    level INTEGER DEFAULT 1 NOT NULL CHECK (level >= 1 AND level <= 100),
    inserted_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_users_firebase_uid ON users(firebase_uid);
CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);
CREATE INDEX IF NOT EXISTS idx_users_total_points ON users(total_points DESC);

-- ============================================================================
-- LOCATIONS TABLE (simplified without PostGIS)
-- ============================================================================
CREATE TABLE IF NOT EXISTS locations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    latitude DECIMAL(10, 7) NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
    longitude DECIMAL(10, 7) NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
    category VARCHAR(50) NOT NULL,
    address TEXT NOT NULL,
    image_url TEXT,
    points_reward INTEGER DEFAULT 100 NOT NULL CHECK (points_reward >= 0),

    -- AI-enhanced fields
    confidence_score DECIMAL(3,2) CHECK (confidence_score >= 0 AND confidence_score <= 1),
    cultural_context TEXT,
    historical_facts JSONB,
    visitor_tips JSONB,
    last_ai_update TIMESTAMPTZ,
    ai_enhanced_description TEXT,

    inserted_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_locations_category ON locations(category);
CREATE INDEX IF NOT EXISTS idx_locations_lat_lon ON locations(latitude, longitude);

-- ============================================================================
-- CHECKINS TABLE (HYPERTABLE)
-- ============================================================================
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM timescaledb_information.hypertables WHERE hypertable_name = 'checkins') THEN
        CREATE TABLE checkins (
            id UUID DEFAULT uuid_generate_v4(),
            user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            location_id UUID NOT NULL REFERENCES locations(id) ON DELETE CASCADE,
            points_earned INTEGER NOT NULL CHECK (points_earned >= 0),
            photo_url TEXT,
            checkin_timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),
            PRIMARY KEY (id, checkin_timestamp)
        );

        -- Convert to hypertable
        PERFORM create_hypertable('checkins', 'checkin_timestamp', chunk_time_interval => INTERVAL '7 days');
    END IF;
END $$;

-- Indexes
CREATE INDEX IF NOT EXISTS idx_checkins_user_id ON checkins(user_id, checkin_timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_checkins_location_id ON checkins(location_id, checkin_timestamp DESC);

-- ============================================================================
-- BADGES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS badges (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) UNIQUE NOT NULL,
    description TEXT NOT NULL,
    icon_url TEXT NOT NULL,
    condition_type VARCHAR(50) NOT NULL,
    condition_value INTEGER NOT NULL CHECK (condition_value >= 0),
    inserted_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- ============================================================================
-- USER_BADGES TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS user_badges (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    badge_id UUID NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
    unlocked_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    PRIMARY KEY (user_id, badge_id)
);

CREATE INDEX IF NOT EXISTS idx_user_badges_user_id ON user_badges(user_id, unlocked_at DESC);

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Update timestamp trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_users_updated_at ON users;
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_locations_updated_at ON locations;
CREATE TRIGGER update_locations_updated_at BEFORE UPDATE ON locations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_badges_updated_at ON badges;
CREATE TRIGGER update_badges_updated_at BEFORE UPDATE ON badges
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Update user points on checkin
CREATE OR REPLACE FUNCTION update_user_points()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE users
    SET total_points = total_points + NEW.points_earned,
        level = LEAST(100, 1 + (total_points + NEW.points_earned) / 1000)
    WHERE id = NEW.user_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_points_on_checkin ON checkins;
CREATE TRIGGER update_points_on_checkin AFTER INSERT ON checkins
    FOR EACH ROW EXECUTE FUNCTION update_user_points();

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Get leaderboard
CREATE OR REPLACE FUNCTION get_leaderboard(limit_count INTEGER DEFAULT 100)
RETURNS TABLE (
    rank BIGINT,
    user_id UUID,
    username VARCHAR,
    avatar_url TEXT,
    total_points INTEGER,
    level INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        ROW_NUMBER() OVER (ORDER BY u.total_points DESC) AS rank,
        u.id,
        u.username,
        u.avatar_url,
        u.total_points,
        u.level
    FROM users u
    ORDER BY u.total_points DESC
    LIMIT limit_count;
END;
$$ LANGUAGE plpgsql;

-- Check if user can check-in (24h cooldown)
CREATE OR REPLACE FUNCTION can_checkin(
    p_user_id UUID,
    p_location_id UUID
)
RETURNS BOOLEAN AS $$
DECLARE
    last_checkin TIMESTAMPTZ;
BEGIN
    SELECT MAX(checkin_timestamp) INTO last_checkin
    FROM checkins
    WHERE user_id = p_user_id
      AND location_id = p_location_id;

    IF last_checkin IS NULL THEN
        RETURN TRUE;
    END IF;

    RETURN (NOW() - last_checkin) > INTERVAL '24 hours';
END;
$$ LANGUAGE plpgsql;
