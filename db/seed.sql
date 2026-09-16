-- ==============================================================================
-- NYAYA SETU - Seed Data
-- ==============================================================================

-- 1. Create Users (Passwords should be bcrypt hashed in real app. Using stubs here)
INSERT INTO users (id, full_name, email, password_hash, role) VALUES
    ('11111111-1111-1111-1111-111111111111', 'Judge Meera Sharma', 'meera.sharma@nyayasetu.gov', '$2b$10$hashedpwstub1', 'judge'),
    ('22222222-2222-2222-2222-222222222222', 'Judge Vikram Singh', 'vikram.singh@nyayasetu.gov', '$2b$10$hashedpwstub2', 'judge'),
    ('33333333-3333-3333-3333-333333333333', 'Clerk Amit Patel', 'amit.patel@nyayasetu.gov', '$2b$10$hashedpwstub3', 'clerk'),
    ('44444444-4444-4444-4444-444444444444', 'Clerk Priya Desai', 'priya.desai@nyayasetu.gov', '$2b$10$hashedpwstub4', 'clerk');

-- 2. Create Required Documents Checklist Templates
INSERT INTO case_required_documents (case_type, doc_type, is_mandatory) VALUES
    ('criminal', 'fir', TRUE),
    ('criminal', 'identity', TRUE),
    ('criminal', 'medical_report', FALSE),
    ('civil', 'identity', TRUE),
    ('civil', 'affidavit', TRUE),
    ('civil', 'financial_record', FALSE);

-- 3. Create Cases
INSERT INTO cases (id, case_number, plaintiff, defendant, incident_summary, incident_date, incident_location, case_type) VALUES
    ('55555555-5555-5555-5555-555555555555', 'CR-2024-001', 'State', 'Rohan Gupta', 'Armed robbery at local bank', '2024-01-15', 'SBI Branch, MG Road', 'criminal'),
    ('66666666-6666-6666-6666-666666666666', 'CV-2024-089', 'Sunita Rao', 'Karan Mehta', 'Property line dispute and alleged encroachment', '2023-11-05', 'Sector 4, Dwarka', 'civil'),
    ('77777777-7777-7777-7777-777777777777', 'TR-2024-012', 'Revenue Dept', 'TechCorp Ltd', 'Corporate tax evasion over 3 years', '2024-02-28', 'TechPark SEZ', 'tributary');

-- 4. Create Violated Clauses (This will trigger recalculate_case_priority())
INSERT INTO violated_clauses (case_id, clause_reference, description, severity_weight) VALUES
    -- Criminal Case (CR-2024-001) gets high severity
    ('55555555-5555-5555-5555-555555555555', 'IPC Sec 392', 'Robbery caught on CCTV', 40),
    ('55555555-5555-5555-5555-555555555555', 'IPC Sec 397', 'Use of deadly weapon during robbery', 20),
    
    -- Civil Case (CV-2024-089) gets low severity
    ('66666666-6666-6666-6666-666666666666', 'Civil Code Sec 45', 'Unauthorized construction over property line', 10),
    
    -- Tributary Case (TR-2024-012) gets medium severity
    ('77777777-7777-7777-7777-777777777777', 'IT Act Sec 276C', 'Willful attempt to evade tax', 25);