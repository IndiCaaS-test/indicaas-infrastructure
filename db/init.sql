-- IndiCaaS Database Initialization Script
-- This runs automatically when the PostgreSQL container starts for the first time

-- Enable PostGIS extension for geolocation support (EUDR compliance)
CREATE EXTENSION IF NOT EXISTS postgis;

-- Enable UUID extension for generating UUIDs
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create schemas
CREATE SCHEMA IF NOT EXISTS indicaas;

-- Set search path
SET search_path TO indicaas, public;

-- Grant permissions
GRANT ALL ON SCHEMA indicaas TO indicaas;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA indicaas TO indicaas;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA indicaas TO indicaas;

-- Log successful initialization
DO $$
BEGIN
    RAISE NOTICE 'IndiCaaS database initialized successfully';
    RAISE NOTICE 'PostGIS version: %', PostGIS_Version();
END $$;
