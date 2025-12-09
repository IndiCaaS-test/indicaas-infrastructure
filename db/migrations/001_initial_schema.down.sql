-- Rollback Migration: 001_initial_schema
-- Description: Drop all tables created in initial schema
-- Date: 2025-12-09

SET search_path TO indicaas, public;

-- Drop triggers
DROP TRIGGER IF EXISTS update_signing_requests_updated_at ON signing_requests;
DROP TRIGGER IF EXISTS update_geo_polygons_updated_at ON geo_polygons;
DROP TRIGGER IF EXISTS update_invoices_updated_at ON invoices;
DROP TRIGGER IF EXISTS update_batches_updated_at ON compliance_batches;
DROP TRIGGER IF EXISTS update_tenants_updated_at ON tenants;

-- Drop function
DROP FUNCTION IF EXISTS update_updated_at_column();

-- Drop tables (in reverse order of dependencies)
DROP TABLE IF EXISTS signing_requests CASCADE;
DROP TABLE IF EXISTS geo_polygons CASCADE;
DROP TABLE IF EXISTS invoices CASCADE;
DROP TABLE IF EXISTS compliance_batches CASCADE;
DROP TABLE IF EXISTS tenants CASCADE;
