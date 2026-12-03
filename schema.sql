-- 1. Main table storing each scan/audit response event
CREATE TABLE IF NOT EXISTS audit_events (
    request_id        UUID PRIMARY KEY,
    service           VARCHAR(50) NOT NULL,          -- e.g., 'pentest', 'sast'
    timestamp         TIMESTAMPTZ NOT NULL,
    received_at       TIMESTAMPTZ NOT NULL,
    duration_ms       INTEGER NOT NULL,
    
    -- Caller metadata
    caller_ip         VARCHAR(64),
    caller_user_agent TEXT,
    
    -- Request metadata (omitting content-length & bodySha256)
    request_method    VARCHAR(16) NOT NULL,
    request_path      TEXT NOT NULL,
    request_headers   JSONB,
    request_body      JSONB,
    target_url        TEXT,                          -- extracted for easy filtering
    
    -- Response metadata (omitting content-length, etag, bytes & bodySha256)
    response_status   INTEGER NOT NULL,
    response_headers  JSONB,
    success           BOOLEAN,
    scanned_at        TIMESTAMPTZ,
    
    -- Summary counts for fast dashboard queries
    total_tests       INTEGER,
    passed_count      INTEGER,
    failed_count      INTEGER,
    warnings_count    INTEGER,
    errors_count      INTEGER,
    
    -- Full normalized response body (for flexible SAST/Pentest fields)
    response_body     JSONB NOT NULL
);

-- 2. Normalized table for individual check results (great for querying by severity/status)
CREATE TABLE IF NOT EXISTS scan_results (
    id                SERIAL PRIMARY KEY,
    request_id        UUID NOT NULL REFERENCES audit_events(request_id) ON DELETE CASCADE,
    check_id          VARCHAR(100) NOT NULL,         -- e.g., 'SQL_INJECTION', 'AUTH_MISSING'
    name              TEXT NOT NULL,
    status            VARCHAR(32) NOT NULL,          -- e.g., 'PASS', 'FAIL', 'WARNING', 'ERROR'
    severity          VARCHAR(32),                   -- e.g., 'HIGH', 'MEDIUM', 'LOW'
    findings          JSONB DEFAULT '[]'::jsonb,
    details           TEXT
);

-- Indexes for fast dashboard filtering
CREATE INDEX IF NOT EXISTS idx_audit_events_service ON audit_events(service);
CREATE INDEX IF NOT EXISTS idx_audit_events_timestamp ON audit_events(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_scan_results_severity ON scan_results(severity);
CREATE INDEX IF NOT EXISTS idx_scan_results_status ON scan_results(status);
