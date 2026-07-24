-- ============================================================
-- digiQC app data: contacts, issues, EQC inspection items
-- Extends the existing digiQC schema (organizations, projects,
-- teams, users, library_checklists/stages/checkpoints) with the
-- tables needed to back the Dashboard / Inspection / Instruction /
-- Todo pages instead of client-side mock data.
-- Run with: psql -U postgres -d digiQC -f migrations/001_app_tables.sql
-- ============================================================

CREATE TABLE IF NOT EXISTS contacts (
  id                SERIAL PRIMARY KEY,
  name              TEXT NOT NULL,
  phone             TEXT,
  company           TEXT,
  is_phone_contact  BOOLEAN NOT NULL DEFAULT FALSE,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS issues (
  id             SERIAL PRIMARY KEY,
  project_id     UUID REFERENCES projects(id) ON DELETE SET NULL,
  project        TEXT NOT NULL,
  location_path  TEXT NOT NULL,
  status         TEXT NOT NULL DEFAULT 'Raised',
  description    TEXT,
  deadline       TEXT,
  category       TEXT,
  assignee       TEXT,
  reporter       TEXT,
  image_uri      TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_issues_project ON issues(project);
CREATE INDEX IF NOT EXISTS idx_issues_status ON issues(status);

CREATE TABLE IF NOT EXISTS eqc_items (
  id              TEXT PRIMARY KEY,
  project_id      UUID REFERENCES projects(id) ON DELETE SET NULL,
  project         TEXT NOT NULL,
  title           TEXT NOT NULL,
  checklist_name  TEXT,
  inspect_stage   TEXT,
  inspector       TEXT,
  date_time       TEXT,
  status          TEXT NOT NULL DEFAULT 'Available',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_eqc_items_project ON eqc_items(project);

-- ------------------------------------------------------------
-- Seed data, tied to the real projects/teams already in digiQC
-- ------------------------------------------------------------

INSERT INTO contacts (name, phone, company, is_phone_contact) VALUES
('Rajesh Kumar', '+91 98201 12345', 'QC Team Alpha', FALSE),
('Amit Patel',    '+91 98765 43210', 'Structural Review', FALSE),
('Vikram Sharma', '+91 99100 88776', 'Safety Compliance', TRUE),
('Priya Singh',   '+91 98222 33445', 'QC Team Alpha (SPOC)', TRUE),
('Sunita Verma',  '+91 97654 11223', 'Structural Review (SPOC)', FALSE)
ON CONFLICT DO NOTHING;

INSERT INTO issues (project_id, project, location_path, status, description, deadline, category, assignee, reporter, image_uri, created_at) VALUES
((SELECT id FROM projects WHERE name = 'Block-A Foundation'),
  'Block-A Foundation', 'Block-A / Wing 1 / Footing F12 / Rebar Cage', 'Raised',
  'Electrical fitting wiring exposed near switchboard. Immediate safety inspection required.',
  'Sun, 12 July 10:11 AM', 'Safety', 'Vikram Sharma', 'Admin User',
  'https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=500&auto=format&fit=crop', NOW() - INTERVAL '1 hour'),
((SELECT id FROM projects WHERE name = 'MEP Installation Ph1'),
  'MEP Installation Ph1', 'MEP-Ph1 / Floor 2 / Riser Shaft / Duct Alignment', 'To Do',
  'Wall tiles showing 3mm grout gap discrepancy along wet wall section.',
  'Tue, 14 July 02:30 PM', 'Quality', 'Priya Singh', 'Rajesh Kumar',
  'https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=500&auto=format&fit=crop', NOW() - INTERVAL '2 hour'),
((SELECT id FROM projects WHERE name = 'Facade Cladding QC'),
  'Facade Cladding QC', 'Facade / Elevation-B / Panel C3 / Anchor Bolt', 'Draft',
  'Rebar spacing deviation noticed near column base joint C3.',
  'Wed, 15 July 05:00 PM', 'Material', 'Sunita Verma', 'Admin User',
  'https://images.unsplash.com/photo-1504307651254-35680f356dfd?w=500&auto=format&fit=crop', NOW() - INTERVAL '3 hour'),
((SELECT id FROM projects WHERE name = 'Rooftop Waterproofing'),
  'Rooftop Waterproofing', 'Rooftop / Zone A / Parapet Wall / Membrane Lap', 'Raised',
  'Uneven surface curvature on wall panel adjacent to lift shaft.',
  'Thu, 16 July 11:00 AM', 'Quality', 'Amit Patel', 'Priya Singh',
  NULL, NOW() - INTERVAL '4 hour')
ON CONFLICT DO NOTHING;

INSERT INTO eqc_items (id, project_id, project, title, checklist_name, inspect_stage, inspector, date_time, status) VALUES
('1', (SELECT id FROM projects WHERE name = 'Block-A Foundation'), 'Block-A Foundation',
  'Block-A / Wing 1 / Footing F12', 'Arch - Column Starter', 'Inspect Stage - During (2/3)', 'Priya Singh', '18/01/2026 11:43 AM', 'Available'),
('2', (SELECT id FROM projects WHERE name = 'MEP Installation Ph1'), 'MEP Installation Ph1',
  'MEP-Ph1 / Floor 2 / Riser Shaft', 'Arch - Plumbing Checklist', 'Inspect Stage - During (2/3)', 'Priya Singh', '12/11/2025 04:41 PM', 'Available'),
('3', (SELECT id FROM projects WHERE name = 'Facade Cladding QC'), 'Facade Cladding QC',
  'Facade / Elevation-B / Panel C3', 'Arch - Beam & Slab Checking', 'Inspect Stage - During (2/3)', 'Amit Patel', '08/04/2025 03:38 PM', 'Available'),
('4', (SELECT id FROM projects WHERE name = 'Rooftop Waterproofing'), 'Rooftop Waterproofing',
  'Rooftop / Zone A / Parapet Wall', 'Arch - Below Plinth Column Checking', 'Inspect Stage - During (2/3)', 'Vikram Sharma', '15/02/2026 09:15 AM', 'Approval')
ON CONFLICT (id) DO NOTHING;
