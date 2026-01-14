-- ============================================
-- Database Schema for SOP & Checklist Production App
-- Offline Manufacturing/Cottage Industry Application
-- SQLite Database
-- ============================================

-- ============================================
-- MASTER DATA TABLES
-- ============================================

-- Users/Employees Table
CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    employee_id VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    role VARCHAR(50) NOT NULL, -- 'admin', 'supervisor', 'operator', 'qc_inspector'
    department VARCHAR(100),
    position VARCHAR(100),
    photo_path VARCHAR(255),
    is_active BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Departments Table
CREATE TABLE departments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code VARCHAR(20) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    supervisor_id INTEGER,
    is_active BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (supervisor_id) REFERENCES users(id) ON DELETE SET NULL
);

-- Products/Items Table
CREATE TABLE products (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    sku VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    unit VARCHAR(20), -- 'pcs', 'kg', 'liter', etc.
    photo_path VARCHAR(255),
    is_active BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Production Lines/Stations Table
CREATE TABLE production_stations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code VARCHAR(20) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    department_id INTEGER,
    location VARCHAR(100),
    is_active BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL
);

-- ============================================
-- SOP (Standard Operating Procedure) TABLES
-- ============================================

-- SOP Master Table
CREATE TABLE sops (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    sop_number VARCHAR(50) UNIQUE NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100), -- 'production', 'quality_control', 'safety', 'maintenance'
    department_id INTEGER,
    version VARCHAR(20) DEFAULT '1.0',
    status VARCHAR(50) DEFAULT 'draft', -- 'draft', 'active', 'archived'
    effective_date DATE,
    review_date DATE,
    created_by INTEGER,
    approved_by INTEGER,
    approval_date DATETIME,
    document_path VARCHAR(255), -- PDF or image path
    is_active BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (approved_by) REFERENCES users(id) ON DELETE SET NULL
);

-- SOP Steps Table
CREATE TABLE sop_steps (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    sop_id INTEGER NOT NULL,
    step_number INTEGER NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    duration_minutes INTEGER, -- Estimated time
    safety_notes TEXT,
    image_path VARCHAR(255),
    video_path VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sop_id) REFERENCES sops(id) ON DELETE CASCADE
);

-- SOP Equipment/Tools Required
CREATE TABLE sop_equipment (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    sop_id INTEGER NOT NULL,
    equipment_name VARCHAR(100) NOT NULL,
    quantity INTEGER DEFAULT 1,
    specification TEXT,
    is_mandatory BOOLEAN DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sop_id) REFERENCES sops(id) ON DELETE CASCADE
);

-- SOP Materials Required
CREATE TABLE sop_materials (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    sop_id INTEGER NOT NULL,
    material_name VARCHAR(100) NOT NULL,
    quantity DECIMAL(10,2),
    unit VARCHAR(20),
    specification TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sop_id) REFERENCES sops(id) ON DELETE CASCADE
);

-- ============================================
-- CHECKLIST TABLES
-- ============================================

-- Checklist Templates
CREATE TABLE checklist_templates (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100), -- 'pre_production', 'production', 'post_production', 'qc', 'maintenance'
    department_id INTEGER,
    product_id INTEGER,
    station_id INTEGER,
    frequency VARCHAR(50), -- 'daily', 'per_batch', 'weekly', 'monthly'
    is_active BOOLEAN DEFAULT 1,
    created_by INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL,
    FOREIGN KEY (station_id) REFERENCES production_stations(id) ON DELETE SET NULL,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
);

-- Checklist Template Items
CREATE TABLE checklist_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    template_id INTEGER NOT NULL,
    item_number INTEGER NOT NULL,
    category VARCHAR(100), -- 'safety', 'quality', 'equipment', 'process'
    description TEXT NOT NULL,
    check_type VARCHAR(50) NOT NULL, -- 'boolean', 'numeric', 'text', 'photo', 'signature'
    is_mandatory BOOLEAN DEFAULT 1,
    min_value DECIMAL(10,2), -- For numeric checks
    max_value DECIMAL(10,2), -- For numeric checks
    unit VARCHAR(20), -- For numeric checks
    reference_value TEXT, -- Expected value or standard
    help_text TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (template_id) REFERENCES checklist_templates(id) ON DELETE CASCADE
);

-- Checklist Executions (Actual Checklist Runs)
CREATE TABLE checklist_executions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    template_id INTEGER NOT NULL,
    execution_number VARCHAR(50) UNIQUE NOT NULL,
    product_id INTEGER,
    batch_number VARCHAR(50),
    station_id INTEGER,
    shift VARCHAR(20), -- 'morning', 'afternoon', 'night'
    executed_by INTEGER NOT NULL,
    supervisor_id INTEGER,
    start_time DATETIME NOT NULL,
    end_time DATETIME,
    status VARCHAR(50) DEFAULT 'in_progress', -- 'in_progress', 'completed', 'failed', 'cancelled'
    overall_result VARCHAR(50), -- 'pass', 'fail', 'conditional'
    notes TEXT,
    signature_path VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (template_id) REFERENCES checklist_templates(id) ON DELETE RESTRICT,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL,
    FOREIGN KEY (station_id) REFERENCES production_stations(id) ON DELETE SET NULL,
    FOREIGN KEY (executed_by) REFERENCES users(id) ON DELETE RESTRICT,
    FOREIGN KEY (supervisor_id) REFERENCES users(id) ON DELETE SET NULL
);

-- Checklist Execution Results
CREATE TABLE checklist_results (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    execution_id INTEGER NOT NULL,
    item_id INTEGER NOT NULL,
    check_result VARCHAR(50), -- 'pass', 'fail', 'na'
    boolean_value BOOLEAN,
    numeric_value DECIMAL(10,2),
    text_value TEXT,
    photo_path VARCHAR(255),
    signature_path VARCHAR(255),
    notes TEXT,
    checked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    checked_by INTEGER,
    FOREIGN KEY (execution_id) REFERENCES checklist_executions(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES checklist_items(id) ON DELETE RESTRICT,
    FOREIGN KEY (checked_by) REFERENCES users(id) ON DELETE SET NULL
);

-- ============================================
-- QUALITY CONTROL TABLES
-- ============================================

-- QC Inspection Plans
CREATE TABLE qc_inspection_plans (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    plan_number VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    product_id INTEGER,
    inspection_type VARCHAR(50), -- 'incoming', 'in_process', 'final', 'outgoing'
    sampling_method VARCHAR(50), -- 'full_inspection', 'random_sampling', 'aql'
    sample_size INTEGER,
    acceptance_criteria TEXT,
    is_active BOOLEAN DEFAULT 1,
    created_by INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
);

-- QC Inspection Parameters
CREATE TABLE qc_parameters (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    plan_id INTEGER NOT NULL,
    parameter_name VARCHAR(100) NOT NULL,
    parameter_type VARCHAR(50), -- 'dimension', 'weight', 'visual', 'functional'
    measurement_method VARCHAR(100),
    unit VARCHAR(20),
    specification_min DECIMAL(10,3),
    specification_max DECIMAL(10,3),
    target_value DECIMAL(10,3),
    tolerance DECIMAL(10,3),
    is_critical BOOLEAN DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (plan_id) REFERENCES qc_inspection_plans(id) ON DELETE CASCADE
);

-- QC Inspections (Actual Inspections)
CREATE TABLE qc_inspections (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    inspection_number VARCHAR(50) UNIQUE NOT NULL,
    plan_id INTEGER NOT NULL,
    product_id INTEGER,
    batch_number VARCHAR(50),
    lot_number VARCHAR(50),
    quantity_inspected INTEGER,
    quantity_accepted INTEGER,
    quantity_rejected INTEGER,
    inspector_id INTEGER NOT NULL,
    inspection_date DATETIME NOT NULL,
    status VARCHAR(50) DEFAULT 'in_progress', -- 'in_progress', 'completed'
    result VARCHAR(50), -- 'accepted', 'rejected', 'conditional'
    notes TEXT,
    signature_path VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (plan_id) REFERENCES qc_inspection_plans(id) ON DELETE RESTRICT,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL,
    FOREIGN KEY (inspector_id) REFERENCES users(id) ON DELETE RESTRICT
);

-- QC Inspection Results
CREATE TABLE qc_inspection_results (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    inspection_id INTEGER NOT NULL,
    parameter_id INTEGER NOT NULL,
    sample_number INTEGER,
    measured_value DECIMAL(10,3),
    result VARCHAR(50), -- 'pass', 'fail'
    deviation DECIMAL(10,3),
    photo_path VARCHAR(255),
    notes TEXT,
    measured_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (inspection_id) REFERENCES qc_inspections(id) ON DELETE CASCADE,
    FOREIGN KEY (parameter_id) REFERENCES qc_parameters(id) ON DELETE RESTRICT
);

-- QC Defects/Non-Conformances
CREATE TABLE qc_defects (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    inspection_id INTEGER NOT NULL,
    defect_type VARCHAR(100) NOT NULL,
    defect_category VARCHAR(50), -- 'critical', 'major', 'minor'
    description TEXT,
    quantity INTEGER DEFAULT 1,
    location VARCHAR(100),
    photo_path VARCHAR(255),
    root_cause TEXT,
    corrective_action TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (inspection_id) REFERENCES qc_inspections(id) ON DELETE CASCADE
);

-- ============================================
-- TRAINING MODULES TABLES
-- ============================================

-- Training Courses/Modules
CREATE TABLE training_modules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    module_code VARCHAR(50) UNIQUE NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100), -- 'safety', 'technical', 'quality', 'sop'
    level VARCHAR(50), -- 'beginner', 'intermediate', 'advanced'
    duration_hours DECIMAL(5,2),
    passing_score INTEGER DEFAULT 70, -- Percentage
    certificate_required BOOLEAN DEFAULT 0,
    validity_months INTEGER, -- Certificate validity period
    sop_id INTEGER, -- Link to related SOP
    document_path VARCHAR(255),
    video_path VARCHAR(255),
    is_active BOOLEAN DEFAULT 1,
    created_by INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sop_id) REFERENCES sops(id) ON DELETE SET NULL,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
);

-- Training Module Content/Lessons
CREATE TABLE training_lessons (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    module_id INTEGER NOT NULL,
    lesson_number INTEGER NOT NULL,
    title VARCHAR(200) NOT NULL,
    content TEXT,
    duration_minutes INTEGER,
    lesson_type VARCHAR(50), -- 'theory', 'video', 'practical', 'assessment'
    video_path VARCHAR(255),
    document_path VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (module_id) REFERENCES training_modules(id) ON DELETE CASCADE
);

-- Training Quiz/Assessment Questions
CREATE TABLE training_questions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    module_id INTEGER NOT NULL,
    lesson_id INTEGER,
    question_number INTEGER NOT NULL,
    question_text TEXT NOT NULL,
    question_type VARCHAR(50), -- 'multiple_choice', 'true_false', 'short_answer'
    option_a TEXT,
    option_b TEXT,
    option_c TEXT,
    option_d TEXT,
    correct_answer VARCHAR(10), -- 'A', 'B', 'C', 'D', 'TRUE', 'FALSE', or text
    explanation TEXT,
    points INTEGER DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (module_id) REFERENCES training_modules(id) ON DELETE CASCADE,
    FOREIGN KEY (lesson_id) REFERENCES training_lessons(id) ON DELETE SET NULL
);

-- Training Enrollments
CREATE TABLE training_enrollments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    module_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL,
    enrolled_by INTEGER,
    enrollment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    start_date DATETIME,
    completion_date DATETIME,
    status VARCHAR(50) DEFAULT 'enrolled', -- 'enrolled', 'in_progress', 'completed', 'failed', 'expired'
    progress_percentage INTEGER DEFAULT 0,
    score DECIMAL(5,2),
    attempts INTEGER DEFAULT 0,
    certificate_issued BOOLEAN DEFAULT 0,
    certificate_number VARCHAR(50),
    certificate_expiry_date DATE,
    notes TEXT,
    FOREIGN KEY (module_id) REFERENCES training_modules(id) ON DELETE RESTRICT,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (enrolled_by) REFERENCES users(id) ON DELETE SET NULL
);

-- Training Assessment Attempts
CREATE TABLE training_attempts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    enrollment_id INTEGER NOT NULL,
    attempt_number INTEGER NOT NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME,
    score DECIMAL(5,2),
    total_questions INTEGER,
    correct_answers INTEGER,
    status VARCHAR(50) DEFAULT 'in_progress', -- 'in_progress', 'completed'
    passed BOOLEAN DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (enrollment_id) REFERENCES training_enrollments(id) ON DELETE CASCADE
);

-- Training Assessment Answers
CREATE TABLE training_answers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    attempt_id INTEGER NOT NULL,
    question_id INTEGER NOT NULL,
    user_answer TEXT,
    is_correct BOOLEAN,
    points_earned INTEGER DEFAULT 0,
    answered_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (attempt_id) REFERENCES training_attempts(id) ON DELETE CASCADE,
    FOREIGN KEY (question_id) REFERENCES training_questions(id) ON DELETE RESTRICT
);

-- ============================================
-- PRODUCTION BATCH TRACKING
-- ============================================

-- Production Batches
CREATE TABLE production_batches (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    batch_number VARCHAR(50) UNIQUE NOT NULL,
    product_id INTEGER NOT NULL,
    planned_quantity DECIMAL(10,2),
    actual_quantity DECIMAL(10,2),
    unit VARCHAR(20),
    production_date DATE NOT NULL,
    shift VARCHAR(20),
    station_id INTEGER,
    supervisor_id INTEGER,
    status VARCHAR(50) DEFAULT 'planned', -- 'planned', 'in_progress', 'completed', 'cancelled'
    start_time DATETIME,
    end_time DATETIME,
    notes TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT,
    FOREIGN KEY (station_id) REFERENCES production_stations(id) ON DELETE SET NULL,
    FOREIGN KEY (supervisor_id) REFERENCES users(id) ON DELETE SET NULL
);

-- Production Batch Operators
CREATE TABLE batch_operators (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    batch_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL,
    role VARCHAR(50), -- 'operator', 'helper', 'supervisor'
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (batch_id) REFERENCES production_batches(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ============================================
-- INCIDENT & CORRECTIVE ACTION TABLES
-- ============================================

-- Incidents/Issues
CREATE TABLE incidents (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    incident_number VARCHAR(50) UNIQUE NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    incident_type VARCHAR(50), -- 'quality', 'safety', 'equipment', 'process'
    severity VARCHAR(50), -- 'low', 'medium', 'high', 'critical'
    department_id INTEGER,
    station_id INTEGER,
    batch_id INTEGER,
    reported_by INTEGER NOT NULL,
    reported_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(50) DEFAULT 'open', -- 'open', 'investigating', 'resolved', 'closed'
    assigned_to INTEGER,
    photo_path VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL,
    FOREIGN KEY (station_id) REFERENCES production_stations(id) ON DELETE SET NULL,
    FOREIGN KEY (batch_id) REFERENCES production_batches(id) ON DELETE SET NULL,
    FOREIGN KEY (reported_by) REFERENCES users(id) ON DELETE RESTRICT,
    FOREIGN KEY (assigned_to) REFERENCES users(id) ON DELETE SET NULL
);

-- Corrective Actions
CREATE TABLE corrective_actions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    incident_id INTEGER NOT NULL,
    action_number VARCHAR(50) UNIQUE NOT NULL,
    root_cause TEXT,
    corrective_action TEXT NOT NULL,
    preventive_action TEXT,
    responsible_person INTEGER,
    target_date DATE,
    completion_date DATE,
    status VARCHAR(50) DEFAULT 'pending', -- 'pending', 'in_progress', 'completed', 'verified'
    verification_notes TEXT,
    verified_by INTEGER,
    verified_date DATETIME,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (incident_id) REFERENCES incidents(id) ON DELETE CASCADE,
    FOREIGN KEY (responsible_person) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (verified_by) REFERENCES users(id) ON DELETE SET NULL
);

-- ============================================
-- AUDIT & COMPLIANCE TABLES
-- ============================================

-- Audit Schedules
CREATE TABLE audit_schedules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    audit_number VARCHAR(50) UNIQUE NOT NULL,
    audit_type VARCHAR(50), -- 'internal', 'external', 'supplier'
    title VARCHAR(200) NOT NULL,
    description TEXT,
    department_id INTEGER,
    scheduled_date DATE NOT NULL,
    auditor_id INTEGER,
    status VARCHAR(50) DEFAULT 'scheduled', -- 'scheduled', 'in_progress', 'completed', 'cancelled'
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL,
    FOREIGN KEY (auditor_id) REFERENCES users(id) ON DELETE SET NULL
);

-- Audit Findings
CREATE TABLE audit_findings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    audit_id INTEGER NOT NULL,
    finding_number VARCHAR(50) NOT NULL,
    category VARCHAR(50), -- 'non_conformance', 'observation', 'opportunity'
    severity VARCHAR(50), -- 'minor', 'major', 'critical'
    description TEXT NOT NULL,
    evidence TEXT,
    requirement_reference VARCHAR(100), -- ISO clause, SOP number, etc.
    corrective_action_id INTEGER,
    photo_path VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (audit_id) REFERENCES audit_schedules(id) ON DELETE CASCADE,
    FOREIGN KEY (corrective_action_id) REFERENCES corrective_actions(id) ON DELETE SET NULL
);

-- ============================================
-- DOCUMENT MANAGEMENT
-- ============================================

-- Documents Repository
CREATE TABLE documents (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    document_number VARCHAR(50) UNIQUE NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    document_type VARCHAR(50), -- 'sop', 'form', 'manual', 'certificate', 'report'
    category VARCHAR(100),
    file_path VARCHAR(255) NOT NULL,
    file_type VARCHAR(20), -- 'pdf', 'docx', 'xlsx', 'jpg', etc.
    version VARCHAR(20) DEFAULT '1.0',
    status VARCHAR(50) DEFAULT 'active', -- 'draft', 'active', 'archived'
    uploaded_by INTEGER,
    upload_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    expiry_date DATE,
    is_active BOOLEAN DEFAULT 1,
    FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL
);

-- ============================================
-- SYNC & OFFLINE MANAGEMENT
-- ============================================

-- Sync Queue (for offline-to-online sync)
CREATE TABLE sync_queue (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    table_name VARCHAR(100) NOT NULL,
    record_id INTEGER NOT NULL,
    operation VARCHAR(20) NOT NULL, -- 'INSERT', 'UPDATE', 'DELETE'
    data_json TEXT, -- JSON representation of the record
    sync_status VARCHAR(50) DEFAULT 'pending', -- 'pending', 'synced', 'failed'
    sync_attempts INTEGER DEFAULT 0,
    last_sync_attempt DATETIME,
    error_message TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    synced_at DATETIME
);

-- App Settings
CREATE TABLE app_settings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT,
    setting_type VARCHAR(50), -- 'string', 'integer', 'boolean', 'json'
    description TEXT,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Activity Logs
CREATE TABLE activity_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER,
    activity_type VARCHAR(50), -- 'login', 'logout', 'create', 'update', 'delete', 'view'
    table_name VARCHAR(100),
    record_id INTEGER,
    description TEXT,
    ip_address VARCHAR(45),
    device_info TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
);

-- ============================================
-- INDEXES FOR PERFORMANCE
-- ============================================

-- Users indexes
CREATE INDEX idx_users_employee_id ON users(employee_id);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_department ON users(department);

-- SOPs indexes
CREATE INDEX idx_sops_number ON sops(sop_number);
CREATE INDEX idx_sops_category ON sops(category);
CREATE INDEX idx_sops_status ON sops(status);
CREATE INDEX idx_sops_department ON sops(department_id);

-- Checklist indexes
CREATE INDEX idx_checklist_templates_category ON checklist_templates(category);
CREATE INDEX idx_checklist_executions_template ON checklist_executions(template_id);
CREATE INDEX idx_checklist_executions_batch ON checklist_executions(batch_number);
CREATE INDEX idx_checklist_executions_status ON checklist_executions(status);
CREATE INDEX idx_checklist_executions_date ON checklist_executions(start_time);

-- QC indexes
CREATE INDEX idx_qc_inspections_number ON qc_inspections(inspection_number);
CREATE INDEX idx_qc_inspections_batch ON qc_inspections(batch_number);
CREATE INDEX idx_qc_inspections_date ON qc_inspections(inspection_date);
CREATE INDEX idx_qc_inspections_result ON qc_inspections(result);

-- Training indexes
CREATE INDEX idx_training_modules_category ON training_modules(category);
CREATE INDEX idx_training_enrollments_user ON training_enrollments(user_id);
CREATE INDEX idx_training_enrollments_module ON training_enrollments(module_id);
CREATE INDEX idx_training_enrollments_status ON training_enrollments(status);

-- Production indexes
CREATE INDEX idx_production_batches_number ON production_batches(batch_number);
CREATE INDEX idx_production_batches_product ON production_batches(product_id);
CREATE INDEX idx_production_batches_date ON production_batches(production_date);
CREATE INDEX idx_production_batches_status ON production_batches(status);

-- Incidents indexes
CREATE INDEX idx_incidents_number ON incidents(incident_number);
CREATE INDEX idx_incidents_type ON incidents(incident_type);
CREATE INDEX idx_incidents_status ON incidents(status);
CREATE INDEX idx_incidents_date ON incidents(reported_date);

-- Sync queue indexes
CREATE INDEX idx_sync_queue_status ON sync_queue(sync_status);
CREATE INDEX idx_sync_queue_table ON sync_queue(table_name);

-- Activity logs indexes
CREATE INDEX idx_activity_logs_user ON activity_logs(user_id);
CREATE INDEX idx_activity_logs_type ON activity_logs(activity_type);
CREATE INDEX idx_activity_logs_date ON activity_logs(created_at);

-- ============================================
-- INITIAL DATA / SEED DATA
-- ============================================

-- Insert default admin user
INSERT INTO users (employee_id, name, email, role, department, position, is_active) 
VALUES ('ADMIN001', 'Administrator', 'admin@company.com', 'admin', 'IT', 'System Administrator', 1);

-- Insert default app settings
INSERT INTO app_settings (setting_key, setting_value, setting_type, description) VALUES
('app_version', '1.0.0', 'string', 'Current application version'),
('company_name', 'My Manufacturing Company', 'string', 'Company name'),
('sync_enabled', 'false', 'boolean', 'Enable online sync'),
('auto_backup', 'true', 'boolean', 'Enable automatic backup'),
('backup_frequency_days', '7', 'integer', 'Backup frequency in days'),
('require_signature', 'true', 'boolean', 'Require digital signature for approvals'),
('photo_quality', 'medium', 'string', 'Photo capture quality: low, medium, high'),
('max_photo_size_mb', '5', 'integer', 'Maximum photo file size in MB');

-- ============================================
-- VIEWS FOR COMMON QUERIES
-- ============================================

-- View: Active SOPs with creator info
CREATE VIEW v_active_sops AS
SELECT 
    s.id,
    s.sop_number,
    s.title,
    s.category,
    s.version,
    s.status,
    s.effective_date,
    d.name as department_name,
    u.name as created_by_name,
    a.name as approved_by_name,
    s.created_at
FROM sops s
LEFT JOIN departments d ON s.department_id = d.id
LEFT JOIN users u ON s.created_by = u.id
LEFT JOIN users a ON s.approved_by = a.id
WHERE s.is_active = 1 AND s.status = 'active';

-- View: Checklist execution summary
CREATE VIEW v_checklist_summary AS
SELECT 
    ce.id,
    ce.execution_number,
    ct.name as template_name,
    p.name as product_name,
    ce.batch_number,
    u.name as executed_by_name,
    ce.start_time,
    ce.end_time,
    ce.status,
    ce.overall_result,
    COUNT(cr.id) as total_items,
    SUM(CASE WHEN cr.check_result = 'pass' THEN 1 ELSE 0 END) as passed_items,
    SUM(CASE WHEN cr.check_result = 'fail' THEN 1 ELSE 0 END) as failed_items
FROM checklist_executions ce
LEFT JOIN checklist_templates ct ON ce.template_id = ct.id
LEFT JOIN products p ON ce.product_id = p.id
LEFT JOIN users u ON ce.executed_by = u.id
LEFT JOIN checklist_results cr ON ce.id = cr.execution_id
GROUP BY ce.id;

-- View: QC inspection summary
CREATE VIEW v_qc_summary AS
SELECT 
    qi.id,
    qi.inspection_number,
    qip.name as plan_name,
    p.name as product_name,
    qi.batch_number,
    qi.quantity_inspected,
    qi.quantity_accepted,
    qi.quantity_rejected,
    u.name as inspector_name,
    qi.inspection_date,
    qi.result,
    COUNT(qd.id) as defect_count
FROM qc_inspections qi
LEFT JOIN qc_inspection_plans qip ON qi.plan_id = qip.id
LEFT JOIN products p ON qi.product_id = p.id
LEFT JOIN users u ON qi.inspector_id = u.id
LEFT JOIN qc_defects qd ON qi.id = qd.inspection_id
GROUP BY qi.id;

-- View: Training progress by user
CREATE VIEW v_training_progress AS
SELECT 
    u.id as user_id,
    u.name as user_name,
    u.department,
    tm.id as module_id,
    tm.title as module_title,
    tm.category,
    te.enrollment_date,
    te.status,
    te.progress_percentage,
    te.score,
    te.certificate_issued,
    te.certificate_expiry_date
FROM users u
LEFT JOIN training_enrollments te ON u.id = te.user_id
LEFT JOIN training_modules tm ON te.module_id = tm.id
WHERE u.is_active = 1;

-- View: Production batch status
CREATE VIEW v_production_status AS
SELECT 
    pb.id,
    pb.batch_number,
    p.name as product_name,
    pb.planned_quantity,
    pb.actual_quantity,
    pb.unit,
    pb.production_date,
    pb.shift,
    ps.name as station_name,
    u.name as supervisor_name,
    pb.status,
    pb.start_time,
    pb.end_time,
    COUNT(DISTINCT bo.user_id) as operator_count
FROM production_batches pb
LEFT JOIN products p ON pb.product_id = p.id
LEFT JOIN production_stations ps ON pb.station_id = ps.id
LEFT JOIN users u ON pb.supervisor_id = u.id
LEFT JOIN batch_operators bo ON pb.id = bo.batch_id
GROUP BY pb.id;

-- View: Open incidents
CREATE VIEW v_open_incidents AS
SELECT 
    i.id,
    i.incident_number,
    i.title,
    i.incident_type,
    i.severity,
    d.name as department_name,
    ps.name as station_name,
    pb.batch_number,
    u1.name as reported_by_name,
    i.reported_date,
    i.status,
    u2.name as assigned_to_name,
    COUNT(ca.id) as corrective_action_count
FROM incidents i
LEFT JOIN departments d ON i.department_id = d.id
LEFT JOIN production_stations ps ON i.station_id = ps.id
LEFT JOIN production_batches pb ON i.batch_id = pb.id
LEFT JOIN users u1 ON i.reported_by = u1.id
LEFT JOIN users u2 ON i.assigned_to = u2.id
LEFT JOIN corrective_actions ca ON i.id = ca.incident_id
WHERE i.status IN ('open', 'investigating')
GROUP BY i.id;
