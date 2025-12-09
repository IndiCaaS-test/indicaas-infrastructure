-- Seed Data for IndiCaaS Development
-- This provides test data for local development

SET search_path TO indicaas, public;

-- Insert test tenant
INSERT INTO tenants (
    id,
    company_name,
    company_pan,
    company_gstin,
    stpi_registration_no,
    primary_contact_name,
    primary_contact_email,
    primary_contact_phone,
    settings
) VALUES (
    '550e8400-e29b-41d4-a716-446655440000',
    'TechCorp India Pvt Ltd',
    'ABCDE1234F',
    '29ABCDE1234F1Z5',
    'STPI/HYD/2023/12345',
    'Rajesh Kumar',
    'rajesh@techcorp.in',
    '+919876543210',
    '{"gsp_credentials": {"username": "test_gsp"}, "notification_emails": ["cfo@techcorp.in"]}'::jsonb
) ON CONFLICT (id) DO NOTHING;

-- Insert test compliance batch
INSERT INTO compliance_batches (
    id,
    tenant_id,
    batch_type,
    batch_name,
    status,
    total_records,
    valid_records,
    invalid_records
) VALUES (
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000',
    'SOFTEX',
    'November 2025 SOFTEX Filings',
    'PENDING',
    5,
    5,
    0
) ON CONFLICT (id) DO NOTHING;

-- Insert test invoices
INSERT INTO invoices (
    id,
    batch_id,
    tenant_id,
    invoice_number,
    invoice_date,
    buyer_name,
    buyer_country,
    buyer_address,
    currency_code,
    invoice_value,
    fob_value,
    hsn_code,
    product_description,
    shipping_bill_number,
    shipping_bill_date,
    port_code
) VALUES 
(
    '770e8400-e29b-41d4-a716-446655440001',
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000',
    'INV-2025-001',
    '2025-11-15',
    'Acme Corporation',
    'US',
    '123 Silicon Valley, San Francisco, CA 94105',
    'USD',
    50000.00,
    48000.00,
    '852990',
    'Custom Software Development Services',
    'SB2025001234',
    '2025-11-16',
    'INMAA1'
),
(
    '770e8400-e29b-41d4-a716-446655440002',
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000',
    'INV-2025-002',
    '2025-11-20',
    'Global Tech Ltd',
    'GB',
    '45 Tech Park, London, EC1A 1BB',
    'GBP',
    35000.00,
    34000.00,
    '852990',
    'Cloud Infrastructure Management',
    'SB2025001235',
    '2025-11-21',
    'INMAA1'
),
(
    '770e8400-e29b-41d4-a716-446655440003',
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000',
    'INV-2025-003',
    '2025-11-25',
    'Singapore Digital Pte Ltd',
    'SG',
    '1 Marina Boulevard, Singapore 018989',
    'SGD',
    25000.00,
    24500.00,
    '852990',
    'Mobile App Development',
    'SB2025001236',
    '2025-11-26',
    'INMAA1'
),
(
    '770e8400-e29b-41d4-a716-446655440004',
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000',
    'INV-2025-004',
    '2025-11-28',
    'Euro Solutions GmbH',
    'DE',
    '100 Tech Street, Munich, 80331',
    'EUR',
    40000.00,
    39000.00,
    '852990',
    'Data Analytics Services',
    'SB2025001237',
    '2025-11-29',
    'INMAA1'
),
(
    '770e8400-e29b-41d4-a716-446655440005',
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000',
    'INV-2025-005',
    '2025-11-30',
    'Middle East Tech LLC',
    'AE',
    'Dubai Silicon Oasis, Dubai',
    'AED',
    75000.00,
    73000.00,
    '852990',
    'Enterprise Software License',
    'SB2025001238',
    '2025-11-30',
    'INMAA1'
)
ON CONFLICT (id) DO NOTHING;

-- Insert test geolocation data (for EUDR - coffee plantation example)
INSERT INTO geo_polygons (
    id,
    tenant_id,
    plot_name,
    geom,
    area_hectares,
    crop_type,
    harvest_date,
    country_code,
    state_province,
    district,
    is_validated
) VALUES (
    '880e8400-e29b-41d4-a716-446655440001',
    '550e8400-e29b-41d4-a716-446655440000',
    'Coffee Estate - Chikmagalur Plot 1',
    ST_GeomFromText('POLYGON((75.7713 13.3161, 75.7723 13.3161, 75.7723 13.3171, 75.7713 13.3171, 75.7713 13.3161))', 4326),
    2.5000,
    'COFFEE',
    '2025-03-15',
    'IN',
    'Karnataka',
    'Chikmagalur',
    true
) ON CONFLICT (id) DO NOTHING;

-- Log successful seeding
DO $$
BEGIN
    RAISE NOTICE 'Test data seeded successfully';
    RAISE NOTICE '- 1 Tenant: TechCorp India Pvt Ltd';
    RAISE NOTICE '- 1 Batch: November 2025 SOFTEX';
    RAISE NOTICE '- 5 Invoices: Mixed currencies';
    RAISE NOTICE '- 1 Geo Polygon: Coffee plantation';
END $$;
