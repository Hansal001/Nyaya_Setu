-- ==============================================================================
-- NYAYA SETU - PostgreSQL Schema
-- ==============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ==========================================
-- ENUMS
-- ==========================================
CREATE TYPE user_role AS ENUM ('judge', 'clerk');
CREATE TYPE case_type_enum AS ENUM ('criminal', 'civil', 'tributary');
CREATE TYPE priority_level_enum AS ENUM ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL');
CREATE TYPE doc_type_enum AS ENUM ('identity', 'fir', 'affidavit', 'medical_report', 'financial_record', 'other');

-- ==========================================
-- TABLES
-- ==========================================

-- USERS
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    full_name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role user_role NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- CASES
CREATE TABLE cases (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_number VARCHAR(50) UNIQUE NOT NULL,
    plaintiff VARCHAR(255) NOT NULL,
    defendant VARCHAR(255) NOT NULL,
    incident_summary TEXT NOT NULL,
    incident_date DATE NOT NULL,
    incident_location VARCHAR(255) NOT NULL,
    case_type case_type_enum NOT NULL,
    priority_level priority_level_enum DEFAULT 'LOW',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- POLICE OFFICERS (Normalized for many-to-many)
CREATE TABLE police_officers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    badge_number VARCHAR(50) UNIQUE NOT NULL,
    station VARCHAR(255)
);

-- CASE <> POLICE OFFICERS (Join Table)
CREATE TABLE case_police_officers (
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    officer_id UUID REFERENCES police_officers(id) ON DELETE CASCADE,
    PRIMARY KEY (case_id, officer_id)
);

-- PRIORITY RULES (Reference Table for Manual/Weights)
CREATE TABLE priority_rules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_type case_type_enum NOT NULL,
    clause_reference VARCHAR(100) NOT NULL,
    severity_weight INT NOT NULL CHECK (severity_weight >= 1 AND severity_weight <= 100),
    UNIQUE(case_type, clause_reference)
);

-- VIOLATED CLAUSES
CREATE TABLE violated_clauses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    clause_reference VARCHAR(100) NOT NULL,
    description TEXT NOT NULL, -- How/Where/When
    severity_weight INT NOT NULL DEFAULT 1 CHECK (severity_weight >= 1),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- DOCUMENTS
CREATE TABLE documents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    uploaded_by UUID REFERENCES users(id) ON DELETE SET NULL,
    file_url TEXT NOT NULL,
    doc_type doc_type_enum NOT NULL,
    is_verified BOOLEAN DEFAULT FALSE,
    verified_by UUID REFERENCES users(id) ON DELETE SET NULL,
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CHECK (
        (is_verified = TRUE AND verified_by IS NOT NULL AND verified_at IS NOT NULL) OR 
        (is_verified = FALSE AND verified_by IS NULL AND verified_at IS NULL)
    )
);

-- EVIDENCE REPORTS
CREATE TABLE evidence_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    report_url TEXT NOT NULL,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- EVIDENCE PHOTOS
CREATE TABLE evidence_photos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    description TEXT,
    photo_url TEXT NOT NULL,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- WITNESSES
CREATE TABLE witnesses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    contact_info VARCHAR(255) NOT NULL
);

-- WITNESS TESTIMONIES
CREATE TABLE witness_testimonies (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    witness_id UUID REFERENCES witnesses(id) ON DELETE CASCADE,
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    interrogator_id UUID REFERENCES users(id) ON DELETE SET NULL,
    audio_file_url TEXT NOT NULL,
    llm_summary TEXT,
    location VARCHAR(255) NOT NULL,
    conducted_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- HEARINGS / TRIALS
CREATE TABLE hearings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id UUID REFERENCES cases(id) ON DELETE CASCADE,
    judge_id UUID REFERENCES users(id) ON DELETE SET NULL,
    hearing_date TIMESTAMP WITH TIME ZONE NOT NULL,
    summary TEXT,
    verdict TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- CASE REQUIRED DOCUMENTS (Checklist Template)
CREATE TABLE case_required_documents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_type case_type_enum NOT NULL,
    doc_type doc_type_enum NOT NULL,
    is_mandatory BOOLEAN DEFAULT TRUE,
    UNIQUE(case_type, doc_type)
);

-- ==========================================
-- PRIORITY ENGINE: TRIGGER FUNCTION
-- ==========================================
-- Automatically sums severity weights and sets the priority level bucket on the case
CREATE OR REPLACE FUNCTION recalculate_case_priority()
RETURNS TRIGGER AS $$
DECLARE
    total_weight INT;
    target_case_id UUID;
BEGIN
    IF TG_OP = 'DELETE' THEN
        target_case_id := OLD.case_id;
    ELSE
        target_case_id := NEW.case_id;
    END IF;

    SELECT COALESCE(SUM(severity_weight), 0) INTO total_weight
    FROM violated_clauses
    WHERE case_id = target_case_id;

    UPDATE cases SET 
        priority_level = CASE 
            WHEN total_weight >= 50 THEN 'CRITICAL'::priority_level_enum
            WHEN total_weight >= 30 THEN 'HIGH'::priority_level_enum
            WHEN total_weight >= 15 THEN 'MEDIUM'::priority_level_enum
            ELSE 'LOW'::priority_level_enum
        END
    WHERE id = target_case_id;

    RETURN NULL; -- AFTER trigger, returning NULL is fine
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_priority
AFTER INSERT OR UPDATE OR DELETE ON violated_clauses
FOR EACH ROW EXECUTE FUNCTION recalculate_case_priority();

-- ==========================================
-- INDEXES
-- ==========================================
-- Foreign Keys
CREATE INDEX idx_cases_type ON cases(case_type);
CREATE INDEX idx_cases_priority ON cases(priority_level);
CREATE INDEX idx_violated_clauses_case_id ON violated_clauses(case_id);
CREATE INDEX idx_documents_case_id ON documents(case_id);
CREATE INDEX idx_witness_testimonies_case_id ON witness_testimonies(case_id);
CREATE INDEX idx_hearings_case_id ON hearings(case_id);
CREATE INDEX idx_hearings_date ON hearings(hearing_date);