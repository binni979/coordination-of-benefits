PRAGMA foreign_keys = ON;

CREATE TABLE members (
    member_id TEXT PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    date_of_birth TEXT NOT NULL,
    gender TEXT NOT NULL CHECK (gender IN ('F','M','X','U'))
);

CREATE TABLE employers (
    employer_id TEXT PRIMARY KEY,
    employer_name TEXT NOT NULL,
    industry TEXT NOT NULL,
    state TEXT NOT NULL
);

CREATE TABLE policies (
    policy_id TEXT PRIMARY KEY,
    payer_name TEXT NOT NULL,
    plan_name TEXT NOT NULL,
    policy_type TEXT NOT NULL CHECK (policy_type IN ('EMPLOYER','INDIVIDUAL','COBRA','RETIREE')),
    subscriber_member_id TEXT NOT NULL REFERENCES members(member_id),
    employer_id TEXT REFERENCES employers(employer_id),
    subscriber_employment_status TEXT NOT NULL CHECK (subscriber_employment_status IN ('ACTIVE','INACTIVE','RETIRED','NOT_APPLICABLE')),
    continuation_flag INTEGER NOT NULL CHECK (continuation_flag IN (0,1)),
    coverage_start_date TEXT NOT NULL,
    coverage_end_date TEXT,
    CHECK (coverage_end_date IS NULL OR coverage_end_date >= coverage_start_date)
);

CREATE TABLE policy_members (
    policy_member_id TEXT PRIMARY KEY,
    policy_id TEXT NOT NULL REFERENCES policies(policy_id),
    member_id TEXT NOT NULL REFERENCES members(member_id),
    relationship_to_subscriber TEXT NOT NULL CHECK (relationship_to_subscriber IN ('SELF','SPOUSE','CHILD','OTHER_DEPENDENT')),
    coverage_start_date TEXT NOT NULL,
    coverage_end_date TEXT,
    enrollment_status TEXT NOT NULL CHECK (enrollment_status IN ('ACTIVE','TERMINATED')),
    UNIQUE(policy_id, member_id, coverage_start_date)
);

CREATE TABLE family_relationships (
    family_relationship_id TEXT PRIMARY KEY,
    child_member_id TEXT NOT NULL REFERENCES members(member_id),
    parent_member_id TEXT NOT NULL REFERENCES members(member_id),
    relationship_type TEXT NOT NULL CHECK (relationship_type IN ('MOTHER','FATHER','PARENT')),
    parents_status TEXT NOT NULL CHECK (parents_status IN ('TOGETHER','SEPARATED','DIVORCED')),
    custody_status TEXT NOT NULL CHECK (custody_status IN ('CUSTODIAL','NON_CUSTODIAL','JOINT','NOT_APPLICABLE')),
    court_order_primary_parent_id TEXT REFERENCES members(member_id),
    effective_date TEXT NOT NULL,
    end_date TEXT,
    UNIQUE(child_member_id, parent_member_id, effective_date)
);

CREATE TABLE claims (
    claim_id TEXT PRIMARY KEY,
    claim_number TEXT NOT NULL UNIQUE,
    member_id TEXT NOT NULL REFERENCES members(member_id),
    service_date TEXT NOT NULL,
    received_date TEXT NOT NULL,
    claim_type TEXT NOT NULL CHECK (claim_type IN ('PROFESSIONAL','FACILITY','OUTPATIENT')),
    provider_name TEXT NOT NULL,
    billed_amount REAL NOT NULL CHECK (billed_amount >= 0),
    claim_status TEXT NOT NULL CHECK (claim_status IN ('PAID','PENDING','DENIED'))
);

CREATE TABLE claim_adjudications (
    adjudication_id TEXT PRIMARY KEY,
    claim_id TEXT NOT NULL REFERENCES claims(claim_id),
    policy_id TEXT NOT NULL REFERENCES policies(policy_id),
    adjudication_order INTEGER NOT NULL CHECK (adjudication_order IN (1,2)),
    payer_role TEXT NOT NULL CHECK (payer_role IN ('PRIMARY','SECONDARY')),
    adjudication_status TEXT NOT NULL CHECK (adjudication_status IN ('PAID','DENIED','PENDING')),
    paid_amount REAL NOT NULL CHECK (paid_amount >= 0),
    adjudication_date TEXT NOT NULL,
    UNIQUE(claim_id, policy_id),
    UNIQUE(claim_id, adjudication_order)
);

CREATE TABLE cob_expected_outcomes (
    cob_case_id TEXT PRIMARY KEY,
    claim_id TEXT NOT NULL UNIQUE REFERENCES claims(claim_id),
    expected_primary_policy_id TEXT NOT NULL REFERENCES policies(policy_id),
    expected_secondary_policy_id TEXT NOT NULL REFERENCES policies(policy_id),
    applicable_rule_code TEXT NOT NULL CHECK (applicable_rule_code IN (
        'DEPENDENT_NONDEPENDENT',
        'CHILD_PARENTS_TOGETHER',
        'CHILD_PARENTS_SEPARATED',
        'ACTIVE_INACTIVE',
        'CONTINUATION_OF_BENEFITS',
        'LONGER_SHORTER'
    )),
    expected_resolution TEXT NOT NULL CHECK (expected_resolution IN ('RESOLVED','MANUAL_REVIEW')),
    scenario_description TEXT NOT NULL,
    adjudication_correct INTEGER NOT NULL CHECK (adjudication_correct IN (0,1))
);

CREATE INDEX idx_policy_members_member ON policy_members(member_id);
CREATE INDEX idx_policy_members_policy ON policy_members(policy_id);
CREATE INDEX idx_policies_subscriber ON policies(subscriber_member_id);
CREATE INDEX idx_claims_member_service_date ON claims(member_id, service_date);
CREATE INDEX idx_adjudications_claim ON claim_adjudications(claim_id);
CREATE INDEX idx_family_child ON family_relationships(child_member_id);
