-- Migration: 001_initial_schema
-- Description: Create core tables for IndiCaaS platform
-- Date: 2025-12-09

SET search_path TO indicaas, public;

-- Table: tenants
-- Stores company/organization information
CREATE TABLE tenants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_name VARCHAR(255) NOT NULL,
    company_pan VARCHAR(10) UNIQUE NOT NULL,
    company_gstin VARCHAR(15),
    stpi_registration_no VARCHAR(50),
    
    -- Contact information
    primary_contact_name VARCHAR(100),
    primary_contact_email VARCHAR(100) NOT NULL,
    primary_contact_phone VARCHAR(15),
    
    -- Settings (JSONB for flexibility)
    settings JSONB DEFAULT '{}',
    
    -- Audit fields
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_pan CHECK (company_pan ~ '^[A-Z]{5}[0-9]{4}[A-Z]{1}$'),
    CONSTRAINT valid_email CHECK (primary_contact_email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$')
);

-- Table: compliance_batches
-- Tracks batches of compliance filings
CREATE TABLE compliance_batches (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    
    -- Batch information
    batch_type VARCHAR(50) NOT NULL, -- 'SOFTEX', 'GSTR1', 'EUDR_DDS', etc.
    batch_name VARCHAR(255) NOT NULL,
    file_url VARCHAR(500), -- S3 URL of uploaded file
    
    -- Status tracking
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    -- Status: PENDING, VALIDATING, VALIDATED, READY_FOR_SIGNING, SIGNED, FILING, COMPLETED, FAILED
    
    -- Metadata
    total_records INTEGER DEFAULT 0,
    valid_records INTEGER DEFAULT 0,
    invalid_records INTEGER DEFAULT 0,
    validation_errors JSONB DEFAULT '[]',
    
    -- Payload (generated XML/JSON for submission)
    payload JSONB,
    
    -- Receipt information
    receipt_url VARCHAR(500), -- S3 URL of receipt PDF
    filed_at TIMESTAMP WITH TIME ZONE,
    
    -- Audit fields
    created_by UUID, -- User who created the batch
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Indexes
    CONSTRAINT valid_status CHECK (status IN (
        'PENDING', 'VALIDATING', 'VALIDATED', 'READY_FOR_SIGNING', 
        'SIGNED', 'FILING', 'COMPLETED', 'FAILED'
    ))
);

-- Table: invoices
-- Source of truth for invoice data
CREATE TABLE invoices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    batch_id UUID NOT NULL REFERENCES compliance_batches(id) ON DELETE CASCADE,
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    
    -- Invoice details
    invoice_number VARCHAR(50) NOT NULL,
    invoice_date DATE NOT NULL,
    
    -- Buyer information
    buyer_name VARCHAR(255) NOT NULL,
    buyer_country VARCHAR(2) NOT NULL, -- ISO 3166-1 alpha-2
    buyer_address TEXT,
    
    -- Financial details (ALWAYS use NUMERIC for money)
    currency_code VARCHAR(3) NOT NULL, -- ISO 4217
    invoice_value NUMERIC(15, 2) NOT NULL,
    fob_value NUMERIC(15, 2),
    freight_value NUMERIC(15, 2),
    insurance_value NUMERIC(15, 2),
    
    -- Product details
    hsn_code VARCHAR(10),
    product_description TEXT,
    
    -- Shipping details
    shipping_bill_number VARCHAR(50),
    shipping_bill_date DATE,
    port_code VARCHAR(10),
    
    -- Bank details for reconciliation
    ad_code VARCHAR(50), -- Authorized Dealer Code
    firc_number VARCHAR(50), -- Foreign Inward Remittance Certificate
    firc_date DATE,
    realized_amount NUMERIC(15, 2),
    realized_date DATE,
    
    -- Status
    reconciliation_status VARCHAR(50) DEFAULT 'PENDING',
    -- Status: PENDING, MATCHED, PARTIAL_MATCH, NO_MATCH, MANUAL_REVIEW
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_currency CHECK (currency_code ~ '^[A-Z]{3}$'),
    CONSTRAINT positive_value CHECK (invoice_value > 0),
    CONSTRAINT valid_country CHECK (buyer_country ~ '^[A-Z]{2}$'),
    CONSTRAINT valid_reconciliation_status CHECK (reconciliation_status IN (
        'PENDING', 'MATCHED', 'PARTIAL_MATCH', 'NO_MATCH', 'MANUAL_REVIEW'
    ))
);

-- Table: geo_polygons
-- For EUDR compliance - stores farm/plot geolocation data
CREATE TABLE geo_polygons (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    invoice_id UUID REFERENCES invoices(id) ON DELETE SET NULL,
    
    -- Geolocation data
    plot_name VARCHAR(255) NOT NULL,
    geom GEOMETRY(POLYGON, 4326) NOT NULL, -- WGS 84
    area_hectares NUMERIC(10, 4),
    
    -- Crop information
    crop_type VARCHAR(50) NOT NULL, -- 'COFFEE', 'RUBBER', 'SOY', 'WOOD', 'PALM_OIL', 'COCOA', 'CATTLE'
    harvest_date DATE,
    
    -- Metadata
    country_code VARCHAR(2) NOT NULL,
    state_province VARCHAR(100),
    district VARCHAR(100),
    
    -- Validation
    is_validated BOOLEAN DEFAULT false,
    validation_notes TEXT,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_crop CHECK (crop_type IN (
        'COFFEE', 'RUBBER', 'SOY', 'WOOD', 'PALM_OIL', 'COCOA', 'CATTLE'
    ))
);

-- Table: signing_requests
-- Tracks signing requests sent to Directors
CREATE TABLE signing_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    batch_id UUID NOT NULL REFERENCES compliance_batches(id) ON DELETE CASCADE,
    
    -- Request details
    requester_email VARCHAR(100) NOT NULL, -- Accountant/Maker
    signer_email VARCHAR(100) NOT NULL, -- Director/Checker
    
    -- Deep link
    deep_link_token TEXT NOT NULL, -- JWT token
    deep_link_url TEXT NOT NULL, -- indicaas://sign/{batch_id}?token={jwt}
    
    -- Status
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    -- Status: PENDING, SENT, OPENED, SIGNED, EXPIRED, REJECTED
    
    -- Signature data
    signature_blob TEXT, -- Base64 encoded signature
    signed_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    opened_at TIMESTAMP WITH TIME ZONE,
    ip_address VARCHAR(45), -- IPv4 or IPv6
    user_agent TEXT,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_signing_status CHECK (status IN (
        'PENDING', 'SENT', 'OPENED', 'SIGNED', 'EXPIRED', 'REJECTED'
    ))
);

-- Create indexes for performance
CREATE INDEX idx_tenants_pan ON tenants(company_pan);
CREATE INDEX idx_tenants_active ON tenants(is_active);

CREATE INDEX idx_batches_tenant ON compliance_batches(tenant_id);
CREATE INDEX idx_batches_status ON compliance_batches(status);
CREATE INDEX idx_batches_type ON compliance_batches(batch_type);
CREATE INDEX idx_batches_created ON compliance_batches(created_at);

CREATE INDEX idx_invoices_batch ON invoices(batch_id);
CREATE INDEX idx_invoices_tenant ON invoices(tenant_id);
CREATE INDEX idx_invoices_number ON invoices(invoice_number);
CREATE INDEX idx_invoices_shipping_bill ON invoices(shipping_bill_number);
CREATE INDEX idx_invoices_firc ON invoices(firc_number);
CREATE INDEX idx_invoices_reconciliation ON invoices(reconciliation_status);

CREATE INDEX idx_geo_polygons_tenant ON geo_polygons(tenant_id);
CREATE INDEX idx_geo_polygons_geom ON geo_polygons USING GIST(geom);
CREATE INDEX idx_geo_polygons_crop ON geo_polygons(crop_type);

CREATE INDEX idx_signing_requests_batch ON signing_requests(batch_id);
CREATE INDEX idx_signing_requests_status ON signing_requests(status);
CREATE INDEX idx_signing_requests_signer ON signing_requests(signer_email);

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to all tables
CREATE TRIGGER update_tenants_updated_at BEFORE UPDATE ON tenants
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_batches_updated_at BEFORE UPDATE ON compliance_batches
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_invoices_updated_at BEFORE UPDATE ON invoices
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_geo_polygons_updated_at BEFORE UPDATE ON geo_polygons
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_signing_requests_updated_at BEFORE UPDATE ON signing_requests
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Grant permissions
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA indicaas TO indicaas;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA indicaas TO indicaas;
