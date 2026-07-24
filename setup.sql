-- ============================================================
-- digiQC — SINGLE FILE COMPLETE DATABASE SETUP
-- Recreates the "digiQC" PostgreSQL database exactly as it exists
-- on the reference machine (schema + seed/sample data), regardless
-- of whatever old/unrelated tables or databases already exist on
-- the target machine.
--
-- USAGE:
--   1. Install PostgreSQL (v16+) and make sure `psql` is on PATH.
--   2. Run:
--        psql -U postgres -d postgres -f setup.sql
--   3. Create a `.env` file at the project root (see .env.example)
--      pointing PG_DATABASE at "digiQC".
--   4. npm install && npm run dev
--
-- This script ONLY touches the "digiQC" database — it does not
-- drop or modify any other database on the target Postgres instance.
-- ============================================================

DO $$
BEGIN
  PERFORM pg_terminate_backend(pid)
  FROM pg_stat_activity
  WHERE datname = 'digiQC' AND pid <> pg_backend_pid();
END
$$;

DROP DATABASE IF EXISTS "digiQC";
CREATE DATABASE "digiQC";

\c "digiQC"

--
-- PostgreSQL database dump
--


-- Dumped from database version 18.4 (Homebrew)
-- Dumped by pg_dump version 18.4 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: org_aaaa; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_aaaa;


--
-- Name: org_city_hospital; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_city_hospital;


--
-- Name: org_green_build_corp; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_green_build_corp;


--
-- Name: org_green_ross_infrastructure; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_green_ross_infrastructure;


--
-- Name: org_lakeside_construction; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_lakeside_construction;


--
-- Name: org_safeconstruct_ltd; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_safeconstruct_ltd;


--
-- Name: org_techbuild_systems; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA org_techbuild_systems;


--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: create_org_schema(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_org_schema(org_id uuid) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  schema_name text;
BEGIN
  schema_name := public.org_schema_name(org_id);

  EXECUTE format('CREATE SCHEMA IF NOT EXISTS %I', schema_name);

  -- ─── Teams ────────────────────────────────────────────────
  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.teams (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      organization_id uuid NOT NULL,
      name text NOT NULL,
      type text DEFAULT ''inspection'',
      team_lead_name text DEFAULT '''',
      spoc_name text DEFAULT '''',
      active_projects text DEFAULT '''',
      inactive_projects text DEFAULT '''',
      created_at timestamptz DEFAULT now()
    )', schema_name);

  -- ─── Members ──────────────────────────────────────────────
  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.members (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      organization_id uuid NOT NULL,
      name text NOT NULL,
      email text DEFAULT '''',
      phone text DEFAULT '''',
      access_type text DEFAULT '''',
      active boolean DEFAULT true,
      default_role text DEFAULT '''',
      teams text DEFAULT '''',
      active_projects text DEFAULT '''',
      inactive_projects text DEFAULT '''',
      created_at timestamptz DEFAULT now()
    )', schema_name);

  -- ─── Projects ─────────────────────────────────────────────
  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.projects (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      organization_id uuid NOT NULL,
      name text NOT NULL,
      nomenclature text DEFAULT '''',
      instruction text DEFAULT '''',
      profile text DEFAULT '''',
      image_url text DEFAULT '''',
      status text DEFAULT ''active'',
      unique_code text,
      client_name text DEFAULT '''',
      description text DEFAULT '''',
      project_admin_id uuid,
      radius_m integer DEFAULT 100,
      timezone text DEFAULT ''Asia/Calcutta'',
      latitude double precision,
      longitude double precision,
      address text DEFAULT '''',
      perm_location boolean DEFAULT false,
      perm_authentication boolean DEFAULT false,
      perm_rfi boolean DEFAULT false,
      updated_by uuid,
      updated_at timestamptz DEFAULT now(),
      created_at timestamptz DEFAULT now()
    )', schema_name);

  EXECUTE format('
    CREATE UNIQUE INDEX IF NOT EXISTS projects_org_unique_code_idx
    ON %I.projects (organization_id, unique_code)
    WHERE unique_code IS NOT NULL
  ', schema_name);

  -- ─── Checklists (2D: stages -> checkpoints) ──────────────
  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.checklists (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL,
      name text NOT NULL,
      reference_number text,
      uom text,
      status text DEFAULT ''draft'',
      created_at timestamptz DEFAULT now(),
      UNIQUE (project_id, reference_number)
    )', schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.checklist_stages (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      checklist_id uuid NOT NULL,
      sr_no integer NOT NULL DEFAULT 1,
      name text NOT NULL,
      witness_required boolean DEFAULT false,
      drawing_required boolean DEFAULT false,
      created_at timestamptz DEFAULT now(),
      UNIQUE (checklist_id, name)
    )', schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.checkpoints (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      stage_id uuid NOT NULL,
      question text NOT NULL,
      input_type text NOT NULL DEFAULT ''yes_no'',
      drawing_required boolean DEFAULT false,
      witness_required boolean DEFAULT false,
      sr_no integer DEFAULT 0,
      photo_required boolean DEFAULT false,
      remark_required boolean DEFAULT false,
      created_at timestamptz DEFAULT now()
    )', schema_name);

  -- ─── Super admins ─────────────────────────────────────────
  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.super_admins (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      organization_id uuid NOT NULL,
      name text NOT NULL,
      email text NOT NULL,
      mobile_no text DEFAULT '''',
      roles text[] DEFAULT ARRAY[''admin''],
      created_at timestamptz DEFAULT now()
    )', schema_name);

  -- ─── Project module tables ────────────────────────────────
  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.project_members (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      user_id uuid NOT NULL,
      role text NOT NULL DEFAULT ''member''
        CHECK (role IN (''admin'',''member'',''inspector'',''approver'',''viewer'')),
      added_at timestamptz DEFAULT now(),
      UNIQUE(project_id, user_id)
    )', schema_name, schema_name);

  EXECUTE format('
    CREATE INDEX IF NOT EXISTS project_members_project_idx
    ON %I.project_members (project_id)
  ', schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.project_teams (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      team_id uuid NOT NULL REFERENCES %I.teams(id) ON DELETE CASCADE,
      assigned_checklist text DEFAULT '''',
      assigned_user text DEFAULT '''',
      added_at timestamptz DEFAULT now(),
      UNIQUE(project_id, team_id)
    )', schema_name, schema_name, schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.eqcs (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      location text NOT NULL DEFAULT '''',
      checklist_id uuid,
      stage_index integer NOT NULL DEFAULT 1,
      total_stages integer NOT NULL DEFAULT 1,
      stage_result text DEFAULT ''pending''
        CHECK (stage_result IN (''pass'',''fail'',''pending'')),
      approver_id uuid,
      approver_log text DEFAULT '''',
      status text NOT NULL DEFAULT ''pending''
        CHECK (status IN (''passed'',''failed'',''pending'',''rfi'')),
      inspected_by uuid,
      inspected_at timestamptz,
      rfi_id uuid,
      notes text DEFAULT '''',
      assigned_user_ids uuid[] NOT NULL DEFAULT ''{}'',
      assigned_team_ids uuid[] NOT NULL DEFAULT ''{}'',
      created_at timestamptz DEFAULT now()
    )', schema_name, schema_name);

  EXECUTE format('
    CREATE INDEX IF NOT EXISTS eqcs_project_status_idx
    ON %I.eqcs (project_id, status)
  ', schema_name);

  EXECUTE format('
    CREATE INDEX IF NOT EXISTS eqcs_project_rfi_idx
    ON %I.eqcs (project_id) WHERE rfi_id IS NOT NULL
  ', schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.issues (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      title text NOT NULL,
      description text DEFAULT '''',
      severity text NOT NULL DEFAULT ''medium''
        CHECK (severity IN (''low'',''medium'',''high'',''critical'')),
      status text NOT NULL DEFAULT ''open''
        CHECK (status IN (''open'',''in_progress'',''resolved'',''closed'')),
      assignee_id uuid,
      reported_by uuid,
      due_date date,
      created_at timestamptz DEFAULT now()
    )', schema_name, schema_name);

  EXECUTE format('
    CREATE INDEX IF NOT EXISTS issues_project_status_idx
    ON %I.issues (project_id, status)
  ', schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.register_entries (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      document_no text DEFAULT '''',
      title text NOT NULL,
      revision text DEFAULT ''R0'',
      status text DEFAULT ''active''
        CHECK (status IN (''active'',''superseded'',''void'')),
      file_url text DEFAULT '''',
      created_at timestamptz DEFAULT now()
    )', schema_name, schema_name);

  EXECUTE format('
    CREATE INDEX IF NOT EXISTS register_project_idx
    ON %I.register_entries (project_id)
  ', schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.project_targets (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      metric text NOT NULL,
      target_value numeric DEFAULT 0,
      current_value numeric DEFAULT 0,
      unit text DEFAULT '''',
      period text DEFAULT ''monthly''
        CHECK (period IN (''daily'',''weekly'',''monthly'',''quarterly'',''project'')),
      created_at timestamptz DEFAULT now()
    )', schema_name, schema_name);

  EXECUTE format('
    CREATE TABLE IF NOT EXISTS %I.project_nomenclature (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      project_id uuid NOT NULL REFERENCES %I.projects(id) ON DELETE CASCADE,
      prefix text NOT NULL,
      description text DEFAULT '''',
      example text DEFAULT '''',
      created_at timestamptz DEFAULT now()
    )', schema_name, schema_name);
END;
$$;


--
-- Name: drop_org_schema(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.drop_org_schema(org_id uuid) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  schema_name text;
BEGIN
  schema_name := public.org_schema_name(org_id);
  EXECUTE format('DROP SCHEMA IF EXISTS %I CASCADE', schema_name);
END;
$$;


--
-- Name: org_schema_name(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.org_schema_name(org_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  org_name text;
BEGIN
  SELECT name INTO org_name FROM public.organizations WHERE id = org_id;
  RETURN 'org_' || lower(regexp_replace(org_name, '[^a-zA-Z0-9]+', '_', 'g'));
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: checklist_stages; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: checklists; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: eqcs; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text
);


--
-- Name: projects; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_aaaa; Owner: -
--

CREATE TABLE org_aaaa.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist_stages; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    witness_required boolean DEFAULT false,
    drawing_required boolean DEFAULT false
);


--
-- Name: checklists; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now(),
    sr_no integer DEFAULT 0,
    photo_required boolean DEFAULT false,
    remark_required boolean DEFAULT false
);


--
-- Name: eqcs; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text
);


--
-- Name: projects; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_city_hospital; Owner: -
--

CREATE TABLE org_city_hospital.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist_stages; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: checklists; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: eqcs; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text
);


--
-- Name: projects; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_green_build_corp; Owner: -
--

CREATE TABLE org_green_build_corp.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist_stages; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: checklists; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: eqcs; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text,
    added_at timestamp with time zone DEFAULT now()
);


--
-- Name: projects; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE TABLE org_green_ross_infrastructure.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist_stages; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: checklists; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: eqcs; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text
);


--
-- Name: projects; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_lakeside_construction; Owner: -
--

CREATE TABLE org_lakeside_construction.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist_stages; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: checklists; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: eqcs; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text
);


--
-- Name: projects; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE TABLE org_safeconstruct_ltd.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist_stages; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.checklist_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: checklists; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    reference_number text,
    uom text,
    status text DEFAULT 'draft'::text
);


--
-- Name: checkpoints; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stage_id uuid NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: eqcs; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.eqcs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    location text DEFAULT ''::text NOT NULL,
    checklist_id uuid,
    stage_index integer DEFAULT 1 NOT NULL,
    total_stages integer DEFAULT 1 NOT NULL,
    stage_result text DEFAULT 'pending'::text,
    approver_id uuid,
    approver_log text DEFAULT ''::text,
    status text DEFAULT 'pending'::text NOT NULL,
    inspected_by uuid,
    inspected_at timestamp with time zone,
    rfi_id uuid,
    notes text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    assigned_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    assigned_team_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    CONSTRAINT eqcs_stage_result_check CHECK ((stage_result = ANY (ARRAY['pass'::text, 'fail'::text, 'pending'::text]))),
    CONSTRAINT eqcs_status_check CHECK ((status = ANY (ARRAY['passed'::text, 'failed'::text, 'pending'::text, 'rfi'::text])))
);


--
-- Name: issues; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    severity text DEFAULT 'medium'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_id uuid,
    reported_by uuid,
    due_date date,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT issues_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT issues_status_check CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'resolved'::text, 'closed'::text])))
);


--
-- Name: members; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text DEFAULT ''::text,
    phone text DEFAULT ''::text,
    access_type text DEFAULT ''::text,
    active boolean DEFAULT true,
    default_role text DEFAULT ''::text,
    teams text DEFAULT ''::text,
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_members; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text, 'inspector'::text, 'approver'::text, 'viewer'::text])))
);


--
-- Name: project_nomenclature; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.project_nomenclature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    prefix text NOT NULL,
    description text DEFAULT ''::text,
    example text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: project_targets; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.project_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    metric text NOT NULL,
    target_value numeric DEFAULT 0,
    current_value numeric DEFAULT 0,
    unit text DEFAULT ''::text,
    period text DEFAULT 'monthly'::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT project_targets_period_check CHECK ((period = ANY (ARRAY['daily'::text, 'weekly'::text, 'monthly'::text, 'quarterly'::text, 'project'::text])))
);


--
-- Name: project_teams; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.project_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    team_id uuid NOT NULL,
    added_at timestamp with time zone DEFAULT now(),
    assigned_checklist text DEFAULT ''::text,
    assigned_user text DEFAULT ''::text
);


--
-- Name: projects; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now(),
    unique_code text,
    client_name text DEFAULT ''::text,
    description text DEFAULT ''::text,
    project_admin_id uuid,
    radius_m integer DEFAULT 100,
    timezone text DEFAULT 'Asia/Calcutta'::text,
    latitude double precision,
    longitude double precision,
    address text DEFAULT ''::text,
    perm_location boolean DEFAULT false,
    perm_authentication boolean DEFAULT false,
    perm_rfi boolean DEFAULT false,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: register_entries; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.register_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    document_no text DEFAULT ''::text,
    title text NOT NULL,
    revision text DEFAULT 'R0'::text,
    status text DEFAULT 'active'::text,
    file_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT register_entries_status_check CHECK ((status = ANY (ARRAY['active'::text, 'superseded'::text, 'void'::text])))
);


--
-- Name: super_admins; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: org_techbuild_systems; Owner: -
--

CREATE TABLE org_techbuild_systems.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    active_projects text DEFAULT ''::text,
    inactive_projects text DEFAULT ''::text
);


--
-- Name: checklist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.checklist (
    checklist_name character varying(100)[],
    reference_number character varying(100)[],
    stage_name character varying(100)[],
    checkpoint character varying(500)[],
    yn text[],
    photo boolean[],
    remark boolean[]
);


--
-- Name: contacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contacts (
    id integer NOT NULL,
    name text NOT NULL,
    phone text,
    company text,
    is_phone_contact boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: contacts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.contacts_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: contacts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.contacts_id_seq OWNED BY public.contacts.id;


--
-- Name: eqc_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eqc_items (
    id text NOT NULL,
    project_id uuid,
    project text NOT NULL,
    title text NOT NULL,
    checklist_name text,
    inspect_stage text,
    inspector text,
    date_time text,
    status text DEFAULT 'Available'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: issues; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.issues (
    id integer NOT NULL,
    project_id uuid,
    project text NOT NULL,
    location_path text NOT NULL,
    status text DEFAULT 'Raised'::text NOT NULL,
    description text,
    deadline text,
    category text,
    assignee text,
    reporter text,
    image_uri text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: issues_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.issues_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: issues_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.issues_id_seq OWNED BY public.issues.id;


--
-- Name: library_checklists; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.library_checklists (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    reference_number text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: library_checkpoints; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.library_checkpoints (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    library_stage_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    question text NOT NULL,
    input_type text DEFAULT 'yes_no'::text NOT NULL,
    drawing_required boolean DEFAULT false,
    witness_required boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: library_stages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.library_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    library_checklist_id uuid NOT NULL,
    sr_no integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: org_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.org_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT org_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text]))),
    CONSTRAINT org_members_status_check CHECK ((status = ANY (ARRAY['active'::text, 'invited'::text, 'disabled'::text])))
);


--
-- Name: organizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organizations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    user_limit integer DEFAULT 10,
    licensing text DEFAULT ''::text,
    expiry_date date,
    logo_url text DEFAULT ''::text,
    console_uses integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid,
    name text NOT NULL,
    nomenclature text DEFAULT ''::text,
    instruction text DEFAULT ''::text,
    profile text DEFAULT ''::text,
    image_url text DEFAULT ''::text,
    status text DEFAULT 'active'::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: super_admins; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.super_admins (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid,
    name text NOT NULL,
    email text NOT NULL,
    mobile_no text DEFAULT ''::text,
    roles text[] DEFAULT ARRAY['admin'::text],
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: teams; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid,
    name text NOT NULL,
    type text DEFAULT 'inspection'::text,
    team_lead_name text DEFAULT ''::text,
    spoc_name text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    password_hash text NOT NULL,
    avatar_url text DEFAULT ''::text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: contacts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts ALTER COLUMN id SET DEFAULT nextval('public.contacts_id_seq'::regclass);


--
-- Name: issues id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues ALTER COLUMN id SET DEFAULT nextval('public.issues_id_seq'::regclass);


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.checklist_stages (id, checklist_id, sr_no, name, created_at) FROM stdin;
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, created_at, assigned_user_ids, assigned_team_ids) FROM stdin;
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.project_members (id, project_id, user_id, role, added_at) FROM stdin;
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.project_teams (id, project_id, team_id, added_at, assigned_checklist, assigned_user) FROM stdin;
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_aaaa; Owner: -
--

COPY org_aaaa.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
\.


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.checklist_stages (id, checklist_id, sr_no, name, created_at, witness_required, drawing_required) FROM stdin;
4f4489c3-152d-42b4-bc46-00c466a79f85	bbc7dc61-4d6b-43b0-aacf-ad8ff1ea6bad	1	Single Stage	2026-07-08 15:51:56.90005+05:30	f	f
2e17de42-0cbf-4026-bc8b-44acd46e4a7f	99fc400b-7212-4dcc-88e3-80cb38efdc48	1	Pre and During Stage	2026-07-09 14:02:13.673763+05:30	f	f
9a1a5eb9-b21d-4a68-8843-6a3a821f0e9d	304f53e1-19df-485f-84a7-9bb99c083c87	1	Single Stage	2026-07-09 14:03:36.41246+05:30	t	t
370c5f81-01a3-45b5-b413-34f70535227d	3085bebc-2d7e-4cbd-8851-687face5c666	1	Single Stage	2026-07-09 14:08:33.562803+05:30	f	f
8c6277ea-0cdb-4134-9743-ad6e316a50e5	4e779b65-9c08-4c56-a161-15fb8971f0b4	1	Single Stage	2026-07-10 11:28:57.596766+05:30	f	f
e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	1d1fcb81-b628-4c3f-ab41-2cd86a68741e	1	Single Stage	2026-07-10 11:30:53.699994+05:30	f	f
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
bbc7dc61-4d6b-43b0-aacf-ad8ff1ea6bad	f5060fd9-1226-436f-9b26-8ea27e598890	Arch - Centreline	2026-07-08 15:51:56.88274+05:30	PCPL/ARCH/CENTRELINE/2024/0001	\N	draft
99fc400b-7212-4dcc-88e3-80cb38efdc48	514aa30b-955c-4391-830d-dc19b2a23dd4	Execution - Beam, Slab Shuttering and concreting Pre	2026-07-09 14:02:13.662793+05:30	PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001	\N	live
304f53e1-19df-485f-84a7-9bb99c083c87	514aa30b-955c-4391-830d-dc19b2a23dd4	Checklist ABC	2026-07-09 14:03:26.278295+05:30	ABC-001	\N	draft
3085bebc-2d7e-4cbd-8851-687face5c666	8b8a65c0-6f3b-4458-bab6-706a51ffcbf2	Arch - Centreline	2026-07-09 14:08:33.551123+05:30	PCPL/ARCH/CENTRELINE/2024/0001	\N	live
4e779b65-9c08-4c56-a161-15fb8971f0b4	a5947bcd-7f82-4bf3-9f2c-ccf240916e80	Arch - Centreline	2026-07-10 11:28:57.582937+05:30	PCPL/ARCH/CENTRELINE/2024/0001	\N	live
1d1fcb81-b628-4c3f-ab41-2cd86a68741e	a5947bcd-7f82-4bf3-9f2c-ccf240916e80	Execution - Foundation Pile	2026-07-10 11:30:53.685057+05:30	PCPL/EXEC/FND-PILE/2024/0001	\N	live
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at, sr_no, photo_required, remark_required) FROM stdin;
60a6d62c-bfde-4759-a98f-2d9b91805cd5	370c5f81-01a3-45b5-b413-34f70535227d	Set-Out Box Full length and Diagonal dimension (Kath-Kona) & Open Space Checked?	yes_no	t	t	2026-07-09 14:08:33.565677+05:30	1	f	f
20cd3f6d-10ac-4751-9eab-ea6920e5040e	370c5f81-01a3-45b5-b413-34f70535227d	Centerline : Y-Axis Points (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-09 14:08:33.567572+05:30	2	f	f
f59a0bc9-02d9-4951-b6d9-54ef29c6a45d	370c5f81-01a3-45b5-b413-34f70535227d	Centerline : X-Axis Points  (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-09 14:08:33.568517+05:30	3	f	f
bcd81623-8c6a-4497-9b8b-c3226821475b	370c5f81-01a3-45b5-b413-34f70535227d	Road Level Marking (0.00m level) and FGL marking	yes_no	t	t	2026-07-09 14:08:33.569626+05:30	4	f	f
7f3fec77-777a-4516-a13e-2009209d65fe	e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	centre of the pile is thoroughly checked and verified by engineer from the reference point?	yes_no	f	f	2026-07-10 11:30:53.706404+05:30	1	f	f
d7cfca85-c169-4f06-bdc6-a8164d13408d	e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	Set up refrence points with respect to the Arch. Drawings on ground?	yes_no	t	f	2026-07-10 11:30:53.710124+05:30	2	f	f
66d6c432-8a26-4f7f-87b0-c565178dbb21	e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	Grade of concrete, reinforcement and cover blocks are as per the approved drawing?	yes_no	t	f	2026-07-10 11:30:53.71119+05:30	3	f	f
f77a8411-4c23-4b22-8a0d-64c9063ee441	e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	The depth achieved is compared with the borehole data and checked by a measurment tape?	yes_no	t	f	2026-07-10 11:30:53.712147+05:30	4	f	f
2ba272fb-60fe-46ec-b26c-8cc7618b2168	e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	Have all the pile locations are marked on site as per pile layout?	yes_no	t	f	2026-07-10 11:30:53.714335+05:30	5	f	f
cdc65aac-0995-4b4e-b378-be3096fb7d57	e2ae80b6-ffff-4f18-baa5-7ad7f2d05cdc	True distance from the adjacent pile is verified with pile foundation layout?	yes_no	t	f	2026-07-10 11:30:53.715841+05:30	6	f	f
97b94b39-50e1-4d40-a05c-758239ac495a	4f4489c3-152d-42b4-bc46-00c466a79f85	Set-Out Box Full length and Diagonal dimension (Kath-Kona) & Open Space Checked?	yes_no	t	t	2026-07-08 15:51:56.903348+05:30	1	f	f
bc154c0d-e5dc-4df7-a3eb-ffce0ec359f2	4f4489c3-152d-42b4-bc46-00c466a79f85	Centerline : Y-Axis Points (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-08 15:51:56.906108+05:30	2	f	f
d6c365c1-d867-4f73-af6e-7290f3708f8f	4f4489c3-152d-42b4-bc46-00c466a79f85	Centerline : X-Axis Points  (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-08 15:51:56.90727+05:30	3	f	f
78708b56-e78b-43ca-8d17-2a8b254bd03d	4f4489c3-152d-42b4-bc46-00c466a79f85	Road Level Marking (0.00m level) and FGL marking	yes_no	t	t	2026-07-08 15:51:56.908205+05:30	4	f	f
8cf00b02-0dcc-4e97-ba4f-97d2986968d2	8c6277ea-0cdb-4134-9743-ad6e316a50e5	Set-Out Box Full length and Diagonal dimension (Kath-Kona) & Open Space Checked?	yes_no	t	t	2026-07-10 11:28:57.627542+05:30	1	f	f
6b952841-792d-4fc4-b5de-b6b02097dc7d	8c6277ea-0cdb-4134-9743-ad6e316a50e5	Centerline : Y-Axis Points (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-10 11:28:57.631006+05:30	2	f	f
7aefa23c-0b09-4c01-9ec6-7ca95b7097fb	8c6277ea-0cdb-4134-9743-ad6e316a50e5	Centerline : X-Axis Points  (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-10 11:28:57.63195+05:30	3	f	f
c36f637e-69e3-4732-8cce-814dc9a864ed	8c6277ea-0cdb-4134-9743-ad6e316a50e5	Road Level Marking (0.00m level) and FGL marking	yes_no	t	t	2026-07-10 11:28:57.632967+05:30	4	f	f
cce731e6-33e9-4a4a-9b76-e9dade13b0ac	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Cleaning of slab and gaps are sealed with masking tape/ribs?	yes_no	t	f	2026-07-09 14:02:13.676456+05:30	1	f	f
f11f02c9-e0c5-43d2-90f1-258a476dcea9	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Packing below props is correctly done?	yes_no	t	f	2026-07-09 14:02:13.678963+05:30	2	f	f
f740ceb9-03d0-41b2-a078-9ae4998b5acd	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Depth of beam is as per R.C.C. drawings shared?	yes_no	t	f	2026-07-09 14:02:13.680015+05:30	3	f	f
548909f6-d0c9-43ea-9a9f-8706ec6d3c12	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Internal and External measurement of the shuttering installed is as per the architectural drawing?	yes_no	t	f	2026-07-09 14:02:13.681066+05:30	4	f	f
b41d7937-8f26-4eff-9305-f3b5fddfe8d2	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Line & level of beam bottoms is okay?	yes_no	t	f	2026-07-09 14:02:13.682186+05:30	5	f	f
2b6a7c73-585a-4c0c-9363-a62fffc26301	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Proper fixing of beam bottom (Topi Bottom) done on columns to take load of beam & slab shuttering?	yes_no	t	t	2026-07-09 14:02:13.68312+05:30	6	f	f
2fdb1c36-97a2-4c4f-aebd-738e1d600422	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Is size of beam and slab is as per drawing?	yes_no	t	f	2026-07-09 14:02:13.684009+05:30	7	f	f
25a17c28-b0f6-47ea-85f5-61a482c50c5a	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	To check the concealed electrical conduit work for slabs as per drawing	yes_no	f	f	2026-07-09 14:02:13.684923+05:30	8	f	f
7d38b840-d03d-454c-94e7-f37e35c553d7	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Cut out & sleeves provision for plumbing, MGL and Firefighting pipes as per drawing?	yes_no	t	f	2026-07-09 14:02:13.685797+05:30	9	f	f
ee0e0a90-665c-46a0-b9a7-e933cf834f59	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Proper fixing of props in line, level & plumb.	yes_no	t	f	2026-07-09 14:02:13.686698+05:30	10	f	f
5a6f4e8d-e4cf-450c-a4c3-718a5be52921	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Is height of slab from plinth level/lower slab level as defined in the architectural drawing.	yes_no	t	t	2026-07-09 14:02:13.687704+05:30	11	f	f
ae6875ea-6230-461b-ae65-1d41773d778d	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Shuttering material used is in good condition?	yes_no	t	f	2026-07-09 14:02:13.688721+05:30	12	f	f
6a84b1d1-b43e-466c-b158-ac64c1fa93bb	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	lapping of column is provided as per the drawing?	yes_no	t	f	2026-07-09 14:02:13.689987+05:30	13	f	f
7a32163a-72e3-4a3f-9220-7a2a070b27d5	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Cover blocks for Beam & Slab is as per specification?	yes_no	f	f	2026-07-09 14:02:13.691166+05:30	14	f	f
3f40f2be-b264-409d-83b3-ba8bb27ed017	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Is the reinforcement provided for beam as per Structural drawing?	yes_no	t	f	2026-07-09 14:02:13.692085+05:30	15	f	f
98f97427-48b1-43e5-a13a-37ed7d92d747	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Oiling of slab shuttering done properly?	yes_no	f	f	2026-07-09 14:02:13.692981+05:30	16	f	f
59e9e2ec-d62e-4c49-b21d-96e26025116e	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Master Stirrups in column for upper floor column size.	yes_no	f	f	2026-07-09 14:02:13.693854+05:30	17	f	f
5e8d23b4-d8c1-4dd4-92a3-9ded9818109a	2e17de42-0cbf-4026-bc8b-44acd46e4a7f	Grade of concrete used as per the RCC drawing?	yes_no	t	t	2026-07-09 14:02:13.694989+05:30	18	f	f
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, created_at, assigned_user_ids, assigned_team_ids) FROM stdin;
fdf1e35b-26b2-4172-b02c-62dba81ca7b5	514aa30b-955c-4391-830d-dc19b2a23dd4		bf18050c-1603-4d96-8f00-431f06f06444	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-09 13:53:26.978+05:30	\N		2026-07-09 13:53:26.995376+05:30	{29d70609-7cf2-43b4-8dbc-d68c03c69cba}	{5cad20a9-2f9a-4c8e-b1d4-012aea9f9cdb}
b594cf08-ca94-41b0-a133-5fc2b167c07b	514aa30b-955c-4391-830d-dc19b2a23dd4		705e484d-8d5c-4913-8069-3969c38d7304	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-09 13:53:48.434+05:30	\N		2026-07-09 13:53:48.496141+05:30	{4297a850-d9ed-493a-a23b-6bb75438bee6}	{0af43d0f-b8ea-40d1-9a75-010d3e8b0e9b}
2590bdc7-6b07-44a5-b571-71a91c9c485a	514aa30b-955c-4391-830d-dc19b2a23dd4		31bbbc88-fdf3-4871-a627-5137e551ca84	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-09 13:57:41.489+05:30	\N		2026-07-09 13:57:41.656156+05:30	{29d70609-7cf2-43b4-8dbc-d68c03c69cba}	{5cad20a9-2f9a-4c8e-b1d4-012aea9f9cdb}
2cf4a847-dba0-405c-8b14-bbbdd34d81f2	514aa30b-955c-4391-830d-dc19b2a23dd4		99fc400b-7212-4dcc-88e3-80cb38efdc48	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-09 14:02:22.774+05:30	\N		2026-07-09 14:02:22.77662+05:30	{4297a850-d9ed-493a-a23b-6bb75438bee6}	{0af43d0f-b8ea-40d1-9a75-010d3e8b0e9b}
ee964c87-8bca-4644-a887-4504286bb9ce	514aa30b-955c-4391-830d-dc19b2a23dd4		f13ac839-4827-44cd-a139-9df265966b19	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-09 14:02:38.58+05:30	\N		2026-07-09 14:02:38.583586+05:30	{4297a850-d9ed-493a-a23b-6bb75438bee6}	{0af43d0f-b8ea-40d1-9a75-010d3e8b0e9b}
4265a9e0-81ba-4347-8a2d-cc829cbfd3c4	8b8a65c0-6f3b-4458-bab6-706a51ffcbf2		3085bebc-2d7e-4cbd-8851-687face5c666	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-09 14:08:57.365+05:30	\N		2026-07-09 14:08:57.36785+05:30	{29d70609-7cf2-43b4-8dbc-d68c03c69cba}	{5cad20a9-2f9a-4c8e-b1d4-012aea9f9cdb}
e4479a46-9a3f-4ff6-990c-e062f6b3c6f6	a5947bcd-7f82-4bf3-9f2c-ccf240916e80		4e779b65-9c08-4c56-a161-15fb8971f0b4	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-10 11:29:07.885+05:30	\N		2026-07-10 11:29:07.913892+05:30	{5748cab7-4371-49eb-88f4-f103c39d63b8}	{01cc800a-4261-4f63-8e03-9d1566067e87}
04f51b03-fe58-45c1-b684-c40c174e4839	a5947bcd-7f82-4bf3-9f2c-ccf240916e80		1d1fcb81-b628-4c3f-ab41-2cd86a68741e	1	1	pending	\N		pending	b7da0036-d176-43f1-96da-694743dc435f	2026-07-10 11:31:03.877+05:30	\N		2026-07-10 11:31:03.878869+05:30	{5748cab7-4371-49eb-88f4-f103c39d63b8}	{01cc800a-4261-4f63-8e03-9d1566067e87}
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
b81ccd55-408d-4bc0-a792-c3db3943e61c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sarvesh Gupta	sarvesh.gupta@pranavconstructions.com	917457917773	Paid	t	User	Main Team	42 AURA, CITIZEN CHSL, GULNAR, VIVANTE, OM MANIKANTA, STELLAR CREST, VAIBHAV VISTA, SHINING STAR, KAVERI, RAJNIGANDHA CHSL, PCPL IVORY HEIGHTS, JAMUNA MAHAL, PEARL PALACE, FALCON CREST, NANDADEEP, SAMRAT, LAKSHMAN TOWER, YOU AND I, RAJESH MANDIR, NIRVANA SPRINGS		2026-07-07 14:41:58.402778+05:30
dff9cdbd-07d4-4c5c-be81-df9f6424aca8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Mayuresh Jadhav	mayuresh.jadhav@pranavconstructions.com	919769874571	Paid	t	User	Main Team, Phone Contact	AURORA, Training Project, SHINING STAR, ANKUR, MAYUR RESIDENCY, NIRMAL BHAVAN CHSL, JOE VILLE, 42 AURA, LAKSHMAN TOWER, FALCON CREST, KAVERI, OM MANIKANTA, SAMRAT, TIARA, PEARL PALACE, JAMUNA MAHAL, SPARSH, NEW SHALIMAR, NIRVANA, GALA APARTMENTS, GOLD COIN RESIDENCY, POPULAR TERRACE, STELLAR CREST, CITIZEN CHSL, PCPL IVORY HEIGHTS, VIVANTE, RAJNIGANDHA CHSL, RAJESH MANDIR, GULNAR, VAIBHAV VISTA, YOU AND I		2026-07-07 14:41:58.412705+05:30
8ac85ac0-36cb-44c4-b43b-82fe70e0acb9	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Vishal Tatte	vishal.tatte@pranavconstructions.com	919595530660	Paid	t	User	Main Team	Training Project, YOU AND I, VAIBHAV VISTA		2026-07-07 14:41:58.413487+05:30
e2ca85ac-1303-4efc-ad6f-7813e4a40070	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ishwar Kumavat	ishwar.kumavat@pranavconstructions.com	919619948392	Paid	t	User	Phone Contact, Main Team	JOE VILLE, RAJESH MANDIR, FALCON CREST, Training Project, KAVERI, NIRVANA SPRINGS		2026-07-07 14:41:58.414405+05:30
72fea337-6224-4718-a1af-14206b67ae92	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rakesh Jamjagal	rakesh.jamjagal@pranavconstructions.com	917977792586	Paid	t	User	Main Team	CITIZEN CHSL		2026-07-07 14:41:58.415058+05:30
c0e2bd04-b51a-4d0d-aff7-00620095c874	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Aniket T	aniket.tambe@pranavconstructions.com	919867172388	Paid	t	User	Main Team	OM MANIKANTA		2026-07-07 14:41:58.41575+05:30
1c83a5d6-37a0-49ff-ac03-8e1edb1bb6e0	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rohan Sharma	rohan.sharma@pranavconstructions.com	917710902893	Paid	t	User	Main Team	VAIBHAV VISTA		2026-07-07 14:41:58.416242+05:30
1128602f-5f41-4ac8-a076-8e2110219e39	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Super Account - Architects	samidhaprabhu1983@gmail.com	919619383736	Paid	t	User	Main Team	SHINING STAR, KAVERI, FALCON CREST, LAKSHMAN TOWER, JOE VILLE, NIRMAL BHAVAN CHSL, OM MANIKANTA, ANKUR, AURORA, VIVANTE, NANDADEEP, 42 AURA, STELLAR CREST, YOU AND I, VAIBHAV VISTA, RAJNIGANDHA CHSL, GULNAR, RAJESH MANDIR, NIRVANA SPRINGS, PCPL IVORY HEIGHTS, CITIZEN CHSL, JAMUNA MAHAL, SAMRAT, PEARL PALACE		2026-07-07 14:41:58.41711+05:30
f29b9161-6735-4d00-9f64-3eb41cb5c678	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rajendra Jadhav	rajendra.jadhav@pranavconstructions.com	919833719862	Paid	t	User	Main Team	JAMUNA MAHAL, VIVANTE, GULNAR, STELLAR CREST, CITIZEN CHSL, SHINING STAR, PEARL PALACE, SAMRAT, 42 AURA		2026-07-07 14:41:58.41765+05:30
b1f606a0-c51d-4c15-94b9-7b6e3af49886	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rajesh Velonde	rajesh.velonde@pranavconstructions.com	919819873160	Paid	t	User	Main Team	NIRVANA SPRINGS		2026-07-07 14:41:58.418144+05:30
63c0b6b3-769d-4dcc-ab1c-120dbbe0acb2	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Harshad Monde	harshad.monde@pranavconstructions.com	918976629588	Paid	t	User	Main Team	YOU AND I		2026-07-07 14:41:58.418589+05:30
118e5ceb-0562-4a25-8494-520ea4575904	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sandip Tikute	sandip.tikute@pranavconstructions.com	919146810908	Paid	t	User	Main Team	VIVANTE		2026-07-07 14:41:58.419202+05:30
74896c54-7cae-46ae-ae80-e749bbfb46e2	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sanatan Bahera	sanatan.bahera@pranavconstructions.com	917506426429	Paid	t	User	Main Team	Training Project, CITIZEN CHSL		2026-07-07 14:41:58.419669+05:30
c49f27b7-20cf-4a77-a4a4-4dc83c601e8a	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Romit Patel	romit.patel@pranavconstructions.com	918879851812	Paid	t	User	Phone Contact, Main Team	Training Project, RAJESH MANDIR		2026-07-07 14:41:58.420136+05:30
c7d80378-4e91-4ee3-bab9-d17901008f42	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	SantoshKumar Pandey	santoshkumar.pandey@pranavconstructions.com	917021651323	Paid	t	User	Main Team	42 AURA		2026-07-07 14:41:58.420571+05:30
e53b9958-92a2-4040-b0f9-8004078ad6d4	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Pranay More	pranay.more@pranavconstructions.com	919619140219	Paid	t	User	Main Team	NIRVANA SPRINGS		2026-07-07 14:41:58.421052+05:30
f6142141-f6d3-4e19-aecd-1d1ddc498fcb	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Raj Ram Gole	raj.gole@pranavconstructions.com	919321838324	Complimentary	t	User	Main Team			2026-07-07 14:41:58.421527+05:30
c0beca56-f246-426d-9559-a2ab23b253e1	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Pravin Bandabe	pravin.bandabe@pranavconstructions.com	918369455619	Paid	t	User	Main Team	GULNAR		2026-07-07 14:41:58.42197+05:30
cd5a9f8a-d40f-4e8f-99ee-19c0685b4e56	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rampreet prajapati	rampreet.prajapati@pranavconstructions.com	919769401093	Paid	t	User	Main Team	SAMRAT, Training Project		2026-07-07 14:41:58.422432+05:30
cfc9f0dd-ae83-4e99-afd3-a6795cac34f5	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Pallavi Vichare	pallavi.vichare@pranavconstructions.com	917028862340	Paid	t	User	Main Team	PCPL IVORY HEIGHTS		2026-07-07 14:41:58.422954+05:30
2b9f9525-abfa-4a78-9380-c6c70d27bb5a	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ruttuja Mahapadi	ruttuja.mahapadi@pranavconstructions.com	919769503488	Paid	t	User	Main Team	JOE VILLE		2026-07-07 14:41:58.423493+05:30
9b071bea-ff42-48f4-980e-7ed092725a4c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Vikesh Anabhavane	vikesh.anabhavane@pranavconstructions.com	919223556315	Paid	t	User	Tiara Team, Main Team	PEARL PALACE, TIARA		2026-07-07 14:41:58.423934+05:30
b09458d9-3df0-4a8c-81ec-55b722578f8f	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Chandan Singh	chandan.singh@pranavconstructions.com	919033464146	Paid	t	User	Main Team	42 AURA		2026-07-07 14:41:58.424377+05:30
d8b4e35c-a6de-4147-a119-9433e6465ff5	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Manoj Desai	manoj.desai@pranavconstructions.com	917038344545	Paid	t	User	Main Team	VIVANTE		2026-07-07 14:41:58.424937+05:30
c9ec410b-6fb6-4967-bdb7-61f8a88ed185	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sandeep Kalambe	sandeep.kalambe@pranavconstructions.com	918652879534	Paid	t	User	Main Team	PCPL IVORY HEIGHTS		2026-07-07 14:41:58.425381+05:30
3f4249d4-a2bd-4019-ba04-76f3da1c44ce	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sujit Bandiwadekar	sujit.bandiwadekar@pranavconstructions.com	918097868255	Paid	t	User	Main Team	VAIBHAV VISTA		2026-07-07 14:41:58.425815+05:30
cfa1dce7-3236-47da-a668-181d6ba76988	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shashikant Shinde	shashikant.shinde@pranavconstructions.com	919833329223	Complimentary	t	User	Main Team			2026-07-07 14:41:58.42626+05:30
fce317a2-14a0-4bc1-b19b-94b7b99ffe9c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Harsh Dave	siddhi.enterprises098@gmail.com	919820267712	Complimentary	t	User	Prime Structures	STELLAR CREST		2026-07-07 14:41:58.426683+05:30
d4556a27-5208-4ab8-879b-207fe89a9c72	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Saurav Salukhe	saurav.salunkhe@pranavconstructions.com		Paid	t	User	Main Team	KAVERI, ANKUR, Training Project		2026-07-07 14:41:58.427119+05:30
171b06b2-fe31-4f36-8b1a-ae6e0c4b6b07	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sumankumar Mandal	suman.mandal@pranavconstructions.com		Paid	t	User	Main Team	Training Project, 42 AURA, STELLAR CREST, MAYUR RESIDENCY, AURORA, LAKSHMAN TOWER		2026-07-07 14:41:58.427561+05:30
e4775146-a502-4be6-8306-e75939c9c967	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shaileshkumar Vishwakarma	shaileshkumar.vishwakarma@pranavconstructions.com	918828345901	Paid	t	User	Main Team	NANDADEEP, FALCON CREST		2026-07-07 14:41:58.427987+05:30
9b950161-d18b-4a7e-9fa9-1d3fa4440b55	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Yogesh Tiwari	yogesh.tiwari@pranavconstructions.com	919172013962	Paid	t	User	New Shalimar Team, Main Team	FALCON CREST		2026-07-07 14:41:58.428445+05:30
6ceef84e-f519-470b-98f2-5b66243c614d	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Siddhesh Bagwe	siddhesh.bagwe@pranavconstructions.com	919004671715	Paid	t	User	Main Team	PCPL IVORY HEIGHTS, NIRMAL BHAVAN CHSL, GULNAR, OM MANIKANTA, VIVANTE		2026-07-07 14:41:58.42891+05:30
fa090974-fcd0-4a1f-91be-b42a78f4d781	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Mithila Sawant	mithila.sawant@pranavconstructions.com	919833356396	Paid	t	User	Main Team	NANDADEEP		2026-07-07 14:41:58.429355+05:30
413ede61-6591-4954-9d0e-99dc0dc37439	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Vipul J. Patel	vjpatel76@yahoo.co.in	919819525422	Complimentary	t	User	Vipul J. Patel	OM MANIKANTA		2026-07-07 14:41:58.429776+05:30
8efdb2a3-83fa-4c3f-a4f6-2cb196d126f7	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Madhu Kamath	madhu.kamath@pranavconstructions.com	917208610370	Paid	t	User	Main Team	NIRMAL BHAVAN CHSL		2026-07-07 14:41:58.430612+05:30
fb166d51-8428-442e-9919-7c79def2c149	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Deepesh Dhavan	deepesh.dhavan@pranavconstructions.com	919136033377	Paid	t	User	Main Team	MAYUR RESIDENCY, AURORA, Training Project, SPARSH, FALCON CREST, GALA APARTMENTS, TIARA, JAMUNA MAHAL, ANKUR, KAVERI, SAMRAT, RAJESH MANDIR, VAIBHAV VISTA, GOLD COIN RESIDENCY, LAKSHMAN TOWER, NEW SHALIMAR, NIRVANA, OM MANIKANTA, PEARL PALACE, POPULAR TERRACE, SHINING STAR, YOU AND I		2026-07-07 14:41:58.431013+05:30
2340d5b2-156c-4d15-8304-8b4c60aa27b6	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Samidha P	samidha.p@pranavconstructions.com	919820388448	Complimentary	t	User	Main Team	AURORA, LAKSHMAN TOWER, SHINING STAR, JOE VILLE, VAIBHAV VISTA, TIARA, MAYUR RESIDENCY, JAMUNA MAHAL, SPARSH, PEARL PALACE, SAMRAT, OM MANIKANTA, KAVERI, FALCON CREST, ANKUR, NEW SHALIMAR, NIRVANA, GOLD COIN RESIDENCY, POPULAR TERRACE, GALA APARTMENTS, 42 AURA, CITIZEN CHSL, VIVANTE, RAJESH MANDIR, YOU AND I		2026-07-07 14:41:58.431435+05:30
074bdee3-6d99-4536-ace5-688bb6c46f56	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	digiQC Support	support+pcl@digiqc.com	915588772212	Paid	t	System Admin	Main Team	AURORA, FALCON CREST, ANKUR, Training Project, RAJESH MANDIR, VAIBHAV VISTA		2026-07-07 14:41:58.43374+05:30
8c570e31-9e87-473d-90d3-dd73e5f85151	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Suneet Desai	suneet.desai@pranavconstructions.com		Paid	t	User	Main Team	NEW SHALIMAR, Training Project, ANKUR, JOE VILLE, MAYUR RESIDENCY, AURORA, FALCON CREST, LAKSHMAN TOWER, KAVERI, OM MANIKANTA, SHINING STAR, SAMRAT, TIARA, PEARL PALACE, JAMUNA MAHAL, SPARSH, NIRVANA, GALA APARTMENTS, GOLD COIN RESIDENCY, POPULAR TERRACE, 42 AURA, CITIZEN CHSL, VIVANTE, RAJESH MANDIR, VAIBHAV VISTA, YOU AND I		2026-07-07 14:41:58.434221+05:30
80b20b31-b1a6-4c4d-b54a-636ac541684c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Pankti Mehta	pankti.mehta@pranavconstructions.com	917303844757	Paid	t	System Admin	Gold Coin Residency Team, Main Team	TIARA, GOLD COIN RESIDENCY, SAMRAT, NEW SHALIMAR, GALA APARTMENTS, SHINING STAR, POPULAR TERRACE, MAYUR RESIDENCY, NIRVANA, SPARSH, JAMUNA MAHAL, PEARL PALACE, OM MANIKANTA, KAVERI, LAKSHMAN TOWER, ANKUR, AURORA, CITIZEN CHSL, FALCON CREST, JOE VILLE, NIRMAL BHAVAN CHSL, Training Project, 42 AURA, STELLAR CREST, PCPL IVORY HEIGHTS, RAJNIGANDHA CHSL, NANDADEEP, NIRVANA SPRINGS, VIVANTE, RAJESH MANDIR, GULNAR, VAIBHAV VISTA, YOU AND I		2026-07-07 14:41:58.434579+05:30
e8369a31-cb34-474e-8f4b-fa76570005cc	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Mangesh Shigwan	mangesh.s@pranavconstructions.com	919766649072	Paid	t	User	Main Team	NIRVANA SPRINGS, Training Project, FALCON CREST, CITIZEN CHSL		2026-07-07 14:41:58.434863+05:30
7c0d51bf-c922-46fa-9111-44767fc43664	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Jay Sagar	jay.sagar@pranavconstructions.com	919029185047	Paid	t	User	Main Team	NANDADEEP, Training Project, SHINING STAR, OM MANIKANTA, KAVERI, POPULAR TERRACE		2026-07-07 14:41:58.435138+05:30
bc4c30e8-6a13-498a-bfd6-6c25f58c3f45	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ashwini Vetekar	ashwini.vetekar@pranavconstructions.com	919819892614	Paid	t	User	Main Team	42 AURA, RAJNIGANDHA CHSL, Training Project, KAVERI		2026-07-07 14:41:58.435416+05:30
130393dd-3bb8-46ae-abb8-3eff80787549	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Manali Asawale	manali.asawale@pranavconstructions.com	919623773077	Paid	t	User	Main Team	Training Project, GOLD COIN RESIDENCY, JAMUNA MAHAL, SPARSH, NIRMAL BHAVAN CHSL		2026-07-07 14:41:58.435702+05:30
3e3fa0f8-da1d-4dda-a813-6feb21d610e2	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Vishal Kadam	vishal.kadam@pranavconstructions.com	919967187333	Paid	t	User	Phone Contact, Main Team	CITIZEN CHSL, 42 AURA, VIVANTE, STELLAR CREST, NANDADEEP, RAJNIGANDHA CHSL, PCPL IVORY HEIGHTS, GULNAR, JAMUNA MAHAL, ANKUR, NIRVANA SPRINGS, Training Project, OM MANIKANTA, KAVERI, SAMRAT, FALCON CREST, LAKSHMAN TOWER, PEARL PALACE, AURORA, SHINING STAR, RAJESH MANDIR, VAIBHAV VISTA, YOU AND I		2026-07-07 14:41:58.435985+05:30
14d834dd-7e13-4129-87f7-d89b9aa2b87e	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sunil Dubey	sunil.dubey@pranavconstructions.com	919766704423	Paid	t	User	Main Team	NANDADEEP		2026-07-07 14:41:58.436272+05:30
cf05114a-be28-49d4-a689-ce75715c13a5	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Utkarsha Bhujbal	utkarsha.bhujbal@pranavconstructions.com	917208608750	Paid	t	User	Main Team	STELLAR CREST, VIVANTE, LAKSHMAN TOWER, Training Project		2026-07-07 14:41:58.43656+05:30
d78c8a56-d8a9-4d39-a312-328b09b32a8c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Abeer Babrekar	abeer.babrekar@pranavconstructions.com	917709867383	Paid	t	User	Main Team	YOU AND I		2026-07-07 14:41:58.436847+05:30
223ba82c-572f-4d64-9b29-e668be2e75fc	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Komal Lokhande	komal.lokhande@pranavconstructions.com	919930770415	Paid	t	User	Main Team	42 AURA		2026-07-07 14:41:58.437115+05:30
ed926686-0f00-4e11-95ee-01c0cdad4960	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sneha Agarwal	sneha.agarwal@pranavconstructions.com		Paid	t	User	Main Team	GULNAR, PCPL IVORY HEIGHTS, STELLAR CREST, VIVANTE, Training Project, AURORA, SAMRAT, LAKSHMAN TOWER, GALA APARTMENTS		2026-07-07 14:41:58.437395+05:30
f00ad7cf-60a4-4cb0-ae8a-3c46cfa95b88	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Digvijay Suthar	digvijay.suthar@pranavconstructions.com		Paid	t	User	Main Team	AURORA, Training Project, GULNAR		2026-07-07 14:41:58.437657+05:30
9ceca6dd-ee6b-4893-90a5-2a6e821cb32b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Gangamohan Amarvaj	ganga.amarvaj@pranavconstructions.com		Paid	t	User	Main Team	LAKSHMAN TOWER, RAJESH MANDIR, FALCON CREST, ANKUR, KAVERI, AURORA, JAMUNA MAHAL, OM MANIKANTA, PEARL PALACE, SHINING STAR, SAMRAT, CITIZEN CHSL, GULNAR, VAIBHAV VISTA		2026-07-07 14:41:58.437942+05:30
051882ed-46b7-412c-bcdf-1cb1e1abeb88	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	IT Support	it@pranavconstructions.com	918850138833	Paid	t	System Admin	Phone Contact, Main Team	JAMUNA MAHAL, AURORA, Training Project, SHINING STAR, SAMRAT, PEARL PALACE, 42 AURA, TIARA, VAIBHAV VISTA, RAJESH MANDIR, ANKUR, KAVERI, OM MANIKANTA, MAYUR RESIDENCY, FALCON CREST, LAKSHMAN TOWER		2026-07-07 14:41:58.438207+05:30
a5c4489c-e6a4-4e76-bfc5-4a0fa7a4ae44	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rajesh Patel	rajesh.patel@pranavconstructions.com	919833137844	Paid	t	User	Main Team	LAKSHMAN TOWER		2026-07-07 14:41:58.438463+05:30
9784b86e-ac94-40f9-8879-cea2af111f71	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Nilesh Khaire	nilesh.khaire@pranavconstructions.com	919967616239	Paid	t	User	Main Team	NIRMAL BHAVAN CHSL, PCPL IVORY HEIGHTS		2026-07-07 14:41:58.438725+05:30
d15e7cd3-f95f-4832-96ba-337b005d43b5	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Michael Mascarenhas	michael.m@pranavconstructions.com	919967322788	Paid	t	User	Tiara Team, Main Team	ANKUR, Training Project, FALCON CREST, KAVERI, OM MANIKANTA, GOLD COIN RESIDENCY, RAJESH MANDIR, TIARA, JOE VILLE, NANDADEEP, NIRVANA SPRINGS		2026-07-07 14:41:58.438996+05:30
ae5e1810-95c4-4d65-a225-2af1396729d4	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Dhruvi Shah	dhruvi.shah@pranavconstructions.com		Paid	t	User	Main Team	ANKUR, Training Project		2026-07-07 14:41:58.439265+05:30
02cd67b2-d6af-4acd-ace7-abd5a6b90977	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ankita Jadhav	ankita.jadhav@pranavconstructions.com	918779295008	Paid	t	User	Main Team	JAMUNA MAHAL, SHINING STAR, ANKUR, NIRMAL BHAVAN CHSL, JOE VILLE, Training Project, MAYUR RESIDENCY, AURORA, LAKSHMAN TOWER, FALCON CREST, KAVERI, OM MANIKANTA, SAMRAT, PEARL PALACE, SPARSH, NEW SHALIMAR, NIRVANA, GOLD COIN RESIDENCY, POPULAR TERRACE, GALA APARTMENTS, 42 AURA, TIARA, STELLAR CREST, CITIZEN CHSL, PCPL IVORY HEIGHTS, RAJNIGANDHA CHSL, VIVANTE, NANDADEEP, RAJESH MANDIR, NIRVANA SPRINGS, VAIBHAV VISTA, YOU AND I		2026-07-07 14:41:58.439505+05:30
8ef75aa3-5c4f-4593-bb78-e155198d415d	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Disha Sanghvi	disha.sanghvi@pranavconstructions.com	919029597354	Paid	t	User	Main Team	JAMUNA MAHAL, ANKUR, Training Project, MAYUR RESIDENCY, PEARL PALACE		2026-07-07 14:41:58.439773+05:30
3fac5130-47db-41b7-8278-945c2c2a2efd	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Manoj Tripathi	manoj.tripathi@pranavconstructions.com	919322051421	Paid	t	User	Main Team	Training Project, MAYUR RESIDENCY, SPARSH, NIRVANA, NEW SHALIMAR, GOLD COIN RESIDENCY, POPULAR TERRACE, GALA APARTMENTS, TIARA, 42 AURA, AURORA, YOU AND I		2026-07-07 14:41:58.440565+05:30
ee0b302d-1e11-4227-b9c7-42832f22d1c7	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Tejal Zagade	tejal.zagade@pranavconstructions.com	919004195315	Paid	t	User	Main Team	RAJESH MANDIR, YOU AND I, JOE VILLE, SHINING STAR		2026-07-07 14:41:58.440832+05:30
d1dc7fac-7703-4657-a2e6-70280dc9a98c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sujit More	sujit.more@pranavconstructions.com	918879815655	Paid	t	User	Main Team	SHINING STAR		2026-07-07 14:41:58.441084+05:30
97e667de-99c3-48ee-83de-fa5830fd6701	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Abhishek Yadav	abhishek.yadav@pranavconstructions.com	919763494803	Paid	t	User	Main Team	JAMUNA MAHAL		2026-07-07 14:41:58.441347+05:30
6a53391c-cf7b-448d-a0d1-58768b1528be	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Umesh Singh	umesh.singh@pranavconstructions.com	917045341218	Complimentary	f	User	Main Team			2026-07-07 14:41:58.44169+05:30
169cf4cb-9703-4024-8068-b3770d9905a6	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sachin Thekkath	sachin.t@pranavconstructions.com	918655559195	Complimentary	f	User	Main Team			2026-07-07 14:41:58.442089+05:30
6c133277-2014-4225-8b6c-05f61d1007a3	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sumankumar Mandal	suman.mandal@pranavconstructions.com	9930408456	Complimentary	f	User	Mayur Team, Main Team	MAYUR RESIDENCY		2026-07-07 14:41:58.442381+05:30
54b781e7-dc3b-421c-aab1-9e4125aee45b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Prashant Prasad	prashant.prasad@pranavconstructions.com	919767497287	Complimentary	f	User	Main Team			2026-07-07 14:41:58.442758+05:30
cabb7bf3-c8ee-48b2-b5c1-ffbe2acaaf90	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ashish Yadav	ashish.yadav@pranavconstructions.com	8108906274	Complimentary	f	User	Main Team			2026-07-07 14:41:58.443303+05:30
e5db5c3a-1d68-4050-870a-c8ec6c172267	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shreeraj Mahadik	shreeraj.mahadik@pranavconstructions.com	919673122958	Complimentary	f	User	Gala Apartment Team, Phone Contact, Main Team	SAMRAT		2026-07-07 14:41:58.443656+05:30
f5649adc-aa27-48bb-b247-f34e246f61dd	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rahul Rao	rahul.rao@pranavconstructions.com	918652678709	Complimentary	f	User	Phone Contact, Main Team	Training Project, LAKSHMAN TOWER		2026-07-07 14:41:58.443993+05:30
81e8eca0-1b78-4895-8bc5-f7360d1b923c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Paresh Pangerkar	paresh.pangerkar@pranavconstructions.com	919892174401	Complimentary	f	User	Main Team			2026-07-07 14:41:58.444324+05:30
0294aaf9-791e-4de9-84c7-34b2963ce251	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Riteshkumar Kanojiya	ritesh.kanojiya@pranavconstructions.com	919768713455	Complimentary	f	User	Main Team			2026-07-07 14:41:58.444649+05:30
bd5e9046-7773-4136-93c9-edef7c198cf9	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rahul Yadav	rahul.yadav@pranavconstructions.com	917307237844	Complimentary	f	User	Main Team			2026-07-07 14:41:58.44499+05:30
07dc387d-7664-42da-bf40-6ab6b2570253	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Yogesh Mishra	yogesh.mishra@pranavconstructions.com	917977345242	Complimentary	f	User	Main Team			2026-07-07 14:41:58.44533+05:30
d08defc7-02e9-41f7-813e-0005e012326c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sagar Chauhan	sagar.chavan@pranavconstructions.com	7021485175	Complimentary	f	User	Main Team			2026-07-07 14:41:58.44567+05:30
dc9a69f7-e9ad-4e13-8f25-0cda7a075d5b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Kalidas Solanki	kalidas.solanki@pranavconstructions.com	7208833922	Complimentary	f	User	Main Team			2026-07-07 14:41:58.44601+05:30
aa33c30f-3b35-4f96-a3ab-caa3817de336	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Puja Malhotra	puja.malhotra@pranavconstructions.com	919967570883	Complimentary	f	User	Main Team			2026-07-07 14:41:58.446356+05:30
083257ad-d43e-4c70-8c0f-29bc2ff502bb	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shashank Mansing Sagare	shashank.sagare@pranavconstructions.com	918425817775	Complimentary	f	User	Main Team			2026-07-07 14:41:58.446717+05:30
781b7e04-bb87-4f4e-a8d9-24a6f61282df	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Pranay Bhosale	pranay.bhosle@pranavconstructions.com	7977212668	Complimentary	f	User	Main Team			2026-07-07 14:41:58.447055+05:30
3eb23653-60c3-44ec-a1af-85a71c6eb496	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Griselda Furtado	griselda.furtado@pranavconstructions.com	9820884693	Complimentary	f	User	Main Team			2026-07-07 14:41:58.447389+05:30
5748cab7-4371-49eb-88f4-f103c39d63b8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Santosh Bandal	santosh.bandal@pranavconstructions.com	9892651705	Complimentary	f	User	Sparsh Team, Phone Contact, Main Team	SAMRAT, SPARSH		2026-07-07 14:41:58.447722+05:30
f5939ad9-fb6a-4205-9a9a-b3f79ca558b8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Disha Sanghavi	disha.sanghavi@pranavconstructions.com		Complimentary	f	User	Main Team			2026-07-07 14:41:58.448062+05:30
fc989f8c-8501-4561-987e-55c4826b8366	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ganesh Pisal	ganesh.pisal@pranavconstructions.com	9082538076	Complimentary	f	User	Main Team			2026-07-07 14:41:58.448436+05:30
349ff5ed-68b2-491d-acbb-298b02e1122b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Jatin Kamble	jatin.kamble@pranavconstructions.com		Complimentary	f	User	Main Team			2026-07-07 14:41:58.448776+05:30
f78dd756-6efe-4def-96ed-764be865b1c6	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Samidha P.	samidha.p@pranavconsructions.com		Complimentary	f	User	Main Team			2026-07-07 14:41:58.449104+05:30
d2064142-0c13-49b2-bd4d-9c19104a989d	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Chetan Kamble	chetan.kamble@pranavconstructions.com	919821385636	Complimentary	f	User	Main Team			2026-07-07 14:41:58.449455+05:30
6d20b3cc-809c-401f-8af9-869804f20c86	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Magesh M	magesh.m@pranavconstructions.com	919884010657	Complimentary	f	User	Main Team			2026-07-07 14:41:58.449809+05:30
53d07646-f02e-4626-9270-1b8e039091c0	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Niraj Singh	niraj.singh@pranavconstructions.com	917977260920	Complimentary	f	User	Main Team			2026-07-07 14:41:58.450143+05:30
d898fb2e-c234-4534-b2a0-658ac7a21d17	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Kisan Kshirsagar	kisan.kshirsagar@pranavconstructions.com	917977304258	Complimentary	f	User	Phone Contact, Main Team	AURORA		2026-07-07 14:41:58.45046+05:30
55654f91-d65b-435e-9e87-d3edc83aa000	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sandip Gaikwad	sandip.gaikwad@pranavconstructions.com		Complimentary	f	User	Main Team			2026-07-07 14:41:58.450749+05:30
cc589ecc-a45d-4ba8-997f-066bcf773c09	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Aniket T	et@pranavconstructions.com	9110020000000	Complimentary	f	User	Main Team			2026-07-07 14:41:58.451042+05:30
31c84679-188f-41ca-9d22-bc5e8a99eb37	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Preyas Panchal	preyas.panchal@pranavconstructions.com	919619611715	Complimentary	f	User	Main Team			2026-07-07 14:41:58.45134+05:30
f65b7d80-13a4-4ef3-9ff7-a08b1bbfbd33	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	M Magesh	m.magesh@pranavconstructions.com	919884010659	Complimentary	f	User	Main Team			2026-07-07 14:41:58.452002+05:30
240eaf20-1ca0-4ac8-aea3-92d7e04106df	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Jitendra Pandey	jitendra.pande@pranavconstructions.com	919029347511	Complimentary	f	User	Main Team			2026-07-07 14:41:58.452288+05:30
d468e95c-1f4b-42fe-88dc-f5becae6a005	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Santosh More	santosh.more@pranavconstructions.com	919967179908	Complimentary	f	User	Phone Contact, Main Team	JAMUNA MAHAL		2026-07-07 14:41:58.452581+05:30
1f5ac105-bb64-4dff-89b7-7640a2a09c03	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Pradeep Subhekar	pradeep.subhkar@pranavconstructions.com	918369247311	Complimentary	f	User	Phone Contact, Main Team	Training Project		2026-07-07 14:41:58.452843+05:30
24811588-68ef-4fe4-ab61-d49852a4f9c8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sandip Kalambe	sandip.kalambe@pranavconstructions.com	918652879535	Complimentary	f	User	Main Team			2026-07-07 14:41:58.453141+05:30
2d0adc12-c5a7-449b-9cfe-b42c2a2ceb24	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rahul Dosad	rahul.dosad@pranavconstructions.com	918898633317	Complimentary	f	User	Main Team			2026-07-07 14:41:58.453429+05:30
4297a850-d9ed-493a-a23b-6bb75438bee6	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shubham123	hdnvkdfn@gmail.com	9999999999	Paid	t		Shubham			2026-07-08 11:23:47.461773+05:30
29d70609-7cf2-43b4-8dbc-d68c03c69cba	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shubham D	sasasa@gmail.com	9999999999	Paid	t		Shubham2			2026-07-09 10:47:32.73222+05:30
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.project_members (id, project_id, user_id, role, added_at) FROM stdin;
b2d57324-bc96-482f-8d10-b3ecf0b78828	514aa30b-955c-4391-830d-dc19b2a23dd4	29d70609-7cf2-43b4-8dbc-d68c03c69cba	admin	2026-07-09 14:01:56.822666+05:30
096fedb0-e43b-43c2-afe6-cde20b269ee1	514aa30b-955c-4391-830d-dc19b2a23dd4	4297a850-d9ed-493a-a23b-6bb75438bee6	admin	2026-07-09 14:01:56.831444+05:30
e6c2644d-0088-4c74-af76-9d76b844dec5	8b8a65c0-6f3b-4458-bab6-706a51ffcbf2	29d70609-7cf2-43b4-8dbc-d68c03c69cba	admin	2026-07-09 14:08:44.334071+05:30
5c4147c9-5e3e-431c-9af9-c4b2a86cf342	a5947bcd-7f82-4bf3-9f2c-ccf240916e80	5748cab7-4371-49eb-88f4-f103c39d63b8	inspector	2026-07-10 11:28:51.925111+05:30
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.project_teams (id, project_id, team_id, added_at, assigned_checklist, assigned_user) FROM stdin;
2a8c282a-a9f8-4c08-8f18-0a84450f4c0b	514aa30b-955c-4391-830d-dc19b2a23dd4	5cad20a9-2f9a-4c8e-b1d4-012aea9f9cdb	2026-07-09 14:01:56.862608+05:30		
41b5c45a-d1bd-4dff-8ce2-1b88a8d38d9b	514aa30b-955c-4391-830d-dc19b2a23dd4	0af43d0f-b8ea-40d1-9a75-010d3e8b0e9b	2026-07-09 14:01:56.871117+05:30	Arch - Door Framing	Shubham123
a017afee-9c2d-4ede-82f6-18d2c30ce817	8b8a65c0-6f3b-4458-bab6-706a51ffcbf2	5cad20a9-2f9a-4c8e-b1d4-012aea9f9cdb	2026-07-09 14:08:44.375767+05:30	Arch - Centreline	Shubham D
a0ee9e87-b9e5-4e0a-a3df-25a234cd62be	a5947bcd-7f82-4bf3-9f2c-ccf240916e80	01cc800a-4261-4f63-8e03-9d1566067e87	2026-07-10 11:28:52.102866+05:30	Execution - Foundation Pile	Santosh Bandal
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
af4ea901-0707-4bba-b7ae-998e5db68766	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Block-A Foundation	BLK-A-FND-001	Inspect all RCC work per IS:456	Civil structural	https://images.pexels.com/photos/1216589/pexels-photo-1216589.jpeg?auto=compress&w=800	active	2026-06-19 15:43:11.730724+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
1aa76c85-fa87-4600-91d0-b883d499a4ac	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	MEP Installation Ph1	MEP-PH1-002	Verify electrical & plumbing routes	MEP services	https://images.pexels.com/photos/3862379/pexels-photo-3862379.jpeg?auto=compress&w=800	active	2026-06-19 15:43:11.730724+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
d94808bd-0c11-4a99-9ea3-4d00d5d1d366	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Facade Cladding QC	FAC-CLD-003	Check joint tolerances & waterproofing	Architectural finish	https://images.pexels.com/photos/323705/pexels-photo-323705.jpeg?auto=compress&w=800	completed	2026-06-19 15:43:11.730724+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
f5060fd9-1226-436f-9b26-8ea27e598890	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rooftop Waterproofing	RTF-WP-004	Flood test all terrace zones	Waterproofing specialist	https://images.pexels.com/photos/2219024/pexels-photo-2219024.jpeg?auto=compress&w=800	active	2026-06-19 15:43:11.730724+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
af869344-cdb0-4fb9-8042-ff85222e6fe2	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	HVAC Commissioning	HVAC-COM-005	Balance airflow per design specs	HVAC engineer	https://images.pexels.com/photos/442150/pexels-photo-442150.jpeg?auto=compress&w=800	on_hold	2026-06-19 15:43:11.730724+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
8b8a65c0-6f3b-4458-bab6-706a51ffcbf2	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	ABC	ABC-A-001	nsdifsfn	BADBSD	https://images.pexels.com/photos/1216589/...	active	2026-06-24 15:34:49.884474+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
514aa30b-955c-4391-830d-dc19b2a23dd4	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	abc 		kjdnfvkjndfv			active	2026-07-03 13:42:13.280063+05:30	ab	snvkjdfnvkdf	kjdnfvkjndfv	b7da0036-d176-43f1-96da-694743dc435f	100	Asia/Calcutta	\N	\N		t	f	f	b7da0036-d176-43f1-96da-694743dc435f	2026-07-03 13:42:13.280063+05:30
a5947bcd-7f82-4bf3-9f2c-ccf240916e80	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	XYZ	XYZ-A-001	fnseiuffh	dnsjkifbhehi	https://images.pexels.com/photos/1216589/...	active	2026-06-24 15:34:49.897614+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	b7da0036-d176-43f1-96da-694743dc435f	2026-07-10 11:31:03.890706+05:30
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
4f9d9a94-c78f-4291-a2c1-f2acd6f7e50c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Admin User	admin@digiqc.com	+91-9876543210	{admin}	2026-06-24 15:27:02.150835+05:30
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_city_hospital; Owner: -
--

COPY org_city_hospital.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
fe78bb3e-9d06-4dd6-9ef5-7108396687ac	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Main Team	default			2026-07-07 12:44:32.539059+05:30	GULNAR, VAIBHAV VISTA, YOU AND I, NIRMAL BHAVAN CHSL, STELLAR CREST, RAJNIGANDHA CHSL, PCPL IVORY HEIGHTS, NIRVANA SPRINGS, NANDADEEP, 42 AURA, RAJESH MANDIR, Training Project, POPULAR TERRACE, LAKSHMAN TOWER, KAVERI, PEARL PALACE, OM MANIKANTA, ANKUR, TIARA, MAYUR RESIDENCY, CITIZEN CHSL, GOLD COIN RESIDENCY, SHINING STAR, NIRVANA, GALA APARTMENTS, AURORA, SPARSH, NEW SHALIMAR, JAMUNA MAHAL, FALCON CREST, SAMRAT, JOE VILLE, VIVANTE	
a4bc42db-8c34-40ba-9ead-e081f5a3e8d8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Vipul J. Patel	contractor			2026-07-07 12:44:32.541975+05:30	OM MANIKANTA	
91525db5-c408-43a4-9cf2-21deb743f50b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Vardhman Infra	contractor			2026-07-07 12:44:32.542426+05:30	OM MANIKANTA	
e431c2f5-f361-43a2-a8cd-f1b0d603ea09	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	P G Constructions	contractor			2026-07-07 12:44:32.543266+05:30	KAVERI, SHINING STAR, ANKUR	
6d05e221-8fc7-4c7e-82cb-0e8d0ae831b9	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Khodiyar Enterprises	contractor			2026-07-07 12:44:32.543932+05:30	SHINING STAR	
65b96a32-0a57-405b-a3cc-f1337d625376	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Uttam Infra	contractor			2026-07-07 12:44:32.544447+05:30	VAIBHAV VISTA, YOU AND I	
2c7420d0-e495-4fb5-b856-73d8cb4e689f	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	test	contractor			2026-07-07 12:44:32.545613+05:30		
6c79ab69-df2d-4d44-956f-1cee50bee5a6	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	SK Civil And Construction LLP	contractor			2026-07-07 12:44:32.546346+05:30	SAMRAT	
6b2ee400-a659-47be-9493-67f1012a8d28	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Skyline Construction	contractor			2026-07-07 12:44:32.547562+05:30	RAJESH MANDIR	
d054c66a-bb53-4f6e-bbc7-73e16c28607c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Parshwa Constructions	contractor			2026-07-07 12:44:32.548023+05:30	CITIZEN CHSL	
6c717ab0-65cd-4ebe-aa31-3a9eb749f106	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Leela Infra	contractor			2026-07-07 12:44:32.548508+05:30	KAVERI	
42fe8419-ae58-406c-8029-387ae9e3bd02	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Walia Electrical	contractor			2026-07-07 12:44:32.548948+05:30	LAKSHMAN TOWER	
ccd49971-345b-4f86-8d58-a4661ccd82cf	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	National Decor	contractor			2026-07-07 12:44:32.549371+05:30	SHINING STAR, PEARL PALACE, SAMRAT	
317d30e6-79a3-4cb4-8eb3-67c14b0977fa	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Gala Apartment Team	others			2026-07-07 12:44:32.549815+05:30		
7b03c1fb-c16b-4312-8e53-8bc826c31810	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Popular Terrace Team	others			2026-07-07 12:44:32.550341+05:30	POPULAR TERRACE	
43219d67-ddd7-40b5-948c-3bde8d7a1790	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Gold Coin Residency Team	others			2026-07-07 12:44:32.550799+05:30	GOLD COIN RESIDENCY	
c9690782-80cc-46bf-a420-7730e34967ab	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Nirvana Team	others			2026-07-07 12:44:32.551249+05:30	NIRVANA	
639f62c1-2156-4024-91fc-9389409b2604	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	New Shalimar Team	others			2026-07-07 12:44:32.551671+05:30		
742023c3-a67c-41c8-9069-b7b8f97702de	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sai Siddhi Enterprise	contractor			2026-07-07 12:44:32.552087+05:30	FALCON CREST	
fa0f8ca5-5276-422b-b006-59868466554b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Tiara Team	others			2026-07-07 12:44:32.55248+05:30	TIARA	
2fa4ac66-8ce2-4c87-873c-6995059ddbe8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Mayur Team	others			2026-07-07 12:44:32.552898+05:30	MAYUR RESIDENCY	
01cc800a-4261-4f63-8e03-9d1566067e87	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sparsh Team	others			2026-07-07 12:44:32.553358+05:30	SPARSH	
21f792a6-95b0-4e89-8dfb-137147e06c03	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Test Agency	others			2026-07-07 12:44:32.553754+05:30	Training Project	
132f87d8-6242-4e3f-b486-2bf80671f442	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Phone Contact	local			2026-07-07 12:44:32.554783+05:30	Training Project, RAJESH MANDIR, OM MANIKANTA, FALCON CREST, JAMUNA MAHAL, SAMRAT, AURORA, PEARL PALACE, SHINING STAR, ANKUR, LAKSHMAN TOWER, KAVERI	
c6ed207c-f9fb-4cf6-a3a9-dcdc546f4f57	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	M/s. Sadguru Samarth Services	contractor			2026-07-07 12:44:32.555214+05:30	LAKSHMAN TOWER	
55d1c9ac-ccb4-475c-8103-3619c105d7b5	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shamsuddin A.L. Shaikh	contractor			2026-07-07 12:44:32.555738+05:30	LAKSHMAN TOWER	
b41b6923-71f3-4108-857d-017b5daf81c0	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	M/s AR Services	contractor			2026-07-07 12:44:32.556166+05:30	SAMRAT	
6c824d62-8c6e-4c8c-9156-c2116bf48105	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Dodhiwala Construction Co Pvt Ltd	contractor			2026-07-07 12:44:32.556643+05:30	SAMRAT	
5355d9ad-742d-43fc-b14e-e7b52cb1c05f	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Krishna Interiors	contractor			2026-07-07 12:44:32.557081+05:30	SAMRAT	
01f666b0-b9b6-407a-bf99-f33d83d33aba	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	R K Waterworks LLP	contractor			2026-07-07 12:44:32.557535+05:30	OM MANIKANTA, SAMRAT, SHINING STAR	
23e70408-e4b4-4ab9-8e28-e48d7a02886d	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Sheravi Construction	contractor			2026-07-07 12:44:32.557957+05:30	GULNAR, SAMRAT, PEARL PALACE	
7b6d7e41-b1d1-45e5-8dd6-c44c382ca0b8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Om Constructions	contractor			2026-07-07 12:44:32.558331+05:30	VIVANTE, 42 AURA, RAJESH MANDIR, SHINING STAR, LAKSHMAN TOWER, FALCON CREST, OM MANIKANTA, KAVERI, CITIZEN CHSL	
054622a5-da19-4773-afbd-b8aca7830383	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Krishiv Skyline Enterprises	contractor			2026-07-07 12:44:32.558647+05:30	JOE VILLE, FALCON CREST	
b9d15453-14b2-45b6-b2da-cafe9d4cd2de	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	SHREE SAMARTH TECH SOLUTION	contractor			2026-07-07 12:44:32.558963+05:30	PEARL PALACE, JAMUNA MAHAL	
8801c301-72cf-4d78-84e7-f476339e37c0	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Krupali Fabrication	contractor			2026-07-07 12:44:32.559304+05:30	AURORA, FALCON CREST, SAMRAT, JAMUNA MAHAL, ANKUR	
bc0da97a-f720-4fba-aa03-233e394f33d8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	We Volt Electricals	contractor			2026-07-07 12:44:32.559878+05:30	SAMRAT, SHINING STAR, ANKUR	
2db0389e-6d74-4ac0-a6bb-cafda757a141	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Amrita Plumarch Pvt Ltd	contractor			2026-07-07 12:44:32.560479+05:30	AURORA, SHINING STAR, ANKUR	
ff714b62-a8d2-4bf6-8dc8-4aa66bc7c04c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Leak Art Water Proofing Co.	contractor			2026-07-07 12:44:32.56085+05:30	OM MANIKANTA, LAKSHMAN TOWER, PEARL PALACE, SHINING STAR, AURORA, SAMRAT	
c24f05ce-8e8c-45d8-9ef6-fcf9b9b53fe4	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Ashtavinayaka Construction	contractor			2026-07-07 12:44:32.561178+05:30	LAKSHMAN TOWER, PEARL PALACE, AURORA	
2f5c4800-f762-41af-add5-cefdc8b42e93	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Harsh Metals	contractor			2026-07-07 12:44:32.561515+05:30	AURORA	
7611389e-62d7-4158-b815-56ec5c4fa43f	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Fine Decorator	contractor			2026-07-07 12:44:32.561831+05:30	FALCON CREST, OM MANIKANTA, AURORA	
18443e05-a456-43d3-b686-7e5a70682e1a	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shreenath Constructions	contractor			2026-07-07 12:44:32.562148+05:30	YOU AND I, LAKSHMAN TOWER, AURORA, VAIBHAV VISTA	
f0fa5132-c821-4ec5-b85d-bd7be8477846	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	R K Enterprise	contractor			2026-07-07 12:44:32.562462+05:30	PEARL PALACE, ANKUR, SAMRAT	
4fa86cd4-e275-4a15-8778-cbc6798698fc	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	M/s Venus Electric Store	contractor			2026-07-07 12:44:32.562779+05:30	Training Project, AURORA	
0af43d0f-b8ea-40d1-9a75-010d3e8b0e9b	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shubham	inspection			2026-07-07 12:55:54.359577+05:30		
5cad20a9-2f9a-4c8e-b1d4-012aea9f9cdb	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Shubham2	developer			2026-07-09 10:47:12.679121+05:30		
\.


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.checklist_stages (id, checklist_id, sr_no, name, created_at) FROM stdin;
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
0e107868-daeb-4f56-9a25-06d60fbfec15	a8ec335b-f5df-4b05-af55-f373bcb489da	Pre-pour Concrete Check	2026-06-24 15:27:02.232556+05:30	\N	\N	draft
0b1f9f3a-b7de-4f32-9947-e6002237dac6	a8ec335b-f5df-4b05-af55-f373bcb489da	Steel Reinforcement Verification	2026-06-24 15:27:02.233575+05:30	\N	\N	draft
a1ce96bd-7206-4d31-a293-62f9a8ad687d	a8ec335b-f5df-4b05-af55-f373bcb489da	Waterproofing Inspection	2026-06-24 15:27:02.234236+05:30	\N	\N	draft
6111c035-09d9-423d-82a3-31744ded5b12	a8ec335b-f5df-4b05-af55-f373bcb489da	Final Handover QC	2026-06-24 15:27:02.23476+05:30	\N	\N	draft
f3f34890-6856-467b-a20c-3ccdbd8f76ea	8e6a82ad-fe86-4463-89cb-5e93cfda5a34	Pre-pour Concrete Check	2026-06-24 15:27:02.236908+05:30	\N	\N	draft
e276fb86-2099-47c8-8929-68175f13380d	8e6a82ad-fe86-4463-89cb-5e93cfda5a34	Steel Reinforcement Verification	2026-06-24 15:27:02.237552+05:30	\N	\N	draft
0a0faa24-f7ce-4f91-b244-28600e296cf7	8e6a82ad-fe86-4463-89cb-5e93cfda5a34	Waterproofing Inspection	2026-06-24 15:27:02.238381+05:30	\N	\N	draft
ff87dddc-4b91-4c77-a0c3-fa857636ea0f	8e6a82ad-fe86-4463-89cb-5e93cfda5a34	Final Handover QC	2026-06-24 15:27:02.239015+05:30	\N	\N	draft
e7d6d049-7511-4cb7-8f66-61a0e42fba1f	665c2783-90e5-4ff8-bccb-3cca63976b60	Pre-pour Concrete Check	2026-06-24 15:27:02.240112+05:30	\N	\N	draft
75aee02b-2fbd-4bf8-973a-88b27eecc771	665c2783-90e5-4ff8-bccb-3cca63976b60	Steel Reinforcement Verification	2026-06-24 15:27:02.240689+05:30	\N	\N	draft
da3f9db0-eb4b-4786-97d1-dbb2cb9c0981	665c2783-90e5-4ff8-bccb-3cca63976b60	Waterproofing Inspection	2026-06-24 15:27:02.241223+05:30	\N	\N	draft
e4f9998e-7908-4465-a4f0-d6f16729f195	665c2783-90e5-4ff8-bccb-3cca63976b60	Final Handover QC	2026-06-24 15:27:02.241865+05:30	\N	\N	draft
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, created_at, assigned_user_ids, assigned_team_ids) FROM stdin;
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.project_members (id, project_id, user_id, role, added_at) FROM stdin;
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.project_teams (id, project_id, team_id, added_at, assigned_checklist, assigned_user) FROM stdin;
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
a8ec335b-f5df-4b05-af55-f373bcb489da	26cfa4bf-6230-4f4e-9952-023365b566eb	Tower A Foundation	TWR-A-001	Pile foundation inspection	Civil structural	https://images.pexels.com/photos/1216589/pexels-photo-1216589.jpeg?auto=compress&w=800	active	2026-06-24 15:27:02.230109+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
8e6a82ad-fe86-4463-89cb-5e93cfda5a34	26cfa4bf-6230-4f4e-9952-023365b566eb	Electrical Layout	ELEC-001	Verify all electrical drawings	Electrical	https://images.pexels.com/photos/1216589/pexels-photo-1216589.jpeg?auto=compress&w=800	active	2026-06-24 15:27:02.236107+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
665c2783-90e5-4ff8-bccb-3cca63976b60	26cfa4bf-6230-4f4e-9952-023365b566eb	Plumbing Network	PLUMB-001	Pressure test all lines	Plumbing	https://images.pexels.com/photos/1216589/pexels-photo-1216589.jpeg?auto=compress&w=800	on_hold	2026-06-24 15:27:02.23954+05:30	\N			\N	100	Asia/Calcutta	\N	\N		f	f	f	\N	2026-07-03 12:34:59.808591+05:30
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
776b6d21-9bfd-41b7-adcc-5897ca4e2647	26cfa4bf-6230-4f4e-9952-023365b566eb	Admin User	admin@digiqc.com	+91-9876543210	{admin}	2026-06-24 15:27:02.224608+05:30
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_green_build_corp; Owner: -
--

COPY org_green_build_corp.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
aace8495-6db2-48f0-aa84-d4f86c2eacc2	26cfa4bf-6230-4f4e-9952-023365b566eb	Green Team A	inspection	John Doe	Jane Smith	2026-06-24 15:27:02.227046+05:30		
31359ae5-2253-453c-ae52-5fc3180f4a3b	26cfa4bf-6230-4f4e-9952-023365b566eb	MEP Review	audit	Mike Johnson	Sarah Lee	2026-06-24 15:27:02.228712+05:30		
\.


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.checklist_stages (id, checklist_id, sr_no, name, created_at) FROM stdin;
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, assigned_user_ids, assigned_team_ids, created_at) FROM stdin;
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.project_members (id, project_id, user_id, role, added_at) FROM stdin;
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.project_teams (id, project_id, team_id, assigned_checklist, assigned_user, added_at) FROM stdin;
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_green_ross_infrastructure; Owner: -
--

COPY org_green_ross_infrastructure.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
\.


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.checklist_stages (id, checklist_id, sr_no, name, created_at) FROM stdin;
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, created_at, assigned_user_ids, assigned_team_ids) FROM stdin;
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.project_members (id, project_id, user_id, role, added_at) FROM stdin;
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.project_teams (id, project_id, team_id, added_at, assigned_checklist, assigned_user) FROM stdin;
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_lakeside_construction; Owner: -
--

COPY org_lakeside_construction.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
\.


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.checklist_stages (id, checklist_id, sr_no, name, created_at) FROM stdin;
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, created_at, assigned_user_ids, assigned_team_ids) FROM stdin;
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.project_members (id, project_id, user_id, role, added_at) FROM stdin;
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.project_teams (id, project_id, team_id, added_at, assigned_checklist, assigned_user) FROM stdin;
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_safeconstruct_ltd; Owner: -
--

COPY org_safeconstruct_ltd.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
\.


--
-- Data for Name: checklist_stages; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.checklist_stages (id, checklist_id, sr_no, name, created_at) FROM stdin;
\.


--
-- Data for Name: checklists; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.checklists (id, project_id, name, created_at, reference_number, uom, status) FROM stdin;
\.


--
-- Data for Name: checkpoints; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.checkpoints (id, stage_id, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
\.


--
-- Data for Name: eqcs; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.eqcs (id, project_id, location, checklist_id, stage_index, total_stages, stage_result, approver_id, approver_log, status, inspected_by, inspected_at, rfi_id, notes, created_at, assigned_user_ids, assigned_team_ids) FROM stdin;
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.issues (id, project_id, title, description, severity, status, assignee_id, reported_by, due_date, created_at) FROM stdin;
\.


--
-- Data for Name: members; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.members (id, organization_id, name, email, phone, access_type, active, default_role, teams, active_projects, inactive_projects, created_at) FROM stdin;
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.project_members (id, project_id, user_id, role, added_at) FROM stdin;
\.


--
-- Data for Name: project_nomenclature; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.project_nomenclature (id, project_id, prefix, description, example, created_at) FROM stdin;
\.


--
-- Data for Name: project_targets; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.project_targets (id, project_id, metric, target_value, current_value, unit, period, created_at) FROM stdin;
\.


--
-- Data for Name: project_teams; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.project_teams (id, project_id, team_id, added_at, assigned_checklist, assigned_user) FROM stdin;
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at, unique_code, client_name, description, project_admin_id, radius_m, timezone, latitude, longitude, address, perm_location, perm_authentication, perm_rfi, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: register_entries; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.register_entries (id, project_id, document_no, title, revision, status, file_url, created_at) FROM stdin;
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: org_techbuild_systems; Owner: -
--

COPY org_techbuild_systems.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at, active_projects, inactive_projects) FROM stdin;
\.


--
-- Data for Name: checklist; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.checklist (checklist_name, reference_number, stage_name, checkpoint, yn, photo, remark) FROM stdin;
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Slab Shuttering Measurements checked properly?"}	{Y/N}	{f}	{t}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Dowells for RCC walls is properly kept?"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Cut-outs in beams and slab are properly placed"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Sleeves in beams and slab are properly placed?"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Electrical conduits: are placed properly?\ni. Conduit from Duct to main DB in flats\nii. Conduits from DB to switchboard and light/fan points laid as per lower floor blockwork location."}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Electrical points : are placed properly?\ni. Ceiling Lights\nii. Ceiling Fan\niii. Beam Light\niv. Chajja Light"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Chajja Slab : Location, length, sunk etc is proper?"}	{Y/N}	{f}	{t}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Duct beams with service slab are properly measured?"}	{Y/N}	{f}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Staircase landing/midlanding beams are correctly measured?"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Toilet beam near loft entry"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Kitchen beam reduction near sunk as per drawing?"}	{Y/N}	{f}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Beam Depths is correct & as per drawing?"}	{Y/N}	{t}	{t}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Beam locations is correct & as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Raise Slab is correctly measured?"}	{Y/N}	{f}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Sunk Slab is correctly measured?"}	{Y/N}	{t}	{f}
{"Arch - Beam & Slab Checking"}	{PCPL/ARCH/BEAM-SLAB-SHT/2024/0001}	{"Single Stage"}	{"Slab level (TOS) checked?"}	{Y/N}	{f}	{f}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Plinth beam level and depth above the columns are checked properly?"}	{Y/N}	{f}	{t}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Set-out box reference verified w.r. of (Length, Width, Diagonals) ?"}	{Y/N}	{t}	{f}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Centerline point : X-Axis Point of Each Column"}	{Y/N}	{t}	{t}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Centerline point : Y-Axis Point of Each Column"}	{Y/N}	{t}	{t}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Size of column is correct?"}	{Y/N}	{f}	{t}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Distance between each column is correct?"}	{Y/N}	{f}	{t}
{"Arch - Below Plinth Column Checking"}	{PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001}	{"Single Stage"}	{"Column Height : Upto Plinth beam bottom level is correct?"}	{Y/N}	{t}	{t}
{"Arch - Centreline"}	{PCPL/ARCH/CENTRELINE/2024/0001}	{"Single Stage"}	{"Set-Out Box Full length and Diagonal dimension (Kath-Kona) & Open Space Checked?"}	{Y/N}	{t}	{t}
{"Arch - Centreline"}	{PCPL/ARCH/CENTRELINE/2024/0001}	{"Single Stage"}	{"Centerline : Y-Axis Points (to be checked on line-dori fixed on opposite side railings)"}	{TEXT}	{f}	{t}
{"Arch - Centreline"}	{PCPL/ARCH/CENTRELINE/2024/0001}	{"Single Stage"}	{"Centerline : X-Axis Points  (to be checked on line-dori fixed on opposite side railings)"}	{TEXT}	{f}	{t}
{"Arch - Centreline"}	{PCPL/ARCH/CENTRELINE/2024/0001}	{"Single Stage"}	{"Road Level Marking (0.00m level) and FGL marking"}	{Y/N}	{t}	{t}
{"Arch - Column Starter"}	{PCPL/ARCH/COL-STARTER/2024/0001}	{"Single Stage"}	{"Column Kat-kona (right-angle) is correct?"}	{Y/N}	{t}	{f}
{"Arch - Column Starter"}	{PCPL/ARCH/COL-STARTER/2024/0001}	{"Single Stage"}	{"Column reduction or skew, if any?"}	{Y/N}	{f}	{t}
{"Arch - Column Starter"}	{PCPL/ARCH/COL-STARTER/2024/0001}	{"Single Stage"}	{"Is provision kept for Electrical Box/points on columns (if any)"}	{Y/N}	{t}	{f}
{"Arch - Column Starter"}	{PCPL/ARCH/COL-STARTER/2024/0001}	{"Single Stage"}	{"Is Column Centreline proper?"}	{Y/N}	{t}	{f}
{"Arch - Column Starter"}	{PCPL/ARCH/COL-STARTER/2024/0001}	{"Single Stage"}	{"Distances between column/columns are proper?"}	{Y/N}	{t}	{f}
{"Arch - Column Starter"}	{PCPL/ARCH/COL-STARTER/2024/0001}	{"Single Stage"}	{"Column Sizes are proper?"}	{Y/N}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Surrounding Ground level Marking (FGL)"}	{TEXT}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Is Road Level Marking (0.00m level)?"}	{TEXT}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Trenches to be left in plinth grade slab for services lines to pass?"}	{Y/N}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Are IOD Open Spaces kept properly as per measurements?"}	{Y/N}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Open Spaces are kept as per measurements?"}	{Y/N}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth beam measurements"}	{TEXT}	{f}	{t}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth Kat-Kona (Right-Angle)is correct?"}	{Y/N}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth Level: Substation (if any), Meter room etc."}	{TEXT}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth Level: Internal Chowks as per drawing?"}	{TEXT}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth Level: Shops, if any as per drawing?"}	{TEXT}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth Level: Entrance Lobby as per drawing?"}	{TEXT}	{t}	{f}
{"Arch - Complete Plinth Checking"}	{PCPL/ARCH/COMP-PL-CHK/2024/0001}	{"Single Stage"}	{"Plinth Level: Stilt as per drawing?"}	{TEXT}	{t}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Kitchen Door frame -- Granite main frame : chamfer, half round, full round moulding on Passage/living room side"}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Living Room Door frame -- Double khacha wooden frame"}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Living Room Door frame -- Projected out from masonry line as per plaster and POP thickness from lobby side."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Living Room Door frame -- Horn projection to be chiseled."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Bed Room Door frame -- Single khacha wooden frame"}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Bed Room Door frame -- Projected out from masonry line as per plaster and POP thickness from passage side."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Bed Room Door frame -- Horn projection to be chiseled."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Door frame -- Granite subframe Location and thickness, projected out from masonry work to flush with toilet dado"}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Door frame -- Granite main frame width."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Door frame -- Granite main frame : chamfer, half round, full round moulding on passage/bedroom side."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Door frame -- Granite main frame : projected out from the masonry work to flush with skirting tile on the passage/bedroom side."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Door frame -- Granite threshold in line with main frame with chamfer."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Kitchen Door frame -- Granite subframe Location and thickness,  projected out from masonry work to flush with Kitchen dado."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Kitchen Door frame -- Granite main frame width."}	{Y/N}	{f}	{f}
{"Arch - Door Framing"}	{PCPL/ARCH/DOOR-FRAMING/2024/0001}	{"Single Stage"}	{"Kitchen Door frame -- Granite main frame : projected out from the masonry work to flush with skirting tile on the passage/living room side."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Main switch board location and points."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Bedroom -- Ceiling light and fan points, chajja light, beam light points, AC point etc."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Bedroom -- AC Switch and point"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Bedroom -- TV switch board location and points"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Bedroom -- Side table switch board location and points"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Bedroom -- Main switch board location and points."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Toilet -- Clashes of electrical lines and points with plumbing lines and/or tile joints."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Toilet -- Gyeser point location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Toilet -- Exhaust point location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Washing machine point location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Ceiling light and fan points, chajja light, beam light points."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Clashes of Ceiling light/fan point with sunk slab etc."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Clashes with plumbing lines and/or tile joints."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Clashes of electrical lines and points with plumbing lines and/or tile joints."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Aqua guard point location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Microwave, mixer points Location and height from platform."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Fridge point location, height."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Living room -- Ceiling light and fan points, chajja light, beam light points, AC point etc."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Living room -- Dining area switch board locaion, height and points"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Living room -- AC Switch and point : location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Toilet -- Main switch board location and points."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Toilet -- Light Point location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Living room -- TV switch board location, height and points"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Living room -- Side table switch board location, height and points"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Living room -- Main switch board location, height and points."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"General -- Bell Buzzer location"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"General -- LV board location, size."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"General -- DB Location, Size and depth"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Kitchen -- Exhaust point and switch location and height"}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Passage -- Main switch board location, height and points."}	{Y/N}	{f}	{f}
{"Arch - Electrical Checklist"}	{PCPL/ARCH/ELECTRICAL/2024/0001}	{"Single Stage"}	{"Bedroom -- Night Lamp point location and height if provided."}	{Y/N}	{f}	{f}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Proximity of trees to excavation area checked on site?"}	{Y/N}	{t}	{t}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Proximity of compound wall to excavation area checked on site?"}	{Y/N}	{t}	{t}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Check any precautions need to be taken, if excavation is planned in rainy season."}	{Y/N}	{f}	{t}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Road Level Marking (0.00m level) and FGL marking"}	{Y/N}	{t}	{t}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Set-Out Box : Full length (all four sides) & Diagonals (Kath-Kona) are checked?"}	{Y/N}	{t}	{t}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Set-Out Box :Diagonals (Kath-kona)"}	{Y/N}	{f}	{f}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Excavation Depth : Geotechnical Consultant checking and Report"}	{Y/N}	{f}	{f}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Excavation Depth : Structural Consultant Checking done at site?"}	{Y/N}	{f}	{t}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Excavation depth confirmed by Geotechnical consultant?"}	{Y/N}	{t}	{f}
{"Arch - Excavation"}	{PCPL/ARCH/EXCVN/2024/0001}	{"Single Stage"}	{"Ground Water table as per the geo technical report is verified?"}	{Y/N}	{f}	{t}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Bedroom -- Skirting checking : height offset from wall if any, groove in gypsum, finishing near door frames."}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Passage -- Tile joint near kitchen, bedrooms and toilet"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Passage -- Tile drop near toilet"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Passage -- Any other point"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Kitchen -- Tile Size"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Kitchen -- Start point tile"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Kitchen -- Line-out of tiles: one row and one columns to check the cut-tiles"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Kitchen -- Wastage adjusted as per the site line-out"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Kitchen -- Tile raise below platform"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Bedroom -- Start point tile"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Bedroom -- Line-out of tiles: one row and one columns to check the cut-tiles"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Bedroom -- Wastage adjusted as per the site line-out"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Bedroom -- Door area tile joint"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Living Room -- Tile Size"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Living Room -- Start point tile"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Living Room -- Line-out of tiles: one row and one columns to check the cut-tiles"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Living Room -- Wastage adjusted as per the site line-out"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Living Room -- Main Door Threshold tile joint"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Living Room -- Skirting checking : height, offset from wall if any, groove in gypsum, finishing near door frames."}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Passage -- Tile Size"}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Passage -- Tile joints, cut tiles etc."}	{Y/N}	{f}	{f}
{"Arch - Flooring"}	{PCPL/ARCH/FLRNG/2024/0001}	{"Single Stage"}	{"Passage -- Wastage adjusted as per the site line-out"}	{Y/N}	{f}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Kitchen Area"}	{"Finished floor level marking on site checked on all the walls?"}	{Y/N}	{f}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Kitchen Area"}	{"Door side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Kitchen Area"}	{"Window side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Kitchen Area"}	{"Right hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Kitchen Area"}	{"Left hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Toilet Area"}	{"Left hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Toilet Area"}	{"Finished floor level marking on site on all the walls"}	{Y/N}	{f}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Toilet Area"}	{"Door side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Toilet Area"}	{"Window side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Kitchen & Toilet Dado"}	{PCPL/ARCH/KIT-TOIL-DADO/2024/0001}	{"Toilet Area"}	{"Right hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint"}	{Y/N}	{t}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Electrical conduit location in beams with respect to masonry location."}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"100mm thick walls is verified as per drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Staircase span as per approved drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Lobby Measurement as per approved drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Parapet wall height marking is true and as per the drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Verify if any wall is marked as RCC wall in approved drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"150mm thick walls is verified as per drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Plum of the lineout from the beam above for offset is verified?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Diagonals (Kath-kona) of the masonry lineout is checked?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Masonry Lineout measurements as per WD?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Finished floor level marking is verified?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Duct area masonry work required? (if any)"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Sunk Slab area lineout, offset etc. as per drawing?"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Raise slab area lineout. offset etc. as per drawing?"}	{Y/N}	{f}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{Post}	{"Checked for brush marks?"}	{Y/N}	{t}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Window location, Sill and lintel marking from finished floor level/top of finishing (TOF) level. (For all the windows including toilet windows)"}	{Y/N}	{f}	{f}
{"Arch - Masonry Work"}	{PCPL/ARCH/MSNRY/2024/0001}	{"Single Stage"}	{"Door location and lintel marking from finished floor level/top of finishing (TOF) level. (For all the doors)"}	{Y/N}	{f}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Open Space Checked as per IOD Plan?"}	{Y/N}	{f}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Provision of trench for services is provided?"}	{Y/N}	{f}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Is Road Level Marking marked (0.00m level)?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Surrounding Ground level Marking (FGL)"}	{Y/N}	{f}	{t}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Checked Plinth Level: Stilt as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Checked Plinth Level: Entrance Lobby as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Checked Plinth Level: Shops as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Checked Plinth Level: Internal Chowk as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Checked Plinth Level: Substation (if any), Meter room etc."}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Plinth beam levels checked properly?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Plinth beam Sizes checked properly?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Plinth Beam location checked properly?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Plinth Beam Gala Kath-Kona (Diagonals) are checked properly?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Sleeves in Plinth beams for services?"}	{Y/N}	{t}	{f}
{"Arch - Plinth Beam Checking"}	{PCPL/ARCH/PL-BEAM/2024/0001}	{"Single Stage"}	{"Are Plinth beams affected due to services?"}	{Y/N}	{f}	{t}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Location and size of Kitchen Sink and platform is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Location of Sink Cock and height as per tile marking is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Location of the Nahani Trap is correct?"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"A/C :-- A/C sleeve for outdoor unit"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Location of Washing machine drainage point and connection to the nahani trap is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Aquaguard point location and height as per tile marking is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Washing machine water supply point location and height is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Kitchen -- Clashes of plumning lines and points with electrical lines/switchboards and/or tile joints are checked?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location, size and height of washbasin is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location of washbasin spout/tap is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location of WC and height is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location of flush valve and height is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location and height of two way bib cock with jet spray is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location and heights of the diverter, spout and shower is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Loft tank angle cock location and height is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Location and height of angle cock for gyeser  is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- point and angle cock for gyeser and gyeser position is correct?"}	{Y/N}	{f}	{f}
{"Arch - Plumbing Checklist"}	{PCPL/ARCH/PLUMBING/2024/0001}	{"Single Stage"}	{"Toilet -- Clashes of plumbing lines and points with electrical lines/switchboards and/or tile joints are checked?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing trees : Is required tree cutting done on site as per NOC received?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Disconnecting chamber location marked?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing well : Current condition is acceptable, please add remarks in case of repairing/re-construction is needed?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Front Branding elevation design prepared and executed?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Master file drawing discussed with site team for site constraints?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing Substation : Application for temporary shifting, if required."}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing Substation : If present then location needs to be marked."}	{Y/N}	{f}	{t}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing trees : Obstructing the construction area, driveway?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing Compound wall :  Current condition, any repairs / re-construction needed?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Carraigeway permission to be taken in case new gates are to be executed on site for construction stage"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing Entry Exit gates : Feasible to be used during construction?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Site logistic plan is discussed & prepared?"}	{Y/N}	{t}	{t}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Demolition plan : ( Indicating what needs to be retained )"}	{Y/N}	{f}	{t}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Setback checking done as per demarcation plan?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Fixed Points on Plot / Plot boundary for Set-Out start?"}	{Y/N}	{f}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Road Level marking on site  (+0.00m) done & Checked the road levels at multiple points throughout the width of the site?"}	{Y/N}	{t}	{f}
{"Arch - Pre Demolition"}	{PCPL/ARCH/PRE-DEMOL/2024/0001}	{"Single Stage"}	{"Existing trees: If Yes, then is tree cutting NOC received?"}	{Y/N}	{f}	{f}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : Length in Metres"}	{Y/N}	{f}	{t}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : Thickness Metres"}	{Y/N}	{f}	{t}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : Pour plan approved by Structural consultant?"}	{Y/N}	{f}	{t}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : cut-outs for services, if any"}	{Y/N}	{t}	{t}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Blinding wall on Shore piles?"}	{Y/N}	{t}	{f}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Waterproofing on Blinding wall done?"}	{Y/N}	{t}	{f}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : Cover provision"}	{Y/N}	{f}	{t}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : Height in Metres"}	{Y/N}	{f}	{t}
{"Arch - Retaining Wall Checklist"}	{PCPL/ARCH/RETNG-WALL/2024/0001}	{"Single Stage"}	{"Retaining wall : Location."}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Temporary Meter location"}	{Y/N}	{t}	{f}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Site workers toilet location"}	{Y/N}	{t}	{f}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Building Set-Out Box Start Points from 2 or max 4 Fixed Points on Plot Boundary?"}	{Y/N}	{f}	{f}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Fixed Points on Plot / Plot boundary for Set-Out start?"}	{Y/N}	{f}	{f}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Proposed Ground level marking (FGL) is done?"}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Existing Ground level marking is done?"}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Road Level Marking (0.00m level) is marked?"}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Building Set-Out Box setting from the Start points"}	{Y/N}	{f}	{f}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Set-Out Box : Full length (all four sides)"}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Set-Out Box :Diagonals (Kath-kona)"}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Open-Spaces on all sides (should be as per IOD Plan)"}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Once Set-out box and open spaces are found to be ok, pillar to be cast on all four corners of plot to keep a fixed marking of set-our box ."}	{Y/N}	{f}	{t}
{"Arch - Setout"}	{PCPL/ARCH/SETOUT/2024/0001}	{"Single Stage"}	{"Disconnecting chamber location and depth"}	{Y/N}	{t}	{t}
{"Arch - Shore Pile Centreline"}	{PCPL/ARCH/SHR-PL-CL/2024/0001}	{"Single Stage"}	{"Set-Out Box Full length and Diagonal dimension (Kath-Kona)"}	{Y/N}	{f}	{t}
{"Arch - Shore Pile Centreline"}	{PCPL/ARCH/SHR-PL-CL/2024/0001}	{"Single Stage"}	{"Shore pile Centerline : X-Axis Points"}	{Y/N}	{t}	{f}
{"Arch - Shore Pile Centreline"}	{PCPL/ARCH/SHR-PL-CL/2024/0001}	{"Single Stage"}	{"Shore pile Centerline : Y-Axis Points"}	{Y/N}	{t}	{f}
{"Arch - Shore Pile Centreline"}	{PCPL/ARCH/SHR-PL-CL/2024/0001}	{"Single Stage"}	{"Existing trees : Obstructing for shore piles?"}	{Y/N}	{t}	{f}
{"Arch - Shore Pile Centreline"}	{PCPL/ARCH/SHR-PL-CL/2024/0001}	{"Single Stage"}	{"Shore piles Levels : Top level of capping beam as per drawing?"}	{Y/N}	{f}	{f}
{"Arch - Shore Pile Centreline"}	{PCPL/ARCH/SHR-PL-CL/2024/0001}	{"Single Stage"}	{"Road Level Marking (0.00m level) and FGL marking"}	{Y/N}	{f}	{t}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Re-checked the set-out box, diagonals, openspaces and centerline marking on railing patti transferred in excavated area."}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Waterproofing on Blinding wall on Shore piles in case of Basement/UGT/Pits?"}	{Y/N}	{t}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Blinding wall on Shore piles in case of Basement/UGT/Pits is done?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Lift/car pit pardi dowels : Provision left?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Tie beam Dowels : Provision left?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Retaining wall dowels : Provision left?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Raft Dowels : Provision left?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Bottom level of footing as per drawing/soil report."}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Raft : Pressure release pipe provision in case of basement/pits /high ground water table or as suggested by structural consultant?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Raft : Pour plan/Phase plan approved by structural consultant?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Bottom Waterproofing : provision in case of pits, basement raft etc done properly?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"PCC : In level and without undulations"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Footing Cover of same strength properly placed?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Distance between surrounding footings?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Size of each footing (LxBxH) with offset from the column sides/center are correctly measured?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Size of footing pedestal"}	{Y/N}	{t}	{t}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Size of column of each footing and pedestal is checked?"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Centerline point : Y-Axis Point of Each Column? Mention Column No."}	{Y/N}	{t}	{t}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Centerline point : X-Axis Point of Each Column? Mention Column No."}	{Y/N}	{t}	{t}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Column Shuttering patti fixed to check column centers? (khilla marking needed)"}	{Y/N}	{f}	{f}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Transfer set-out box and centerling from ground level to railing in excavated pit i.e. Excavated area."}	{Y/N}	{t}	{t}
{"Arch - Shuttering for Footing"}	{PCPL/ARCH/SHT-FOOTING/2024/0001}	{"Single Stage"}	{"Footing depth : Khilla marking for pour depth is checked?"}	{Y/N}	{f}	{t}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Slab : Outer Offset-measurements as per Architectural WD?"}	{Y/N}	{f}	{t}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Slab Shuttering Measurements of each gala is true and correct?"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Slab Gala diagonal measurements (Kath Kona) are proper?"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Slab Level checking : T.O.S. as per WD ?"}	{Y/N}	{f}	{t}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Sunk Slab : Specifically check the offset of sunk compared to wall/beam"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Raise Slab"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Beam Location is as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Beam Depth is as per drawing?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Kitchen beam reduction near sunk as per drawing?"}	{Y/N}	{f}	{t}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Toilet beam near loft entry as per drawing?"}	{Y/N}	{f}	{t}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Staircase landing/midlanding beams are properly measured?"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Duct beams with service slab are properly measured?"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Chajja Slab : Location, length, sunk etc. is proper?"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Electrical points : are correctly placed?\ni. Ceiling Lights\nii. Ceiling Fan\niii. Beam Light\niv. Chajja Light"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Electrical conduits: are correctly placed?\ni. Conduit from Duct to main DB in flats\nii. Conduits from DB to switchboard and light/fan points laid as per lower floor blockwork location."}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Shuttering change needed? (to be changed in max. after  7 slab casting)"}	{Y/N}	{f}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Sleeves in beams and slab are properly placed?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Cut-outs in beams and slab are properly placed?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Dowells for RCC walls are kept properly?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Beam and Column Covers are properly placed and acceptable?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Slab Cleaning, Joint packing with tape, Oiling of shuttering etc done properly?"}	{Y/N}	{t}	{f}
{"Arch - Slab Shuttering"}	{PCPL/ARCH/SLB-SHT/2024/0001}	{"Single Stage"}	{"Slab : Outer full length and width measurements as per Architectural WD?"}	{Y/N}	{f}	{t}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Misc -- Kitchen Fins"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Misc -- Pump"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Misc -- Duct Coverage with Jali"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Misc -- Duct Fins"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Electrical Meter Panel Shutters"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Lobby Finishes"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Lifts"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Mechnical parking (working Properly )"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Paver  (No cracks/brocken, Clean)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Compond Wall finishes (Texture, Paint)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Ground Floor -- Gate"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Lobby Area -- Camera"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Lobby Area -- Floor Plate"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Lobby Area -- Electric Fixtures"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Lobby Area -- Granite Frame Finishing & Polishing"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Lobby Area -- Flooring (Joint Filling ,Acid Wash)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Lobby Area -- Gypsum finish (Line level, No cracks, No dampness)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Terrace Area -- Amenities (if any)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Terrace Area -- Any leakges or not"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Terrace Area -- Cleaning work"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Terrace Area -- Light point"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Acid Wash"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Wall Finishes (Line level, No cracks, No dampness)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Electric Fixtures"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Window (Granite and Marble Framing)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Skirting"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Landing and Mid landing Flooring Finishes"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Staircase -- Tread And Riser Finishing"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Acid wash (Cleaning and moping completed)"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Name Plate : Installed and cleaned"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Sleeve/conduit covering plate : All sleeves and electrical points should be covered with covering plates, no paint marks on the plate, fixed with screws."}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Beading Patti/ Moulding Patti : Moulding patti fixed on door frames, polished, no paint marks, no cracks, no chipping."}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Sagety Door Grill : Safety grill fixed properly with all screws and no gaps seen, not broken, no scratches."}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Safety Door : Edge Polishing completed, no paint marks, Clean Laminate, no bubbles in the laminate, no chiping/scratches in the laminate, Lock & other fittings working properly, all screws present in the hinges, safety grill fixed properly with all screws and no gaps seen"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Main Door : Edge Polishing completed, no paint marks, Clean Laminate, no bubbles in the laminate, no chiping/scratches in the laminate, Lock & other fittings working properly, all screws present in the hinges."}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Window M.S.Railing : Fitting completed, celan, no paint marks, not rusted, well painted"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Glass Railing : Fitting completed, celan, no paint marks no broken glass, no chipping"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Plumbing & Sanitary Fitting : Fitting completed, Clean, working properly"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Hardware : Hinges, door handles, door knobs, Aldrop, door magnet, door stopper, etc, provided, clean and in working condition, not rusted."}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Windows (with mosquito nets) : Clean, tracks clean, no paint marks, working smoothly, mosquito net clean, locks working smoothly, all screws present, rain water drainage present, louvered window operates smoothly, no broken glass"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Granite Frame Finishing & Polishing : Finishing, no chiping/craks in frame, cracks, no wall paint marks, dhar polish/round moulding finished"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Wooden Frame Polishing work : Finishing, no chiping in frame, cracks, no wall paint marks"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Internal Paint : No brush strokes seen, finishing proper, on hairline cracks, no dampness"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Switch Board : All electrical points and switchboards in line-level, clean, no paint marks, no gaps in between switchboard plate and wall, switches working smoothly"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Electrical Work/Points : Electrical points covered with plate, clean, chajja light clean, tubelight and toilet light clean and working, Gyeser provided and working, exhaust provided and working, intercom provided"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Loft Finishing : Gypsum and paint completed properly, clean"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Door Frame & Door shutter finishing : Polishing completed, no paint marks, Clean Laminate, Lock & other fittings working properly, all screws present in the hinges, safety grill fixed properly with all screws and no gaps seen"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Skirting : Height, clean, no chipping, joints filled"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Flat Flooring : Joint Filling , Acid Wash"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Toilet Flooring : Joint filing, No broken tiles, Complete with nahani trap"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Toilet Dado  : Line and level, Joint Filling, No broken tiles"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Kitchen Platform : Moulding, No cracks, Clean"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Kitchen dado : Line and level, Joint Filling, No broken tiles"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Running Grooves"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Internal Paint  : Finishing"}	{Y/N}	{f}	{f}
{"Arch - Snag List"}	{PCPL/ARCH/SNAG-LIST/2024/0001}	{"Single Stage"}	{"Flat -- Gypsum finish : Line level, No cracks, No dampness"}	{Y/N}	{f}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Parapet height is correct?"}	{Y/N}	{f}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Parapet handrail detail : Wood/Granite/M.S. handrail is as per the approved design and make?"}	{Y/N}	{f}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Midlanding : Skirting, Granite patta, vitrified tile flooring checked?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Floor number & Signage location?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Ceiling : Light points, Sprinkler location etc. is correct and checked?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Lobby : Fire pipe and electrical conduit panelling checked?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Lobby : Granite patta near lift entrance door checked?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Staircase window grill (if any)"}	{Y/N}	{f}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Lobby : Flooring, Skirting, Granite patta, Vitrified tile flooring checked?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Skirting : Height, Joints, offset from wall, etc are checked"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Finished floor level marking? Kindly mention the Floor Level in remarks"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Tread and Riser : Joints, Width, nosing, grooves etc are checked?"}	{Y/N}	{t}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Clear width of Flight after plaster is checked?"}	{Y/N}	{f}	{f}
{"Arch - Staircase & Lobby Finishing"}	{PCPL/ARCH/STRC-LOBBY-FIN/2024/0001}	{"Single Stage"}	{"Finish in staircase : POP or Gudgudi Plaster, Paint etc checked?"}	{Y/N}	{t}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Living room, Bedroom, Kitchen window frame: -- Granite Main frame : chamfer, half round, full round moulding on room side."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Living room, Bedroom, Kitchen window frame: -- Marble subframe Location and width. Width to be finalized in coordination with the window vendor for width needed for aluminium frame."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Living room, Bedroom, Kitchen window frame: -- Granite main frame projected form masonry work with consideration to internal plaster, pop work and skirting."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Window -- Marble subframe Location and width. Width to be finalized in coordination with the window vendor for width needed for aluminium frame."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Window -- Granite Main frame width : to be finalized depending on the wall thickness and sub-frame width needed for the Aluminium louvered window to be accomodated."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Window -- Granite Main frame : chamfer, half round, full round moulding on toilet side."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Toilet Window -- Granite main frame projected form masonry work with consideration to dado work."}	{Y/N}	{f}	{f}
{"Arch - Window Framing"}	{PCPL/ARCH/WINDOW-FRAMING/2024/0001}	{"Single Stage"}	{"Living room, Bedroom, Kitchen window frame: -- Granite Main frame width : to be finalized depending on the wall thickness and sub-frame width needed for the Aluminium sliding window to be accomodated."}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Tiling - Joints Properly Filled"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Electrification - Switches are working properly"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Electrification - Electric Meters are allotted to flat"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Kitchen Platform - Properly Fixed with No Cracks"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Door and Windows - Properly Fixed"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Door and Windows - All fittings are Proper"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Plumbing and Sanitary - All fittings are Proper"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Plumbing and Sanitary - Gaps properly Filled"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Doors and Windows - Opening and Closing is smooth"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Plumbing and Sanitary - Properly Fixed"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Walls & Ceiling- Painting Properly Done"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Walls and Ceiling - No Cracks"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Tiling - Level"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Proper Cleaning"}	{Y/N}	{f}	{f}
{"CRM - Joint Inspection"}	{PCPL/CRM/JOINT-INSP/2024/0001}	{"Single Stage"}	{"Tiling - No Cracks"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Electrical DB"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Window Railing/Grill"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Chajja"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Aluminium Sliding Window"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Flooring & Skirting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Main Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Geyser with 3 pin socket"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Floor Traps with cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Wash Basin with Bottle Trap"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- W.C with Seat Cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Aluminium Window Louvers, and Glass"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- C.P. Sanitary Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Wall & Floor Tiles"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Cable TV, Telephone line provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Light fixtures and fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Electrical Switch Boards"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- AC sleeve/drain pipe provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Window Railing/Grill"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Chajja"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Aluminium Sliding Window"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Main Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Flooring & Skirting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-04 :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Cable TV, Telephone line provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Light fixtures and fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Electrical Switch Boards"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- AC sleeve/Drain pipe provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Window Railing/Grill"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Chajja"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Aluminium Sliding Window"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Flooring & Skirting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-03 :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Cable TV, Telephone line provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Light fixtures and fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Electrical Switch Boards"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- AC sleeve/Drain pipe provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Window Railing/Grill"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Chajja"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Aluminium Sliding Window"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Flooring & Skirting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-02 :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Cable TV, Telephone line provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Light fixtures and fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Electrical Switch Boards"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- AC sleeve/Drain pipe provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Window Railing/Grill"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Chajja"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Aluminium Sliding Window"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Flooring & Skirting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"BED-01 :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Door Bell"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Cable TV, Telephone line, Internet, Intercom provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Light fixtures and fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Electrical Switch Boards"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- AC Sleeve/Drain Pipe provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Safety Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Living & Dining :-- Safety Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"A/C :-- Drain point location and connection for A/C outlet"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Passage :-- Electrical Switch Board"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Passage :-- Ceiling Light Fixture"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Passage :-- Flooring & Skirting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Passage :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Modular Kitchen Set (if applicable)"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Water Purifier (if applicable)"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Water Purifier Provision"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Light fixtures and fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Exhaust Fan with two pin"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Plumbing pipe work completion"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Washing Machine Electrical Point"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Washing Machine Outlet and Inlet"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Floor Traps with cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"(with Waste Coupling and Waste pipe)"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Kitchen Platform with Sink"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Aluminium Sliding Window"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Wall & Floor Tiles"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Kitchen :-- Wall & Ceiling Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Light Fixture and Fitting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Bathroom Accessories"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Loft"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Exhaust Fan with two pin"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Geyser with 3 pin socket"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Floor Traps with cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Wash Basin with Bottle Trap"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- W.C with Seat Cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Aluminium Window Louvers, and Glass"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- C.P. Sanitary Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Wall & Floor Tiles"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 4 :-- Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Light Fixture and Fitting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Bathroom Accessories"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Loft"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Exhaust Fan with two pin"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Geyser with 3 pin socket"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Floor Traps with cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Wash Basin with Bottle Trap"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- W.C with Seat Cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Aluminium Window Louvers, and Glass"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- C.P. Sanitary Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Wall & Floor Tiles"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 3 :-- Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Light Fixture and Fitting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Bathroom Accessories"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Loft"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Exhaust Fan with two pin"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Geyser with 3 pin socket"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Floor Traps with cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Wash Basin with Bottle Trap"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- W.C with Seat Cover"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Aluminium Window Louvers, and Glass"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- C.P. Sanitary Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Wall & Floor Tiles"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Door and Door Fittings"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Door Laminate"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 2 :-- Painting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Light Fixture and Fitting"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Bathroom Accessories"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Loft"}	{Y/N}	{f}	{f}
{"CRM - Solo Inspection"}	{PCPL/CRM/SOLO-INSP/2024/0001}	{"Single Stage"}	{"Bath - 1 :-- Exhaust Fan with two pin"}	{Y/N}	{f}	{f}
{"Exec - During - Column Sht & Concreting"}	{PCPL/EXEC/DURING/COL-SHT-CONC/2024/0001}	{During}	{"Proper compaction is practiced while concreting?"}	{Y/N}	{f}	{f}
{"Exec - During - Column Sht & Concreting"}	{PCPL/EXEC/DURING/COL-SHT-CONC/2024/0001}	{During}	{"Concrete Grade is as per the RCC Drawing."}	{Y/N}	{f}	{t}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Actual slump of concrete at pouring ponit ?"}	{Y/N}	{f}	{f}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Is there segregation / bleeding observed?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Is concrete being consumed within the initial setting period of concrete?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Is the finishing level being checked by Auto Level or Laser Level or Manually forslab/ screed/ VDF concreting?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Is proper vibration being done ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Is Proper Malleting Being done?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting During Stage"}	{PCPL/EXEC/MIVANCASTINGDuring/2025/0001}	{"Single Stage"}	{"Is the concrete mixed as per approved mix design?"}	{Y/N}	{f}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"All sunken portion line, level and geometry as per drawing ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Is adequate curing being done using curing agent ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Any surface cracks are found?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Has the alignment of expansion joints (if any) been checked?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Is marking for location of service conduits & fittings done (where applicable)?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Is adequate curing being done on top of slab?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Check for housekeeping and debries removal ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Is casting date marked on the structural elements?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Are all the safety norms being covered as per HSEM process?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Mention Floor level as per drawing ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Check for any offsets, bulging, cracks, honeycomb cold joint steel exposed repair to be done (if any)?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Check MEP services like sleeves, DB boxes, conduits, switch boxex etc?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Material shifting cutout repair ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Remove the tie rod and pin Patti then fill the holes with approved material?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Are the inserts embedded in concrete surface exposed properly? (casing of Wall ties)"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Check for door and window opening as per drawing?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Post Stage"}	{"PCPL/EXEC/MIVAN Casting post/2025/0001"}	{"Single Stage"}	{"Cleaning & grinding : Any grinding is required for any beam joints or slab joints?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Cover blocks provided ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Formwork components labeled and traceable ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"All excessive gaps sealed between rocker and floor ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Have alignment and level of beam bottom & beam sides at the junction with the vertical members been checked and found as required?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Has size of beam section been checked ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Is plumb for vertical members (min. 2 sides) found as required ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Kicker bolts installed and adjusted ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Flat wall ties installed with proper tie sleeves ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Verticality checked for internal and external walls ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"All panels cleaned and coated with release agent?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Diagonal check completed for each room?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Room dimensions verified as per drawing ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Slab soffit formwork level verified ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Door spacers and vertical soldiers placed as per drawing ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Safety checks for bracing and anchorage completed ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Deck panels and beam bottoms checked for level ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Outer ties for external beams and sunk portions installed ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"All pins and wedges securely fixed?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Wall panels installed with correct alignment ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"MEP Provisions made at site as per drawings GFC ?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Has size of beam section been checked?"}	{Y/N}	{t}	{f}
{"Exec - Mivan Slab Column Beam Casting Pre Stage"}	{PCPL/EXEC/MIVAN/2025/0001}	{"Single Stage"}	{"Props verticality and spacing confirmed ?"}	{Y/N}	{t}	{f}
{"Exec - Plumbing"}	{PCPL/EXEC/PLUMW/2025/0001}	{"Post Stage"}	{"Pressure Test End Reading"}	{Y/N}	{t}	{t}
{"Exec - Plumbing"}	{PCPL/EXEC/PLUMW/2025/0001}	{"Post Stage"}	{"Pressure Test End Time"}	{Y/N}	{t}	{t}
{"Exec - Plumbing"}	{PCPL/EXEC/PLUMW/2025/0001}	{"Pre Stage"}	{"Pressure Test Start Time"}	{Y/N}	{t}	{t}
{"Exec - Plumbing"}	{PCPL/EXEC/PLUMW/2025/0001}	{"Pre Stage"}	{"Pressure Test Reading"}	{Y/N}	{t}	{t}
{"Exec - Plumbing"}	{PCPL/EXEC/PLUMW/2025/0001}	{"Pre Stage"}	{"Concealed Plumbing Done As per Architectural Plan"}	{Y/N}	{t}	{f}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"Lattice removed from top of the column?"}	{Y/N}	{t}	{f}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"If honeycombing is observed, have you consulted quality engineer?"}	{Y/N}	{t}	{f}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"Is Curing of columns done for minimum 5 days & wet hessian cloth wrapped around it."}	{Y/N}	{f}	{f}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"No. of cubes casted for test of column."}	{Y/N}	{t}	{t}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"Deshuttering of columns done after 24 hrs-48 hrs?"}	{Y/N}	{t}	{f}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"Hacking of columns done properly?"}	{Y/N}	{t}	{f}
{"Exec - Post - Column Sht & Concreting"}	{PCPL/EXEC/POST/COL-SHT-CONC/2024/0001}	{Post}	{"Date of casting written on column."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Water Testing"}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Mivan Panels are completely removed."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"PVC Sleeves completely removed from the tie hole portion."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"PVC Sheet completely removed from the Wall tie."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Cleaning Of Grout Hole From Inside Make Sure Area Inside Is Dry."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Grounting of Filling GP2 done from internal side."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Grouting Filling of GP2  from external side with tamping rod."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Top surface finished to the plane of RCC surface."}	{Y/N}	{t}	{f}
{"Exec - Tie Road"}	{"PCPL/EXEC/MIVAN TIE ROD/2025/0001"}	{"Single Stage"}	{"Check for water Seepages If Present."}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Is height of slab from plinth level/lower slab level as defined in the architectural drawing."}	{Y/N}	{t}	{t}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Proper fixing of beam bottom (Topi Bottom) done on columns to take load of beam & slab shuttering?"}	{Y/N}	{t}	{t}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Shuttering material used is in good condition?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Master Stirrups in column for upper floor column size."}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Proper fixing of props in line, level & plumb."}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Curing of Slab done for 7 days?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Levelness: Level of Concrete slab is same on top of slab and bottom of slab."}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Cracks: Any surface cracks are found?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Compaction : Is concrete well compacted and ensured that its even in surface?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Defects: Any sign of defect such as honeycombing or spalling is found"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Plum : for checking beam sides is plum ok?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Is the reinforcement provided for beam as per Structural drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Oiling of slab shuttering done properly?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Cleaning & grinding : Any grinding is required for any beam joints or slab joints?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Cleaning of slab and gaps are sealed with masking tape/ribs?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Junctions of column & beam in plum"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Beam sides line level is as per requirement?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Electrical points: checked and ensured that all electrical points are in position?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Nails & wire : Checked & ensured that nails & wires are removed properly."}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{Post}	{"Shuttering Ribs : Checked & ensured that shuttering ribs removed or not?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Internal and External measurement of the shuttering installed is as per the architectural drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Depth of beam is as per R.C.C. drawings shared?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Line & level of beam bottoms is okay?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Is size of beam and slab is as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{During}	{"Grade of concrete used as per the RCC drawing?"}	{Y/N}	{t}	{t}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Packing below props is correctly done?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"To check the concealed electrical conduit work for slabs as per drawing"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Cut out & sleeves provision for plumbing, MGL and Firefighting pipes as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"lapping of column is provided as per the drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Cover blocks for Beam & Slab is as per specification?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Cleaning of slab and gaps are sealed with masking tape/ribs?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Packing below props is correctly done?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Depth of beam is as per R.C.C. drawings shared?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Internal and External measurement of the shuttering installed is as per the architectural drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Line & level of beam bottoms is okay?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Proper fixing of beam bottom (Topi Bottom) done on columns to take load of beam & slab shuttering?"}	{Y/N}	{t}	{t}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Is size of beam and slab is as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"To check the concealed electrical conduit work for slabs as per drawing"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Cut out & sleeves provision for plumbing, MGL and Firefighting pipes as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Proper fixing of props in line, level & plumb."}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Is height of slab from plinth level/lower slab level as defined in the architectural drawing."}	{Y/N}	{t}	{t}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Shuttering material used is in good condition?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"lapping of column is provided as per the drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Cover blocks for Beam & Slab is as per specification?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Is the reinforcement provided for beam as per Structural drawing?"}	{Y/N}	{t}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Oiling of slab shuttering done properly?"}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Master Stirrups in column for upper floor column size."}	{Y/N}	{f}	{f}
{"Execution - Beam, Slab Shuttering and concreting Pre"}	{PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001}	{"Pre and During Stage"}	{"Grade of concrete used as per the RCC drawing?"}	{Y/N}	{t}	{t}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"I-beams are properly erected, welded and applied coat of Red-Oxide & paint before installtion of G.I Sheet?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Temp. Meter cabin constructed & temp. meters are installed on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"All necessary permission files are received on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"IGBC Dustbins are installed in the society premises to collect electronic waste?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"If new boring is done on site then water sample is sent for testing?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"As per logistic plan have we constructed/provided basic amenties on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"Site logistic plan is prepared & discussed?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"Have all the debris is completely removed / dispacthed from site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Locate the MGL Main connector Box, if found within the premises then handove to concerned authority."}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Check the condition of the carriageway?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"Have ensured that while demolition of structure or post demolition, has contractor damaged anything on site?"}	{Y/N}	{f}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"Entry and Exit points on the site are properly secured?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"Is company banner hoisted on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"Is Installation of Safety Banner done to prevent the haphazard situation on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"As per AQI Norms, necessary arrangements are done on site?"}	{Y/N}	{t}	{t}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"Handover of water connection to concerned authority?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"Have ensured that roads are cleaned?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"PCC on gate (5m X 5m) to perform cleaning activity of tyres?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{During}	{"SWM (Soil Waste Management) Permission status?"}	{Y/N}	{f}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Is main disconnecting chamber (Sewarage Chamber) located on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Electrical Meters and electrical line dismantled properly and handovered to concerned authority?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Is MGNL Meters and line dismantled properly and handovered to concerned authority?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Is exisitng/new borewell location marked on site & shared with concerned architect?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Labour insurance policy is checked?"}	{Y/N}	{f}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"Is there any hinderance while demolishing society premises due to existing trees?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"Curing Pit constructed on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{Post}	{"Dewatering Pit constructed on site?"}	{Y/N}	{t}	{f}
{"Execution - Demolition"}	{PCPL/EXEC/DEMOLITION/2024/0001}	{"Pre Stage"}	{"G.I Sheet fixed around the building compound wall upto a desirable height?"}	{Y/N}	{t}	{f}
{"Execution - During - Masonry Work"}	{PCPL/EXEC/DURING/MASONRY/2024/0001}	{During}	{"Is jointing mortar filled between the blocks as per standard thickness?"}	{Y/N}	{t}	{f}
{"Execution - During - Masonry Work"}	{PCPL/EXEC/DURING/MASONRY/2024/0001}	{During}	{"Patli provided at the required distance of masonry wall?"}	{Y/N}	{t}	{f}
{"Execution - During - Masonry Work"}	{PCPL/EXEC/DURING/MASONRY/2024/0001}	{During}	{"Openings are provided at first layer for doors & etc as per drawing?"}	{Y/N}	{f}	{f}
{"Execution - During - Masonry Work"}	{PCPL/EXEC/DURING/MASONRY/2024/0001}	{During}	{"DPC/concrete block over the first layer of chhapkam brick work done?"}	{Y/N}	{t}	{f}
{"Execution - During - Masonry Work"}	{PCPL/EXEC/DURING/MASONRY/2024/0001}	{During}	{"Erection of door frames fixed with necessary number of holdfast & verticality checked?"}	{Y/N}	{t}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{"Pre Stage"}	{"Clean all Points of conduits in slab during the casting of slab"}	{Y/N}	{f}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{"Pre Stage"}	{"After 7days of completion of Brick work start zari layout  marked as per drawing"}	{Y/N}	{t}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{During}	{"Electrical DB with conduits to be fixed"}	{Y/N}	{f}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{Post}	{"Cleaning of debris of materials fallen on slab after finsih of work in each floor"}	{Y/N}	{f}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{Post}	{"If any conduits choked in slab same is to be provided in slab before flooring starts on approval from arch"}	{Y/N}	{f}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{During}	{"Fixing of all conduits pipes and Boxes as per line and floor levels already fixed"}	{Y/N}	{f}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{During}	{"All Electrical Boxes to be fixed in Perfect Right angle and level as per final gypsum finish level"}	{Y/N}	{t}	{f}
{"Execution - Electrical Work"}	{PCPL/EXEC/ELEW/2024/0001}	{During}	{"Zari cutting in wall to be done as per approved  layout"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Execution of trial pit in order to check soil consitions?"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Excavated soil is required for backfilling post foundation work?"}	{Y/N}	{f}	{t}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Strata to be checked and idenfied as per the soil investigation report, Kindly mention the depth of the strata."}	{Y/N}	{t}	{t}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Excavation Permissions (SWM & Royalty) received by Site Team and have quantity & validity of the permission is verified?"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Excavation work contract copy received on site?"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Have all the excavated soil is completely removed / dispacthed from site?"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"AQI Norms are properly followed on site?"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Is any location found to be dangerous during excavation?"}	{Y/N}	{t}	{f}
{"Execution - Excavation"}	{PCPL/EXEC/EXCAVATION/2024/0001}	{"Single Stage"}	{"Is gunitting required to protect the side soil or not?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"Removal of Dead Mortar and Debris present on floor"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Proper alignment of cutouts, sleeves and proper finishing of the same"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Erected scaffoldings in a proper manner?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"post concrete works surface preparation like removal of binding wires/nails/algie-fungi?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Hacking on RCC Surface done?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"The Top layer of Block masonry Joints are properly grouted without any hollowness in Mortar Joint?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Lattice, Green patches, un-even surfaces is thoroughly brushed and washed with water spray and wire brush?"}	{Y/N}	{f}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Fibre glass mesh provided at junction of masonry& RCC members?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Tie Rod holes / Rebars/ Concrete offsets has been flushed / treated properly and filled with GP2 chemical?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Plaster dhada to be done on walls and ceiling of min 25mm thick."}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Kindly check for the vertically using line-dori? if found any bulging then chipout as per line dori."}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"Surface Prep"}	{"Hack-Aid chemical applied on RCC surface before start of plastering?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 1st Coat"}	{"Pre-wetting of masonry & RCC surfaces before start of plaster?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 1st Coat"}	{"Mixing of ready mix plaster in trays on respective floor level and cleaned properly?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 1st Coat"}	{"First coat plaster of 12mm to be started after all above points done"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 1st Coat"}	{"Curing of the first coat of plaster done for 2 days?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"Cleaning has been done post completion of 1st coat plaster?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"At the juction between chajja and wall/beam, rounding has been done properly?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"2nd coat plaster of 12mm to be started after sufficient curing is done for first coat of plaster."}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"Surface is properly finished with Plaster and if found any cracks then rectify same."}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"Maintained true level surface, right angle, plumb, edge, sharp corners?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{"During 2nd Coat"}	{"Maintained drip mold be at chajja level as per the architect drawing?"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{Post}	{"Curing of External plaster for 2 day as per requirements"}	{Y/N}	{t}	{f}
{"Execution - External Plaster"}	{PCPL/EXEC/EXT-PLASTER/2024/0001}	{Post}	{"For dead wall, water is poured for min. 2 days to check dampness?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Check the level of PCC for foundation from ground level as per Arch. Drawing?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Is footing column number, size, column centre & orientation as per( RCC & Arch) drawings?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Orientation of the footing is as per the drawing?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Minimum 3 stations for reference point of columns are constructed?"}	{Y/N}	{f}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Is there is provision of pressure relase pipe"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Chappkam of the footing is taken over the PCC?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Grade of concrete mix is as per RCC drawing?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Is shuttering and supporting of footing properly provided?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Is Cover block size & its spacing in the reinforcement as per structural drawing?"}	{Y/N}	{f}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Pedestal reinforcement is properly placed as per the structural design and drawing?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Is reinforcement of footing as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Is reinforcement of column as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Footing/Foundation"}	{PCPL/EXEC/FOOTING/2024/0001}	{"Single Stage"}	{"Final level of footing is checked and verified?"}	{Y/N}	{t}	{f}
{"Execution - Foundation Pile"}	{PCPL/EXEC/FND-PILE/2024/0001}	{"Single Stage"}	{"centre of the pile is thoroughly checked and verified by engineer from the reference point?"}	{Y/N}	{f}	{f}
{"Execution - Foundation Pile"}	{PCPL/EXEC/FND-PILE/2024/0001}	{"Single Stage"}	{"Set up refrence points with respect to the Arch. Drawings on ground?"}	{Y/N}	{t}	{f}
{"Execution - Foundation Pile"}	{PCPL/EXEC/FND-PILE/2024/0001}	{"Single Stage"}	{"Grade of concrete, reinforcement and cover blocks are as per the approved drawing?"}	{Y/N}	{t}	{f}
{"Execution - Foundation Pile"}	{PCPL/EXEC/FND-PILE/2024/0001}	{"Single Stage"}	{"The depth achieved is compared with the borehole data and checked by a measurment tape?"}	{Y/N}	{t}	{f}
{"Execution - Foundation Pile"}	{PCPL/EXEC/FND-PILE/2024/0001}	{"Single Stage"}	{"Have all the pile locations are marked on site as per pile layout?"}	{Y/N}	{t}	{f}
{"Execution - Foundation Pile"}	{PCPL/EXEC/FND-PILE/2024/0001}	{"Single Stage"}	{"True distance from the adjacent pile is verified with pile foundation layout?"}	{Y/N}	{t}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Maintained true line, level , Right Angle, Plumb, Edge, sharp corner, Straight Edges?"}	{Y/N}	{f}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Grooves are provided where tile/skirting and walls are flushed at the same level?"}	{Y/N}	{f}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Material is checked as per work order?"}	{Y/N}	{t}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Tikka dhada to be done on walls and ceiling of min 6-8mm thick. (Internal Plaster)"}	{Y/N}	{t}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Chemical applied as per specification for the application of Gypsum on ceiling?"}	{Y/N}	{t}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Ceiling is thoroughly brushed and washed with water spray and wire brush to remove patching tape/ dust, etc. (Internal Plaster)"}	{Y/N}	{t}	{f}
{"Execution - Gypsum Work"}	{PCPL/EXEC/GYPW/2024/0001}	{"Single Stage"}	{"Ensured that surface is completely dry and ready for the application of gypsum?"}	{Y/N}	{f}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Tie Rod holes / Rebars/ Concrete offsets has been flushed / treated properly and filled with GP2 chemical?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Pre-wetting of masonry & RCC surfaces done before start of plaster work?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Completion of Window marble framing work"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{Post}	{"All the room to be checked for true level surface, right angle, plumb, edge, sharp corners."}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{Post}	{"Removed of Dead Mortar and Debris over the slab?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{During}	{"Curing for chhaat plaster for two days (First Coat)?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Conceal conduit pipes finished with cement sand mortar or Ready-mix Plaster Mortar?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{Post}	{"Curing of internal Plaster intiated after 24 Hrs and taken care upto 7 days?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Fibre glass mesh provided on the electrical conduits, at the Junction of Masonry & RCC members?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Racking of Masonary Joints, Hacking of RCC Surface and cleaning done?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{"Pre Stage"}	{"Before start of plaster fixing of services, electrical conduits and DB isntallation completed?"}	{Y/N}	{t}	{f}
{"Execution - Internal Plaster"}	{PCPL/EXEC/INT-PLST/2024/0001}	{During}	{"Applied Hack-Aid chemical on RCC surface before start of plaster work?"}	{Y/N}	{f}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{Post}	{"Ensured that upon completion of tiling work, cleaning is done properly?"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Ensured that tiles are properly fixed using rich mortar and grouted?"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Line & diagonals are checked properly?"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Level is checked by bubble spirit level?"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Veritcality is checked by Plumb bob?"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Ensured that Neru and cement are used in proportion?"}	{Y/N}	{f}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Ensured that spreading of cement mortar as per specification to a required thickness & slope? (FOR TOILET FLOORING)"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Ensured that bedding sand is thoroughly spread as per thickness (FOR TOILET FLOORING)"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Ensured that tiles are soaked in water before the commencement of work?"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{During}	{"Ensured that tiles are of approved Brand, Shade & Tile Edges are not chipped as well as cazing are not present."}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{"Pre Stage"}	{"Start point location marked as per the architectural drawing."}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{"Pre Stage"}	{"Ensured that tile layout is as per the architectural drawing"}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{"Pre Stage"}	{"Ensured that Internal Plaster work is completed properly."}	{Y/N}	{t}	{f}
{"Execution - Kitchen & Toilet Dado"}	{"PCPL/EXEC/KIT-TOILET DADO/2024/0001"}	{"Pre Stage"}	{"Ensured that electrical conceal work is done?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{During}	{"Openings are provided at first layer for doors & etc as per drawing?"}	{Y/N}	{f}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Post}	{"Curing for brick wall done as per requirements?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Post}	{"Cleaning of floor after brick work is completed?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Post}	{"Cutouts to be left as per arch drawing locations?"}	{Y/N}	{f}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Post}	{"Verticality of walls & corners checked?"}	{Y/N}	{f}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Post}	{"RCC Fastner provided at the junction of beam bottom and brick-work?"}	{Y/N}	{f}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{During}	{"Patli provided at the required distance of masonry wall?"}	{Y/N}	{f}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Pre}	{"Is entire floor is properly cleaned before commencement work?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Pre}	{"First layer chhapkam (Line-out) checked as per arch drawings layout?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{Pre}	{"Confirmed dimensions & diagonals of each room after first layer (line out)?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{During}	{"DPC/concrete block over the first layer of chhapkam brick work done?"}	{Y/N}	{t}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{During}	{"Erection of door frames fixed with necessary number of holdfast & verticality checked?"}	{Y/N}	{f}	{f}
{"Execution - Masonry Work."}	{PCPL/EXEC/MASNRY/2024/0001}	{During}	{"Is jointing mortar filled between the blocks as per standard thickness?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"is shuttering maintained 150mm away from pile face as per the drawing?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Breaking of pile upto 75mm below bottom of Pile Cap."}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Eccentricity and Integity Test Reports are acceptable and ready to cast the pile caps?"}	{Y/N}	{f}	{t}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Vertical reinforcement left above pcc lvl?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Helical stirrups tied after breaking of pile above pcc top lvl?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"pcc level w.r.to pile cap size, extra spacing of 225mm from pile cap face is provided?"}	{Y/N}	{f}	{t}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Orientation of pile cap is per the drawing?"}	{Y/N}	{f}	{t}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"For Pile Head preparation, 75mm above the pcc top level?"}	{Y/N}	{f}	{t}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Cover for pile cap is properly placed?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Column Horizontal stirrups are properly provided?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Column reinforcement of vertical bars are as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Is column oreintation as per Arch & RCC drawing?"}	{Y/N}	{f}	{t}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Chair bars kept as per depth of pile cap & top reinforcement?"}	{Y/N}	{t}	{f}
{"Execution - Pile Cap"}	{PCPL/EXEC/PILE-CAP/2024/0001}	{"Single Stage"}	{"Pile cap reinforcement is checked and as per RCC drawing"}	{Y/N}	{f}	{t}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Supports for plinth beam"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Proper covers are provided?"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Reinforcement provided as per drawing?"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Open spaces are checked as per IOD Drawings?"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Cross checked the location of plinth beams with IOD Drawing?"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Plinth level marking checked with reference to ground level marking as per architect drawing?"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Levels of plinth beam/services are checked from all angles?"}	{Y/N}	{t}	{f}
{"Execution - Plinth Level"}	{PCPL/EXEC/PLINTH-CHK/2024/0001}	{"Single Stage"}	{"Shuttering of the plinth beam is checked?"}	{Y/N}	{t}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Defects: Any sign of defect such as honeycombing or spalling is found"}	{Y/N}	{t}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Plum : for checking beam sides is plum ok?"}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Cleaning & grinding : Any grinding is required for any beam joints or slab joints?"}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Beam sides line level is as per requirement?"}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Curing of Slab done for 7 days?"}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Levelness: Level of Concrete slab is same on top of slab and bottom of slab."}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Cracks: Any surface cracks are found?"}	{Y/N}	{t}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Compaction : Is concrete well compacted and ensured that its even in surface?"}	{Y/N}	{t}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Electrical points: checked and ensured that all electrical points are in position?"}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Nails & wire : Checked & ensured that nails & wires are removed properly."}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Shuttering Ribs : Checked & ensured that shuttering ribs removed or not?"}	{Y/N}	{f}	{f}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Deshuttering of slab as per cube result attain"}	{Y/N}	{f}	{t}
{"Execution - (Post) Beam, Slab Shuttering and concreting"}	{"PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING"}	{"Post Stage"}	{"Junctions of column & beam in plum"}	{Y/N}	{f}	{f}
{"Execution - Post - Masonry Work"}	{PCPL/EXEC/POST/MASONRY/2024/0001}	{Post}	{"Cleaning of floor after brick work is completed?"}	{Y/N}	{f}	{f}
{"Execution - Post - Masonry Work"}	{PCPL/EXEC/POST/MASONRY/2024/0001}	{Post}	{"Curing for brick wall done as per requirements?"}	{Y/N}	{t}	{f}
{"Execution - Post - Masonry Work"}	{PCPL/EXEC/POST/MASONRY/2024/0001}	{Post}	{"Cutouts to be left as per arch drawing locations?"}	{Y/N}	{t}	{f}
{"Execution - Post - Masonry Work"}	{PCPL/EXEC/POST/MASONRY/2024/0001}	{Post}	{"Verticality of walls & corners checked?"}	{Y/N}	{f}	{f}
{"Execution - Post - Masonry Work"}	{PCPL/EXEC/POST/MASONRY/2024/0001}	{Post}	{"RCC Fastner provided at the junction of beam bottom and brick-work?"}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Column Sht & Concreting"}	{PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001}	{"Pre Stage"}	{"cover as per the requirement?"}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Column Sht & Concreting"}	{PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Plumb on both sides."}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Column Sht & Concreting"}	{PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Binding & placing of column reinforcement above upper floor slab as per required height, considering lap length of the bar, as per RCC Drawing"}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Column Sht & Concreting"}	{PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Is the quality of shuttering is good?"}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Column Sht & Concreting"}	{PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Is shuttering supports are properly introduced at regular intervals?"}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Column Sht & Concreting"}	{PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001}	{"Pre Stage"}	{"Diagonals as per the sizes of column/lift wall?"}	{Y/N}	{f}	{f}
{"Execution - Pre Stage - Masonry Work"}	{"PCPL/EXEC/PRE/MASONRY WORK/2024/0001"}	{Pre}	{"Confirmed dimensions & diagonals of each room after first layer (line out)?"}	{Y/N}	{t}	{f}
{"Execution - Pre Stage - Masonry Work"}	{"PCPL/EXEC/PRE/MASONRY WORK/2024/0001"}	{Pre}	{"Is entire floor is properly cleaned before commencement work?"}	{Y/N}	{t}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is stressing of tendons done as per detail (Time/strength) mention in the drawing? Kindly mention detail in remark."}	{Y/N}	{f}	{t}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Are all safety measurment taken before stressing of tendons?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is cleaning of slab done after completion of work by PT contractor?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is proper provision for Grouting of conduit done at both ends?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is end support properly done to avoid slurry loss?"}	{Y/N}	{t}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Are number of tendons laid with correct profiles along with support bars and chairs as per drawings?"}	{Y/N}	{t}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is measurement of elongation done as per approved methodology?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is proper grouting procedure followed as specified in drawing?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Prior to grouting, Is duct cleaning done by water or compressed air?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is grouting material on site as per specification?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is log/record for all the stressing operations and difficulties encountered maintained?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is Stressing results for each tendon shall be recorded during the stressing operation?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is cutting of excess length of strands done after approval from authorised person?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Post Concrete"}	{"Is datum line drawing before stressing?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is sheathing properly tie so that there is no movement during concreting?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is sequencing of work finalised with PT contractor and Consultant before start of work?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is PT contractor using latest drawings?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Are all the material on site properly handled?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is anchorage part free from corrosion or any other deleterious substances?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is sheathing received on site as per approved specification?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Are tendons without sudden bend and kinks?"}	{Y/N}	{f}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is Tendons used are free from loose rust, oil, grease, tar, paint or any other deleterious substances?"}	{Y/N}	{t}	{f}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is Anchor received on site is as per approved specification?"}	{Y/N}	{f}	{t}
{"Execution - PT Slab"}	{PCPL/EXEC/PT-SLAB/2024/0001}	{"Pre Concrete"}	{"Is strands received on site is as per approved specification?"}	{Y/N}	{f}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"During Stage"}	{"Length of the cage checked as per actual?"}	{Y/N}	{t}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"Pre Stage"}	{"Have all the pile locations are marked on site as per pile layout?"}	{Y/N}	{t}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"During Stage"}	{"Pile log register maintained at site?"}	{Y/N}	{t}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"Pre Stage"}	{"Start point given by the surveyor is verified by Site Team & Architects?"}	{Y/N}	{t}	{t}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"Pre Stage"}	{"Set up refrence points in respect to the Arch. Drawings"}	{Y/N}	{t}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"During Stage"}	{"Reinforcements as per RCC Drawings Shared?"}	{Y/N}	{t}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"During Stage"}	{"All the relevant tests are conducted and reports are shared by contractor?"}	{Y/N}	{t}	{f}
{"Execution - Shore Pile"}	{PCPL/EXEC/SHORE-PILE/2024/0001}	{"During Stage"}	{"The depth achieved is compared with the borehole data and checked by a measurment tape"}	{Y/N}	{t}	{f}
{"Execution - Starter"}	{PCPL/EXEC/STARTER/2024/0001}	{"Single Stage"}	{"Diagonals of the column starter is correctly measured?"}	{Y/N}	{f}	{f}
{"Execution - Starter"}	{PCPL/EXEC/STARTER/2024/0001}	{"Single Stage"}	{"has the reference point transfer from 0.00m to above floor on X and Y axis."}	{Y/N}	{t}	{f}
{"Execution - Starter"}	{PCPL/EXEC/STARTER/2024/0001}	{"Single Stage"}	{"Has column position been verified from centreline?"}	{Y/N}	{t}	{f}
{"Execution - Starter"}	{PCPL/EXEC/STARTER/2024/0001}	{"Single Stage"}	{"Is the dimensions of the column starter as per the drawing?"}	{Y/N}	{t}	{f}
{"Execution - Starter"}	{PCPL/EXEC/STARTER/2024/0001}	{"Single Stage"}	{"Clear cover maintained at the starter level of column?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{"Pre Stage"}	{"Dhadha level marked as per the Floor Level Marking mentioned in the drawing."}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{Post}	{"Bubble sheet is placed on the tiles to protect the flooring?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{Post}	{"Ensured that upon fixing of skirting & tiles are not chipped or any crack is not formed on the surface?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Jade plaster filling done above skirting?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Skirting is fixed on the next day with proper chipping on side walls?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Ensured that tiles are properly fixed?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Ensured that base surface is as per slope and level mentioned in the drawing?"}	{Y/N}	{f}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Ensured that spreading of cement mortar as per specification to a required thickness , proper levelling & slope?"}	{Y/N}	{f}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Ensured that bedding sand is thoroughly spread as per thickness"}	{Y/N}	{f}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Ensured that tiles are soaked in water before the commencement of work?"}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Ensured that tiles are of approved Brand, Shade & Tile Edges are not chipped as well as cazing are not present."}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{During}	{"Start point location marked as per the architectural drawing."}	{Y/N}	{t}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{"Pre Stage"}	{"Ensured that electrical conduits are placed on the flooring before commencement, if required."}	{Y/N}	{f}	{f}
{"Execution - Tile Flooring"}	{PCPL/EXEC/TILING-WORK/2024/0001}	{"Pre Stage"}	{"Ensure that surface prepartion is done properly and cleaned thoroughly."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Post}	{"Provide curing for minimum 3 days with water."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Brickbat}	{"Holes in wall for P.V.C./G.I. pipe connection is filled with waterproofing material?"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Brickbat}	{"Any leakage in base coat, if Yes (Please note What are the cautionary measures are undertaken in remarks)"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Basecoat}	{"Flood the base coat with water, upto slab drop top, for minimum 2 days for curing & testing of leakage, if any."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Basecoat}	{"Complete the base coat on walls up to height of 600 mm above toilet finish floor level covering all beam top junction etc. properly."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Basecoat}	{"Any leakages found in base slab, if Yes (Please note What are the cautionary measures are undertaken in remarks)"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Chemical Coat"}	{"Flood the chemical coat with water, upto slab drop top, for minimum 2 days for curing & testing of leakage, if any."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Chemical Coat"}	{"Application of first layer chemical coat in Y - Direction after 2 hours"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Chemical Coat"}	{"Application of first layer chemical coat in X - Direction"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Surface Prep"}	{"From the final floor level 600mm of margin left during internal plaster?"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Surface Prep"}	{"Remove all the loose material/debris/nails/bending wires etc from the surface of the slab?"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Surface Prep"}	{"Completion of making holes in external walls for connecting nahani trap, p trap etc. to external drainage line. (Proper packing of drainage holes"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Surface Prep"}	{"Thorough cleaning of bathroom/ toilet with sufficient quantity of water is done."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{"Chemical Coat"}	{"Before commencement of work, kindly check for any loose debris/material, if any?"}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Basecoat}	{"Maintain slope of 1:100 from entrance door towards water escape pipe (drainage pipe) with cement mortar 1:4 & thickness 25 mm to 40 mm using approved waterproofing chemical."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Brickbat}	{"Lay well burnt brick bats, thoroughly soaked in water, on edge and fill the joint cement mortar in 1:6 proportion with slope of 1:100 ,with approved waterproofing chemical."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Brickbat}	{"Curing for 4 days & confirm that there is no leakage is present."}	{Y/N}	{t}	{f}
{"Execution - Waterproofing Work"}	{PCPL/EXEC/WATP/2024/0001}	{Finishing}	{"IPS with 1:4 cement mortar with waterproofing compound and maintain proper slope from entrance to nahani trap & finish with neat cement slurry."}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"While fixing of door frames, concrete is properly filled around door hinges?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Less wastage of bricks is practiced and left over bricks are lifted to next floor level?"}	{Y/N}	{f}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Block layers are maintained in line and level?"}	{Y/N}	{f}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Block work verticality or plumb is checked?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Chapkam is checked for line and level, alignment purposes?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Chemical joint is filled properly?"}	{Y/N}	{f}	{t}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Is floor surface is properly cleaned before commencement of work?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Patchers to be used in top layer of bricks below beam level?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Curing of brick work is done for 7 days?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Flooring thickness dhada is fixed in lobby area?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"For Electrical boxes, fixing and conduit pipes & chipping is properly done with machine as well as ensured that hammering hasn't created any cracks in joints of wall."}	{Y/N}	{f}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"After Electrical piping completed, Mortar filling is done properly to ensure pipes in position as per drawings?"}	{Y/N}	{f}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Loft casting is in line & level in toilet area?"}	{Y/N}	{f}	{t}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Gypsum work is done prior to loft casting in toilet sunk bottom slab."}	{Y/N}	{t}	{t}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"After block work completed all the debris is removed?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Brick samples are sent to internal lab?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Size of bricks samples are as per standsard tests?"}	{Y/N}	{f}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Compressive test of brick samples are as per standard tests?"}	{Y/N}	{t}	{f}
{"Quality - Block Masonry"}	{PCPL/QUAL/BLOCK-MASONRY/2024/0001}	{"Single Stage"}	{"Block joint mortar is not more than 10mm?"}	{Y/N}	{f}	{t}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Floor surface is properly cleaned post completion of work?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Brick samples are sent to internal lab for testing?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Size of bricks samples as per standsard tests?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Compressive test of brick samples as per standard tests?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"For Electrical boxes fixing and conduit pipes, chipping is properly done with machine & ensured no hammering it has created any cracks in joints of wall."}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Flooring thickness dhada is fixed in lobby area?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Curing of brick work is done for 7 days?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Brick layers is maintained in line and level?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Tray is available for mixing of CM?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Chapkam is checked for line-level, alignment purposes?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Brick work is done in CM ratio of 1: 6 or 1: 4 and ensured that mortar is mixed in tray only?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Brick work verticality or plumb is checked?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Ensured that Efflorescence on bricks is not present?"}	{Y/N}	{f}	{t}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"On brick face side, brick joints are filled with mortar and racking is done neatly?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Brick joints are properly filled with mortar and brooming is done?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Door frames are fixed in line and level w.r.to floor dhada?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Ensured that brick joint mortar is not more than 10mm?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Door hinges are fixed properly in Concrete 1:2:4?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Less wastage of bricks is practiced and left over bricks are lifted to next floor level?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Patchers to be used in top layer of bricks below beam level?"}	{Y/N}	{t}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Cement-mortar ratio is checked?"}	{Y/N}	{f}	{t}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"After Electrical piping completed, Mortar filling is done properly to ensure pipes in position as per drawings?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Loft casting is in line & level in toilet area?"}	{Y/N}	{f}	{f}
{"Quality - Brick Work"}	{PCPL/QUAL/BRICK-MASNRY/2024/0001}	{"Single Stage"}	{"Gypsum work is done prior to loft casting in Toilet sunk bottom slab."}	{Y/N}	{t}	{t}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Encountered any efflorescence to brick?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Before start of plaster, RCC surface is cleaned and no nails, binding wires, any loose concrete is present?"}	{Y/N}	{t}	{t}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"AC pipe outlets are sealed and maintained properly in line-level to achieve symmetry at all floors?"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"All electrical points below chajja are at same place to look symmetry in elevation, if any rectification required before start of plaster?"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"All floors granite/ alluminium windows frames, gaps are filled properly before start of plaster?"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Brick bat in the corner of beam and External chajja corners is placed properly?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Is excess mortar used in corner of beam and external chajja top in round portion?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Any cracks on the corner/round portion of external chajja is observed in plaster ?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"If any undulations in beams and chajjas in-line and levels?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Brick wall is cleaned properly before commencement of work?"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Applied the chemical on RCC surfaces like beams and columns before start of plaster?"}	{Y/N}	{f}	{t}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Proper fixing of chicken mesh on all columns and beams juctions ?"}	{Y/N}	{f}	{t}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Ensured that external plaster of chajja in line and level by checking with linedori?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"For mixing of plastering materials, trays are compulsory used?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"During prepartions and after completion of plaster work, ensured that all the safety norms followed?"}	{Y/N}	{f}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Plumbing outlets holes are properly filled with waterproof chemical and checked for any leakages before plaster start?"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Check the parapet wall top level dhada to be given pheriphery of around slab ?"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"External plaster dhada is made to check the thickness of plaster"}	{Y/N}	{t}	{f}
{"Quality - External Plaster"}	{PCPL/QUAL/EXT-PLST/2024/0001}	{"Single Stage"}	{"Ensure scaflodding supports to be kept in brick wall?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Checked for hollowness or de-bonding by knocking the surface?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Cleaning of ceiling and plastered walls is done properly?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Rusting stains due to nails or binding wires is checked?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Apply of  hack-aid plast to RCC slab & ceiling, before applying gypsum one day prior only?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Line, level and vertical plumb of gypsum done w.r.to dhada?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Before the start of gypsum work, all the corners are checked properly?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Right Angles of room/flat sizes is checked before the start of gypsum work?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Cutting of gypsum at bottom for skirting is done?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Checked for dampness or leakages, if any?"}	{Y/N}	{t}	{f}
{"Quality - Gypsum"}	{PCPL/QUAL/GYPSUM/2024/0001}	{"Single Stage"}	{"Checking with tubelight, if any undulations observed needs to be rectified?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{Preparation}	{"All skirting work is completed & checked?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{Preparation}	{"Upon completion of complete skiritng work, jad plaster is done?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"After plaster completed, POP/ Neeru / Putty is done in order to get the smooth finished wall?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Scrubbing / rubbing is done for smooth finished surface?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Painting scheme/ approved make / brand approved by Architect consultant."}	{Y/N}	{f}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 1st coat of primer on the prepared surface properly?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"All opened hair-line cracks are properly filled with 1st Quality of POP paste?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 1st coat of Lambi-Plaster (Putty) to the surface (as touch-up coat)?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Ensured of all dhars & junction in line & wall surface is in level?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 2nd coat of Lambi-Plaster (Putty) to the prepared surface (as finish coat)."}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 2nd coat of primer to the prepared surface of wall & ceilings?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"All electrical accessories are fixed as per specification & covered with glue tape."}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 1st coat of paint on the prepared surface of the wall."}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 2nd coat of the paint on prepared surface, after undercoat has dried?"}	{Y/N}	{t}	{f}
{"Quality - Internal Painting"}	{PCPL/QUAL/INTERNAL-PAINTING/2024/0001}	{During}	{"Applied 2nd coat of paint  on prepared surface, after below coat has dried."}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Before start of plaster, RCC surfaces is cleaned properly and checked for any nails , binding wires , loose concrete etc present on floor surface?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Applied the Chemical on RCC surfaces like beams, columns before start of plaster?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"All Electrical pipelines and Electrical boxes are fixed properly?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Is brick wall/surface is properly cleaned before commencement of work?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Observed any efflorescence to brick?"}	{Y/N}	{f}	{t}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Is gypsum dhada done with line-level (plumb) not exceeding total thickness of 15mm (gypsum+ plaster)?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"After Electrical pipelines fixed packing is done with rich mortar?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Chicken mesh to be fixed at all composite junctions properly"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Plumbing line pressure is checked, before commencement of toilet internal plaster?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Plastering is done w.r.to gypsum dhada considering gypsum as 6-8mm, in line-level?"}	{Y/N}	{f}	{t}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Line, level, Edges & offsets of plastering for Beams, columns are checked ?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"200mm of gap of skirting is kept from floor level while doing plaster on wall?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Mixing of CM 1: 4 is done in tray only and ensured water content is as per specification?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"All the loose and waste plaster materials are cleaned/removed on the same day?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"House keeping is done upon completion of plaster work?"}	{Y/N}	{t}	{f}
{"Quality - Internal Plaster"}	{PCPL/QUAL/INT-PLSTR/2024/0001}	{"Single Stage"}	{"Tie rod holes are filled with GP2 at skirting level?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"M10 concrete filled in gap at beam junctions of Electrical Items?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Size of element in LxBxH is as per drawing?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Plumb or verticality, twists of alignment of elements"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Date of casting written on element with Paint"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Hessian cloth wrapped around RCC element for curing?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Steel reinforcement is in position as per drawing in starter?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Any joggling of rebars is observed?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Alignment of electrical boxes in walls is correct?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Column surface affected on the exposed surface due to shuttering oil?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"All tie rod, pvc pipes removed?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Grouting of tie rod with GP2 done?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Loose binding wires, shuttering Nails, Masking tapes and any cement bags are removed?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Is bulging encountered in any structure?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Is oil spilled-out in bottom of slab surface?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Grinding of RCC elements at effected area?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Is extra concrete fallen on floor/beams/ chajjas?"}	{Y/N}	{f}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Dowels for extension slab left as per drawings?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Exposed dowells are treated with chemical?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Staircase dowels and steps are as per drawings?"}	{Y/N}	{t}	{f}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Internal dimensions checked for tower crane parking, car lifts and regular lifts?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Any leakages / improper finish of slab is identified?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Any gaps found below beam junction of Eletrical items?"}	{Y/N}	{f}	{t}
{"Quality - RCC"}	{PCPL/QUAL/RCC/2024/0001}	{"Single Stage"}	{"Honeycombing encountered in element?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Closing of outlet opening in wall of WC & Nani trap as per slope and plumbing drawing?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Curing for 2-3 days"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Provision of wash basin outlet drop in nani trap provided at correct location?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"All the joints of plumbing work is checked for leakages if any. (by pressuree testing )"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Filling of brickbats in wet CM with chemical."}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Curing for first coat is done for atleast 2-3 days?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Observed Any leakages after 1st coat i.e Base coat in sunk."}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Upon completion of 3rd coat, curing is done for atleast 2-3 days?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Finishing of top layer, 3rd coat with cement mortar (IPS) as per specification."}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Any leakages after 2nd brickbat filling coat in sunk?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Before start of water proofing in sunk, rcc surfaces are properly cleaned and ensured that any nails, binding wires, loose concrete etc. is not present?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Gadai is done after cleaning of sunk?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Ensured mixing of Cement Mortar is done in tray?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"Ensured mixing of chemical as per quantity of cement mortar in tray?"}	{Y/N}	{t}	{f}
{"Quality - Waterproofing Work"}	{PCPL/QUAL/WATPRFW/2024/0001}	{"Single Stage"}	{"1st coat of waterproofing base-coat is done as per specifications?"}	{Y/N}	{t}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Machine is operated by competent person?"}	{Y/N}	{f}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Operating switch is free from defects? e.g. uninsulated & broken, etc."}	{Y/N}	{f}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Power cable is free from damages?"}	{Y/N}	{f}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Physical condition of body is good & sound?"}	{Y/N}	{t}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Electrical connection is taken through industrial plug in proper manner?"}	{Y/N}	{t}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"On/Off or other switches are free from defects? e.g. uninsulated & broken, etc."}	{Y/N}	{t}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Emergency stop button is mushroom headed with red colour?"}	{Y/N}	{t}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Bar support is properly fitted with machine?"}	{Y/N}	{f}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Pins is free from loose fitting?"}	{Y/N}	{f}	{f}
{"Safety - Bar Bending Machine"}	{PCPL/SAF/BAR-BENDING-MACHINE/2024/0001}	{"Single Stage"}	{"Machine is grounded as per IS 3043:1987?"}	{Y/N}	{f}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Operating leaver is insulated with non-conductive material?"}	{Y/N}	{t}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Physical condition of body is good & sound?"}	{Y/N}	{t}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Rotating part of machine is covered by fixed guard?"}	{Y/N}	{t}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Junction box of motor is full packed/covered?"}	{Y/N}	{t}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Machine is operated by competent person?"}	{Y/N}	{f}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Power cable is free from damages and connection taken through industrial plug?"}	{Y/N}	{f}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Machine is grounded as per IS 3043:1987?"}	{Y/N}	{f}	{f}
{"Safety - Bar Cutting Machine"}	{PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001}	{"Single Stage"}	{"Bar guard is fixed with machine?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Third party inspection done after location change"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Hoist Wire rope condition is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Safe wire rope condition is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Safe device condition is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Wire rope clamp condition is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Counter Weight Lockin System"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Braking System is in good condition and working?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Machine Barricating Condition is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Buffer Wheels Condition is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Electrical Pannel Condition is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Boom & Nut Bolts are in good condition?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Remote Condition is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Machine Foundation Supports is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Gear Box Condition is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Guard For Moving Parts is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Pulley Condition is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Upper Limit Switch is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Structure Supports From Flooring is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Overload Cut Off System is good?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Electrical Cable Condition is good?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Trolley Base Condition is good enogh?"}	{Y/N}	{t}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Male-Female Joints of Cables is properly done ?"}	{Y/N}	{f}	{f}
{"Safety - Cradle"}	{PCPL/SAF/CRADLE/2024/0001}	{"Single Stage"}	{"Trolley Wheels Condition is good?"}	{Y/N}	{t}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are utilities and underground services located, marked & protected?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are workers provided with & wearing appropriate Personal Protective Equipment?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are all open pits or trenches either covered or barricaded?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are excavation sites with depths of more than 1.2m provided with access located at suitable intervals & free of obstruction?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Have ground condition been checked for changes, particularly after rainfall?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are sides of excavation made safe by:"}	{OPTION}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are all shoring of adequate size and securely located?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Have workers been informed of procedure & issued safety instructions?"}	{Y/N}	{f}	{f}
{"Safety - Excavation"}	{PCPL/SAF/EXCV/2024/0001}	{"Single Stage"}	{"Are there adequate warning signs posted/ displayed?"}	{Y/N}	{f}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Available fire extinguisher/s are expired?"}	{Y/N}	{t}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Shell of extinguisher is in good condition?"}	{Y/N}	{f}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Hose/ Horn is in good condition?"}	{Y/N}	{t}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Nozzle is perfect and in good condition?"}	{Y/N}	{f}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Servicing tag/sticker is present on the extinguisher?"}	{Y/N}	{t}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Seal of the fire extinguisher is broken?"}	{Y/N}	{t}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Pressure gauge is clearly visible?"}	{Y/N}	{t}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{Accessibility}	{Y/N}	{f}	{f}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Obstruction Free"}	{Y/N}	{t}	{t}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Is extinguisher missing on site or not in place ?"}	{Y/N}	{t}	{t}
{"Safety - Fire Extinguisher"}	{PCPL/SAF/FIRE-EXTINGUISHER/2024/0001}	{"Single Stage"}	{"Any extinguisher is empty ?"}	{Y/N}	{f}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are collective measures in place to stop workers and objects from falling – netting, scaffolding etc.?"}	{OPTION}	{f}	{t}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Have workers been given Tool Box Talks (TBT), instructed and trained on safe manual handling?"}	{Y/N}	{f}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are First-Aid facilities in place and do workers know where they are?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are appropriate safety signs in place, large and clearly visible at eye-level?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are vehicles operating in and out of the premises equipped with visual and reversing aids like reversing camera, horns, sensors, convex mirrors?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"is the site well laid-out? Do workers have a safe route of entry to and exit from (including emergency exit) their place of work?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are the public passing by the site and workers within the premises protected from falling materials, moving machines, deep excavations?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Is the project/construction site fenced and secure to restrict public access and unauthorized entry."}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Is midplatform provided in lift shaft at every 4th floor"}	{Y/N}	{f}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Is top plug provided to electrical cable"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Is provided RCCB to elecrical board"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Is Safety net provided at 6mtr height"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Is barricade provided to building edge"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"All shaft cutout should be close with jali mesh"}	{Y/N}	{f}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are all employees informed and educated about potential risks and control measures in a language and at a level that they understand?"}	{Y/N}	{f}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are suitable protective measures being used to prevent or reduce exposure to dusts like wood, cement, silica, etc.?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Have lifts and hoists been properly installed, certified and checked by competent authorities?"}	{Y/N}	{t}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Where collective fall protection measures are not possible, are persons working at height using appropriate fall arrest/restraint equipment?"}	{Y/N}	{f}	{f}
{"Safety - General Site Inspection"}	{PCPL/SAF/GSI/2024/0001}	{"Single Stage"}	{"Are scaffolds erected, altered and dismantled by competent and certified workers/contractors?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is proper lighting arrangement provided at labour camps?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are pesticides sprayed every fortnight after removing eatables from the place of application?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is fogging done every week to prevent mosquitoes?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are emergency contact numbers displayed in labour camps?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are separate electrical sockets provided for each room at labour camp?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Authorised vendor is appointed for removal waste food, and pest control?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is register maintained for drinking water cleaning,"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is labour camp safety ensured like sheds are constructed properly, roof sheets are properly locked, Fire Extinguishers availability etc?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are welfare facilities such as basic amenities like drinking water, proper sanitation facilities provided at labour camp?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are hygienic conditions ensured at labour camps by maintaining cleanliness?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are first aid facilities are available in labour camps?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are sufficient fire extinguishers are available in the labour camps?"}	{Y/N}	{t}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is the security and labour contractor sufficiently trained in firefighting in case of a fire outbreak in labour camp?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is drainage system found to be efficient in labour camp?"}	{Y/N}	{f}	{f}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Is medical check-up done periodically to prevent the spread of diseases?"}	{Y/N}	{t}	{t}
{"Safety - Labour Camp Inspection"}	{PCPL/SAF/LABC-INSP/2024/0001}	{"Single Stage"}	{"Are toilets in labour camp ensured separately for male and female workers and maintained properly?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Relocate all switch board located on ground floor and open staircase where possibility of water/water ingress exists."}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Trench/slope should be made for proper flow of water towrds SWD without obstructions."}	{Y/N}	{f}	{t}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Any expose tree which can fallen, take a prior permission for cutting or trimming."}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Compound wall is checked on regular basis?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Support of 35 feet metal sheet is checked on regular basis?"}	{Y/N}	{f}	{t}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"The labour camp is kept clean and in hygienic condition?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Cleaning of all safety net and ensured that it's tied properly?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Prevent contamination of drinking water."}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Malaria prevention precaution taken at site?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Unserviceable/damage helmet, tin, tea cup, drum, removed from site?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Emergency contact numbers of all the personal/ department of local bodies etc. are displayed at important location?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Earth position of all electrical boards are checked for its properness?"}	{Y/N}	{f}	{t}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"All electrical installations open to weather are covered /shed of bricks work should be constructed for the same."}	{Y/N}	{f}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"All excavated area are is barricaded and proper access made to the area?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"All chemical/oil/cement store is shifted under the proper roof or confined room to avoid spillage due to rain?"}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Adequate number of pumps for draining out logged water should be arrange and kept ready for use in emergency."}	{Y/N}	{f}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Any opening to the basements area to be closed or covered properly."}	{Y/N}	{t}	{t}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Ramps to be closed such way that rain water should not enter in to the basements area through it."}	{Y/N}	{t}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"STP tanks open to weather are covered before monsoon arrives?"}	{Y/N}	{f}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"All duct projecting outside the building structure are covered properly?"}	{Y/N}	{f}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"Storm water drainage checked for blockage & require cleaning? if necessary."}	{Y/N}	{f}	{f}
{"Safety - Pre Monsoon Checklist"}	{PCPL/SAF/PRE-MONSOON/2024/0001}	{"Single Stage"}	{"All roads (nearby site) leading to the site are cleaned and dust free."}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Width of working platform is less than 600mm?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Floor of working platform is fixed with closely placed plank to eliminate the risk of tripping?"}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Is there a qualified scaffold supervisor around to supervise the erection of the scaffold?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"For scaffold erected above building entrance or exit, protective canopy such as rackers or frame support are provided for overhead protection?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Member for construction scaffold are in good condition with sufficient ties and bracings?"}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Have any overhead hazards such as power transmission lines, telephone wires, etc., in the vicinity of the scaffold been noted and allowed for?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Have precautions been taken to allow for any possible future excavations which may endanger the scaffold or access to it?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Have any open excavation near to the scaffold which may endanger its stability or access to it, been noted and allowed for?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Is the ground where the scaffold is to be erected firm and not water-logged?"}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"No waste and loose material shall be on scaffold"}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Provision of safe access and egress from scaffold"}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Are the Bamboo placed at their correct distances from each other and from the structure they are servicing?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Is bamboo truly horizontal and correctly spaced, particularly at decking-out level?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"If over-lapping boards are used, are the over-laps at least 300mm and fillet pieces fitted of adequate cross-section so that the change in level is gradual?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Are guardrails fitted and connected to bamboo?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"At every floor internal support is giving?"}	{Y/N}	{t}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"If the scaffold is erected over a public access has a safety net of close-mesh wire or a fan of boards been erected to prevent articles and debris dislodged from the scaffold falling on to the public access?"}	{Y/N}	{f}	{f}
{"Safety - Scaffolding"}	{PCPL/SAF/SCAF/2024/0001}	{"Single Stage"}	{"Fall arresting system and personal protective equipment is sufficient and in good condition?"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Brake Mechanism & clutch checked for function"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"No abnormal sound noticed"}	{Y/N}	{f}	{t}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Tower Guarding / Fencing checked for wear,  damage, corrosion, cracking"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"All limit switches are in working condition: Load"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Oil level checked for: Gear box oil"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"All U & D Clamps are in condition & tight"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Oil leakages not observed in: Hydraulic system"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Oil leakages not observed in: Gear box assembly"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Oil level checked for: Hydraulic oil"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Lubrication (Oiling/ greasing): Wire rope"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Lubrication (Oiling/ greasing): Pulleys"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Pulley & Pins checked for damage & alignment"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Smooth to & fro motion of trolley"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Wire Ropes checked for damage & alignment"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"All limit switches are in working condition: Swing"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"All limit switches are in working condition: Travel"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Condition of electrical connection & earthing"}	{Y/N}	{f}	{f}
{"Safety - Tower Crane"}	{"PCPL/SAF/TOWER CRANE/2025/0001"}	{"Single Stage"}	{"Smooth functioning of joysticks"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Operating liver is free from defects?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Rope drum have sufficient space to roll-in full slings?"}	{Y/N}	{t}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Wire sling is free from damages?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Sling is knotted in proper manner?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Safety latch is properly placed in hook?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Winch is grounded as per IS 3043:1987 ?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Winch machine is properly fixed with hard structure?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Power cable is free from damages and connection taken through industrial plug?"}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"SWL should be written."}	{Y/N}	{f}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Rotating part is covered with fixed guard?"}	{Y/N}	{t}	{f}
{"Safety - Winch Machine"}	{PCPL/SAF/WINCH-MACHINE/2024/0001}	{"Single Stage"}	{"Winch is in good, working condition and certified by TPI?"}	{Y/N}	{f}	{f}
\.


--
-- Data for Name: contacts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.contacts (id, name, phone, company, is_phone_contact, created_at) FROM stdin;
1	Rajesh Kumar	+91 98201 12345	QC Team Alpha	f	2026-07-24 12:31:32.242146+05:30
2	Amit Patel	+91 98765 43210	Structural Review	f	2026-07-24 12:31:32.242146+05:30
3	Vikram Sharma	+91 99100 88776	Safety Compliance	t	2026-07-24 12:31:32.242146+05:30
4	Priya Singh	+91 98222 33445	QC Team Alpha (SPOC)	t	2026-07-24 12:31:32.242146+05:30
5	Sunita Verma	+91 97654 11223	Structural Review (SPOC)	f	2026-07-24 12:31:32.242146+05:30
\.


--
-- Data for Name: eqc_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eqc_items (id, project_id, project, title, checklist_name, inspect_stage, inspector, date_time, status, created_at) FROM stdin;
1	af4ea901-0707-4bba-b7ae-998e5db68766	Block-A Foundation	Block-A / Wing 1 / Footing F12	Arch - Column Starter	Inspect Stage - During (2/3)	Priya Singh	18/01/2026 11:43 AM	Available	2026-07-24 12:31:32.255609+05:30
2	1aa76c85-fa87-4600-91d0-b883d499a4ac	MEP Installation Ph1	MEP-Ph1 / Floor 2 / Riser Shaft	Arch - Plumbing Checklist	Inspect Stage - During (2/3)	Priya Singh	12/11/2025 04:41 PM	Available	2026-07-24 12:31:32.255609+05:30
3	d94808bd-0c11-4a99-9ea3-4d00d5d1d366	Facade Cladding QC	Facade / Elevation-B / Panel C3	Arch - Beam & Slab Checking	Inspect Stage - During (2/3)	Amit Patel	08/04/2025 03:38 PM	Available	2026-07-24 12:31:32.255609+05:30
4	f5060fd9-1226-436f-9b26-8ea27e598890	Rooftop Waterproofing	Rooftop / Zone A / Parapet Wall	Arch - Below Plinth Column Checking	Inspect Stage - During (2/3)	Vikram Sharma	15/02/2026 09:15 AM	Approval	2026-07-24 12:31:32.255609+05:30
\.


--
-- Data for Name: issues; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.issues (id, project_id, project, location_path, status, description, deadline, category, assignee, reporter, image_uri, created_at) FROM stdin;
1	af4ea901-0707-4bba-b7ae-998e5db68766	Block-A Foundation	Block-A / Wing 1 / Footing F12 / Rebar Cage	Raised	Electrical fitting wiring exposed near switchboard. Immediate safety inspection required.	Sun, 12 July 10:11 AM	Safety	Vikram Sharma	Admin User	https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=500&auto=format&fit=crop	2026-07-24 11:31:32.244313+05:30
2	1aa76c85-fa87-4600-91d0-b883d499a4ac	MEP Installation Ph1	MEP-Ph1 / Floor 2 / Riser Shaft / Duct Alignment	To Do	Wall tiles showing 3mm grout gap discrepancy along wet wall section.	Tue, 14 July 02:30 PM	Quality	Priya Singh	Rajesh Kumar	https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=500&auto=format&fit=crop	2026-07-24 10:31:32.244313+05:30
3	d94808bd-0c11-4a99-9ea3-4d00d5d1d366	Facade Cladding QC	Facade / Elevation-B / Panel C3 / Anchor Bolt	Draft	Rebar spacing deviation noticed near column base joint C3.	Wed, 15 July 05:00 PM	Material	Sunita Verma	Admin User	https://images.unsplash.com/photo-1504307651254-35680f356dfd?w=500&auto=format&fit=crop	2026-07-24 09:31:32.244313+05:30
4	f5060fd9-1226-436f-9b26-8ea27e598890	Rooftop Waterproofing	Rooftop / Zone A / Parapet Wall / Membrane Lap	Raised	Uneven surface curvature on wall panel adjacent to lift shaft.	Thu, 16 July 11:00 AM	Quality	Amit Patel	Priya Singh	\N	2026-07-24 08:31:32.244313+05:30
\.


--
-- Data for Name: library_checklists; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.library_checklists (id, name, reference_number, created_at) FROM stdin;
c8280a4a-43cc-44e2-943b-32454afb6f17	Arch - Beam & Slab Checking	PCPL/ARCH/BEAM-SLAB-SHT/2024/0001	2026-07-06 11:21:56.481385+05:30
d5f86495-5de6-4a5b-889e-5272c5ecf9ec	Arch - Below Plinth Column Checking	PCPL/ARCH/BLW-PLT-COL-CHK/2024/0001	2026-07-06 11:21:56.481385+05:30
f15a8c51-9aa0-44af-92db-0cadb3a32555	Arch - Centreline	PCPL/ARCH/CENTRELINE/2024/0001	2026-07-06 11:21:56.481385+05:30
5587bb61-5e08-4f82-aaae-a52e50706ace	Arch - Column Starter	PCPL/ARCH/COL-STARTER/2024/0001	2026-07-06 11:21:56.481385+05:30
e1fec4ba-4f5c-410f-b6a1-091a3b60fcb4	Arch - Complete Plinth Checking	PCPL/ARCH/COMP-PL-CHK/2024/0001	2026-07-06 11:21:56.481385+05:30
92862c74-8a71-41c0-a9b7-6f4ff221912f	Arch - Door Framing	PCPL/ARCH/DOOR-FRAMING/2024/0001	2026-07-06 11:21:56.481385+05:30
87aea2ae-e23a-4569-8f46-143eea1b1941	Arch - Electrical Checklist	PCPL/ARCH/ELECTRICAL/2024/0001	2026-07-06 11:21:56.481385+05:30
aeb43c59-0460-4674-b0c2-c64c57633a2b	Arch - Excavation	PCPL/ARCH/EXCVN/2024/0001	2026-07-06 11:21:56.481385+05:30
59c830c5-6699-430a-8bff-caf84ed6ae5d	Arch - Flooring	PCPL/ARCH/FLRNG/2024/0001	2026-07-06 11:21:56.481385+05:30
1f7485c5-7034-43b2-b7a7-e1ad4568c4bc	Arch - Kitchen & Toilet Dado	PCPL/ARCH/KIT-TOIL-DADO/2024/0001	2026-07-06 11:21:56.481385+05:30
18c698e4-8775-47ec-8bfb-8a2962c8f899	Arch - Masonry Work	PCPL/ARCH/MSNRY/2024/0001	2026-07-06 11:21:56.481385+05:30
10fab9ac-6fff-497f-81f8-c06179df42a3	Quality - Internal Painting	PCPL/QUAL/INTERNAL-PAINTING/2024/0001	2026-07-06 11:21:56.481385+05:30
742eddf1-504c-4475-a826-bedda20d0e22	Arch - Plinth Beam Checking	PCPL/ARCH/PL-BEAM/2024/0001	2026-07-06 11:21:56.481385+05:30
98fb718e-42cb-4ba0-8252-c16d8bd179e9	Arch - Plumbing Checklist	PCPL/ARCH/PLUMBING/2024/0001	2026-07-06 11:21:56.481385+05:30
45ebd06b-5be5-4892-ab93-a23a367d9304	Arch - Pre Demolition	PCPL/ARCH/PRE-DEMOL/2024/0001	2026-07-06 11:21:56.481385+05:30
2ed13e4e-17f7-4466-826e-6c7340777539	Arch - Retaining Wall Checklist	PCPL/ARCH/RETNG-WALL/2024/0001	2026-07-06 11:21:56.481385+05:30
9fcd8ac1-7cba-4687-ae95-2b3bb9afef0c	Arch - Setout	PCPL/ARCH/SETOUT/2024/0001	2026-07-06 11:21:56.481385+05:30
b3a62112-24fd-4fec-852d-62580d3e28fc	Arch - Shore Pile Centreline	PCPL/ARCH/SHR-PL-CL/2024/0001	2026-07-06 11:21:56.481385+05:30
2ecdfb8d-a31f-4814-9377-1083c2bf6f5d	Arch - Shuttering for Footing	PCPL/ARCH/SHT-FOOTING/2024/0001	2026-07-06 11:21:56.481385+05:30
9e178af2-d2c5-498e-80d3-7f70cbef0e79	Arch - Slab Shuttering	PCPL/ARCH/SLB-SHT/2024/0001	2026-07-06 11:21:56.481385+05:30
47e00e25-f99d-4d6b-b84c-981d9b09e3e9	Arch - Snag List	PCPL/ARCH/SNAG-LIST/2024/0001	2026-07-06 11:21:56.481385+05:30
4c8f81bd-2ab8-46d3-8eef-dd46beff44d4	Arch - Staircase & Lobby Finishing	PCPL/ARCH/STRC-LOBBY-FIN/2024/0001	2026-07-06 11:21:56.481385+05:30
6f135421-1121-4205-849b-5ca2ace578de	Arch - Window Framing	PCPL/ARCH/WINDOW-FRAMING/2024/0001	2026-07-06 11:21:56.481385+05:30
2b6cc42a-603f-45d3-ba0e-71a24dd0860b	CRM - Joint Inspection	PCPL/CRM/JOINT-INSP/2024/0001	2026-07-06 11:21:56.481385+05:30
017d2bf0-040b-4b08-a2d9-3c9b8f6bf534	CRM - Solo Inspection	PCPL/CRM/SOLO-INSP/2024/0001	2026-07-06 11:21:56.481385+05:30
3cd1015c-099e-40b4-bbcc-b828eb2d9b6e	Exec - During - Column Sht & Concreting	PCPL/EXEC/DURING/COL-SHT-CONC/2024/0001	2026-07-06 11:21:56.481385+05:30
7793d1af-a33e-459f-af13-a77225295c31	Exec - Mivan Slab Column Beam Casting During Stage	PCPL/EXEC/MIVANCASTINGDuring/2025/0001	2026-07-06 11:21:56.481385+05:30
3cda3739-7f5b-45b5-bd53-ed8890e4db22	Exec - Mivan Slab Column Beam Casting Post Stage	PCPL/EXEC/MIVAN Casting post/2025/0001	2026-07-06 11:21:56.481385+05:30
e6f3b9cf-7f4d-4d53-8698-da4d88963b2d	Exec - Mivan Slab Column Beam Casting Pre Stage	PCPL/EXEC/MIVAN/2025/0001	2026-07-06 11:21:56.481385+05:30
16630486-a11b-4859-ad8e-8d4380d0652c	Exec - Plumbing	PCPL/EXEC/PLUMW/2025/0001	2026-07-06 11:21:56.481385+05:30
98aef4b2-f67f-48cd-9d3e-4f4ddf84c2c8	Exec - Post - Column Sht & Concreting	PCPL/EXEC/POST/COL-SHT-CONC/2024/0001	2026-07-06 11:21:56.481385+05:30
42adba39-1405-4e16-a14e-175a063ba999	Exec - Tie Road	PCPL/EXEC/MIVAN TIE ROD/2025/0001	2026-07-06 11:21:56.481385+05:30
8e938c9d-b2c9-4e68-80eb-4bb5385a7a6a	Execution - Beam, Slab Shuttering and concreting	PCPL/EXEC/BEAM-SLB-SHT-CONC/2024/0001	2026-07-06 11:21:56.481385+05:30
828722c5-8a28-4592-a26b-361527e9066e	Execution - Beam, Slab Shuttering and concreting Pre	PCPL/EXEC/BEAM-SLB-SHT-CONC-PRE-DUR/2025/0001	2026-07-06 11:21:56.481385+05:30
6f2fd049-b04c-4f6c-bf5a-0b76012e4dc9	Execution - Demolition	PCPL/EXEC/DEMOLITION/2024/0001	2026-07-06 11:21:56.481385+05:30
a37616d8-9d11-4f9a-b013-3ab1e10bea36	Execution - During - Masonry Work	PCPL/EXEC/DURING/MASONRY/2024/0001	2026-07-06 11:21:56.481385+05:30
f7a51cfe-033d-476a-b833-a1bebfa2ad25	Execution - Electrical Work	PCPL/EXEC/ELEW/2024/0001	2026-07-06 11:21:56.481385+05:30
76af30ef-0341-4199-8589-3fb786f06318	Execution - Excavation	PCPL/EXEC/EXCAVATION/2024/0001	2026-07-06 11:21:56.481385+05:30
8db6f1d0-7e42-4060-b636-6cd830711eb1	Execution - External Plaster	PCPL/EXEC/EXT-PLASTER/2024/0001	2026-07-06 11:21:56.481385+05:30
f39e003a-48df-4f59-a3e3-68ee12498eca	Execution - Footing/Foundation	PCPL/EXEC/FOOTING/2024/0001	2026-07-06 11:21:56.481385+05:30
48469534-b36c-4fbd-8feb-b2d6716f048a	Execution - Foundation Pile	PCPL/EXEC/FND-PILE/2024/0001	2026-07-06 11:21:56.481385+05:30
2c4d7812-6bb5-4594-b83b-bef793417d69	Execution - Gypsum Work	PCPL/EXEC/GYPW/2024/0001	2026-07-06 11:21:56.481385+05:30
86588f18-47c3-407f-b2b8-41d8e4f370b5	Execution - Internal Plaster	PCPL/EXEC/INT-PLST/2024/0001	2026-07-06 11:21:56.481385+05:30
1b7574e6-57bb-4c77-ae1b-fe39b02a5289	Execution - Kitchen & Toilet Dado	PCPL/EXEC/KIT-TOILET DADO/2024/0001	2026-07-06 11:21:56.481385+05:30
a12ef426-f6ec-495d-87b0-cd3bb216437e	Execution - Masonry Work.	PCPL/EXEC/MASNRY/2024/0001	2026-07-06 11:21:56.481385+05:30
666e42d3-7efe-4cf3-82c4-4eabec78ca25	Execution - Pile Cap	PCPL/EXEC/PILE-CAP/2024/0001	2026-07-06 11:21:56.481385+05:30
42271156-30f4-45ae-b0eb-7b20f1c2242b	Execution - Plinth Level	PCPL/EXEC/PLINTH-CHK/2024/0001	2026-07-06 11:21:56.481385+05:30
792a0bde-2d5d-485f-8283-00d963dcbe98	Execution - (Post) Beam, Slab Shuttering and concreting	PCPL/EXEC/POST/BEAM-SLAB SHUTTERING & CONCRETING	2026-07-06 11:21:56.481385+05:30
72cd4b98-357f-45ee-9b39-9655b877bf88	Execution - Post - Masonry Work	PCPL/EXEC/POST/MASONRY/2024/0001	2026-07-06 11:21:56.481385+05:30
c6ebe001-0495-45dd-b845-2cb0e78cbd49	Execution - Pre Stage - Column Sht & Concreting	PCPL/EXEC/PRE/COL-SHT-CONC/2024/0001	2026-07-06 11:21:56.481385+05:30
b276e9d9-2e70-4a5c-836e-c0fb21cd20ff	Execution - Pre Stage - Masonry Work	PCPL/EXEC/PRE/MASONRY WORK/2024/0001	2026-07-06 11:21:56.481385+05:30
1533149d-f841-4b28-afee-e196c2a25ef3	Execution - PT Slab	PCPL/EXEC/PT-SLAB/2024/0001	2026-07-06 11:21:56.481385+05:30
1329fd9c-fee7-402a-a8e8-74e9df97b8a2	Execution - Shore Pile	PCPL/EXEC/SHORE-PILE/2024/0001	2026-07-06 11:21:56.481385+05:30
0ac981a1-d7c1-4a20-95b7-1d44b415a5f6	Execution - Starter	PCPL/EXEC/STARTER/2024/0001	2026-07-06 11:21:56.481385+05:30
7a8322bd-094e-46dc-b403-b96d78efdb5c	Execution - Tile Flooring	PCPL/EXEC/TILING-WORK/2024/0001	2026-07-06 11:21:56.481385+05:30
a4905f55-9bfd-4141-b7c8-21f770465327	Execution - Waterproofing Work	PCPL/EXEC/WATP/2024/0001	2026-07-06 11:21:56.481385+05:30
c745418a-e322-42b6-8233-6088a10e2d6f	Quality - Block Masonry	PCPL/QUAL/BLOCK-MASONRY/2024/0001	2026-07-06 11:21:56.481385+05:30
a70dc7bb-c12e-40f9-8cda-18dc9b5531d1	Quality - Brick Work	PCPL/QUAL/BRICK-MASNRY/2024/0001	2026-07-06 11:21:56.481385+05:30
5d523088-88e0-4728-8ac7-ebe8092c2ee1	Quality - External Plaster	PCPL/QUAL/EXT-PLST/2024/0001	2026-07-06 11:21:56.481385+05:30
e930bcd9-c856-4ccd-a59c-045e9d6c37c2	Quality - Gypsum	PCPL/QUAL/GYPSUM/2024/0001	2026-07-06 11:21:56.481385+05:30
3c2df3be-cccf-4dc5-9e2b-165a736d1277	Quality - Internal Plaster	PCPL/QUAL/INT-PLSTR/2024/0001	2026-07-06 11:21:56.481385+05:30
caa18b3e-692f-41c6-85e9-19e5e0122967	Quality - RCC	PCPL/QUAL/RCC/2024/0001	2026-07-06 11:21:56.481385+05:30
9a5d2516-3325-42af-8064-b27064a26400	Quality - Waterproofing Work	PCPL/QUAL/WATPRFW/2024/0001	2026-07-06 11:21:56.481385+05:30
082344f2-4591-41c0-96e0-7ab29f518230	Safety - Bar Bending Machine	PCPL/SAF/BAR-BENDING-MACHINE/2024/0001	2026-07-06 11:21:56.481385+05:30
c7647262-73f3-4057-aaee-42b92b29fa74	Safety - Bar Cutting Machine	PCPL/SAF/BAR-CUTTING-MACHINE/2024/0001	2026-07-06 11:21:56.481385+05:30
8b9c0382-3c2e-4dba-ac6b-b2306f619cd5	Safety - Cradle	PCPL/SAF/CRADLE/2024/0001	2026-07-06 11:21:56.481385+05:30
d74ffbc6-a781-46b9-a4c1-1f8939ca702b	Safety - Excavation	PCPL/SAF/EXCV/2024/0001	2026-07-06 11:21:56.481385+05:30
e2decbcf-d08a-4507-a289-403eb409af41	Safety - Fire Extinguisher	PCPL/SAF/FIRE-EXTINGUISHER/2024/0001	2026-07-06 11:21:56.481385+05:30
bc9b944a-e878-42ea-96e6-c6df89e7f95c	Safety - General Site Inspection	PCPL/SAF/GSI/2024/0001	2026-07-06 11:21:56.481385+05:30
c1bd6056-bc68-42ac-a0aa-3b4808ce6f5b	Safety - Labour Camp Inspection	PCPL/SAF/LABC-INSP/2024/0001	2026-07-06 11:21:56.481385+05:30
27489418-c13c-441f-ae0f-aa6777a0390f	Safety - Pre Monsoon Checklist	PCPL/SAF/PRE-MONSOON/2024/0001	2026-07-06 11:21:56.481385+05:30
89fd3cf4-f125-46e0-adca-4a5a4e7e47f1	Safety - Scaffolding	PCPL/SAF/SCAF/2024/0001	2026-07-06 11:21:56.481385+05:30
033dbd87-7f76-48aa-bc8b-75846087289a	Safety - Tower Crane	PCPL/SAF/TOWER CRANE/2025/0001	2026-07-06 11:21:56.481385+05:30
631bd041-a390-4f78-9a2e-09648c45a879	Safety - Winch Machine	PCPL/SAF/WINCH-MACHINE/2024/0001	2026-07-06 11:21:56.481385+05:30
560b833a-bc22-4f9f-8b33-5928db427d85	Checklist ABC	CHECK-ABC-001	2026-07-08 15:12:06.924114+05:30
1ad327cb-926f-4cd8-ad15-8ea635055934	Checklist ABC	ABC-001	2026-07-09 14:03:26.240721+05:30
\.


--
-- Data for Name: library_checkpoints; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.library_checkpoints (id, library_stage_id, sr_no, question, input_type, drawing_required, witness_required, created_at) FROM stdin;
6e628c6e-028e-4865-b627-07267c24a583	646eddb7-f0e0-4704-8bc1-316d93224ff1	1	Slab Shuttering Measurements checked properly?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
0d2fd0e4-a86d-48df-91d7-9000f1f4c044	646eddb7-f0e0-4704-8bc1-316d93224ff1	2	Dowells for RCC walls is properly kept?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4ea6acc8-091b-46be-a08b-b2b2b6c5f9fb	646eddb7-f0e0-4704-8bc1-316d93224ff1	3	Cut-outs in beams and slab are properly placed	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
322fdba1-34ee-4d76-942f-17f95047b802	646eddb7-f0e0-4704-8bc1-316d93224ff1	4	Sleeves in beams and slab are properly placed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
29bdcdd8-69ed-4c49-aa24-334732ae914f	646eddb7-f0e0-4704-8bc1-316d93224ff1	5	Electrical conduits: are placed properly?\ni. Conduit from Duct to main DB in flats\nii. Conduits from DB to switchboard and light/fan points laid as per lower floor blockwork location.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ddf9e7cf-3b38-405a-820b-47af55822453	646eddb7-f0e0-4704-8bc1-316d93224ff1	6	Electrical points : are placed properly?\ni. Ceiling Lights\nii. Ceiling Fan\niii. Beam Light\niv. Chajja Light	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
97540138-dcbb-4043-9b5c-1705d1b74e1b	646eddb7-f0e0-4704-8bc1-316d93224ff1	7	Chajja Slab : Location, length, sunk etc is proper?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
3e680ee5-9909-44a6-8ff5-5c57a2bef46c	646eddb7-f0e0-4704-8bc1-316d93224ff1	8	Duct beams with service slab are properly measured?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1a5319b7-c764-49c6-a044-1250539146a8	646eddb7-f0e0-4704-8bc1-316d93224ff1	9	Staircase landing/midlanding beams are correctly measured?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3874ec49-babc-43ac-87a0-6451a0928d96	646eddb7-f0e0-4704-8bc1-316d93224ff1	10	Toilet beam near loft entry	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8e0e8e6f-2dea-4c66-befa-a6f10e6d6417	646eddb7-f0e0-4704-8bc1-316d93224ff1	11	Kitchen beam reduction near sunk as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb1d3b67-7974-47b2-b602-f19aa077a9cd	646eddb7-f0e0-4704-8bc1-316d93224ff1	12	Beam Depths is correct & as per drawing?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
41b0bf73-62e7-4c39-9aa8-60e4cf579c8d	646eddb7-f0e0-4704-8bc1-316d93224ff1	13	Beam locations is correct & as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8df2dae8-d241-4b48-a179-73e91528ce46	646eddb7-f0e0-4704-8bc1-316d93224ff1	14	Raise Slab is correctly measured?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1b091442-8646-4559-93d1-ccc30c8f887a	646eddb7-f0e0-4704-8bc1-316d93224ff1	15	Sunk Slab is correctly measured?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d3fd71f0-4164-4517-a78a-de93a7021092	646eddb7-f0e0-4704-8bc1-316d93224ff1	16	Slab level (TOS) checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
deabb686-0ddb-480a-8e70-e9fc1b45a7a3	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	1	Plinth beam level and depth above the columns are checked properly?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
b3398646-904d-4d5b-96de-ff972f8f4fd3	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	2	Set-out box reference verified w.r. of (Length, Width, Diagonals) ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
457c0ad2-d4b9-411d-97ae-5e1649fa77bf	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	3	Centerline point : X-Axis Point of Each Column	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
847626a4-cbd0-44d0-904f-372575ed64fd	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	4	Centerline point : Y-Axis Point of Each Column	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
d6034d16-114d-45ba-bdd8-da45236dc5f4	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	5	Size of column is correct?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
9b0f636d-f16a-466e-b1ff-7c045ec443fb	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	6	Distance between each column is correct?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
1dc34fcd-048a-4111-ab9c-321cbbaaa9ac	a7bcbab1-8d49-4595-9e0e-500257b4fe5b	7	Column Height : Upto Plinth beam bottom level is correct?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
399ad9c4-a671-4cb0-b573-f2611dfbc03c	ef42131d-54e8-4f4d-8855-78527112fc80	1	Set-Out Box Full length and Diagonal dimension (Kath-Kona) & Open Space Checked?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
6c86b9df-25ea-4e2b-84d0-8c0d5e774b9a	ef42131d-54e8-4f4d-8855-78527112fc80	2	Centerline : Y-Axis Points (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-06 11:21:56.481385+05:30
923d952c-7156-498f-981c-59ec863fdf28	ef42131d-54e8-4f4d-8855-78527112fc80	3	Centerline : X-Axis Points  (to be checked on line-dori fixed on opposite side railings)	text	f	t	2026-07-06 11:21:56.481385+05:30
84218a5e-e787-49c7-b15f-263927441e30	ef42131d-54e8-4f4d-8855-78527112fc80	4	Road Level Marking (0.00m level) and FGL marking	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
1254ca2a-f1ea-4363-8371-8b0693206b58	4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	1	Column Kat-kona (right-angle) is correct?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a4fc2764-6db7-45d8-9968-cdf6408ea80c	4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	2	Column reduction or skew, if any?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
50490383-b383-4899-9d33-5845b19d0db7	4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	3	Is provision kept for Electrical Box/points on columns (if any)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9d676e10-7820-4fab-a012-17c7ccd32821	4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	4	Is Column Centreline proper?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
88e3ce7e-2d87-4068-a981-13f1fbdeffe1	4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	5	Distances between column/columns are proper?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8f2b2fc2-8388-4d86-9808-83d515569bc1	4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	6	Column Sizes are proper?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c93b9651-5a07-4b33-b076-5be257b2333e	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	1	Surrounding Ground level Marking (FGL)	text	t	f	2026-07-06 11:21:56.481385+05:30
799b8d78-2c7d-41df-aebe-6fe984dad4d2	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	2	Is Road Level Marking (0.00m level)?	text	t	f	2026-07-06 11:21:56.481385+05:30
6589929b-fcf2-4402-bfe5-e983844f3902	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	3	Trenches to be left in plinth grade slab for services lines to pass?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5c70d2ae-af4e-4575-8762-56a7d31cbe61	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	4	Are IOD Open Spaces kept properly as per measurements?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8b28b94c-6b24-443d-84ec-39e89f8cc43e	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	5	Open Spaces are kept as per measurements?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
836907af-6e7c-4e3b-938a-ef9f0fb11a9b	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	6	Plinth beam measurements	text	f	t	2026-07-06 11:21:56.481385+05:30
3a99e9a3-c374-4ec7-a5ee-2200dd2927a7	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	7	Plinth Kat-Kona (Right-Angle)is correct?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d230da8f-7742-4ecb-8d95-845e790fc110	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	8	Plinth Level: Substation (if any), Meter room etc.	text	t	f	2026-07-06 11:21:56.481385+05:30
9fac6471-6ecf-42a2-a5b3-49b80e3acfee	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	9	Plinth Level: Internal Chowks as per drawing?	text	t	f	2026-07-06 11:21:56.481385+05:30
ef136e9a-cf58-4970-959f-a0b220aa4a7e	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	10	Plinth Level: Shops, if any as per drawing?	text	t	f	2026-07-06 11:21:56.481385+05:30
038fa82b-d07a-494b-9ff9-6fb7be33bf2a	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	11	Plinth Level: Entrance Lobby as per drawing?	text	t	f	2026-07-06 11:21:56.481385+05:30
c8a5d320-9ac0-42bc-8e26-1a32d077caff	9f2ac407-dd0b-48da-aa94-e4d94cc975ee	12	Plinth Level: Stilt as per drawing?	text	t	f	2026-07-06 11:21:56.481385+05:30
6a02d3ba-9e18-44fc-a509-87dd307281b9	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	1	Kitchen Door frame -- Granite main frame : chamfer, half round, full round moulding on Passage/living room side	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
161a57bc-1b5b-4fad-b6ab-2e77e34699e3	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	2	Living Room Door frame -- Double khacha wooden frame	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ed67cee0-6a6f-41fb-a738-7c5d5ca0c163	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	3	Living Room Door frame -- Projected out from masonry line as per plaster and POP thickness from lobby side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
31654256-8bcd-4e50-8223-eb9eaa98ee40	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	4	Living Room Door frame -- Horn projection to be chiseled.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1d6d812b-36a4-4d69-a6ee-a73d6bdd7948	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	5	Bed Room Door frame -- Single khacha wooden frame	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4bd2beaa-2928-45ba-a23c-675d48b8f522	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	6	Bed Room Door frame -- Projected out from masonry line as per plaster and POP thickness from passage side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fa04a32d-303d-49ff-b2fb-e7dedd52a595	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	7	Bed Room Door frame -- Horn projection to be chiseled.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c8ecbd40-690e-401b-ab9d-e9879b8edec3	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	8	Toilet Door frame -- Granite subframe Location and thickness, projected out from masonry work to flush with toilet dado	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
feac1268-6e77-4351-84a5-3216458e7a08	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	9	Toilet Door frame -- Granite main frame width.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dafedd88-5d48-4bc8-aae3-3f2f253bda85	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	10	Toilet Door frame -- Granite main frame : chamfer, half round, full round moulding on passage/bedroom side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
86a38666-97d7-42a4-8703-1804cad77795	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	11	Toilet Door frame -- Granite main frame : projected out from the masonry work to flush with skirting tile on the passage/bedroom side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ebdd6b8b-bc9e-4a85-b009-f37ff45b61f2	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	12	Toilet Door frame -- Granite threshold in line with main frame with chamfer.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
56d01395-f61d-46f9-9d5d-4fd5e49796e4	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	13	Kitchen Door frame -- Granite subframe Location and thickness,  projected out from masonry work to flush with Kitchen dado.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9e02d940-e865-4b87-bd4c-a9f76a2659df	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	14	Kitchen Door frame -- Granite main frame width.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
216343fb-1c88-4257-a498-b4152192ef05	c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	15	Kitchen Door frame -- Granite main frame : projected out from the masonry work to flush with skirting tile on the passage/living room side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e89e58de-7c74-4ef8-9ea2-7a0ca510372c	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	1	Kitchen -- Main switch board location and points.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dd89a6c4-80bd-422c-90f4-c3a7398eda5c	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	2	Bedroom -- Ceiling light and fan points, chajja light, beam light points, AC point etc.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
de452d9a-c7d4-4e64-93a3-474daabea008	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	3	Bedroom -- AC Switch and point	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4ff55559-2f65-477e-aa4e-bd7439f34d79	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	4	Bedroom -- TV switch board location and points	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
47674623-171d-44fa-8d83-79b6a924bdec	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	5	Bedroom -- Side table switch board location and points	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0c7b3dbb-4fb5-4531-b135-0ccf8c9172d8	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	6	Bedroom -- Main switch board location and points.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
eda847d3-a198-4c70-b23c-30ea1d08a0c7	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	7	Toilet -- Clashes of electrical lines and points with plumbing lines and/or tile joints.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3db1dcb7-1518-4232-904a-54391a4b2112	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	8	Toilet -- Gyeser point location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c44361cd-cfab-400d-a483-0902db48d632	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	9	Toilet -- Exhaust point location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9fcaec12-afce-4d56-a209-b0a77593a8c8	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	10	Kitchen -- Washing machine point location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
275d3fd4-62a7-431b-9aac-92aa0db307d2	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	11	Kitchen -- Ceiling light and fan points, chajja light, beam light points.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
efca1eb0-86ea-4354-80e2-156137f77d1c	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	12	Kitchen -- Clashes of Ceiling light/fan point with sunk slab etc.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
540406aa-6ee4-4418-a3db-e8ad67a40140	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	13	Kitchen -- Clashes with plumbing lines and/or tile joints.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1a838b5c-882e-4fca-a803-a562aa9cadd6	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	14	Kitchen -- Clashes of electrical lines and points with plumbing lines and/or tile joints.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a067926a-dbd8-4d7e-b38d-6cb5dc7819f4	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	15	Kitchen -- Aqua guard point location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fe625844-c9d0-4a90-b3bf-c96462f47eb7	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	16	Kitchen -- Microwave, mixer points Location and height from platform.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
577e8e42-3566-4e02-9584-8fb0a7a6690d	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	17	Kitchen -- Fridge point location, height.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f1828afb-3569-4ccb-bef3-8dcd85c3f747	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	18	Living room -- Ceiling light and fan points, chajja light, beam light points, AC point etc.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e369ea5b-92de-4ba2-9f17-89b43e7214b6	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	19	Living room -- Dining area switch board locaion, height and points	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8f0982a1-d26a-4ce3-90aa-396b845b09cc	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	20	Living room -- AC Switch and point : location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
650163a3-4f09-4dcc-adda-32c9b9c4e83a	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	21	Toilet -- Main switch board location and points.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ac041546-b2e2-4042-bc2f-1b6d00f626ed	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	22	Toilet -- Light Point location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
75fd4e90-3026-4dae-9def-8d0a942d46e6	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	23	Living room -- TV switch board location, height and points	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7db8f9c7-8cf5-4dcf-8081-871276081bcc	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	24	Living room -- Side table switch board location, height and points	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7779b1d9-80c5-4e0c-b763-87b04fd0d4d0	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	25	Living room -- Main switch board location, height and points.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
23dc6e14-3192-4960-9bbc-a79ae66ed131	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	26	General -- Bell Buzzer location	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a09f7db5-fff4-4dc8-8766-a4e033ca4fa8	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	27	General -- LV board location, size.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dc75c0fe-75f0-4539-aff3-e53b200ad0d5	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	28	General -- DB Location, Size and depth	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb722333-d10d-45fd-a016-c5d837390ec5	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	29	Kitchen -- Exhaust point and switch location and height	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ea489618-f7a7-4e7b-a30e-2c2d76ab7832	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	30	Passage -- Main switch board location, height and points.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9df8e64a-81b9-46d3-8486-dd3709d61c4a	0cd9c0f2-008c-42b3-b3f8-815cddcf3008	31	Bedroom -- Night Lamp point location and height if provided.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a4067987-f7b3-4820-a3fe-e3bb684d8c1d	77b7b8f5-6b55-4a91-b448-7d3dc3825955	1	Proximity of trees to excavation area checked on site?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
4b55aeb5-df5a-4ad6-8424-1b91cc7507e2	77b7b8f5-6b55-4a91-b448-7d3dc3825955	2	Proximity of compound wall to excavation area checked on site?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
da23f273-8b4f-4e6c-81cf-9276903f26c1	77b7b8f5-6b55-4a91-b448-7d3dc3825955	3	Check any precautions need to be taken, if excavation is planned in rainy season.	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
170e8603-5c9b-44e7-8e6d-f174a9b994c5	77b7b8f5-6b55-4a91-b448-7d3dc3825955	4	Road Level Marking (0.00m level) and FGL marking	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
cee832ee-4071-4e49-bd31-7822e497a176	77b7b8f5-6b55-4a91-b448-7d3dc3825955	5	Set-Out Box : Full length (all four sides) & Diagonals (Kath-Kona) are checked?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
bac3e69e-b569-4863-89f7-a0036fb65b1e	77b7b8f5-6b55-4a91-b448-7d3dc3825955	6	Set-Out Box :Diagonals (Kath-kona)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a7b6dd1d-f980-43df-b449-8ed8e80c1359	77b7b8f5-6b55-4a91-b448-7d3dc3825955	7	Excavation Depth : Geotechnical Consultant checking and Report	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f00c9a38-a062-45f6-9293-116d95af6680	77b7b8f5-6b55-4a91-b448-7d3dc3825955	8	Excavation Depth : Structural Consultant Checking done at site?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
da85cfe0-a3c0-4748-bc1c-18ef849e6b71	77b7b8f5-6b55-4a91-b448-7d3dc3825955	9	Excavation depth confirmed by Geotechnical consultant?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1688a20d-4d8e-46e5-8a29-a4f2d8d312b9	77b7b8f5-6b55-4a91-b448-7d3dc3825955	10	Ground Water table as per the geo technical report is verified?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
806456f4-64c0-4669-86ea-6b2fbdb86f4c	763c67ca-8003-45d7-8975-ca0b3d63a1f2	1	Bedroom -- Skirting checking : height offset from wall if any, groove in gypsum, finishing near door frames.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b75a5653-0bd9-451b-879b-05afc2b5ed59	763c67ca-8003-45d7-8975-ca0b3d63a1f2	2	Passage -- Tile joint near kitchen, bedrooms and toilet	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
cd0e8ae2-2ea9-4966-843c-ebbbc5a11f66	763c67ca-8003-45d7-8975-ca0b3d63a1f2	3	Passage -- Tile drop near toilet	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3c76e97b-c216-482d-a457-af92a1fa68a4	763c67ca-8003-45d7-8975-ca0b3d63a1f2	4	Passage -- Any other point	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c41d20da-0e85-451b-ad2e-deb54e70c667	763c67ca-8003-45d7-8975-ca0b3d63a1f2	5	Kitchen -- Tile Size	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9c7402d7-593b-42b9-8be3-afdc70fa4ae2	763c67ca-8003-45d7-8975-ca0b3d63a1f2	6	Kitchen -- Start point tile	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
806e9eba-ab9f-422b-a4e4-f66fcf8515f6	763c67ca-8003-45d7-8975-ca0b3d63a1f2	7	Kitchen -- Line-out of tiles: one row and one columns to check the cut-tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4e75119b-a668-4fe2-ba54-7677b6e171dc	763c67ca-8003-45d7-8975-ca0b3d63a1f2	8	Kitchen -- Wastage adjusted as per the site line-out	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
46e1d41a-9318-4528-aaa8-f645894a4347	763c67ca-8003-45d7-8975-ca0b3d63a1f2	9	Kitchen -- Tile raise below platform	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f3a013fb-df3d-45b2-b74c-5249b7e31dc1	763c67ca-8003-45d7-8975-ca0b3d63a1f2	10	Bedroom -- Start point tile	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
32d7d77a-a27d-42bd-a107-b35ea677b6f4	763c67ca-8003-45d7-8975-ca0b3d63a1f2	11	Bedroom -- Line-out of tiles: one row and one columns to check the cut-tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3ed947d5-45e8-4019-958f-61fda7005c2e	763c67ca-8003-45d7-8975-ca0b3d63a1f2	12	Bedroom -- Wastage adjusted as per the site line-out	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3e120a5c-eb65-4112-9bdf-c044cc9df89d	763c67ca-8003-45d7-8975-ca0b3d63a1f2	13	Bedroom -- Door area tile joint	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7a76782d-9732-4584-a2b0-e34d029a20a5	763c67ca-8003-45d7-8975-ca0b3d63a1f2	14	Living Room -- Tile Size	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2121ae0e-b6b7-41b2-a650-991f4322bfbe	763c67ca-8003-45d7-8975-ca0b3d63a1f2	15	Living Room -- Start point tile	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
90355452-c6a4-4f71-b211-53eb079a5002	763c67ca-8003-45d7-8975-ca0b3d63a1f2	16	Living Room -- Line-out of tiles: one row and one columns to check the cut-tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
de4c440d-e9e9-480c-8830-239003e28847	763c67ca-8003-45d7-8975-ca0b3d63a1f2	17	Living Room -- Wastage adjusted as per the site line-out	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4aa93b52-ba1c-4eca-b155-26edc977e8c9	763c67ca-8003-45d7-8975-ca0b3d63a1f2	18	Living Room -- Main Door Threshold tile joint	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
99b00a98-f139-44cb-a677-87bc2e87ec0e	763c67ca-8003-45d7-8975-ca0b3d63a1f2	19	Living Room -- Skirting checking : height, offset from wall if any, groove in gypsum, finishing near door frames.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1125d7f7-f232-41b8-9b51-f70df447aa6f	763c67ca-8003-45d7-8975-ca0b3d63a1f2	20	Passage -- Tile Size	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
114f937b-5664-42c6-919e-4a2a60455e17	763c67ca-8003-45d7-8975-ca0b3d63a1f2	21	Passage -- Tile joints, cut tiles etc.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8cab6a19-7b6b-4185-83a9-ff7a61acfe42	763c67ca-8003-45d7-8975-ca0b3d63a1f2	22	Passage -- Wastage adjusted as per the site line-out	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
61539d37-dadb-40c8-8b91-2faa5a11c883	4880302f-a0af-415f-bdee-05aaf2000922	1	Finished floor level marking on site checked on all the walls?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
90fad333-8d59-44da-9357-c8190899ff3a	4880302f-a0af-415f-bdee-05aaf2000922	2	Door side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bdd1e43d-79f1-4686-babd-0334822e94b5	4880302f-a0af-415f-bdee-05aaf2000922	3	Window side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0bff0e4e-6152-4226-905b-6666fd20c985	4880302f-a0af-415f-bdee-05aaf2000922	4	Right hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f826e1cb-d7af-4abb-81ba-c6540849d2d9	4880302f-a0af-415f-bdee-05aaf2000922	5	Left hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a42c0dc6-4416-4497-af8f-a7f05e92cf7a	cf477e15-8e16-4920-b977-34684003db72	1	Left hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4584cd00-2030-40e4-a4cd-f73707be9ba3	cf477e15-8e16-4920-b977-34684003db72	2	Finished floor level marking on site on all the walls	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c4bb93c4-c63a-4cf9-b5dc-78c271a375d9	cf477e15-8e16-4920-b977-34684003db72	3	Door side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
39cef2d6-1356-40ca-a2a8-1f386c9ab175	cf477e15-8e16-4920-b977-34684003db72	4	Window side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
11932c55-1e06-4082-ba51-9c8f05470852	cf477e15-8e16-4920-b977-34684003db72	5	Right hand side wall :  Tile marking: Start tile, cut-tile, adjustments as per wastage and tile joint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c444ed91-409c-44ef-9d5e-1b7b255f6a90	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	1	Electrical conduit location in beams with respect to masonry location.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
78dc1984-741b-43fd-a89e-ef3b78b96203	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	2	100mm thick walls is verified as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
27eed42d-1e14-4ca0-aef5-a28b4548ab31	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	3	Staircase span as per approved drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
390e63f0-9a2b-44f6-a690-3cba63e8ab67	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	4	Lobby Measurement as per approved drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b72b8d07-b48f-4d3d-bda8-b542c57b0051	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	5	Parapet wall height marking is true and as per the drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d177e597-24a1-4658-94dd-ab4b72f051fd	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	6	Verify if any wall is marked as RCC wall in approved drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dd1aa641-8b31-4b92-859b-7f917b4d8785	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	7	150mm thick walls is verified as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b7e3184c-ae33-42b5-bfd8-4b8422d4fbe9	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	8	Plum of the lineout from the beam above for offset is verified?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2581db1d-12fa-4386-b12e-9bc35dbc6e23	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	9	Diagonals (Kath-kona) of the masonry lineout is checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
64ebc163-1426-4830-9c80-0646675e64ba	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	10	Masonry Lineout measurements as per WD?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e3e1d6c3-a807-4b1d-a1d1-30fc9897f1e9	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	11	Finished floor level marking is verified?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0db9e55b-d43f-4d8f-bd08-1f2261a0f1c4	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	12	Duct area masonry work required? (if any)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ebbfe9d3-1fc1-4c17-9c06-5805d9f0c18c	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	13	Sunk Slab area lineout, offset etc. as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
988126d7-8a31-4d2b-b575-e843c7eb3c03	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	14	Raise slab area lineout. offset etc. as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0b417d86-170f-43ac-922b-f75375d30683	6bd6b9d3-078d-45a1-a59f-996a905db302	1	Checked for brush marks?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f1cddcaf-cd24-47a3-bd57-d7c3d91ca36a	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	15	Window location, Sill and lintel marking from finished floor level/top of finishing (TOF) level. (For all the windows including toilet windows)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b60872f2-3440-44ae-962a-5bd5452e73e0	9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	16	Door location and lintel marking from finished floor level/top of finishing (TOF) level. (For all the doors)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bfbf8e88-c883-4374-b467-e11b978d0f0a	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	1	Open Space Checked as per IOD Plan?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f8db54bd-7545-499d-8a00-e9025f1108c7	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	2	Provision of trench for services is provided?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a65b0817-2f06-4c4f-af89-d442424ebd71	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	3	Is Road Level Marking marked (0.00m level)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
884fdae0-a8af-415e-9853-77a9b70392e8	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	4	Surrounding Ground level Marking (FGL)	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
dfaeac97-d82f-4113-9beb-32cade6aeb2b	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	5	Checked Plinth Level: Stilt as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5678fd1c-0841-469b-b39e-06416dc75c6c	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	6	Checked Plinth Level: Entrance Lobby as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
33d712e7-484e-486f-8279-1ef71243cb2d	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	7	Checked Plinth Level: Shops as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
77f8b550-21d4-4a97-9eaa-e59ecb41795f	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	8	Checked Plinth Level: Internal Chowk as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b8ce82f5-50af-4191-83e7-2c65ceb34715	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	9	Checked Plinth Level: Substation (if any), Meter room etc.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ceab6919-0164-4c83-ac29-d1c176e52277	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	10	Plinth beam levels checked properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3b4c997a-122d-4b2e-8d17-7fa361aada85	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	11	Plinth beam Sizes checked properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
776aefca-3ad9-41ad-a00a-c6f86599b591	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	12	Plinth Beam location checked properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c78c4cb8-098b-45f2-9dbc-b59797704035	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	13	Plinth Beam Gala Kath-Kona (Diagonals) are checked properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
31bf497f-4a10-473e-b4d0-fdf9515a7b8b	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	14	Sleeves in Plinth beams for services?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5331bc4a-7999-40e0-949d-94c9bbf4efe5	4baf4c4c-e2b3-45f7-a338-18ac3b07c543	15	Are Plinth beams affected due to services?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
94b13795-9c3d-4413-b646-4300a4d5623c	7d89274d-b4fc-448c-99e4-9d5538b93615	1	Kitchen -- Location and size of Kitchen Sink and platform is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5dae0fdf-6edb-4f4c-b888-bbc8025bde8f	7d89274d-b4fc-448c-99e4-9d5538b93615	2	Kitchen -- Location of Sink Cock and height as per tile marking is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4a11aa98-4514-4964-858a-727138eca7ee	7d89274d-b4fc-448c-99e4-9d5538b93615	3	Kitchen -- Location of the Nahani Trap is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5f3108ce-29c5-4562-addf-ec9270e1e0c0	7d89274d-b4fc-448c-99e4-9d5538b93615	4	Kitchen -- Location of Washing machine drainage point and connection to the nahani trap is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7630ed66-f70a-459e-bfe2-38e8f5405dbd	7cfca77d-6fe9-467a-93d4-e55066a143bc	13	Lobby Area -- Floor Plate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9bec648f-673b-4d19-bcc3-df5234c1e5ba	7d89274d-b4fc-448c-99e4-9d5538b93615	5	Kitchen -- Aquaguard point location and height as per tile marking is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d586c8be-5715-4de3-99d9-e2fe6973557c	7d89274d-b4fc-448c-99e4-9d5538b93615	6	Kitchen -- Washing machine water supply point location and height is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
da25f291-ddc0-46b2-90f8-24586868cb54	7d89274d-b4fc-448c-99e4-9d5538b93615	7	Kitchen -- Clashes of plumning lines and points with electrical lines/switchboards and/or tile joints are checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
75fca7be-0054-49ba-9a02-668fb7920538	7d89274d-b4fc-448c-99e4-9d5538b93615	8	Toilet -- Location, size and height of washbasin is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1e9c3049-f963-4e09-b7d1-13f37f86a14f	7d89274d-b4fc-448c-99e4-9d5538b93615	9	Toilet -- Location of washbasin spout/tap is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1d819793-0e95-4efc-ae9f-eeeb25642b19	7d89274d-b4fc-448c-99e4-9d5538b93615	10	Toilet -- Location of WC and height is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
88098e0a-fd11-40e0-9fea-cd30c2c0bab9	7d89274d-b4fc-448c-99e4-9d5538b93615	11	Toilet -- Location of flush valve and height is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
241ab47f-0a17-4363-b625-cab93cb72335	7d89274d-b4fc-448c-99e4-9d5538b93615	12	Toilet -- Location and height of two way bib cock with jet spray is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
62b1da8f-109f-4b5d-835f-478153ee4058	7d89274d-b4fc-448c-99e4-9d5538b93615	13	Toilet -- Location and heights of the diverter, spout and shower is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6bfbe177-596d-40e3-ae07-1b534ae36082	7d89274d-b4fc-448c-99e4-9d5538b93615	14	Toilet -- Loft tank angle cock location and height is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
06d5c17e-0928-4a37-a8bf-5c872fae57fc	7d89274d-b4fc-448c-99e4-9d5538b93615	15	Toilet -- Location and height of angle cock for gyeser  is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ad8d59bd-0427-4bee-9713-a375b496bc7b	7d89274d-b4fc-448c-99e4-9d5538b93615	16	Toilet -- point and angle cock for gyeser and gyeser position is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
96cf58c0-09ac-47dc-8975-30c588eec46b	7d89274d-b4fc-448c-99e4-9d5538b93615	17	Toilet -- Clashes of plumbing lines and points with electrical lines/switchboards and/or tile joints are checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f96c4137-cc1e-4b3f-a43e-82d925da7081	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	1	Existing trees : Is required tree cutting done on site as per NOC received?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
81c06614-6f22-4ef0-b37e-e5b1dfacbafd	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	2	Disconnecting chamber location marked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3bf4ae99-10bd-4cdb-b162-c4093f97512b	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	3	Existing well : Current condition is acceptable, please add remarks in case of repairing/re-construction is needed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d17fbe6d-3779-44f2-b741-763cc90d46d7	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	4	Front Branding elevation design prepared and executed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
40745156-2630-4b75-9dec-490a746b233c	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	5	Master file drawing discussed with site team for site constraints?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
435933ac-63b9-441e-8ab1-e6211312c245	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	6	Existing Substation : Application for temporary shifting, if required.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fbb30b3f-f4b7-4853-bfa3-0c5ccdca27f1	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	7	Existing Substation : If present then location needs to be marked.	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
7d52a102-9fa2-4718-a1b1-880f01d7f37b	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	8	Existing trees : Obstructing the construction area, driveway?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
82ef8863-65d5-4648-a821-e1096cf00334	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	9	Existing Compound wall :  Current condition, any repairs / re-construction needed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
921e4705-975f-457a-9f4b-eeccdcac6c49	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	10	Carraigeway permission to be taken in case new gates are to be executed on site for construction stage	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb6eb925-7fb5-4fed-b4dc-6260e952c73c	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	11	Existing Entry Exit gates : Feasible to be used during construction?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
076637c8-705e-41ae-9b1a-8449ea93e2e1	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	12	Site logistic plan is discussed & prepared?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
418b44ec-b885-44e7-be3c-ddf8b49a66a6	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	13	Demolition plan : ( Indicating what needs to be retained )	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
bcb7ba33-0b60-4458-b3e1-9af47eeb3b69	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	14	Setback checking done as per demarcation plan?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
522a8059-1b26-400a-a69c-78b3671de4e6	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	15	Fixed Points on Plot / Plot boundary for Set-Out start?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9dd5143f-3c69-4e97-8a3b-3597a55eb63f	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	16	Road Level marking on site  (+0.00m) done & Checked the road levels at multiple points throughout the width of the site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
42df3c14-6246-47f1-91b3-7bb4f753e5cd	a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	17	Existing trees: If Yes, then is tree cutting NOC received?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
017352af-7bfa-46eb-8f40-0b956e5086a7	1abef4d6-a329-44d7-acd4-bd110b214acc	1	Retaining wall : Length in Metres	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
e124f373-56b7-4517-bc0b-7da788ea97ee	1abef4d6-a329-44d7-acd4-bd110b214acc	2	Retaining wall : Thickness Metres	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
65e2b6fe-2180-4759-9d20-01b145a7c4e0	1abef4d6-a329-44d7-acd4-bd110b214acc	3	Retaining wall : Pour plan approved by Structural consultant?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
4a735fb7-549c-40a0-9131-63534c68308b	1abef4d6-a329-44d7-acd4-bd110b214acc	4	Retaining wall : cut-outs for services, if any	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
abe96a3c-2cab-4dfd-b7a6-ad9feaa21e56	1abef4d6-a329-44d7-acd4-bd110b214acc	5	Blinding wall on Shore piles?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
00b2dc9d-aa0a-4a44-89a9-b28b7ac31a51	1abef4d6-a329-44d7-acd4-bd110b214acc	6	Waterproofing on Blinding wall done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
45945ccd-1658-44be-a6b9-f4ed29494dd8	1abef4d6-a329-44d7-acd4-bd110b214acc	7	Retaining wall : Cover provision	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
ced6303a-d4a6-4335-9e7f-9c177d5d6ab2	1abef4d6-a329-44d7-acd4-bd110b214acc	8	Retaining wall : Height in Metres	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
d8f85deb-7caf-4d65-a351-94a19e84c5b3	1abef4d6-a329-44d7-acd4-bd110b214acc	9	Retaining wall : Location.	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
76c85944-084a-4632-8ffb-2819245c72cd	01830c47-566c-4941-8486-09bc594859da	1	Temporary Meter location	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
84a33f79-627d-4ff6-a557-303a02d9b4a6	01830c47-566c-4941-8486-09bc594859da	2	Site workers toilet location	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7e34bc67-3b9c-4f41-a81d-96df69adfa97	01830c47-566c-4941-8486-09bc594859da	3	Building Set-Out Box Start Points from 2 or max 4 Fixed Points on Plot Boundary?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
526b23a7-a2a8-4cf9-8a40-a719116fbfb1	01830c47-566c-4941-8486-09bc594859da	4	Fixed Points on Plot / Plot boundary for Set-Out start?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ae04263e-b06c-471a-a10c-d0de8259f443	01830c47-566c-4941-8486-09bc594859da	5	Proposed Ground level marking (FGL) is done?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
a90aba45-8e61-41dc-aee8-54cde82e394e	01830c47-566c-4941-8486-09bc594859da	6	Existing Ground level marking is done?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
2ee94adc-f374-4538-bd09-8cfa2d99e931	01830c47-566c-4941-8486-09bc594859da	7	Road Level Marking (0.00m level) is marked?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
f0dbe609-364b-44c7-8bf8-7199d2c7b302	01830c47-566c-4941-8486-09bc594859da	8	Building Set-Out Box setting from the Start points	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4cccb1eb-387b-446a-8000-ef192b37e2d2	01830c47-566c-4941-8486-09bc594859da	9	Set-Out Box : Full length (all four sides)	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
890fb482-4079-49ec-b821-fb55bad11e74	01830c47-566c-4941-8486-09bc594859da	10	Set-Out Box :Diagonals (Kath-kona)	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
16622ba6-f4a4-4ead-b879-0fb66e5f949e	01830c47-566c-4941-8486-09bc594859da	11	Open-Spaces on all sides (should be as per IOD Plan)	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
6b3d9bcd-55dc-434e-9a67-a75d71581b5a	01830c47-566c-4941-8486-09bc594859da	12	Once Set-out box and open spaces are found to be ok, pillar to be cast on all four corners of plot to keep a fixed marking of set-our box .	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
2ed62677-0cdf-40b4-8bca-7b1bd201fc25	01830c47-566c-4941-8486-09bc594859da	13	Disconnecting chamber location and depth	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
a9818b93-fcf2-4cbd-9913-f38bbe86e8d8	3896f7c0-754c-4f98-9480-1a8289ba3351	1	Set-Out Box Full length and Diagonal dimension (Kath-Kona)	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
6cd06a42-4189-4b79-bcf4-b8d05fb087b7	3896f7c0-754c-4f98-9480-1a8289ba3351	2	Shore pile Centerline : X-Axis Points	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
dad656ce-85f4-47c9-b273-08651a66dcea	3896f7c0-754c-4f98-9480-1a8289ba3351	3	Shore pile Centerline : Y-Axis Points	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b3c14c51-fef2-4712-acc0-3051602c006a	3896f7c0-754c-4f98-9480-1a8289ba3351	4	Existing trees : Obstructing for shore piles?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b3e44361-1a92-454a-89ca-9804eeb69120	3896f7c0-754c-4f98-9480-1a8289ba3351	5	Shore piles Levels : Top level of capping beam as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
06f8ef35-9b21-4edb-9a85-363cc91054d7	3896f7c0-754c-4f98-9480-1a8289ba3351	6	Road Level Marking (0.00m level) and FGL marking	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
e423f76d-cbc7-427e-96a8-1d5538bea19f	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	1	Re-checked the set-out box, diagonals, openspaces and centerline marking on railing patti transferred in excavated area.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
609e7300-d1fd-4d30-9df2-43de56475a59	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	2	Waterproofing on Blinding wall on Shore piles in case of Basement/UGT/Pits?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
98b32e12-d439-4f74-8445-6ddadc6fe3ca	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	3	Blinding wall on Shore piles in case of Basement/UGT/Pits is done?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
761bd36a-6f91-4332-b16f-2f4538435369	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	4	Lift/car pit pardi dowels : Provision left?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4fec6539-41a7-4887-aa7d-fa8c55d6a27f	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	5	Tie beam Dowels : Provision left?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
266d8598-71a5-4ee2-9102-aecaff3a9651	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	6	Retaining wall dowels : Provision left?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
82771782-09ca-4eed-9c36-370944b0c3b6	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	7	Raft Dowels : Provision left?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
24575126-21d2-4e03-ba24-83401ab630bd	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	8	Bottom level of footing as per drawing/soil report.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b5d9bd54-4146-4001-b8b6-de893d7c57d5	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	9	Raft : Pressure release pipe provision in case of basement/pits /high ground water table or as suggested by structural consultant?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4ecae4b3-4234-4635-a410-142e722c9587	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	10	Raft : Pour plan/Phase plan approved by structural consultant?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c20b58c5-085d-48e8-af95-b17d477bc2bb	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	11	Bottom Waterproofing : provision in case of pits, basement raft etc done properly?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0302c423-3fbf-4864-9e5c-731b24598c38	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	12	PCC : In level and without undulations	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
727fd916-507d-46b3-ae90-4f563a5550a8	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	13	Footing Cover of same strength properly placed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8c5f8a74-e242-43d5-bea5-750eaec47cfb	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	14	Distance between surrounding footings?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e75eb8ed-459e-4eed-853d-c28cce2bcaa2	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	15	Size of each footing (LxBxH) with offset from the column sides/center are correctly measured?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
69b8fbd5-851e-421a-b253-5d6dd9b4251b	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	16	Size of footing pedestal	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
d658161f-5775-48a8-880c-4d77281c67e8	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	17	Size of column of each footing and pedestal is checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6ed82353-390d-4af5-9eba-166235c336dc	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	18	Centerline point : Y-Axis Point of Each Column? Mention Column No.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
300fd308-8933-45db-9856-420eb0e1b807	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	19	Centerline point : X-Axis Point of Each Column? Mention Column No.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
ff144d2e-a145-48cc-823e-1ce1f2a20e67	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	20	Column Shuttering patti fixed to check column centers? (khilla marking needed)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
44e4a3fc-4be4-4b80-865b-958048f80667	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	21	Transfer set-out box and centerling from ground level to railing in excavated pit i.e. Excavated area.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
6d86b9de-53c4-4543-882e-aa8365fe168a	553fbdb2-0c27-4223-8c9d-d942c7fb82cc	22	Footing depth : Khilla marking for pour depth is checked?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
53fa411a-ebe6-4a8f-86a5-7e63e5d2d351	cb390a82-c157-4d0c-88ef-e1f55819df0d	1	Slab : Outer Offset-measurements as per Architectural WD?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
7cf7955a-092e-4ef7-a89f-5210d418648e	cb390a82-c157-4d0c-88ef-e1f55819df0d	2	Slab Shuttering Measurements of each gala is true and correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bc968272-e894-44c6-a34b-a643edad390b	cb390a82-c157-4d0c-88ef-e1f55819df0d	3	Slab Gala diagonal measurements (Kath Kona) are proper?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dbe6dd35-632d-4575-b4ba-17c8808f83b3	cb390a82-c157-4d0c-88ef-e1f55819df0d	4	Slab Level checking : T.O.S. as per WD ?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
c9714700-b9df-4823-9e54-828b09c70e31	cb390a82-c157-4d0c-88ef-e1f55819df0d	5	Sunk Slab : Specifically check the offset of sunk compared to wall/beam	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
683d7bdb-f200-49f1-b361-a86014d12a70	cb390a82-c157-4d0c-88ef-e1f55819df0d	6	Raise Slab	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
63d655b3-f7ad-4b06-b1db-af717389786b	cb390a82-c157-4d0c-88ef-e1f55819df0d	7	Beam Location is as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2a994ec4-68a5-4812-9a88-0b566642081f	cb390a82-c157-4d0c-88ef-e1f55819df0d	8	Beam Depth is as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
703e97a5-c284-4499-aed3-26e506863c3a	cb390a82-c157-4d0c-88ef-e1f55819df0d	9	Kitchen beam reduction near sunk as per drawing?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
f3cd8501-5e4f-480b-b5de-c090950a897f	cb390a82-c157-4d0c-88ef-e1f55819df0d	10	Toilet beam near loft entry as per drawing?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
24750c25-be67-4a63-b9d9-69f549cdcb1f	cb390a82-c157-4d0c-88ef-e1f55819df0d	11	Staircase landing/midlanding beams are properly measured?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6e9630f6-162d-474e-8852-556ce89c1bb4	cb390a82-c157-4d0c-88ef-e1f55819df0d	12	Duct beams with service slab are properly measured?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d7fa58ab-34f8-4ba8-b6cf-1865a25f1b85	cb390a82-c157-4d0c-88ef-e1f55819df0d	13	Chajja Slab : Location, length, sunk etc. is proper?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
52dbf89f-e855-4495-9f6b-e64ffdeb57c8	cb390a82-c157-4d0c-88ef-e1f55819df0d	14	Electrical points : are correctly placed?\ni. Ceiling Lights\nii. Ceiling Fan\niii. Beam Light\niv. Chajja Light	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6f0da889-2fa0-45c6-806c-52df51487ff3	cb390a82-c157-4d0c-88ef-e1f55819df0d	15	Electrical conduits: are correctly placed?\ni. Conduit from Duct to main DB in flats\nii. Conduits from DB to switchboard and light/fan points laid as per lower floor blockwork location.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
065801ad-71f4-40c1-8567-b9131d1ab183	cb390a82-c157-4d0c-88ef-e1f55819df0d	16	Shuttering change needed? (to be changed in max. after  7 slab casting)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
830dcfba-a10a-4209-a913-6f609c24a75c	cb390a82-c157-4d0c-88ef-e1f55819df0d	17	Sleeves in beams and slab are properly placed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
194b2871-4e70-462f-b3c9-692813194c3d	cb390a82-c157-4d0c-88ef-e1f55819df0d	18	Cut-outs in beams and slab are properly placed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
652246fa-7f61-424b-9b0d-290789b003b5	cb390a82-c157-4d0c-88ef-e1f55819df0d	19	Dowells for RCC walls are kept properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
39495dba-9440-4fd0-aea7-e5f1ceb91451	cb390a82-c157-4d0c-88ef-e1f55819df0d	20	Beam and Column Covers are properly placed and acceptable?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b08ae79d-16ea-4c85-be65-927aa789972e	cb390a82-c157-4d0c-88ef-e1f55819df0d	21	Slab Cleaning, Joint packing with tape, Oiling of shuttering etc done properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1185ef34-c72d-4f9f-824d-6f57bc55654c	cb390a82-c157-4d0c-88ef-e1f55819df0d	22	Slab : Outer full length and width measurements as per Architectural WD?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
c8d77872-d163-486b-83e8-30262c09842c	7cfca77d-6fe9-467a-93d4-e55066a143bc	1	Misc -- Kitchen Fins	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d4cca197-4eff-4cee-8824-ea26c610a46f	7cfca77d-6fe9-467a-93d4-e55066a143bc	2	Misc -- Pump	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e7331dbb-9287-4d70-b598-974a8c3ce96b	7cfca77d-6fe9-467a-93d4-e55066a143bc	3	Misc -- Duct Coverage with Jali	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6a07d4f1-d39e-46d0-b571-9ba9e29955ca	7cfca77d-6fe9-467a-93d4-e55066a143bc	4	Misc -- Duct Fins	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
579f73d5-5f36-4b15-b470-82ebfc5d2622	7cfca77d-6fe9-467a-93d4-e55066a143bc	5	Ground Floor -- Electrical Meter Panel Shutters	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
20a79c2e-2c96-44e3-af0a-2b3e8533e098	7cfca77d-6fe9-467a-93d4-e55066a143bc	6	Ground Floor -- Lobby Finishes	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d6b765af-b9de-4bec-9489-362d70f647cd	7cfca77d-6fe9-467a-93d4-e55066a143bc	7	Ground Floor -- Lifts	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8d201644-8f5d-4548-81d0-19ccdd1bc520	7cfca77d-6fe9-467a-93d4-e55066a143bc	8	Ground Floor -- Mechnical parking (working Properly )	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c49a96e1-1033-448a-ba61-a855b11410a0	7cfca77d-6fe9-467a-93d4-e55066a143bc	9	Ground Floor -- Paver  (No cracks/brocken, Clean)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
734cd079-4327-4da3-8ab3-09dda44bc632	7cfca77d-6fe9-467a-93d4-e55066a143bc	10	Ground Floor -- Compond Wall finishes (Texture, Paint)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
80cb0e71-09c7-460a-9257-a3b96c27f424	7cfca77d-6fe9-467a-93d4-e55066a143bc	11	Ground Floor -- Gate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
55991ad8-1daa-4c12-81dd-c84f575f3288	7cfca77d-6fe9-467a-93d4-e55066a143bc	12	Lobby Area -- Camera	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c36af5df-34f2-4ff1-9dee-c8ac7e586d6b	7cfca77d-6fe9-467a-93d4-e55066a143bc	14	Lobby Area -- Electric Fixtures	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b553337b-61fc-48cf-9c32-5ff125db6051	7cfca77d-6fe9-467a-93d4-e55066a143bc	15	Lobby Area -- Granite Frame Finishing & Polishing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0ab1a965-9207-40ad-a52f-a4c1fde54e4c	7cfca77d-6fe9-467a-93d4-e55066a143bc	16	Lobby Area -- Flooring (Joint Filling ,Acid Wash)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
73f01dd5-fa39-4e9b-b5d2-5ed6064313e0	7cfca77d-6fe9-467a-93d4-e55066a143bc	17	Lobby Area -- Gypsum finish (Line level, No cracks, No dampness)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a20046dc-b609-4e6f-98cb-5bd109a6b0f5	7cfca77d-6fe9-467a-93d4-e55066a143bc	18	Terrace Area -- Amenities (if any)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
caa1a6ac-1ab2-4322-945a-eeed1c7429a1	7cfca77d-6fe9-467a-93d4-e55066a143bc	19	Terrace Area -- Any leakges or not	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a8576845-977e-41b6-ada5-931779139f52	7cfca77d-6fe9-467a-93d4-e55066a143bc	20	Terrace Area -- Cleaning work	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9ecd36df-1923-42c9-b530-d1fc4ba6f5ee	7cfca77d-6fe9-467a-93d4-e55066a143bc	21	Terrace Area -- Light point	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
62be3bb2-a54c-4d9f-9c90-1a582411d263	7cfca77d-6fe9-467a-93d4-e55066a143bc	22	Staircase -- Acid Wash	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5cae5692-3d01-42ec-8974-4525fbfdad2c	7cfca77d-6fe9-467a-93d4-e55066a143bc	23	Staircase -- Wall Finishes (Line level, No cracks, No dampness)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c829958f-4f23-4f3f-a1ab-cc4a28c58034	7cfca77d-6fe9-467a-93d4-e55066a143bc	24	Staircase -- Electric Fixtures	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3574d022-e318-461a-aab4-6abd1aff3b1b	7cfca77d-6fe9-467a-93d4-e55066a143bc	25	Staircase -- Window (Granite and Marble Framing)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ab1d93e0-39fa-47a9-9b92-42cbb8cb7b24	7cfca77d-6fe9-467a-93d4-e55066a143bc	26	Staircase -- Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1681cf01-765e-414f-a0e9-c74f7ed1d770	7cfca77d-6fe9-467a-93d4-e55066a143bc	27	Staircase -- Landing and Mid landing Flooring Finishes	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
507279ce-5b34-4e63-bad8-cf20f091a3fd	7cfca77d-6fe9-467a-93d4-e55066a143bc	28	Staircase -- Tread And Riser Finishing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e6f0d350-9b83-43e3-9a27-7be7c1ebb4c3	7cfca77d-6fe9-467a-93d4-e55066a143bc	29	Flat -- Acid wash (Cleaning and moping completed)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
78da5f88-046a-4927-91c5-3b72ae0a43c9	7cfca77d-6fe9-467a-93d4-e55066a143bc	30	Flat -- Name Plate : Installed and cleaned	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2001369f-3a95-44f4-a8a4-5b661dfc784a	7cfca77d-6fe9-467a-93d4-e55066a143bc	31	Flat -- Sleeve/conduit covering plate : All sleeves and electrical points should be covered with covering plates, no paint marks on the plate, fixed with screws.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
87cf0617-24d8-4d7b-a40f-d53bca795ddb	7cfca77d-6fe9-467a-93d4-e55066a143bc	32	Flat -- Beading Patti/ Moulding Patti : Moulding patti fixed on door frames, polished, no paint marks, no cracks, no chipping.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a912ce4c-4821-401c-895d-5fdae32e10b8	7cfca77d-6fe9-467a-93d4-e55066a143bc	33	Flat -- Sagety Door Grill : Safety grill fixed properly with all screws and no gaps seen, not broken, no scratches.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
71408f42-0cb3-4445-bfca-73829060cfde	7cfca77d-6fe9-467a-93d4-e55066a143bc	34	Flat -- Safety Door : Edge Polishing completed, no paint marks, Clean Laminate, no bubbles in the laminate, no chiping/scratches in the laminate, Lock & other fittings working properly, all screws present in the hinges, safety grill fixed properly with all screws and no gaps seen	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7af8ece5-4b4f-46e6-833b-ccdeba4c1f32	7cfca77d-6fe9-467a-93d4-e55066a143bc	35	Flat -- Main Door : Edge Polishing completed, no paint marks, Clean Laminate, no bubbles in the laminate, no chiping/scratches in the laminate, Lock & other fittings working properly, all screws present in the hinges.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f2936f54-109b-43d1-9d74-a270bc3814ce	7cfca77d-6fe9-467a-93d4-e55066a143bc	36	Flat -- Window M.S.Railing : Fitting completed, celan, no paint marks, not rusted, well painted	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
42bba444-0e34-4abf-a139-a536018bcf39	7cfca77d-6fe9-467a-93d4-e55066a143bc	37	Flat -- Glass Railing : Fitting completed, celan, no paint marks no broken glass, no chipping	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bed762b6-a1c7-4df6-9dc7-cb6a8ff71566	7cfca77d-6fe9-467a-93d4-e55066a143bc	38	Flat -- Plumbing & Sanitary Fitting : Fitting completed, Clean, working properly	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d92266ed-642e-4c46-b6f6-0cc2a8c2e4c1	7cfca77d-6fe9-467a-93d4-e55066a143bc	39	Flat -- Hardware : Hinges, door handles, door knobs, Aldrop, door magnet, door stopper, etc, provided, clean and in working condition, not rusted.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6bc6b6f8-5c1d-45bd-a92c-d464b5723f1f	7cfca77d-6fe9-467a-93d4-e55066a143bc	40	Flat -- Windows (with mosquito nets) : Clean, tracks clean, no paint marks, working smoothly, mosquito net clean, locks working smoothly, all screws present, rain water drainage present, louvered window operates smoothly, no broken glass	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a63af9f0-75a9-4436-a393-8dfb0480106e	7cfca77d-6fe9-467a-93d4-e55066a143bc	41	Flat -- Granite Frame Finishing & Polishing : Finishing, no chiping/craks in frame, cracks, no wall paint marks, dhar polish/round moulding finished	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e262e003-12f5-49fb-95df-32381a9e0c07	7cfca77d-6fe9-467a-93d4-e55066a143bc	42	Flat -- Wooden Frame Polishing work : Finishing, no chiping in frame, cracks, no wall paint marks	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5f71a807-32c5-45b5-a4ac-d0b14920f1c4	7cfca77d-6fe9-467a-93d4-e55066a143bc	43	Flat -- Internal Paint : No brush strokes seen, finishing proper, on hairline cracks, no dampness	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1d72943d-3760-4f5d-a291-781b3687f7e4	7cfca77d-6fe9-467a-93d4-e55066a143bc	44	Flat -- Switch Board : All electrical points and switchboards in line-level, clean, no paint marks, no gaps in between switchboard plate and wall, switches working smoothly	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
346752a0-606c-4413-bc55-67356f4747b6	7cfca77d-6fe9-467a-93d4-e55066a143bc	45	Flat -- Electrical Work/Points : Electrical points covered with plate, clean, chajja light clean, tubelight and toilet light clean and working, Gyeser provided and working, exhaust provided and working, intercom provided	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
01d508fe-2d49-4101-8232-af6f943d43ab	7cfca77d-6fe9-467a-93d4-e55066a143bc	46	Flat -- Loft Finishing : Gypsum and paint completed properly, clean	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a0c39dc6-0d04-4238-b54b-31ca2fc9b897	7cfca77d-6fe9-467a-93d4-e55066a143bc	47	Flat -- Door Frame & Door shutter finishing : Polishing completed, no paint marks, Clean Laminate, Lock & other fittings working properly, all screws present in the hinges, safety grill fixed properly with all screws and no gaps seen	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
082b062d-918b-402f-890d-37029fbfd869	7cfca77d-6fe9-467a-93d4-e55066a143bc	48	Flat -- Skirting : Height, clean, no chipping, joints filled	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
14fb51d1-9590-4f21-a817-f91d41125c35	7cfca77d-6fe9-467a-93d4-e55066a143bc	49	Flat -- Flat Flooring : Joint Filling , Acid Wash	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d608d2a9-9fc9-4ac2-8d14-0d719f329f0c	7cfca77d-6fe9-467a-93d4-e55066a143bc	50	Flat -- Toilet Flooring : Joint filing, No broken tiles, Complete with nahani trap	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c5c969e3-cecc-48e3-8a6d-e0e351fc90d7	7cfca77d-6fe9-467a-93d4-e55066a143bc	51	Flat -- Toilet Dado  : Line and level, Joint Filling, No broken tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4e1f8bb7-8d28-4e35-9913-d471876f8b23	7cfca77d-6fe9-467a-93d4-e55066a143bc	52	Flat -- Kitchen Platform : Moulding, No cracks, Clean	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
73a64fd9-2a0c-4c9c-95a6-f2fbc662adc8	7cfca77d-6fe9-467a-93d4-e55066a143bc	53	Flat -- Kitchen dado : Line and level, Joint Filling, No broken tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9a7d9397-7ec1-4791-849c-fcdf56ef610d	7cfca77d-6fe9-467a-93d4-e55066a143bc	54	Flat -- Running Grooves	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6a157831-1cc9-478a-a686-9451c9b2cab0	7cfca77d-6fe9-467a-93d4-e55066a143bc	55	Flat -- Internal Paint  : Finishing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
de6e9b24-33ff-467d-80dd-91845c193851	7cfca77d-6fe9-467a-93d4-e55066a143bc	56	Flat -- Gypsum finish : Line level, No cracks, No dampness	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4e7047aa-0685-4215-af22-879e97499a4e	c29821e3-bede-44ab-90dd-ad73cb014326	1	Parapet height is correct?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
31df748b-7529-40c6-9fac-6397c164837a	c29821e3-bede-44ab-90dd-ad73cb014326	2	Parapet handrail detail : Wood/Granite/M.S. handrail is as per the approved design and make?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c73edbec-6108-4ffa-85a5-19967ea664b7	c29821e3-bede-44ab-90dd-ad73cb014326	3	Midlanding : Skirting, Granite patta, vitrified tile flooring checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6de07a04-21a1-49aa-bcb1-a71952651f2c	c29821e3-bede-44ab-90dd-ad73cb014326	4	Floor number & Signage location?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
38d19abe-3e9f-40a0-9662-2a240a5ce5bf	b32bdc1a-bef2-4cb7-9056-7519979005f4	26	BED-04 :-- Aluminium Sliding Window	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8c59fa71-bef1-4e10-9e9c-e7693b20d80a	c29821e3-bede-44ab-90dd-ad73cb014326	5	Ceiling : Light points, Sprinkler location etc. is correct and checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
aade4604-390b-4140-af1c-a967ddf079e0	c29821e3-bede-44ab-90dd-ad73cb014326	6	Lobby : Fire pipe and electrical conduit panelling checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1b77ab22-1d1e-496e-b96f-77facee09a1a	c29821e3-bede-44ab-90dd-ad73cb014326	7	Lobby : Granite patta near lift entrance door checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4373d03c-b9f7-4684-bbba-0b1020f05c02	c29821e3-bede-44ab-90dd-ad73cb014326	8	Staircase window grill (if any)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
24d34c22-a477-440d-9880-86e1a3b044b3	c29821e3-bede-44ab-90dd-ad73cb014326	9	Lobby : Flooring, Skirting, Granite patta, Vitrified tile flooring checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3ec58a3f-0f31-41f8-aba3-02ccb6deaccb	c29821e3-bede-44ab-90dd-ad73cb014326	10	Skirting : Height, Joints, offset from wall, etc are checked	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a6645f98-0000-4eb0-94d9-e49c1644218a	c29821e3-bede-44ab-90dd-ad73cb014326	11	Finished floor level marking? Kindly mention the Floor Level in remarks	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
afe72c25-cb87-4590-ab45-827c8dcb32ef	c29821e3-bede-44ab-90dd-ad73cb014326	12	Tread and Riser : Joints, Width, nosing, grooves etc are checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0712df8f-b782-47a7-88a0-ca42ea1bb0b4	c29821e3-bede-44ab-90dd-ad73cb014326	13	Clear width of Flight after plaster is checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
06307114-1c89-44f6-93b3-f3db2174c007	c29821e3-bede-44ab-90dd-ad73cb014326	14	Finish in staircase : POP or Gudgudi Plaster, Paint etc checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
02c98966-c0bb-40f7-bacd-7301a2a23c87	2ed0102b-af78-429a-b749-5c5757e58264	1	Living room, Bedroom, Kitchen window frame: -- Granite Main frame : chamfer, half round, full round moulding on room side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
968073cd-f42c-4d82-9716-2d92ea33f1fc	2ed0102b-af78-429a-b749-5c5757e58264	2	Living room, Bedroom, Kitchen window frame: -- Marble subframe Location and width. Width to be finalized in coordination with the window vendor for width needed for aluminium frame.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d6ae9be4-088e-44f8-9a0d-498aea3718b1	2ed0102b-af78-429a-b749-5c5757e58264	3	Living room, Bedroom, Kitchen window frame: -- Granite main frame projected form masonry work with consideration to internal plaster, pop work and skirting.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e70bb9e4-d0ac-453f-9098-008fda2dc120	2ed0102b-af78-429a-b749-5c5757e58264	4	Toilet Window -- Marble subframe Location and width. Width to be finalized in coordination with the window vendor for width needed for aluminium frame.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ec3b9e2f-9a66-4431-a385-1872ff9c604b	2ed0102b-af78-429a-b749-5c5757e58264	5	Toilet Window -- Granite Main frame width : to be finalized depending on the wall thickness and sub-frame width needed for the Aluminium louvered window to be accomodated.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
caeb7108-d312-48d8-9e82-4bbbb9e1c01c	2ed0102b-af78-429a-b749-5c5757e58264	6	Toilet Window -- Granite Main frame : chamfer, half round, full round moulding on toilet side.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
22ba2382-e71e-4887-b134-082fe6ecdd69	2ed0102b-af78-429a-b749-5c5757e58264	7	Toilet Window -- Granite main frame projected form masonry work with consideration to dado work.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb29fc29-233c-49f2-b63f-bcb250b0085a	2ed0102b-af78-429a-b749-5c5757e58264	8	Living room, Bedroom, Kitchen window frame: -- Granite Main frame width : to be finalized depending on the wall thickness and sub-frame width needed for the Aluminium sliding window to be accomodated.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
838f7fc4-a400-4ab6-b1b7-827413d95145	24c72128-ab76-4670-97f5-93ea87ea4de5	1	Tiling - Joints Properly Filled	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7928e2a5-9524-4284-8273-c720134fb5fa	24c72128-ab76-4670-97f5-93ea87ea4de5	2	Electrification - Switches are working properly	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
39178c58-81ed-4016-9992-5cbcc7685fb2	24c72128-ab76-4670-97f5-93ea87ea4de5	3	Electrification - Electric Meters are allotted to flat	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
371bda3a-6598-4f79-932f-c0ebb20b338e	24c72128-ab76-4670-97f5-93ea87ea4de5	4	Kitchen Platform - Properly Fixed with No Cracks	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
31ec60aa-fbd6-4cad-8369-81f765573511	24c72128-ab76-4670-97f5-93ea87ea4de5	5	Door and Windows - Properly Fixed	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
32750cb8-5a2f-4ff3-9156-ff5a377cc1b2	24c72128-ab76-4670-97f5-93ea87ea4de5	6	Door and Windows - All fittings are Proper	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4bc12e79-720b-4ae0-b8e7-99e80aa526de	24c72128-ab76-4670-97f5-93ea87ea4de5	7	Plumbing and Sanitary - All fittings are Proper	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb132434-30cb-4a80-a28d-3ac882d617bb	24c72128-ab76-4670-97f5-93ea87ea4de5	8	Plumbing and Sanitary - Gaps properly Filled	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
cdba76cf-a1f7-4e98-8b9f-7d5fe0bc4347	24c72128-ab76-4670-97f5-93ea87ea4de5	9	Doors and Windows - Opening and Closing is smooth	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
77c54f0c-b695-434d-8699-84096919a2a4	24c72128-ab76-4670-97f5-93ea87ea4de5	10	Plumbing and Sanitary - Properly Fixed	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
79f75ef9-c341-49ef-bec4-541246055032	24c72128-ab76-4670-97f5-93ea87ea4de5	11	Walls & Ceiling- Painting Properly Done	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a6c301a9-b211-4a9f-9679-604d10a3674c	24c72128-ab76-4670-97f5-93ea87ea4de5	12	Walls and Ceiling - No Cracks	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
01b7bfd4-9683-453d-967a-4c188ec484be	24c72128-ab76-4670-97f5-93ea87ea4de5	13	Tiling - Level	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f2922844-87c8-416a-927d-3cd02b5eb6df	24c72128-ab76-4670-97f5-93ea87ea4de5	14	Proper Cleaning	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1ba9b1a7-5fc2-41ba-9b25-0ccc3299cc9b	24c72128-ab76-4670-97f5-93ea87ea4de5	15	Tiling - No Cracks	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
63e309cc-92f0-42cf-bb46-6d9e90713e88	b32bdc1a-bef2-4cb7-9056-7519979005f4	1	Living & Dining :-- Electrical DB	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ce745770-95f0-411b-9e2d-cf6abff88f5c	b32bdc1a-bef2-4cb7-9056-7519979005f4	2	Living & Dining :-- Window Railing/Grill	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f174c952-3282-4d74-ba15-359d2be0a2b9	b32bdc1a-bef2-4cb7-9056-7519979005f4	3	Living & Dining :-- Chajja	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d62018b5-c59f-49e2-9b02-b5beec7ac470	b32bdc1a-bef2-4cb7-9056-7519979005f4	4	Living & Dining :-- Aluminium Sliding Window	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
50cca182-e22a-466a-b3c6-559c262b50c4	b32bdc1a-bef2-4cb7-9056-7519979005f4	5	Living & Dining :-- Flooring & Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1a9f0430-9db8-410c-8853-5b8b74350063	b32bdc1a-bef2-4cb7-9056-7519979005f4	6	Living & Dining :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3784e355-353a-4e84-a5d7-918616a1fb95	b32bdc1a-bef2-4cb7-9056-7519979005f4	7	Living & Dining :-- Main Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
501c19e1-5cbf-4104-a659-8bd34364bd71	b32bdc1a-bef2-4cb7-9056-7519979005f4	8	Bath - 1 :-- Geyser with 3 pin socket	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
27afa6a7-b528-48b5-8b01-b11855ac621d	b32bdc1a-bef2-4cb7-9056-7519979005f4	9	Bath - 1 :-- Floor Traps with cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
76b1c72e-cb22-4ce0-933c-017442d821a8	b32bdc1a-bef2-4cb7-9056-7519979005f4	10	Bath - 1 :-- Wash Basin with Bottle Trap	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
35f48c9e-f874-4205-96e8-5e3332be3e07	b32bdc1a-bef2-4cb7-9056-7519979005f4	11	Bath - 1 :-- W.C with Seat Cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f2078ea7-82d9-48e4-ab9f-030ec80e63e1	b32bdc1a-bef2-4cb7-9056-7519979005f4	12	Bath - 1 :-- Aluminium Window Louvers, and Glass	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5aed9e18-d645-4e67-b27a-fbcfea7307d1	b32bdc1a-bef2-4cb7-9056-7519979005f4	13	Bath - 1 :-- C.P. Sanitary Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e5fa4d65-930f-4eaf-bcb8-5a81410ecc7f	b32bdc1a-bef2-4cb7-9056-7519979005f4	14	Bath - 1 :-- Wall & Floor Tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3cd3555f-1dc8-4be5-9a51-58c94e142ea2	b32bdc1a-bef2-4cb7-9056-7519979005f4	15	Bath - 1 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7d805c01-4d11-4060-bf21-84601d0ae320	b32bdc1a-bef2-4cb7-9056-7519979005f4	16	Bath - 1 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
81a8319c-eda1-41ec-8dd3-358e149548db	b32bdc1a-bef2-4cb7-9056-7519979005f4	17	Bath - 1 :-- Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
916814ff-ca28-435e-affe-da8a963b76e4	b32bdc1a-bef2-4cb7-9056-7519979005f4	18	BED-04 :-- Cable TV, Telephone line provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fda00c47-49e0-4770-bb36-45a08298522f	b32bdc1a-bef2-4cb7-9056-7519979005f4	19	BED-04 :-- Light fixtures and fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
01cb55f6-90c2-4ee7-afa5-9a85c1db0839	b32bdc1a-bef2-4cb7-9056-7519979005f4	20	BED-04 :-- Electrical Switch Boards	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5d88d516-2506-43a2-a0f0-3fe4bcdd66d6	b32bdc1a-bef2-4cb7-9056-7519979005f4	21	BED-04 :-- AC sleeve/drain pipe provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f8c20ab5-cef9-46f3-9d27-b4c3ac02af72	b32bdc1a-bef2-4cb7-9056-7519979005f4	22	BED-04 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
aa7435f4-f9dc-41b2-b29d-7f2801f93a86	b32bdc1a-bef2-4cb7-9056-7519979005f4	23	BED-04 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9da53c6b-baf2-4936-b4e8-58ebe2e7fa86	b32bdc1a-bef2-4cb7-9056-7519979005f4	24	BED-04 :-- Window Railing/Grill	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e895f1ad-d261-4094-8f04-dc0d0d8adaea	b32bdc1a-bef2-4cb7-9056-7519979005f4	25	BED-04 :-- Chajja	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2b2586fc-d603-4e15-9acd-319a58dc24d5	b32bdc1a-bef2-4cb7-9056-7519979005f4	27	Living & Dining :-- Main Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
afae10fa-77e1-46ab-8d78-627402b43022	b32bdc1a-bef2-4cb7-9056-7519979005f4	28	BED-04 :-- Flooring & Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c560c674-08dd-4cfa-a4c0-1d054e315c27	b32bdc1a-bef2-4cb7-9056-7519979005f4	29	BED-04 :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5fc7453c-771b-4790-bae4-0aa9f88f8461	b32bdc1a-bef2-4cb7-9056-7519979005f4	30	BED-03 :-- Cable TV, Telephone line provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c7ee3587-3f76-4882-bd61-27cd3fa1ead3	b32bdc1a-bef2-4cb7-9056-7519979005f4	31	BED-03 :-- Light fixtures and fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0e93b62c-6cfc-41f7-be65-218c46696372	b32bdc1a-bef2-4cb7-9056-7519979005f4	32	BED-03 :-- Electrical Switch Boards	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b6e91f4f-1bb4-4ce0-9050-4f176cbe7a11	b32bdc1a-bef2-4cb7-9056-7519979005f4	33	BED-03 :-- AC sleeve/Drain pipe provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7a869b55-6070-474d-b7e8-9c88e9474362	b32bdc1a-bef2-4cb7-9056-7519979005f4	34	BED-03 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a6cbcd71-eef5-43cc-b620-6d8d2ee67237	b32bdc1a-bef2-4cb7-9056-7519979005f4	35	BED-03 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
003aa7b9-2d3a-45af-ba52-e5475b265aac	b32bdc1a-bef2-4cb7-9056-7519979005f4	36	BED-03 :-- Window Railing/Grill	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ea9a11ce-c706-44ba-bd1e-60611c514de2	b32bdc1a-bef2-4cb7-9056-7519979005f4	37	BED-03 :-- Chajja	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
94ea81d2-b01e-404f-bebf-bbced7b4612a	b32bdc1a-bef2-4cb7-9056-7519979005f4	38	BED-03 :-- Aluminium Sliding Window	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ca0063c1-d7c7-4fe8-88b5-d3c2e9d51d7e	b32bdc1a-bef2-4cb7-9056-7519979005f4	39	BED-03 :-- Flooring & Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
68fd5f8c-a0de-4907-a49b-5f937aabe62c	b32bdc1a-bef2-4cb7-9056-7519979005f4	40	BED-03 :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
676b0f66-eda5-4bd8-99e5-af7d47891919	b32bdc1a-bef2-4cb7-9056-7519979005f4	41	BED-02 :-- Cable TV, Telephone line provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c100bfae-afbf-4c77-ab07-c9a356cb5128	b32bdc1a-bef2-4cb7-9056-7519979005f4	42	BED-02 :-- Light fixtures and fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e3df7c4e-f5c9-44c0-97a6-c1bf15949a84	b32bdc1a-bef2-4cb7-9056-7519979005f4	43	BED-02 :-- Electrical Switch Boards	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
13856573-5e7e-4f58-a45d-1842ed4640a3	b32bdc1a-bef2-4cb7-9056-7519979005f4	44	BED-02 :-- AC sleeve/Drain pipe provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fa24e322-1b6e-4e0b-ae23-e55e7a2f68d0	b32bdc1a-bef2-4cb7-9056-7519979005f4	45	BED-02 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
806a7db2-d90b-4ced-a950-66852005b557	b32bdc1a-bef2-4cb7-9056-7519979005f4	46	BED-02 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
93cf8c02-b855-44d5-ad61-b9981b238a60	b32bdc1a-bef2-4cb7-9056-7519979005f4	47	BED-02 :-- Window Railing/Grill	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
43d02c64-57c7-4876-a4b2-e7b594dbd10b	b32bdc1a-bef2-4cb7-9056-7519979005f4	48	BED-02 :-- Chajja	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f4b9cc08-3a99-4c86-b78f-9e0390c61361	b32bdc1a-bef2-4cb7-9056-7519979005f4	49	BED-02 :-- Aluminium Sliding Window	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4ec39e50-0176-4cf2-982a-e404ae9b6480	b32bdc1a-bef2-4cb7-9056-7519979005f4	50	BED-02 :-- Flooring & Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
aae9fa8b-30ba-44ef-8b9f-ea3e95f9b946	b32bdc1a-bef2-4cb7-9056-7519979005f4	51	BED-02 :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2c620c46-199a-441d-9b67-7ba48810b3f0	b32bdc1a-bef2-4cb7-9056-7519979005f4	52	BED-01 :-- Cable TV, Telephone line provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
df301baa-deaf-41fb-a7a9-df488d91c0c1	b32bdc1a-bef2-4cb7-9056-7519979005f4	53	BED-01 :-- Light fixtures and fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
91bbdadf-d906-4f4c-a34c-4dddd62a727a	b32bdc1a-bef2-4cb7-9056-7519979005f4	54	BED-01 :-- Electrical Switch Boards	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
22e1ca6a-36df-4076-b7e6-5374453a23dc	b32bdc1a-bef2-4cb7-9056-7519979005f4	55	BED-01 :-- AC sleeve/Drain pipe provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb3e237b-f552-4b8d-a274-164514a758d0	b32bdc1a-bef2-4cb7-9056-7519979005f4	56	BED-01 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c83b8fa9-6e30-4ff2-a596-680e98f26ed3	b32bdc1a-bef2-4cb7-9056-7519979005f4	57	BED-01 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bf12c453-8b7a-45c8-ba4a-1fd04a92f368	b32bdc1a-bef2-4cb7-9056-7519979005f4	58	BED-01 :-- Window Railing/Grill	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6a7391b1-1f4a-4a44-9ab8-b2e28e981da0	b32bdc1a-bef2-4cb7-9056-7519979005f4	59	BED-01 :-- Chajja	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
699df41a-e2e9-435e-85ce-0d89e5b2ea92	b32bdc1a-bef2-4cb7-9056-7519979005f4	60	BED-01 :-- Aluminium Sliding Window	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
35de0a19-2fc9-46fd-a5db-01972e8915e7	b32bdc1a-bef2-4cb7-9056-7519979005f4	61	BED-01 :-- Flooring & Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4bb62c1a-03bd-4bf5-a3a5-a76f4146e0a9	b32bdc1a-bef2-4cb7-9056-7519979005f4	62	BED-01 :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
803f2653-3d6f-4086-b70d-f1b7814514ad	b32bdc1a-bef2-4cb7-9056-7519979005f4	63	Living & Dining :-- Door Bell	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
24af17c0-32e5-4a01-a93a-0d397eaf0c96	b32bdc1a-bef2-4cb7-9056-7519979005f4	64	Living & Dining :-- Cable TV, Telephone line, Internet, Intercom provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6e6a4ac5-abdb-4a8c-90fb-e29bc07bb564	b32bdc1a-bef2-4cb7-9056-7519979005f4	65	Living & Dining :-- Light fixtures and fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
cfba182e-6af5-403a-9c48-9603916e0f2f	b32bdc1a-bef2-4cb7-9056-7519979005f4	66	Living & Dining :-- Electrical Switch Boards	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
75271a82-8fbd-4edd-9954-013e5c174a98	b32bdc1a-bef2-4cb7-9056-7519979005f4	67	Living & Dining :-- AC Sleeve/Drain Pipe provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e0a68498-6ea9-4de1-b591-7156f2116d56	b32bdc1a-bef2-4cb7-9056-7519979005f4	68	Living & Dining :-- Safety Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4d32d3d7-7b04-4919-ab37-80439d62e7df	b32bdc1a-bef2-4cb7-9056-7519979005f4	69	Living & Dining :-- Safety Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8ed7219d-8bac-4db0-88a5-b764dc7b0a0a	b32bdc1a-bef2-4cb7-9056-7519979005f4	70	A/C :-- Drain point location and connection for A/C outlet	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9150892e-f686-482e-8176-b6f4cc55f7ff	b32bdc1a-bef2-4cb7-9056-7519979005f4	71	A/C :-- A/C sleeve for outdoor unit	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
973f0f41-8dc6-402f-9a77-21cc5d871b65	b32bdc1a-bef2-4cb7-9056-7519979005f4	72	Passage :-- Electrical Switch Board	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e745d21e-7ac4-4d16-97b4-18875c468716	b32bdc1a-bef2-4cb7-9056-7519979005f4	73	Passage :-- Ceiling Light Fixture	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a6184940-9103-4850-b2f2-99adbeb6b98f	b32bdc1a-bef2-4cb7-9056-7519979005f4	74	Passage :-- Flooring & Skirting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e4e03868-3cb3-4813-ab69-6458079dceb8	b32bdc1a-bef2-4cb7-9056-7519979005f4	75	Passage :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e459d2f5-abeb-494a-8c91-58e059eadb4d	b32bdc1a-bef2-4cb7-9056-7519979005f4	76	Kitchen :-- Modular Kitchen Set (if applicable)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9c666514-f054-432c-9fce-ee1e11ec1c16	b32bdc1a-bef2-4cb7-9056-7519979005f4	77	Kitchen :-- Water Purifier (if applicable)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8255e082-72dd-417c-84c3-d4fa5d5a7093	b32bdc1a-bef2-4cb7-9056-7519979005f4	78	Kitchen :-- Water Purifier Provision	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3c08e1b2-a8e8-4587-b65a-d48c228bf557	b32bdc1a-bef2-4cb7-9056-7519979005f4	79	Kitchen :-- Light fixtures and fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
55923a9d-7f06-41d7-abe5-d0772f5f9f81	b32bdc1a-bef2-4cb7-9056-7519979005f4	80	Kitchen :-- Exhaust Fan with two pin	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5db2ee50-2a13-4e48-9c4e-90d1bb6277cc	b32bdc1a-bef2-4cb7-9056-7519979005f4	81	Kitchen :-- Plumbing pipe work completion	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5e9c8bcd-acf0-4c14-9023-46100aa7cf0b	b32bdc1a-bef2-4cb7-9056-7519979005f4	82	Kitchen :-- Washing Machine Electrical Point	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ae495441-8d14-47c4-98bc-c41e6e45d153	b32bdc1a-bef2-4cb7-9056-7519979005f4	83	Kitchen :-- Washing Machine Outlet and Inlet	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b71f8588-bf0d-4060-a7fb-b66bd6728382	b32bdc1a-bef2-4cb7-9056-7519979005f4	84	Kitchen :-- Floor Traps with cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ca4ed286-c4ad-4629-8d4d-95c645483991	b32bdc1a-bef2-4cb7-9056-7519979005f4	85	(with Waste Coupling and Waste pipe)	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
55db48d0-ef19-460d-a559-2afd0d2834c3	b32bdc1a-bef2-4cb7-9056-7519979005f4	86	Kitchen :-- Kitchen Platform with Sink	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4ad250f0-c244-4170-8f3b-b80f4ef1c6f5	b32bdc1a-bef2-4cb7-9056-7519979005f4	87	Kitchen :-- Aluminium Sliding Window	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d28289aa-a332-4a83-84f0-81008fc9f859	b32bdc1a-bef2-4cb7-9056-7519979005f4	88	Kitchen :-- Wall & Floor Tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
865112ff-8baa-4f92-b7a9-5fa2506918e0	b32bdc1a-bef2-4cb7-9056-7519979005f4	89	Kitchen :-- Wall & Ceiling Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4ac22c37-b08e-419a-8250-fedb66b5b987	b32bdc1a-bef2-4cb7-9056-7519979005f4	90	Bath - 4 :-- Light Fixture and Fitting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b64e5cf3-07f3-4262-8ddc-87cd2795b567	b32bdc1a-bef2-4cb7-9056-7519979005f4	91	Bath - 4 :-- Bathroom Accessories	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
76f4efbf-67cf-4fcf-9477-e36f273ae84b	b32bdc1a-bef2-4cb7-9056-7519979005f4	92	Bath - 4 :-- Loft	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1c4da74f-6717-4f8a-b636-57377aa2a8bc	b32bdc1a-bef2-4cb7-9056-7519979005f4	93	Bath - 4 :-- Exhaust Fan with two pin	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1e8cd7a0-c96d-4eb4-9b77-7308273a5250	b32bdc1a-bef2-4cb7-9056-7519979005f4	94	Bath - 4 :-- Geyser with 3 pin socket	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9832d596-03f2-493f-80cf-2ddd8da3c79e	b32bdc1a-bef2-4cb7-9056-7519979005f4	95	Bath - 4 :-- Floor Traps with cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6156d45b-d062-4d95-913f-17b74b854ab4	b32bdc1a-bef2-4cb7-9056-7519979005f4	96	Bath - 4 :-- Wash Basin with Bottle Trap	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f37b19b1-4115-44c9-bd91-5c46ace40722	b32bdc1a-bef2-4cb7-9056-7519979005f4	97	Bath - 4 :-- W.C with Seat Cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
70a87868-6f1a-4578-b7b9-580982a84a4c	b32bdc1a-bef2-4cb7-9056-7519979005f4	98	Bath - 4 :-- Aluminium Window Louvers, and Glass	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
92fcb8bf-e7c3-4b9c-a6c4-639394b6ac16	b32bdc1a-bef2-4cb7-9056-7519979005f4	99	Bath - 4 :-- C.P. Sanitary Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5b6e060d-d162-437d-957e-b69060b54991	b32bdc1a-bef2-4cb7-9056-7519979005f4	100	Bath - 4 :-- Wall & Floor Tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4dd9eaf5-9b94-44ab-86b1-9c6de860ed8c	b32bdc1a-bef2-4cb7-9056-7519979005f4	101	Bath - 4 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2306ae9f-c629-4ad2-88ae-2456b4efe34e	b32bdc1a-bef2-4cb7-9056-7519979005f4	102	Bath - 4 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bc3a6781-7a32-4f94-b699-f416596513c4	b32bdc1a-bef2-4cb7-9056-7519979005f4	103	Bath - 4 :-- Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
274abb8f-a281-43d1-8c74-f3b54af9188a	b32bdc1a-bef2-4cb7-9056-7519979005f4	104	Bath - 3 :-- Light Fixture and Fitting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d8a6f299-c56a-4d75-a062-20894b7502b1	b32bdc1a-bef2-4cb7-9056-7519979005f4	105	Bath - 3 :-- Bathroom Accessories	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8f41bbe2-a3d8-4e3e-b2f7-85e6f347ea57	b32bdc1a-bef2-4cb7-9056-7519979005f4	106	Bath - 3 :-- Loft	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
29b1424d-0f68-4edf-9471-b0bc3dbb8c75	b32bdc1a-bef2-4cb7-9056-7519979005f4	107	Bath - 3 :-- Exhaust Fan with two pin	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ccf27f13-be3c-40e3-b1e1-44c29624c23c	b32bdc1a-bef2-4cb7-9056-7519979005f4	108	Bath - 3 :-- Geyser with 3 pin socket	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2edc6c63-93dd-4107-be77-7b96f2499181	b32bdc1a-bef2-4cb7-9056-7519979005f4	109	Bath - 3 :-- Floor Traps with cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5a607efd-42e9-43c1-938c-f25fe51616e7	b32bdc1a-bef2-4cb7-9056-7519979005f4	110	Bath - 3 :-- Wash Basin with Bottle Trap	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
06cf25c7-787b-4253-b1ed-bfaa861db254	b32bdc1a-bef2-4cb7-9056-7519979005f4	111	Bath - 3 :-- W.C with Seat Cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ea9e39ce-d4c5-4d7f-a987-7d668844051f	b32bdc1a-bef2-4cb7-9056-7519979005f4	112	Bath - 3 :-- Aluminium Window Louvers, and Glass	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8d8d64ab-4fd8-4e02-9d52-63f09207bb9e	b32bdc1a-bef2-4cb7-9056-7519979005f4	113	Bath - 3 :-- C.P. Sanitary Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0b568f3d-40e7-45fd-80d1-a9a84f45db2e	b32bdc1a-bef2-4cb7-9056-7519979005f4	114	Bath - 3 :-- Wall & Floor Tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c3f6d10d-75f1-4cec-bf26-9dadd5035c71	b32bdc1a-bef2-4cb7-9056-7519979005f4	115	Bath - 3 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
638ec337-b4ac-43dd-8d20-05b8faa4c176	b32bdc1a-bef2-4cb7-9056-7519979005f4	116	Bath - 3 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
cf64a964-e82b-45fb-a459-a153e10af0d0	b32bdc1a-bef2-4cb7-9056-7519979005f4	117	Bath - 3 :-- Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
406ccdc2-138c-4c20-8b0e-2ae881233ec6	b32bdc1a-bef2-4cb7-9056-7519979005f4	118	Bath - 2 :-- Light Fixture and Fitting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
59c8d2dd-f690-4bac-8c93-0a99fe7e6a8f	b32bdc1a-bef2-4cb7-9056-7519979005f4	119	Bath - 2 :-- Bathroom Accessories	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e1546976-f422-4738-9ff0-cffd4da1dbef	b32bdc1a-bef2-4cb7-9056-7519979005f4	120	Bath - 2 :-- Loft	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
37473523-2ba0-46b3-894d-06d3daaf034f	b32bdc1a-bef2-4cb7-9056-7519979005f4	121	Bath - 2 :-- Exhaust Fan with two pin	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d1681eef-06be-411b-9e6a-159d730dde21	b32bdc1a-bef2-4cb7-9056-7519979005f4	122	Bath - 2 :-- Geyser with 3 pin socket	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3f48a052-fdcd-4590-9b7d-6eb6227185d0	b32bdc1a-bef2-4cb7-9056-7519979005f4	123	Bath - 2 :-- Floor Traps with cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
799f0d31-8d5a-4e11-9292-8cd3ff59efbd	b32bdc1a-bef2-4cb7-9056-7519979005f4	124	Bath - 2 :-- Wash Basin with Bottle Trap	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ccd8b4e0-13f7-4930-8bc2-045eb4c435eb	b32bdc1a-bef2-4cb7-9056-7519979005f4	125	Bath - 2 :-- W.C with Seat Cover	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6b74e042-9eda-47cb-adf3-5e8e47a11314	b32bdc1a-bef2-4cb7-9056-7519979005f4	126	Bath - 2 :-- Aluminium Window Louvers, and Glass	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b99c8d9f-bca3-4a6e-8b2c-7ab6f3228e95	b32bdc1a-bef2-4cb7-9056-7519979005f4	127	Bath - 2 :-- C.P. Sanitary Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
55c47806-01b0-4dfa-9927-4299fe18990a	b32bdc1a-bef2-4cb7-9056-7519979005f4	128	Bath - 2 :-- Wall & Floor Tiles	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d0c1947a-c69a-4570-8196-3dbb1c3f5ebe	b32bdc1a-bef2-4cb7-9056-7519979005f4	129	Bath - 2 :-- Door and Door Fittings	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9d6c1d60-a90c-42bc-844c-891842d511e9	b32bdc1a-bef2-4cb7-9056-7519979005f4	130	Bath - 2 :-- Door Laminate	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bf6b0914-c638-4ef8-a2d2-4af9caad9b3e	b32bdc1a-bef2-4cb7-9056-7519979005f4	131	Bath - 2 :-- Painting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c852317d-29a8-46cd-8b94-5e32cbead287	b32bdc1a-bef2-4cb7-9056-7519979005f4	132	Bath - 1 :-- Light Fixture and Fitting	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a8f01e17-e795-46dc-805e-3b14944d2af2	b32bdc1a-bef2-4cb7-9056-7519979005f4	133	Bath - 1 :-- Bathroom Accessories	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6c930370-8815-471d-a122-917f1d2d10eb	b32bdc1a-bef2-4cb7-9056-7519979005f4	134	Bath - 1 :-- Loft	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
518e2af8-a694-4d1b-a178-995a5fcf2428	b32bdc1a-bef2-4cb7-9056-7519979005f4	135	Bath - 1 :-- Exhaust Fan with two pin	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
40dbd7ac-5f60-47f0-a216-e7f45f937cfb	64e5b9dc-8403-424e-870a-e9b5f33faf53	1	Proper compaction is practiced while concreting?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6b8e23eb-f933-4d9f-a354-c3eb72613239	64e5b9dc-8403-424e-870a-e9b5f33faf53	2	Concrete Grade is as per the RCC Drawing.	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
a1c9945e-ab29-4c88-a9d0-c1d0adc497fc	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	1	Actual slump of concrete at pouring ponit ?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ece88107-1161-4619-8187-57b4da8e5d54	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	2	Is there segregation / bleeding observed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0dde3429-a1b6-4c01-bfd7-17af113998ab	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	3	Is concrete being consumed within the initial setting period of concrete?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
238a2968-a40b-4e41-94d2-1fa47eb6cc89	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	4	Is the finishing level being checked by Auto Level or Laser Level or Manually forslab/ screed/ VDF concreting?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
346ee428-39f3-4d9d-9def-14e448bf294c	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	5	Is proper vibration being done ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
32a503f0-ac08-46d0-8e45-ee614443aed3	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	6	Is Proper Malleting Being done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
812008a6-93cc-4ec6-810b-3c870659f360	c8fe4528-e11e-44f0-9ff1-1f236b7cb886	7	Is the concrete mixed as per approved mix design?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
06d3fc5c-2e99-40b7-b779-2b2a940c40c7	1938356f-8657-4474-b630-c01a64c1a7c9	1	All sunken portion line, level and geometry as per drawing ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
43235de6-9615-4f75-bcd9-67a2d15a94f5	1938356f-8657-4474-b630-c01a64c1a7c9	2	Is adequate curing being done using curing agent ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3d66d2cb-5a87-4641-9f3a-154d86b4fc10	1938356f-8657-4474-b630-c01a64c1a7c9	3	Any surface cracks are found?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cba1254c-1630-49f6-999d-52cbe8092698	1938356f-8657-4474-b630-c01a64c1a7c9	4	Has the alignment of expansion joints (if any) been checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
76e1a9b3-6e66-47a0-942d-313c4765a4e8	1938356f-8657-4474-b630-c01a64c1a7c9	5	Is marking for location of service conduits & fittings done (where applicable)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8169d4c5-99d9-4307-bc33-25cfd5518c9f	1938356f-8657-4474-b630-c01a64c1a7c9	6	Is adequate curing being done on top of slab?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1becfdba-ee7c-4786-a9d6-c9e9c2054ea0	1938356f-8657-4474-b630-c01a64c1a7c9	7	Check for housekeeping and debries removal ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4bb4f449-c4fb-47f9-8287-65e50b1ac178	1938356f-8657-4474-b630-c01a64c1a7c9	8	Is casting date marked on the structural elements?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
26ad7719-9119-447b-85bd-a6b5f35f0ba5	1938356f-8657-4474-b630-c01a64c1a7c9	9	Are all the safety norms being covered as per HSEM process?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
14dbb202-2094-46c1-bbb5-a0cdee588f84	1938356f-8657-4474-b630-c01a64c1a7c9	10	Mention Floor level as per drawing ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6f05367d-4d11-4b3b-b9eb-688ec28773d0	1938356f-8657-4474-b630-c01a64c1a7c9	11	Check for any offsets, bulging, cracks, honeycomb cold joint steel exposed repair to be done (if any)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7b042eea-93ba-4b82-b039-b2472bdad246	1938356f-8657-4474-b630-c01a64c1a7c9	12	Check MEP services like sleeves, DB boxes, conduits, switch boxex etc?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
12054fcc-9dcd-4e8b-9ec8-ea38513db2ff	1938356f-8657-4474-b630-c01a64c1a7c9	13	Material shifting cutout repair ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1b0d1084-ee1d-4af6-a16c-d48497782825	1938356f-8657-4474-b630-c01a64c1a7c9	14	Remove the tie rod and pin Patti then fill the holes with approved material?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
34827bae-66be-43c0-8c7b-5bfc452e1721	1938356f-8657-4474-b630-c01a64c1a7c9	15	Are the inserts embedded in concrete surface exposed properly? (casing of Wall ties)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8f78065b-9362-4384-8768-d76a45686575	1938356f-8657-4474-b630-c01a64c1a7c9	16	Check for door and window opening as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5655c309-2a09-4b3f-914e-97de4fe4a7df	1938356f-8657-4474-b630-c01a64c1a7c9	17	Cleaning & grinding : Any grinding is required for any beam joints or slab joints?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c9e0d11d-8e9b-4921-8bf9-08941affb52a	c92fa4a1-e942-4903-acc2-c1743c40cfa5	1	Cover blocks provided ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9bbd36df-51c8-458f-8557-a1f0d68eb8f8	c92fa4a1-e942-4903-acc2-c1743c40cfa5	2	Formwork components labeled and traceable ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b6823ff9-aa3b-4053-b7d6-fafcf7c67145	c92fa4a1-e942-4903-acc2-c1743c40cfa5	3	All excessive gaps sealed between rocker and floor ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
06f5077e-dd60-4c0e-a9c8-887aff181a51	c92fa4a1-e942-4903-acc2-c1743c40cfa5	4	Have alignment and level of beam bottom & beam sides at the junction with the vertical members been checked and found as required?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
47a647b7-68d2-4803-bb0c-fd158e39b26d	c92fa4a1-e942-4903-acc2-c1743c40cfa5	5	Has size of beam section been checked ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
87e08426-e72d-41ff-bb48-92aa1c2dd0e0	c92fa4a1-e942-4903-acc2-c1743c40cfa5	6	Is plumb for vertical members (min. 2 sides) found as required ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
969bd758-7622-4cf4-b96f-09a301b53cd1	c92fa4a1-e942-4903-acc2-c1743c40cfa5	7	Kicker bolts installed and adjusted ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
24c35c9a-2c39-46ab-b224-0c2ce74e9932	c92fa4a1-e942-4903-acc2-c1743c40cfa5	8	Flat wall ties installed with proper tie sleeves ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6f4d3db0-753c-4ca2-a04c-4eddb85df3f9	c92fa4a1-e942-4903-acc2-c1743c40cfa5	9	Verticality checked for internal and external walls ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
abdba9ff-e138-4b0b-9a7e-9ec66ea23ef3	c92fa4a1-e942-4903-acc2-c1743c40cfa5	10	All panels cleaned and coated with release agent?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
274cb124-6ac2-4679-9917-fed2e9ff3805	c92fa4a1-e942-4903-acc2-c1743c40cfa5	11	Diagonal check completed for each room?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
304b4d8e-b2dd-4223-93fa-9e8052f0aa4e	c92fa4a1-e942-4903-acc2-c1743c40cfa5	12	Room dimensions verified as per drawing ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f9eedcc5-b077-4c67-b083-12eb2f2bc7dc	c92fa4a1-e942-4903-acc2-c1743c40cfa5	13	Slab soffit formwork level verified ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
87f03a4f-1c4d-4860-a92a-220fe75d0501	c92fa4a1-e942-4903-acc2-c1743c40cfa5	14	Door spacers and vertical soldiers placed as per drawing ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fa78be16-bcd0-43c7-85d1-0d8805984321	c92fa4a1-e942-4903-acc2-c1743c40cfa5	15	Safety checks for bracing and anchorage completed ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4fdbd89c-ed47-44c9-9831-081e9ed1e404	c92fa4a1-e942-4903-acc2-c1743c40cfa5	16	Deck panels and beam bottoms checked for level ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9453f946-db8a-4502-982b-0146c1fa60b3	c92fa4a1-e942-4903-acc2-c1743c40cfa5	17	Outer ties for external beams and sunk portions installed ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b66c9cff-0dbd-4ed2-89d5-538692bf0805	c92fa4a1-e942-4903-acc2-c1743c40cfa5	18	All pins and wedges securely fixed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9657c971-0dec-4582-b497-3b25edfd35a5	c92fa4a1-e942-4903-acc2-c1743c40cfa5	19	Wall panels installed with correct alignment ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
732f5bec-b0d0-4234-bde0-72526d3f1767	c92fa4a1-e942-4903-acc2-c1743c40cfa5	20	MEP Provisions made at site as per drawings GFC ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f6f6b1a9-3f42-485f-b8fb-fc705fd8f86c	c92fa4a1-e942-4903-acc2-c1743c40cfa5	21	Has size of beam section been checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7ab1cccc-a0cd-4d54-829c-7bb73c30430c	c92fa4a1-e942-4903-acc2-c1743c40cfa5	22	Props verticality and spacing confirmed ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f11e058c-52a6-4fd2-8333-434cbd679737	feae58ec-7cd3-4c21-8fd5-9b0c10c20096	1	Pressure Test End Reading	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
7bdc04f9-f952-4a1d-988d-c7aa85a23c08	feae58ec-7cd3-4c21-8fd5-9b0c10c20096	2	Pressure Test End Time	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
582b1829-c454-4847-a2ba-698c5c430dd1	d8ad2108-b5e1-41dc-ab14-53302493b41b	1	Pressure Test Start Time	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
ba3c9555-cd97-4c46-afa8-8c8a734f1ede	d8ad2108-b5e1-41dc-ab14-53302493b41b	2	Pressure Test Reading	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
6c5eae08-38eb-4e0a-a81e-ff592467ad38	d8ad2108-b5e1-41dc-ab14-53302493b41b	3	Concealed Plumbing Done As per Architectural Plan	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
efa7c7a1-c008-4cfd-a9f6-4277c41923ea	e1f58988-4e99-48d6-88ab-7d093db9c800	1	Lattice removed from top of the column?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9a2bbec4-f062-4e04-b899-1763a3252476	e1f58988-4e99-48d6-88ab-7d093db9c800	2	If honeycombing is observed, have you consulted quality engineer?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
69edf5b9-66a5-4f1e-8613-9b5ab518a48f	e1f58988-4e99-48d6-88ab-7d093db9c800	3	Is Curing of columns done for minimum 5 days & wet hessian cloth wrapped around it.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b1b72ecd-2883-4f1f-9dc4-6142774f0745	e1f58988-4e99-48d6-88ab-7d093db9c800	4	No. of cubes casted for test of column.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
f9e0e44f-6ead-4a29-8e43-0e6d24947fab	e1f58988-4e99-48d6-88ab-7d093db9c800	5	Deshuttering of columns done after 24 hrs-48 hrs?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d966712e-204c-4be5-9d07-89416be6b842	e1f58988-4e99-48d6-88ab-7d093db9c800	6	Hacking of columns done properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d8d3d050-5f7d-4b1d-8f40-0f3f7d1602df	e1f58988-4e99-48d6-88ab-7d093db9c800	7	Date of casting written on column.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4f262a52-5412-42b2-8847-3972ebb30e0a	f12d555f-63e3-487d-be86-46a1ab9b659d	1	Water Testing	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ef800a61-a591-4843-8610-afc1b9ae1ef5	f12d555f-63e3-487d-be86-46a1ab9b659d	2	Mivan Panels are completely removed.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f6191ab9-5d40-45f5-b75d-e758c85fd02b	f12d555f-63e3-487d-be86-46a1ab9b659d	3	PVC Sleeves completely removed from the tie hole portion.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bd58ebe6-51f2-4fc2-88ce-2230ab3b4615	f12d555f-63e3-487d-be86-46a1ab9b659d	4	PVC Sheet completely removed from the Wall tie.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9c7355cf-dab2-40ee-bbb6-73bc036b6a24	f12d555f-63e3-487d-be86-46a1ab9b659d	5	Cleaning Of Grout Hole From Inside Make Sure Area Inside Is Dry.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c4b3f2c3-4af4-4a44-b4ac-bef927ad088b	f12d555f-63e3-487d-be86-46a1ab9b659d	6	Grounting of Filling GP2 done from internal side.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0a9437db-2c30-435c-86fa-fe83e3820525	f12d555f-63e3-487d-be86-46a1ab9b659d	7	Grouting Filling of GP2  from external side with tamping rod.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
87c23d5e-02b4-4327-abf8-1b0768785807	f12d555f-63e3-487d-be86-46a1ab9b659d	8	Top surface finished to the plane of RCC surface.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3cc308b3-e187-479a-a5ef-754d1eb9baa9	f12d555f-63e3-487d-be86-46a1ab9b659d	9	Check for water Seepages If Present.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e7de7c0e-7bf9-409b-862e-b9615fbc09fd	d6e07473-b6e5-4b9f-a353-622d66979a70	1	Is height of slab from plinth level/lower slab level as defined in the architectural drawing.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
14b07280-b541-4caa-a615-f9f091e0b98e	d6e07473-b6e5-4b9f-a353-622d66979a70	2	Proper fixing of beam bottom (Topi Bottom) done on columns to take load of beam & slab shuttering?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
25b8851b-6b68-4a16-8ec4-73b2a638622b	d6e07473-b6e5-4b9f-a353-622d66979a70	3	Shuttering material used is in good condition?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
39d901b2-93b4-4eba-898c-5796bfe296ee	d6e07473-b6e5-4b9f-a353-622d66979a70	4	Master Stirrups in column for upper floor column size.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
91c30bd3-2a59-473d-b13d-63b3d697da28	d6e07473-b6e5-4b9f-a353-622d66979a70	5	Proper fixing of props in line, level & plumb.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
541c3cb6-da63-40ad-b290-806a2eac6fcb	dd84bc2b-f739-4b5e-b480-69f538246259	1	Curing of Slab done for 7 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3919e16b-7a31-470c-831b-d4f7248e5253	dd84bc2b-f739-4b5e-b480-69f538246259	2	Levelness: Level of Concrete slab is same on top of slab and bottom of slab.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
59c62e39-9e33-4b03-8583-06da37313c4d	dd84bc2b-f739-4b5e-b480-69f538246259	3	Cracks: Any surface cracks are found?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dfd34498-3690-4c8b-bc56-8aa6ae28655f	dd84bc2b-f739-4b5e-b480-69f538246259	4	Compaction : Is concrete well compacted and ensured that its even in surface?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c41ee262-5df4-4b6b-970a-5a1e3733bf23	dd84bc2b-f739-4b5e-b480-69f538246259	5	Defects: Any sign of defect such as honeycombing or spalling is found	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bcf7f597-e48f-4fc7-869b-3020c2c9186b	dd84bc2b-f739-4b5e-b480-69f538246259	6	Plum : for checking beam sides is plum ok?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ed0e9fa8-be34-46c2-af40-df83966973c7	d6e07473-b6e5-4b9f-a353-622d66979a70	6	Is the reinforcement provided for beam as per Structural drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d9c999de-800c-4d28-b1f8-46257165395a	d6e07473-b6e5-4b9f-a353-622d66979a70	7	Oiling of slab shuttering done properly?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fc4fac3d-0e70-437b-924a-d7a8122eabfa	dd84bc2b-f739-4b5e-b480-69f538246259	7	Cleaning & grinding : Any grinding is required for any beam joints or slab joints?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9c2a8b22-5163-4f13-8d69-c3075e5c0dc5	d6e07473-b6e5-4b9f-a353-622d66979a70	8	Cleaning of slab and gaps are sealed with masking tape/ribs?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3bb46682-3607-47d2-8b57-f8e1a9815feb	dd84bc2b-f739-4b5e-b480-69f538246259	8	Junctions of column & beam in plum	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7f5c1bb0-89ce-4edf-b3bc-696a9c099257	dd84bc2b-f739-4b5e-b480-69f538246259	9	Beam sides line level is as per requirement?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
12e29db5-b177-4a6b-b054-09414484c8bc	dd84bc2b-f739-4b5e-b480-69f538246259	10	Electrical points: checked and ensured that all electrical points are in position?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e5ead0f1-1dd6-435b-9222-b587b3ddd05d	dd84bc2b-f739-4b5e-b480-69f538246259	11	Nails & wire : Checked & ensured that nails & wires are removed properly.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5e0ca646-7199-4099-af2e-eb742032cd75	dd84bc2b-f739-4b5e-b480-69f538246259	12	Shuttering Ribs : Checked & ensured that shuttering ribs removed or not?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4aecb8be-9c54-443b-a072-88968d3a6d1d	d6e07473-b6e5-4b9f-a353-622d66979a70	9	Internal and External measurement of the shuttering installed is as per the architectural drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4ee7beb1-54ed-4d25-af5d-0472f73ba404	d6e07473-b6e5-4b9f-a353-622d66979a70	10	Depth of beam is as per R.C.C. drawings shared?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
03a35eba-6fa5-42b8-b12b-77da29f2c12a	d6e07473-b6e5-4b9f-a353-622d66979a70	11	Line & level of beam bottoms is okay?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
35989156-7f24-46af-8dda-c533581ebd97	d6e07473-b6e5-4b9f-a353-622d66979a70	12	Is size of beam and slab is as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
038fd89b-407e-4ead-88f2-def50b4ad3f6	22d367a0-af6e-40ca-b86d-25400e0dad70	1	Grade of concrete used as per the RCC drawing?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
1fcf22b0-2699-4978-8e0f-fec88ab59e5c	d6e07473-b6e5-4b9f-a353-622d66979a70	13	Packing below props is correctly done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9b89035e-1607-4535-be30-7613111701b8	d6e07473-b6e5-4b9f-a353-622d66979a70	14	To check the concealed electrical conduit work for slabs as per drawing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
eae96241-0b10-46ff-931f-7f9e588abc42	d6e07473-b6e5-4b9f-a353-622d66979a70	15	Cut out & sleeves provision for plumbing, MGL and Firefighting pipes as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eaef8867-d0ac-4d0a-9bc9-4e37ad7e3c88	d6e07473-b6e5-4b9f-a353-622d66979a70	16	lapping of column is provided as per the drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
53f001d8-2a4e-4f93-9f86-c6e402e56874	d6e07473-b6e5-4b9f-a353-622d66979a70	17	Cover blocks for Beam & Slab is as per specification?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1b16d9ac-f356-419d-b37b-e9e0ab1684a2	cd039638-780f-428e-84f4-3905a4ebcea7	1	Cleaning of slab and gaps are sealed with masking tape/ribs?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b6050193-e427-443a-afef-484c476ae63e	cd039638-780f-428e-84f4-3905a4ebcea7	2	Packing below props is correctly done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b93e87d9-47b2-4050-89b8-58cfa4b7685b	cd039638-780f-428e-84f4-3905a4ebcea7	3	Depth of beam is as per R.C.C. drawings shared?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c7c2f5bf-f307-4ad2-bc2b-79ebff64f04a	cd039638-780f-428e-84f4-3905a4ebcea7	4	Internal and External measurement of the shuttering installed is as per the architectural drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cf00d248-fbfb-4114-a654-f7999b5e24ce	cd039638-780f-428e-84f4-3905a4ebcea7	5	Line & level of beam bottoms is okay?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2aa7a38b-6f1f-4f14-983d-8221ed76c692	cd039638-780f-428e-84f4-3905a4ebcea7	6	Proper fixing of beam bottom (Topi Bottom) done on columns to take load of beam & slab shuttering?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
ec4047a4-63d9-4bfa-86ce-bb9f601e8a15	cd039638-780f-428e-84f4-3905a4ebcea7	7	Is size of beam and slab is as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
71192aad-46cc-43c1-abe9-779a6330f897	cd039638-780f-428e-84f4-3905a4ebcea7	8	To check the concealed electrical conduit work for slabs as per drawing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6c9584f3-ac7b-4121-93b6-62b44d503486	cd039638-780f-428e-84f4-3905a4ebcea7	9	Cut out & sleeves provision for plumbing, MGL and Firefighting pipes as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5f183d09-ae72-419f-bf82-b0d9055287ec	cd039638-780f-428e-84f4-3905a4ebcea7	10	Proper fixing of props in line, level & plumb.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0f20ca72-d360-4297-b32f-3024ba2521c7	cd039638-780f-428e-84f4-3905a4ebcea7	11	Is height of slab from plinth level/lower slab level as defined in the architectural drawing.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
f2544317-4cc3-44b5-bc0d-4f3691075be0	cd039638-780f-428e-84f4-3905a4ebcea7	12	Shuttering material used is in good condition?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d066c1ed-b04a-4499-86f4-9dc3cdba2120	cd039638-780f-428e-84f4-3905a4ebcea7	13	lapping of column is provided as per the drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9808365f-dfec-4179-9818-7d5d34a386af	cd039638-780f-428e-84f4-3905a4ebcea7	14	Cover blocks for Beam & Slab is as per specification?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
41f61921-9637-411e-8c8f-76d437a39460	cd039638-780f-428e-84f4-3905a4ebcea7	15	Is the reinforcement provided for beam as per Structural drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e68215a0-96c6-4c48-b518-4d96bb75c350	cd039638-780f-428e-84f4-3905a4ebcea7	16	Oiling of slab shuttering done properly?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7d7fd5e8-bb4c-446d-a5d0-80884e911373	cd039638-780f-428e-84f4-3905a4ebcea7	17	Master Stirrups in column for upper floor column size.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
cbb6fa48-7074-4600-97f4-6708f594d50c	cd039638-780f-428e-84f4-3905a4ebcea7	18	Grade of concrete used as per the RCC drawing?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
935469a2-3acb-4dcf-b098-ead15c803f05	26f2bedf-f677-4772-a25f-03bbae21c315	1	I-beams are properly erected, welded and applied coat of Red-Oxide & paint before installtion of G.I Sheet?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3f5a1433-816d-43d0-b623-80ed06093954	26f2bedf-f677-4772-a25f-03bbae21c315	2	Temp. Meter cabin constructed & temp. meters are installed on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6530e9ce-5279-4dc0-83e3-e2d046554703	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	1	All necessary permission files are received on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
542b09a7-caee-4011-bb36-930489bb040a	26f2bedf-f677-4772-a25f-03bbae21c315	3	IGBC Dustbins are installed in the society premises to collect electronic waste?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
28b87f38-01aa-4846-823e-61a307bcee38	14147d71-f82c-463b-b625-321aa24218e1	1	If new boring is done on site then water sample is sent for testing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
11568611-bbc2-402e-8709-64d935ebb26b	14147d71-f82c-463b-b625-321aa24218e1	2	As per logistic plan have we constructed/provided basic amenties on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d1e46541-a394-4722-b397-a7178bc70486	14147d71-f82c-463b-b625-321aa24218e1	3	Site logistic plan is prepared & discussed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fd1e72e6-b031-43b4-9f01-4f851e82eda2	14147d71-f82c-463b-b625-321aa24218e1	4	Have all the debris is completely removed / dispacthed from site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
82d63f90-fe32-4121-ac0a-13a5d30e6251	26f2bedf-f677-4772-a25f-03bbae21c315	4	Locate the MGL Main connector Box, if found within the premises then handove to concerned authority.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fa75c286-e394-4342-a073-c5ca1f98e74f	26f2bedf-f677-4772-a25f-03bbae21c315	5	Check the condition of the carriageway?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
acf65acd-87aa-4f4d-942a-53e786e2cccc	14147d71-f82c-463b-b625-321aa24218e1	5	Have ensured that while demolition of structure or post demolition, has contractor damaged anything on site?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8c317817-3450-44ee-8f37-743688b040b3	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	2	Entry and Exit points on the site are properly secured?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ac6ce6f2-5ca5-4727-9f58-d675c241e4e4	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	3	Is company banner hoisted on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eaf7c0c1-74c7-4f36-a259-a567680e9b02	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	4	Is Installation of Safety Banner done to prevent the haphazard situation on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a53967e9-cf4c-4364-bf2d-8387c61d552c	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	5	As per AQI Norms, necessary arrangements are done on site?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
0ab2333b-62a1-4a0c-9011-d165460015a5	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	6	Handover of water connection to concerned authority?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
430ddc0d-8358-4c5b-927a-20180877862d	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	7	Have ensured that roads are cleaned?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6151a6b3-4c2a-4db8-baa4-c268858257c3	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	8	PCC on gate (5m X 5m) to perform cleaning activity of tyres?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4059e796-0d30-4eec-85db-830b67cb2875	9f31f73d-8c96-40eb-8d84-00c6cfa0c237	9	SWM (Soil Waste Management) Permission status?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f7721050-f60f-48a1-933c-a20fd5e31a65	26f2bedf-f677-4772-a25f-03bbae21c315	6	Is main disconnecting chamber (Sewarage Chamber) located on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1929dd14-1aa1-4233-9a37-0acadd2b1e39	26f2bedf-f677-4772-a25f-03bbae21c315	7	Electrical Meters and electrical line dismantled properly and handovered to concerned authority?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6cbadc7c-40e9-4f6a-a3fd-c1d9794bad4a	26f2bedf-f677-4772-a25f-03bbae21c315	8	Is MGNL Meters and line dismantled properly and handovered to concerned authority?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e4d1864e-8bf9-413b-a82f-a46bdbaf5721	26f2bedf-f677-4772-a25f-03bbae21c315	9	Is exisitng/new borewell location marked on site & shared with concerned architect?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b16b939b-7c6c-452e-9a75-1e7a763aa556	26f2bedf-f677-4772-a25f-03bbae21c315	10	Labour insurance policy is checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e763857d-f9d5-4d34-82c3-acbfc597bc19	26f2bedf-f677-4772-a25f-03bbae21c315	11	Is there any hinderance while demolishing society premises due to existing trees?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eb15f221-a17f-4414-9dd0-a1bce4f96b6e	14147d71-f82c-463b-b625-321aa24218e1	6	Curing Pit constructed on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
81204d3d-0b0d-45fa-a2cd-ed84511560f8	14147d71-f82c-463b-b625-321aa24218e1	7	Dewatering Pit constructed on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f12e8798-d8d7-4d3f-9d12-9a1deac15f14	26f2bedf-f677-4772-a25f-03bbae21c315	12	G.I Sheet fixed around the building compound wall upto a desirable height?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4ccfb5de-f610-44e7-ad63-dd77db828ed5	13870e5c-1427-473e-9b7f-cf4c46014568	1	Is jointing mortar filled between the blocks as per standard thickness?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2b451a45-7205-4607-bfbf-c1f0878cb404	13870e5c-1427-473e-9b7f-cf4c46014568	2	Patli provided at the required distance of masonry wall?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b391a0ba-c049-4bf6-a5c6-4bff3062f958	13870e5c-1427-473e-9b7f-cf4c46014568	3	Openings are provided at first layer for doors & etc as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
58d379fd-a644-4e86-b362-0bf74dc7aab8	13870e5c-1427-473e-9b7f-cf4c46014568	4	DPC/concrete block over the first layer of chhapkam brick work done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6aa53e58-523c-4879-a431-ac93b4abbb59	13870e5c-1427-473e-9b7f-cf4c46014568	5	Erection of door frames fixed with necessary number of holdfast & verticality checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
614dddf7-cb54-4fc5-af35-36237d0e352f	5e83c85d-1cba-41db-9d3d-6fbee268b297	1	Clean all Points of conduits in slab during the casting of slab	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2ba3b7b8-9716-4809-b4df-29e31148d04f	5e83c85d-1cba-41db-9d3d-6fbee268b297	2	After 7days of completion of Brick work start zari layout  marked as per drawing	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
35c9610e-3c59-490a-9ed1-0b30c74302a6	58e274b9-0277-44ba-982b-d0dbeb4b66d3	1	Electrical DB with conduits to be fixed	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
365adb4a-3bcd-47bb-8d28-7bc87482b766	f31b2979-9b86-4ccd-948f-66193c5d9bfb	1	Cleaning of debris of materials fallen on slab after finsih of work in each floor	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2edbd175-0055-4da0-a58d-1191efeced91	f31b2979-9b86-4ccd-948f-66193c5d9bfb	2	If any conduits choked in slab same is to be provided in slab before flooring starts on approval from arch	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
31614f82-8d18-4a17-b5e1-6a7db6217c9e	58e274b9-0277-44ba-982b-d0dbeb4b66d3	2	Fixing of all conduits pipes and Boxes as per line and floor levels already fixed	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d03c17f2-da30-4aea-ac1e-c6cac09faae5	58e274b9-0277-44ba-982b-d0dbeb4b66d3	3	All Electrical Boxes to be fixed in Perfect Right angle and level as per final gypsum finish level	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7aa42525-cda2-404b-993f-d9bfc850819f	58e274b9-0277-44ba-982b-d0dbeb4b66d3	4	Zari cutting in wall to be done as per approved  layout	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cdcf070d-689c-46ab-9d56-d12360c5a225	791a54e9-e2f4-4240-b750-8daec45739bd	1	Execution of trial pit in order to check soil consitions?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bb7f401a-428e-4d28-84fa-950e18606b0b	791a54e9-e2f4-4240-b750-8daec45739bd	2	Excavated soil is required for backfilling post foundation work?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
e387e419-1746-4385-843d-b3e92fd29d5d	791a54e9-e2f4-4240-b750-8daec45739bd	3	Strata to be checked and idenfied as per the soil investigation report, Kindly mention the depth of the strata.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
fdbcbfd4-cd22-4160-acce-90176141ea57	791a54e9-e2f4-4240-b750-8daec45739bd	4	Excavation Permissions (SWM & Royalty) received by Site Team and have quantity & validity of the permission is verified?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
09530cc2-9106-4c02-aec4-398a9c9d4e2b	791a54e9-e2f4-4240-b750-8daec45739bd	5	Excavation work contract copy received on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
11034718-6b0c-4b9b-ba0a-62d9d30cdf0f	791a54e9-e2f4-4240-b750-8daec45739bd	6	Have all the excavated soil is completely removed / dispacthed from site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
816ef6a1-48c6-4f0d-aa18-6ead6aac9b48	791a54e9-e2f4-4240-b750-8daec45739bd	7	AQI Norms are properly followed on site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bc0ff678-0985-46da-a532-d2c9273e3761	791a54e9-e2f4-4240-b750-8daec45739bd	8	Is any location found to be dangerous during excavation?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3bce511f-cdcd-48f3-bfca-7b662dd9430c	791a54e9-e2f4-4240-b750-8daec45739bd	9	Is gunitting required to protect the side soil or not?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
582e834b-9726-4e9d-90c9-202998aa735e	8af01961-1751-4ca3-9a1e-213b16e0ab60	1	Removal of Dead Mortar and Debris present on floor	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ad7fb03e-f5ef-4331-bd51-12c00f45d26c	973bc5f3-6735-48f8-878c-872649192e94	1	Proper alignment of cutouts, sleeves and proper finishing of the same	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
356dd864-273a-4130-be76-4e99185bb37d	973bc5f3-6735-48f8-878c-872649192e94	2	Erected scaffoldings in a proper manner?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
267eca61-3d6c-485f-95ff-3df22055a159	973bc5f3-6735-48f8-878c-872649192e94	3	post concrete works surface preparation like removal of binding wires/nails/algie-fungi?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
89ae6dbe-5ed4-449b-b44b-03429163049a	973bc5f3-6735-48f8-878c-872649192e94	4	Hacking on RCC Surface done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e6105a87-069f-4e21-89a4-4410624062a2	973bc5f3-6735-48f8-878c-872649192e94	5	The Top layer of Block masonry Joints are properly grouted without any hollowness in Mortar Joint?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b37c119e-6a62-4a74-86c2-14ba6f9f5ef2	973bc5f3-6735-48f8-878c-872649192e94	6	Lattice, Green patches, un-even surfaces is thoroughly brushed and washed with water spray and wire brush?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c072d632-a80f-47a1-be4f-a32534b4445b	973bc5f3-6735-48f8-878c-872649192e94	7	Fibre glass mesh provided at junction of masonry& RCC members?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d20857a6-d523-4684-a129-c588b4f87e38	973bc5f3-6735-48f8-878c-872649192e94	8	Tie Rod holes / Rebars/ Concrete offsets has been flushed / treated properly and filled with GP2 chemical?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cbdfd48a-0d88-49f3-91cd-b84246d2e58a	973bc5f3-6735-48f8-878c-872649192e94	9	Plaster dhada to be done on walls and ceiling of min 25mm thick.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fd92d1c2-2d69-4a42-add8-429a55f90d4e	973bc5f3-6735-48f8-878c-872649192e94	10	Kindly check for the vertically using line-dori? if found any bulging then chipout as per line dori.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7eca3a6b-2916-40f6-912d-a750099cda6f	973bc5f3-6735-48f8-878c-872649192e94	11	Hack-Aid chemical applied on RCC surface before start of plastering?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eaf90865-4057-476a-81da-90ec341a60e2	73b261f1-6857-4798-8eb6-f80327652110	1	Pre-wetting of masonry & RCC surfaces before start of plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e580ccf0-5fe1-4a88-89e6-2381192301f8	73b261f1-6857-4798-8eb6-f80327652110	2	Mixing of ready mix plaster in trays on respective floor level and cleaned properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
07c05e7d-5f93-413f-bd5b-24f517d9336e	73b261f1-6857-4798-8eb6-f80327652110	3	First coat plaster of 12mm to be started after all above points done	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2ed6df07-45a8-4054-91d0-d58cb504908c	73b261f1-6857-4798-8eb6-f80327652110	4	Curing of the first coat of plaster done for 2 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c9a0c84a-49b9-4fdd-8a7d-47c6493db1f7	8af01961-1751-4ca3-9a1e-213b16e0ab60	2	Cleaning has been done post completion of 1st coat plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0925993e-9969-4236-913f-eefcd8a2d273	8af01961-1751-4ca3-9a1e-213b16e0ab60	3	At the juction between chajja and wall/beam, rounding has been done properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
65dbbdd3-f4bd-4c5a-bfa1-63396358f1a9	8af01961-1751-4ca3-9a1e-213b16e0ab60	4	2nd coat plaster of 12mm to be started after sufficient curing is done for first coat of plaster.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fa2c3b9c-fc68-4bf6-8d27-b728e05f7aed	8af01961-1751-4ca3-9a1e-213b16e0ab60	5	Surface is properly finished with Plaster and if found any cracks then rectify same.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9affc1ad-b4cb-4b8e-8bda-8b97acaa84b7	8af01961-1751-4ca3-9a1e-213b16e0ab60	6	Maintained true level surface, right angle, plumb, edge, sharp corners?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3074f057-9a1d-4aaf-8880-daebc5813a83	8af01961-1751-4ca3-9a1e-213b16e0ab60	7	Maintained drip mold be at chajja level as per the architect drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4659e183-6879-46f6-b5a9-1c66459a0d2e	eed181c3-7a6e-4fa0-9273-30879e57ef96	1	Curing of External plaster for 2 day as per requirements	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
89536d23-00a5-44c5-ba1d-ef4faf11cfaf	eed181c3-7a6e-4fa0-9273-30879e57ef96	2	For dead wall, water is poured for min. 2 days to check dampness?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ac643c31-85c8-4dc6-8851-9bcc82b9d06b	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	1	Check the level of PCC for foundation from ground level as per Arch. Drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7977b223-341a-457c-b360-30187012dc6e	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	2	Is footing column number, size, column centre & orientation as per( RCC & Arch) drawings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3c34619d-98f0-408a-a7bf-51774f2828a5	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	3	Orientation of the footing is as per the drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
314f5c06-8aa8-4812-93db-d964ec3efe40	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	4	Minimum 3 stations for reference point of columns are constructed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bb060352-08f0-4189-b1db-7a1dcb24f99d	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	5	Is there is provision of pressure relase pipe	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
85573670-1e9f-4d85-a0af-0c67845dc4fa	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	6	Chappkam of the footing is taken over the PCC?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4298f882-5063-4a82-84ea-276074820110	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	7	Grade of concrete mix is as per RCC drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4a8e3c29-4d81-411d-8739-c8e96cd03fee	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	8	Is shuttering and supporting of footing properly provided?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b4cfb476-c459-4c7c-a1a8-04045dd6e504	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	9	Is Cover block size & its spacing in the reinforcement as per structural drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
93a63a61-ed10-4fbb-b954-fc35bab3580b	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	10	Pedestal reinforcement is properly placed as per the structural design and drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f865488c-95df-487a-aae0-7c5c51377fae	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	11	Is reinforcement of footing as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
13689733-29ed-4d80-afb9-92798bc5a525	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	12	Is reinforcement of column as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
da38239c-e320-44df-a7b4-db126633c5d1	ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	13	Final level of footing is checked and verified?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a1df0157-4b48-4392-bb21-3bf19ce11832	f09600b4-e029-455f-8475-467b972d250f	1	centre of the pile is thoroughly checked and verified by engineer from the reference point?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
72995495-a789-4284-af7b-9a6a783b6388	f09600b4-e029-455f-8475-467b972d250f	2	Set up refrence points with respect to the Arch. Drawings on ground?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
02e342da-1cb7-4e90-9b00-515ca0f08f7e	f09600b4-e029-455f-8475-467b972d250f	3	Grade of concrete, reinforcement and cover blocks are as per the approved drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9c0871f1-983a-417a-b868-de4bcc43614b	f09600b4-e029-455f-8475-467b972d250f	4	The depth achieved is compared with the borehole data and checked by a measurment tape?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9bcc7411-6c13-4e4e-8aea-72361da7bc00	f09600b4-e029-455f-8475-467b972d250f	5	Have all the pile locations are marked on site as per pile layout?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9d2d94c0-590e-4f61-9a65-00545a59cb11	f09600b4-e029-455f-8475-467b972d250f	6	True distance from the adjacent pile is verified with pile foundation layout?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f26e657d-eb83-4c06-b47a-6ce82f1d55dc	6deccf9d-877b-46c9-a86c-4ab1719bc254	1	Maintained true line, level , Right Angle, Plumb, Edge, sharp corner, Straight Edges?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e9ddad84-a530-402f-a6be-2bd45be554a5	6deccf9d-877b-46c9-a86c-4ab1719bc254	2	Grooves are provided where tile/skirting and walls are flushed at the same level?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
552ba598-6f23-492b-8969-986d71fa1ec2	6deccf9d-877b-46c9-a86c-4ab1719bc254	3	Material is checked as per work order?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b02b4fcb-1702-4d70-ab12-7c4fbd0f7232	6deccf9d-877b-46c9-a86c-4ab1719bc254	4	Tikka dhada to be done on walls and ceiling of min 6-8mm thick. (Internal Plaster)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
817876f1-a6e6-4c9f-a78a-3175f042173a	6deccf9d-877b-46c9-a86c-4ab1719bc254	5	Chemical applied as per specification for the application of Gypsum on ceiling?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3f42d22f-9e7e-4bed-9059-935bb5453bf6	6deccf9d-877b-46c9-a86c-4ab1719bc254	6	Ceiling is thoroughly brushed and washed with water spray and wire brush to remove patching tape/ dust, etc. (Internal Plaster)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d2027caa-0e57-449a-bb2f-29ea755b80a2	6deccf9d-877b-46c9-a86c-4ab1719bc254	7	Ensured that surface is completely dry and ready for the application of gypsum?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
84b92c5c-e499-408b-83ff-5e49737c5d37	ea17adf4-5fbd-4746-97f8-e7c585e1478d	1	Tie Rod holes / Rebars/ Concrete offsets has been flushed / treated properly and filled with GP2 chemical?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
89f112c1-4318-4ae8-baa3-58d854a836c5	ea17adf4-5fbd-4746-97f8-e7c585e1478d	2	Pre-wetting of masonry & RCC surfaces done before start of plaster work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
78d7997e-79c3-4479-ae06-d761584c156d	ea17adf4-5fbd-4746-97f8-e7c585e1478d	3	Completion of Window marble framing work	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
86249a65-1451-4512-8e35-a6b8cd5a2399	ec4174f5-f2a5-4a98-a7a1-6d77d892af22	1	All the room to be checked for true level surface, right angle, plumb, edge, sharp corners.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f291b9b6-5662-49f3-86b3-985e96820597	ec4174f5-f2a5-4a98-a7a1-6d77d892af22	2	Removed of Dead Mortar and Debris over the slab?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
de3d0432-a1cf-4ed1-adb2-cc0a6fe276f2	717bfb35-caa8-4fe2-8471-14dcc5a753cc	1	Curing for chhaat plaster for two days (First Coat)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c1279791-9f4f-4968-8c21-96be21e49cc4	ea17adf4-5fbd-4746-97f8-e7c585e1478d	4	Conceal conduit pipes finished with cement sand mortar or Ready-mix Plaster Mortar?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
067c7ee4-9588-4820-9641-7c0973281b75	ec4174f5-f2a5-4a98-a7a1-6d77d892af22	3	Curing of internal Plaster intiated after 24 Hrs and taken care upto 7 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9b95ca03-8202-4efb-9190-7c0eeeffc97d	ea17adf4-5fbd-4746-97f8-e7c585e1478d	5	Fibre glass mesh provided on the electrical conduits, at the Junction of Masonry & RCC members?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c2cc822b-466c-435d-ba55-53ef42efa42a	ea17adf4-5fbd-4746-97f8-e7c585e1478d	6	Racking of Masonary Joints, Hacking of RCC Surface and cleaning done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3970052f-7562-479b-8177-0b555434b5f6	ea17adf4-5fbd-4746-97f8-e7c585e1478d	7	Before start of plaster fixing of services, electrical conduits and DB isntallation completed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a3614a74-9492-42c0-9ca4-684f2118a724	717bfb35-caa8-4fe2-8471-14dcc5a753cc	2	Applied Hack-Aid chemical on RCC surface before start of plaster work?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
22afd656-b228-4a1d-8959-ae559dd3e7f7	18bbd26f-c1a9-4394-89aa-6e3baf14f302	1	Ensured that upon completion of tiling work, cleaning is done properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ba9e6b03-f275-4814-b01e-a6a3f9ee24e6	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	1	Ensured that tiles are properly fixed using rich mortar and grouted?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a64a57ec-2fc6-4e72-9b1f-f909945dac5f	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	2	Line & diagonals are checked properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d6399451-ea20-4729-a2ae-05491891bb61	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	3	Level is checked by bubble spirit level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c8ea17f8-3d07-406e-8be2-2b90a00b4caf	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	4	Veritcality is checked by Plumb bob?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
49003782-9afe-4e94-a83b-53620658d893	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	5	Ensured that Neru and cement are used in proportion?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
868c6183-6e52-4cde-b5e4-67f0e235ce2e	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	6	Ensured that spreading of cement mortar as per specification to a required thickness & slope? (FOR TOILET FLOORING)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
422e490e-ee58-4621-817a-b2e54eb54300	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	7	Ensured that bedding sand is thoroughly spread as per thickness (FOR TOILET FLOORING)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c04e029c-7d7f-45bd-8fd4-5d0b0b6a30c1	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	8	Ensured that tiles are soaked in water before the commencement of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d94d4393-e2f9-4843-a676-ef418c97ff45	6a041e2b-61ff-40ce-ab29-11d330f0f0c2	9	Ensured that tiles are of approved Brand, Shade & Tile Edges are not chipped as well as cazing are not present.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
02bc2723-a454-4090-8687-1141e4e35974	46f5e189-4431-440a-b6d5-996e165a9f91	1	Start point location marked as per the architectural drawing.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e10e50ce-3d99-4264-ad93-acff143ec0d3	46f5e189-4431-440a-b6d5-996e165a9f91	2	Ensured that tile layout is as per the architectural drawing	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fc724861-2f48-420f-a114-45bc6ca3a379	46f5e189-4431-440a-b6d5-996e165a9f91	3	Ensured that Internal Plaster work is completed properly.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e331b5f7-ca4a-4f6b-8740-18dc84941a00	46f5e189-4431-440a-b6d5-996e165a9f91	4	Ensured that electrical conceal work is done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
88543bdd-ce23-495a-8907-328f6c8c4c14	f7dd8e05-6d7a-44eb-b545-38ac9200bb02	1	Openings are provided at first layer for doors & etc as per drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
eb1b2d3b-0f19-4df9-be62-e18435518462	0bb6033c-2b1a-40c0-ba7e-5cf9cc97fc1d	1	Curing for brick wall done as per requirements?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ca7295f5-86e6-45bb-898e-26d38042efa7	0bb6033c-2b1a-40c0-ba7e-5cf9cc97fc1d	2	Cleaning of floor after brick work is completed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4f9d3968-00b5-4740-a329-6ea9886bcabe	0bb6033c-2b1a-40c0-ba7e-5cf9cc97fc1d	3	Cutouts to be left as per arch drawing locations?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d042b58f-20b6-4bff-a75d-4a2669dc9d2d	0bb6033c-2b1a-40c0-ba7e-5cf9cc97fc1d	4	Verticality of walls & corners checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a1200600-4bea-4641-a68e-c0bab2f2afff	0bb6033c-2b1a-40c0-ba7e-5cf9cc97fc1d	5	RCC Fastner provided at the junction of beam bottom and brick-work?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
38fc46b8-160f-4ff0-8552-2712070a3339	f7dd8e05-6d7a-44eb-b545-38ac9200bb02	2	Patli provided at the required distance of masonry wall?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
eb0c43c3-c3f3-47ea-a37e-a433ccad580a	25a37899-e02d-4245-83f9-6daad5a10e1f	1	Is entire floor is properly cleaned before commencement work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c80066bc-8315-4cc7-9cd9-8c16efc1ba38	25a37899-e02d-4245-83f9-6daad5a10e1f	2	First layer chhapkam (Line-out) checked as per arch drawings layout?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
70fa64da-eaef-4292-a32d-2c7c9ac451b8	25a37899-e02d-4245-83f9-6daad5a10e1f	3	Confirmed dimensions & diagonals of each room after first layer (line out)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
17960a1c-ce7c-42c6-9937-1e1ca3e33617	f7dd8e05-6d7a-44eb-b545-38ac9200bb02	3	DPC/concrete block over the first layer of chhapkam brick work done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c32b3f4f-55fc-4359-8fe8-a38302336916	f7dd8e05-6d7a-44eb-b545-38ac9200bb02	4	Erection of door frames fixed with necessary number of holdfast & verticality checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6acbb84a-4586-4a50-8246-21e427dc652a	f7dd8e05-6d7a-44eb-b545-38ac9200bb02	5	Is jointing mortar filled between the blocks as per standard thickness?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a2fd211e-b6fd-4bee-86d9-ce85a52ef367	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	1	is shuttering maintained 150mm away from pile face as per the drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
48471fda-42ff-41fb-9729-de1f4408652a	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	2	Breaking of pile upto 75mm below bottom of Pile Cap.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
33ed0023-6b84-4a55-b1b3-8a8139b5134f	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	3	Eccentricity and Integity Test Reports are acceptable and ready to cast the pile caps?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
f4ae5d2d-4793-4c14-bb95-8fcd17132580	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	4	Vertical reinforcement left above pcc lvl?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6d605c66-266d-48af-8a23-0d155c9eabc1	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	5	Helical stirrups tied after breaking of pile above pcc top lvl?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
48958749-f551-4225-8d95-244c271f2f08	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	6	pcc level w.r.to pile cap size, extra spacing of 225mm from pile cap face is provided?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
01de5131-f72f-4878-b9bc-ed306ddca2d7	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	7	Orientation of pile cap is per the drawing?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
1f2e68bf-867d-41b7-b61e-93b609f133b9	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	8	For Pile Head preparation, 75mm above the pcc top level?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
8c20f056-2718-41a3-8335-1344549f4744	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	9	Cover for pile cap is properly placed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a005021f-8f56-4830-b368-2c2ba3645d2e	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	10	Column Horizontal stirrups are properly provided?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5ea9ee86-2253-4647-a312-5c84bc1db242	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	11	Column reinforcement of vertical bars are as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2d746293-c05a-41b8-ba04-aaa80b90f925	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	12	Is column oreintation as per Arch & RCC drawing?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
6e672907-842a-4827-9ec3-debbe79b6284	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	13	Chair bars kept as per depth of pile cap & top reinforcement?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3ce38d9c-7f46-4c39-89c6-e4366648bd8d	364ab464-9b59-4beb-bbe4-0fb8a874eaf1	14	Pile cap reinforcement is checked and as per RCC drawing	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
ca515fe0-9f99-4ed3-980c-c502a6920d03	ef10d18e-61ad-40f3-8cd8-59c778eff614	1	Supports for plinth beam	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
dd7fbfa4-7770-4b43-878e-755970388387	ef10d18e-61ad-40f3-8cd8-59c778eff614	2	Proper covers are provided?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
13d49a7c-a412-483a-8b1c-ba0868c954fb	ef10d18e-61ad-40f3-8cd8-59c778eff614	3	Reinforcement provided as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
698289d1-d380-437a-9b11-90937c48e748	ef10d18e-61ad-40f3-8cd8-59c778eff614	4	Open spaces are checked as per IOD Drawings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
13ee9254-328b-4bee-aa7f-6a2f604be685	ef10d18e-61ad-40f3-8cd8-59c778eff614	5	Cross checked the location of plinth beams with IOD Drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
59e4b0e7-5fba-4914-b085-10f9d762951a	ef10d18e-61ad-40f3-8cd8-59c778eff614	6	Plinth level marking checked with reference to ground level marking as per architect drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e94e4eba-642e-4bef-a4c7-29bbdb470838	ef10d18e-61ad-40f3-8cd8-59c778eff614	7	Levels of plinth beam/services are checked from all angles?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
44cd18d1-503e-4e11-b465-dfba1e79aeb9	ef10d18e-61ad-40f3-8cd8-59c778eff614	8	Shuttering of the plinth beam is checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6ce2903f-ac91-46d9-8dc8-606312c13ba7	2aab857c-0358-47a4-8194-8f1c86cd00d4	1	Defects: Any sign of defect such as honeycombing or spalling is found	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d4883ca2-0abd-4951-9304-328c91e99cbe	2aab857c-0358-47a4-8194-8f1c86cd00d4	2	Plum : for checking beam sides is plum ok?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fb6de0d1-345c-4c22-beca-f1714a48c7bc	2aab857c-0358-47a4-8194-8f1c86cd00d4	3	Cleaning & grinding : Any grinding is required for any beam joints or slab joints?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f485302c-754d-4030-8b70-3c2cdb9aaba5	2aab857c-0358-47a4-8194-8f1c86cd00d4	4	Beam sides line level is as per requirement?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dd6dd0fe-dca6-446a-9fd1-1b9e4c709dec	2aab857c-0358-47a4-8194-8f1c86cd00d4	5	Curing of Slab done for 7 days?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8ab5dbec-11ce-4ec9-836d-b1ab6cb19ab3	2aab857c-0358-47a4-8194-8f1c86cd00d4	6	Levelness: Level of Concrete slab is same on top of slab and bottom of slab.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
16e08d18-05d4-4663-bf4f-97d137c3013a	2aab857c-0358-47a4-8194-8f1c86cd00d4	7	Cracks: Any surface cracks are found?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1b9defb2-f6fa-4afe-93e2-ea2ac14c15d4	2aab857c-0358-47a4-8194-8f1c86cd00d4	8	Compaction : Is concrete well compacted and ensured that its even in surface?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1422eb33-4d6e-47de-9b88-ae662d443add	2aab857c-0358-47a4-8194-8f1c86cd00d4	9	Electrical points: checked and ensured that all electrical points are in position?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ccc46885-99aa-4268-8f14-cd07be9c14a3	2aab857c-0358-47a4-8194-8f1c86cd00d4	10	Nails & wire : Checked & ensured that nails & wires are removed properly.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9b8f9f3e-27db-4fb8-a18a-2837c25e517c	2aab857c-0358-47a4-8194-8f1c86cd00d4	11	Shuttering Ribs : Checked & ensured that shuttering ribs removed or not?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ceb244b0-863a-452b-88c3-40903b9bcf13	2aab857c-0358-47a4-8194-8f1c86cd00d4	12	Deshuttering of slab as per cube result attain	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
5d50a2eb-4478-4da6-9962-41fd02022181	2aab857c-0358-47a4-8194-8f1c86cd00d4	13	Junctions of column & beam in plum	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
754974f8-90c0-4832-8964-1fa926c4b90f	80597c05-7a19-42c4-8224-4eb2d8d7f601	1	Cleaning of floor after brick work is completed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0985deca-af45-41b4-9544-828b8348097d	80597c05-7a19-42c4-8224-4eb2d8d7f601	2	Curing for brick wall done as per requirements?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
28e6ba4d-a0a1-47ed-b784-af561391e7b6	80597c05-7a19-42c4-8224-4eb2d8d7f601	3	Cutouts to be left as per arch drawing locations?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8de8273a-b10c-460a-8166-86f0a4a4c476	80597c05-7a19-42c4-8224-4eb2d8d7f601	4	Verticality of walls & corners checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8f276810-d4a1-442d-828f-460037463658	80597c05-7a19-42c4-8224-4eb2d8d7f601	5	RCC Fastner provided at the junction of beam bottom and brick-work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f9cc7508-117f-4dc0-8c7a-193f789820a0	38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	1	cover as per the requirement?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
72dcdca5-3685-4f99-9a7f-4ecf7b781a3e	38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	2	Plumb on both sides.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
79c3b709-118b-40b8-a962-bff499a94c2e	38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	3	Binding & placing of column reinforcement above upper floor slab as per required height, considering lap length of the bar, as per RCC Drawing	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5ec11e09-573d-42fe-b176-3f204b8909ed	38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	4	Is the quality of shuttering is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2f492723-c314-4582-8b5c-c6b571c3c4d4	38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	5	Is shuttering supports are properly introduced at regular intervals?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
afe39d08-0ca4-4dd7-9f2e-fdacfc98c4c5	38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	6	Diagonals as per the sizes of column/lift wall?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
12bafce3-d0f5-47e1-9eef-75672679ec91	26fded38-319e-488d-81ee-765edb9458eb	1	Confirmed dimensions & diagonals of each room after first layer (line out)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
35f61fc5-7813-48cc-a051-1af126c90605	26fded38-319e-488d-81ee-765edb9458eb	2	Is entire floor is properly cleaned before commencement work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1e01ef9f-d176-4d0a-9015-17faadbe702d	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	1	Is stressing of tendons done as per detail (Time/strength) mention in the drawing? Kindly mention detail in remark.	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
8f587d3f-c84a-4d6f-9f9b-21ac9cb07656	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	2	Are all safety measurment taken before stressing of tendons?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
fe7e5d2f-a487-4755-b9e8-b050cbdf38ec	e35fb518-2d5b-408a-8d59-6684073bccbd	1	Is cleaning of slab done after completion of work by PT contractor?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7d462e4d-6959-4964-98eb-c81e037e799b	e35fb518-2d5b-408a-8d59-6684073bccbd	2	Is proper provision for Grouting of conduit done at both ends?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
12dec8aa-cb98-4a64-a73a-174cfabf7ff9	e35fb518-2d5b-408a-8d59-6684073bccbd	3	Is end support properly done to avoid slurry loss?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
46193332-a26d-434d-9ad7-d412a3c9a9f1	e35fb518-2d5b-408a-8d59-6684073bccbd	4	Are number of tendons laid with correct profiles along with support bars and chairs as per drawings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
711bac34-e6af-469e-bc54-b4891ec414ea	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	3	Is measurement of elongation done as per approved methodology?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5027866e-7949-4434-a295-b28e4c8acf3d	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	4	Is proper grouting procedure followed as specified in drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b3f25b64-7160-48db-821b-9bd6003bceb8	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	5	Prior to grouting, Is duct cleaning done by water or compressed air?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
99ccf47c-e1e9-497a-b85c-f7cf97cdd5de	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	6	Is grouting material on site as per specification?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4d6bada0-68eb-48cf-a305-5dea2cdd4d43	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	7	Is log/record for all the stressing operations and difficulties encountered maintained?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e27aedfb-9a0c-49a8-89c9-45cd1ef94403	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	8	Is Stressing results for each tendon shall be recorded during the stressing operation?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6e641875-d00f-479b-8f33-a6e77a441cbd	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	9	Is cutting of excess length of strands done after approval from authorised person?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
91f7b05d-9de5-4cd0-b9ae-cc3e1688358f	154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	10	Is datum line drawing before stressing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0a34e656-77bf-4e37-b1c5-169025c82b1b	e35fb518-2d5b-408a-8d59-6684073bccbd	5	Is sheathing properly tie so that there is no movement during concreting?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0cb89e7d-8a05-45d4-8d27-6bb652ab14ff	e35fb518-2d5b-408a-8d59-6684073bccbd	6	Is sequencing of work finalised with PT contractor and Consultant before start of work?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f01228d4-925f-4842-b594-8f55ceb1f495	e35fb518-2d5b-408a-8d59-6684073bccbd	7	Is PT contractor using latest drawings?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
274799cf-6d32-448b-8d7b-06ceddb645f4	e35fb518-2d5b-408a-8d59-6684073bccbd	8	Are all the material on site properly handled?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bd3b02c9-8bc7-4460-844b-d413fbcd11a0	e35fb518-2d5b-408a-8d59-6684073bccbd	9	Is anchorage part free from corrosion or any other deleterious substances?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e69b4816-49b4-499e-8bdd-783f91373275	e35fb518-2d5b-408a-8d59-6684073bccbd	10	Is sheathing received on site as per approved specification?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
31c45db1-4120-43fb-aeed-65b90b7cd78f	e35fb518-2d5b-408a-8d59-6684073bccbd	11	Are tendons without sudden bend and kinks?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1ffbf440-dd31-41be-9c9d-5b93726f5ae4	e35fb518-2d5b-408a-8d59-6684073bccbd	12	Is Tendons used are free from loose rust, oil, grease, tar, paint or any other deleterious substances?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
92090967-4df8-4e7b-8573-75256b5ec4b1	e35fb518-2d5b-408a-8d59-6684073bccbd	13	Is Anchor received on site is as per approved specification?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
2e95ae4a-59a8-46f7-846f-b76df4d28067	e35fb518-2d5b-408a-8d59-6684073bccbd	14	Is strands received on site is as per approved specification?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0b9983da-b5a9-41f3-ae86-33dbecdb58f6	7f16c8c0-01c8-43ed-90fe-2e8b6a27223c	1	Length of the cage checked as per actual?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3ee05ff6-956e-4e29-9f72-c9cdf532ea46	474a36dd-e493-4a48-a94a-f464fa73b721	1	Have all the pile locations are marked on site as per pile layout?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
53e5e639-f8df-483d-8e3d-fbcb171d5a31	7f16c8c0-01c8-43ed-90fe-2e8b6a27223c	2	Pile log register maintained at site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2da54877-6058-4274-a0bf-f6f97bde0c8b	474a36dd-e493-4a48-a94a-f464fa73b721	2	Start point given by the surveyor is verified by Site Team & Architects?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
980830dc-2c51-4f0c-a93a-c397c5bdc4e4	474a36dd-e493-4a48-a94a-f464fa73b721	3	Set up refrence points in respect to the Arch. Drawings	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
612bad43-c4f6-4975-9194-82bdd0ea9e45	7f16c8c0-01c8-43ed-90fe-2e8b6a27223c	3	Reinforcements as per RCC Drawings Shared?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
07f51978-6f4f-4321-982f-18e1991ed230	7f16c8c0-01c8-43ed-90fe-2e8b6a27223c	4	All the relevant tests are conducted and reports are shared by contractor?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3916d12b-1b62-460f-9b90-3bd74924bd22	7f16c8c0-01c8-43ed-90fe-2e8b6a27223c	5	The depth achieved is compared with the borehole data and checked by a measurment tape	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d4ba1d26-c61b-4eb9-b181-45a4c236939c	6a329d14-e6c8-4f29-abbd-d78ea7ade328	1	Diagonals of the column starter is correctly measured?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b851050d-4e7b-4997-a855-296c87cc1819	6a329d14-e6c8-4f29-abbd-d78ea7ade328	2	has the reference point transfer from 0.00m to above floor on X and Y axis.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b7c6fdce-4a1f-4c89-88bc-254d31793eb9	6a329d14-e6c8-4f29-abbd-d78ea7ade328	3	Has column position been verified from centreline?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f5a281dd-151b-4ba1-959d-8834914918fe	6a329d14-e6c8-4f29-abbd-d78ea7ade328	4	Is the dimensions of the column starter as per the drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3ad5993f-6e91-40e5-8f55-509628d9f980	6a329d14-e6c8-4f29-abbd-d78ea7ade328	5	Clear cover maintained at the starter level of column?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c581dbf2-cc28-4696-a2bf-0d7e0cd0e6f1	b2bbee98-a9ba-46e5-80d5-c4336de5fa7c	1	Dhadha level marked as per the Floor Level Marking mentioned in the drawing.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e7f1c64d-09bf-4ff4-acd5-ec473d0cfd3e	c376fe59-d38e-4c98-b42a-77748f13eefb	1	Bubble sheet is placed on the tiles to protect the flooring?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a1a77bcf-6900-4b11-8194-2b6fb12aeab6	c376fe59-d38e-4c98-b42a-77748f13eefb	2	Ensured that upon fixing of skirting & tiles are not chipped or any crack is not formed on the surface?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
aad96f70-8614-4c54-b5d1-af87140dcd43	5b3193b1-396b-4aae-ac09-d275c133575d	1	Jade plaster filling done above skirting?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c5982d4c-b868-4477-a471-40d8e70bb91a	5b3193b1-396b-4aae-ac09-d275c133575d	2	Skirting is fixed on the next day with proper chipping on side walls?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
40d30c23-8e34-4519-b1f2-9c757c9da901	5b3193b1-396b-4aae-ac09-d275c133575d	3	Ensured that tiles are properly fixed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
db172118-994e-4870-9a3f-d286eeb2b67e	5b3193b1-396b-4aae-ac09-d275c133575d	4	Ensured that base surface is as per slope and level mentioned in the drawing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4483b581-e3bc-4384-9995-a8f0fccb074c	5b3193b1-396b-4aae-ac09-d275c133575d	5	Ensured that spreading of cement mortar as per specification to a required thickness , proper levelling & slope?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
56da2120-ba24-4206-ad37-19034d1f8235	5b3193b1-396b-4aae-ac09-d275c133575d	6	Ensured that bedding sand is thoroughly spread as per thickness	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
aeec7548-e426-44af-bae8-8833d3871562	bd12dac1-463d-4a1c-b961-4974b7a6b264	8	Brick layers is maintained in line and level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
45f9d7ba-d257-4206-846c-29355ded2417	5b3193b1-396b-4aae-ac09-d275c133575d	7	Ensured that tiles are soaked in water before the commencement of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
43ccb1e3-3976-47d9-8817-0f4f2316d544	5b3193b1-396b-4aae-ac09-d275c133575d	8	Ensured that tiles are of approved Brand, Shade & Tile Edges are not chipped as well as cazing are not present.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9593a589-980b-42e2-a947-040a8fbcc824	5b3193b1-396b-4aae-ac09-d275c133575d	9	Start point location marked as per the architectural drawing.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
998e158b-9779-441c-a1e0-194e73818f37	b2bbee98-a9ba-46e5-80d5-c4336de5fa7c	2	Ensured that electrical conduits are placed on the flooring before commencement, if required.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0ec09fcb-ba8e-4d62-b8ab-b9b676e8b278	b2bbee98-a9ba-46e5-80d5-c4336de5fa7c	3	Ensure that surface prepartion is done properly and cleaned thoroughly.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
80af0619-0926-4c0e-beeb-b5ca728476fb	60e0678f-ddf8-45e7-a207-3b9fc9d0695a	1	Provide curing for minimum 3 days with water.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6386dad7-9632-44c4-8686-fd863ef41c23	bad50300-ece0-444d-9439-66b781ed1e23	1	Holes in wall for P.V.C./G.I. pipe connection is filled with waterproofing material?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5e135985-abf2-429d-9ef0-b7527f68d4dc	bad50300-ece0-444d-9439-66b781ed1e23	2	Any leakage in base coat, if Yes (Please note What are the cautionary measures are undertaken in remarks)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cb0054c7-c2d5-4f16-92d0-4aeb3ff8710a	eda771f6-bb6a-43e5-be25-3b13c68457b3	1	Flood the base coat with water, upto slab drop top, for minimum 2 days for curing & testing of leakage, if any.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
04ea55de-6968-4639-beb4-c60915d7c719	eda771f6-bb6a-43e5-be25-3b13c68457b3	2	Complete the base coat on walls up to height of 600 mm above toilet finish floor level covering all beam top junction etc. properly.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7aa382ac-ce77-4b9a-a847-8c678d1a566d	eda771f6-bb6a-43e5-be25-3b13c68457b3	3	Any leakages found in base slab, if Yes (Please note What are the cautionary measures are undertaken in remarks)	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
80613bbd-189d-4c5a-9ed7-c6952f9c394e	e103f4ba-82f4-406e-ad13-d557da4e0538	1	Flood the chemical coat with water, upto slab drop top, for minimum 2 days for curing & testing of leakage, if any.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
68bd5d98-e300-4b67-857c-678a1d586107	e103f4ba-82f4-406e-ad13-d557da4e0538	2	Application of first layer chemical coat in Y - Direction after 2 hours	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3f54c94b-e67d-4ce7-a9b4-409cdc667a46	e103f4ba-82f4-406e-ad13-d557da4e0538	3	Application of first layer chemical coat in X - Direction	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d2fe92fa-f969-4d06-8d78-6ded04d5dcad	5f182586-39d5-49c3-8a76-2250f003e861	1	From the final floor level 600mm of margin left during internal plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
65d3abd6-137f-4f33-920e-d8b86f37ae90	5f182586-39d5-49c3-8a76-2250f003e861	2	Remove all the loose material/debris/nails/bending wires etc from the surface of the slab?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ef63bbf9-9b1a-4b89-8f06-9b78233dd7bd	5f182586-39d5-49c3-8a76-2250f003e861	3	Completion of making holes in external walls for connecting nahani trap, p trap etc. to external drainage line. (Proper packing of drainage holes	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e0a29cf1-67d9-412c-97e3-69e0122b2113	5f182586-39d5-49c3-8a76-2250f003e861	4	Thorough cleaning of bathroom/ toilet with sufficient quantity of water is done.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
95be5151-d70d-4d7d-ba02-b4e55a6c3b59	e103f4ba-82f4-406e-ad13-d557da4e0538	4	Before commencement of work, kindly check for any loose debris/material, if any?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cd6ee3c6-633a-453e-8779-024c23be5e4a	eda771f6-bb6a-43e5-be25-3b13c68457b3	4	Maintain slope of 1:100 from entrance door towards water escape pipe (drainage pipe) with cement mortar 1:4 & thickness 25 mm to 40 mm using approved waterproofing chemical.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d55fadfc-0c20-425d-8c90-564cc8152f27	bad50300-ece0-444d-9439-66b781ed1e23	3	Lay well burnt brick bats, thoroughly soaked in water, on edge and fill the joint cement mortar in 1:6 proportion with slope of 1:100 ,with approved waterproofing chemical.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6f63d531-5469-45bb-a32e-36a72ce00015	bad50300-ece0-444d-9439-66b781ed1e23	4	Curing for 4 days & confirm that there is no leakage is present.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c30193a8-b734-4b48-999a-3933fe4c45a3	cb12a13f-dd76-46b2-82b4-03320c39d3cc	1	IPS with 1:4 cement mortar with waterproofing compound and maintain proper slope from entrance to nahani trap & finish with neat cement slurry.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
218d72dc-8cf2-4827-86b6-6483fb098169	86f08d5b-ee02-4b44-a082-513128211755	1	While fixing of door frames, concrete is properly filled around door hinges?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0b510885-e11e-40ef-ad04-02bb382232d0	86f08d5b-ee02-4b44-a082-513128211755	2	Less wastage of bricks is practiced and left over bricks are lifted to next floor level?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d0a07680-e5ae-41f6-aac7-3052a567fef0	86f08d5b-ee02-4b44-a082-513128211755	3	Block layers are maintained in line and level?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
96b1603f-8142-4d8d-bd7f-9cd05618b838	86f08d5b-ee02-4b44-a082-513128211755	4	Block work verticality or plumb is checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
409b529d-43b0-4c08-b4b6-f75e9edc09c4	86f08d5b-ee02-4b44-a082-513128211755	5	Chapkam is checked for line and level, alignment purposes?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3a0f807b-3242-4321-a8bc-02fc06f1dc59	86f08d5b-ee02-4b44-a082-513128211755	6	Chemical joint is filled properly?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
8320ca55-6736-48f1-a6c0-2514b0e29305	86f08d5b-ee02-4b44-a082-513128211755	7	Is floor surface is properly cleaned before commencement of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cbdd9a1e-e1a6-4b39-b6fd-b70d8e3b70f8	86f08d5b-ee02-4b44-a082-513128211755	8	Patchers to be used in top layer of bricks below beam level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
78a53d13-0059-4f71-9ead-8de723e6a683	86f08d5b-ee02-4b44-a082-513128211755	9	Curing of brick work is done for 7 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8f152e29-8545-4ba4-b689-f4c44730a191	86f08d5b-ee02-4b44-a082-513128211755	10	Flooring thickness dhada is fixed in lobby area?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2631ed89-1208-4bd8-b455-d61dbd02028e	86f08d5b-ee02-4b44-a082-513128211755	11	For Electrical boxes, fixing and conduit pipes & chipping is properly done with machine as well as ensured that hammering hasn't created any cracks in joints of wall.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6002063f-b787-4aaf-bc33-b17c349e7d26	86f08d5b-ee02-4b44-a082-513128211755	12	After Electrical piping completed, Mortar filling is done properly to ensure pipes in position as per drawings?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d87781cb-cf48-4e78-9618-c3ff8c1ff067	86f08d5b-ee02-4b44-a082-513128211755	13	Loft casting is in line & level in toilet area?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
35078ea8-630c-43b5-8af9-de57c72412b9	86f08d5b-ee02-4b44-a082-513128211755	14	Gypsum work is done prior to loft casting in toilet sunk bottom slab.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
1fd7298d-53d3-440b-8503-5234ad353a6b	86f08d5b-ee02-4b44-a082-513128211755	15	After block work completed all the debris is removed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6d67ee08-38f6-4fe2-a110-11e4b5ccfc22	86f08d5b-ee02-4b44-a082-513128211755	16	Brick samples are sent to internal lab?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cf1af8a7-56f5-4e05-86fd-749c7f0fd430	86f08d5b-ee02-4b44-a082-513128211755	17	Size of bricks samples are as per standsard tests?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
66399e8e-520e-4e20-a742-2b588859a5c4	86f08d5b-ee02-4b44-a082-513128211755	18	Compressive test of brick samples are as per standard tests?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3d824b6e-d4a3-4c2b-a361-387acedc1876	86f08d5b-ee02-4b44-a082-513128211755	19	Block joint mortar is not more than 10mm?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
8e99fc3f-e0c1-40a6-bf79-a8cf4e3551d0	bd12dac1-463d-4a1c-b961-4974b7a6b264	1	Floor surface is properly cleaned post completion of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5c7e533b-54ef-4ac9-aa20-a2f553af48ca	bd12dac1-463d-4a1c-b961-4974b7a6b264	2	Brick samples are sent to internal lab for testing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
898951e4-12b5-4b1a-b4e6-16357dc0e277	bd12dac1-463d-4a1c-b961-4974b7a6b264	3	Size of bricks samples as per standsard tests?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5e8c1ad9-f04c-459f-9e54-cd16b27d6d2a	bd12dac1-463d-4a1c-b961-4974b7a6b264	4	Compressive test of brick samples as per standard tests?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
17ae6e1e-2f80-4963-9d28-15a1874d89df	bd12dac1-463d-4a1c-b961-4974b7a6b264	5	For Electrical boxes fixing and conduit pipes, chipping is properly done with machine & ensured no hammering it has created any cracks in joints of wall.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7a64fc21-0e68-47f0-847e-9c936db29039	bd12dac1-463d-4a1c-b961-4974b7a6b264	6	Flooring thickness dhada is fixed in lobby area?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6fc399ac-66d7-4205-9ec2-b42e3fa93ba3	bd12dac1-463d-4a1c-b961-4974b7a6b264	7	Curing of brick work is done for 7 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f788b1dc-7ffd-4ac3-9ca0-820c7ad81fa3	bd12dac1-463d-4a1c-b961-4974b7a6b264	9	Tray is available for mixing of CM?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7ec90c5e-7e57-4ed9-8b88-ce4c638aa7b9	bd12dac1-463d-4a1c-b961-4974b7a6b264	10	Chapkam is checked for line-level, alignment purposes?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
52fc1548-2b20-4e88-8763-8991593f7a9d	bd12dac1-463d-4a1c-b961-4974b7a6b264	11	Brick work is done in CM ratio of 1: 6 or 1: 4 and ensured that mortar is mixed in tray only?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
20f91b52-26fb-4d7b-97d2-36015602fbe7	bd12dac1-463d-4a1c-b961-4974b7a6b264	12	Brick work verticality or plumb is checked?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0194c9ff-88a0-4ce7-8a64-8756a4b3ca2d	bd12dac1-463d-4a1c-b961-4974b7a6b264	13	Ensured that Efflorescence on bricks is not present?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
bb0cb849-c95a-4bbb-80db-3b9ddfce9aa1	bd12dac1-463d-4a1c-b961-4974b7a6b264	14	On brick face side, brick joints are filled with mortar and racking is done neatly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6450dd62-7d5b-41b5-9bf2-3518908f58d0	bd12dac1-463d-4a1c-b961-4974b7a6b264	15	Brick joints are properly filled with mortar and brooming is done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
fa211ecd-4186-45ed-846a-e13cd4fdc056	bd12dac1-463d-4a1c-b961-4974b7a6b264	16	Door frames are fixed in line and level w.r.to floor dhada?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
de5d4000-2cc7-483b-8f5a-72f89932a1a5	bd12dac1-463d-4a1c-b961-4974b7a6b264	17	Ensured that brick joint mortar is not more than 10mm?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ed15cfec-733d-4283-a338-ddc0b498c725	bd12dac1-463d-4a1c-b961-4974b7a6b264	18	Door hinges are fixed properly in Concrete 1:2:4?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7e2ed973-a092-4af3-b0ad-8bf451946a8c	bd12dac1-463d-4a1c-b961-4974b7a6b264	19	Less wastage of bricks is practiced and left over bricks are lifted to next floor level?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d5e2507e-d97c-4680-a8b9-2dce4cfc55b8	bd12dac1-463d-4a1c-b961-4974b7a6b264	20	Patchers to be used in top layer of bricks below beam level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
728b27aa-b465-4809-a795-9a86ef082d33	bd12dac1-463d-4a1c-b961-4974b7a6b264	21	Cement-mortar ratio is checked?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
ff8af7ce-004f-43cc-903b-35327314ef30	bd12dac1-463d-4a1c-b961-4974b7a6b264	22	After Electrical piping completed, Mortar filling is done properly to ensure pipes in position as per drawings?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0f2590e7-e391-4b74-bc0b-667def74f495	bd12dac1-463d-4a1c-b961-4974b7a6b264	23	Loft casting is in line & level in toilet area?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2c50275b-b2ae-4919-83ac-4646d1fa2214	bd12dac1-463d-4a1c-b961-4974b7a6b264	24	Gypsum work is done prior to loft casting in Toilet sunk bottom slab.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
7833370e-3f74-4645-9eb5-038353b328d6	d92af795-8645-47df-b8a1-d267ab31063e	1	Encountered any efflorescence to brick?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
eb4c5560-3a0a-47cc-8457-861f6b5ece6c	d92af795-8645-47df-b8a1-d267ab31063e	2	Before start of plaster, RCC surface is cleaned and no nails, binding wires, any loose concrete is present?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
7cb97f53-3fca-4921-9f41-ae169923bdd4	d92af795-8645-47df-b8a1-d267ab31063e	3	AC pipe outlets are sealed and maintained properly in line-level to achieve symmetry at all floors?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
996af6b5-a81a-4f08-b034-219a50414986	d92af795-8645-47df-b8a1-d267ab31063e	4	All electrical points below chajja are at same place to look symmetry in elevation, if any rectification required before start of plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f4bcdca0-d0a4-49f8-ae0e-16b1aab0733a	d92af795-8645-47df-b8a1-d267ab31063e	5	All floors granite/ alluminium windows frames, gaps are filled properly before start of plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5c66e83b-2a47-40a9-9b85-9648ae7d2834	d92af795-8645-47df-b8a1-d267ab31063e	6	Brick bat in the corner of beam and External chajja corners is placed properly?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0300ef53-741b-40de-8345-c94bd0a422f8	d92af795-8645-47df-b8a1-d267ab31063e	7	Is excess mortar used in corner of beam and external chajja top in round portion?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9faeaeb2-2bb3-46fe-ba27-cccddfc7e1f7	d92af795-8645-47df-b8a1-d267ab31063e	8	Any cracks on the corner/round portion of external chajja is observed in plaster ?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b7bbb96a-a927-4cc8-9f1d-aeed4225da23	d92af795-8645-47df-b8a1-d267ab31063e	9	If any undulations in beams and chajjas in-line and levels?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2274f50c-1c05-4c5e-969f-2ea00e6bfc27	d92af795-8645-47df-b8a1-d267ab31063e	10	Brick wall is cleaned properly before commencement of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b7884970-b7f4-493e-8f9e-55b9e7d20e1c	d92af795-8645-47df-b8a1-d267ab31063e	11	Applied the chemical on RCC surfaces like beams and columns before start of plaster?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
d3768ed3-1d9a-46a0-84f9-d650c286d674	d92af795-8645-47df-b8a1-d267ab31063e	12	Proper fixing of chicken mesh on all columns and beams juctions ?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
ba1ddc56-13f1-4bcd-8ce3-16e463bebbab	d92af795-8645-47df-b8a1-d267ab31063e	13	Ensured that external plaster of chajja in line and level by checking with linedori?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c6706584-f669-4adc-9d00-93e41ffede02	d92af795-8645-47df-b8a1-d267ab31063e	14	For mixing of plastering materials, trays are compulsory used?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a9d06839-c51e-44ef-93a7-1564b2fb00ef	d92af795-8645-47df-b8a1-d267ab31063e	15	During prepartions and after completion of plaster work, ensured that all the safety norms followed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c24edbdf-0122-4ae1-b486-e9b3c07d945f	d92af795-8645-47df-b8a1-d267ab31063e	16	Plumbing outlets holes are properly filled with waterproof chemical and checked for any leakages before plaster start?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ce8573f4-0c24-44e5-96af-1662b941eab4	d92af795-8645-47df-b8a1-d267ab31063e	17	Check the parapet wall top level dhada to be given pheriphery of around slab ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
800f4b67-5336-4392-9038-18074f9227ef	d92af795-8645-47df-b8a1-d267ab31063e	18	External plaster dhada is made to check the thickness of plaster	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d737dab7-b475-4227-860e-6249e9647ce7	d92af795-8645-47df-b8a1-d267ab31063e	19	Ensure scaflodding supports to be kept in brick wall?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
89bbc1e7-49a3-448e-a979-d8d2da3d9d9b	b89741db-03cb-4a34-9a6b-787485aa1b20	1	Checked for hollowness or de-bonding by knocking the surface?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
088b674a-b340-4b2f-84d2-ae5dc87e7a14	b89741db-03cb-4a34-9a6b-787485aa1b20	2	Cleaning of ceiling and plastered walls is done properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
89747755-9382-4bbd-898f-625ae975bf73	b89741db-03cb-4a34-9a6b-787485aa1b20	3	Rusting stains due to nails or binding wires is checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
752e74a8-c7a1-4e6f-ad3f-48182f391d34	b89741db-03cb-4a34-9a6b-787485aa1b20	4	Apply of  hack-aid plast to RCC slab & ceiling, before applying gypsum one day prior only?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4084ba74-95c6-4600-8d9a-0f8d205b6077	b89741db-03cb-4a34-9a6b-787485aa1b20	5	Line, level and vertical plumb of gypsum done w.r.to dhada?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ed613fbd-1779-4a25-8054-9a64d479a4bb	b89741db-03cb-4a34-9a6b-787485aa1b20	6	Before the start of gypsum work, all the corners are checked properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1ca6a8d6-936c-4ef5-94d7-2c93396f5a67	b89741db-03cb-4a34-9a6b-787485aa1b20	7	Right Angles of room/flat sizes is checked before the start of gypsum work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d30cc819-7075-4a68-a859-21b7be8710a3	b89741db-03cb-4a34-9a6b-787485aa1b20	8	Cutting of gypsum at bottom for skirting is done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f571a425-385a-4814-a983-5396b6252669	b89741db-03cb-4a34-9a6b-787485aa1b20	9	Checked for dampness or leakages, if any?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
34b2b0c9-a984-4899-9b34-3ed468c30a1b	b89741db-03cb-4a34-9a6b-787485aa1b20	10	Checking with tubelight, if any undulations observed needs to be rectified?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
73d3f2b0-21dc-415a-99f6-a3505bad6b90	0d3a63b2-5be5-4260-b61f-69c2ecd100da	1	All skirting work is completed & checked?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eb520ac7-3fe4-4bb3-a847-56e806a6caa2	0d3a63b2-5be5-4260-b61f-69c2ecd100da	2	Upon completion of complete skiritng work, jad plaster is done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
85b1ab00-874b-49be-af46-b7a1df515058	00202a1a-ee98-481e-b54f-4565ec9dda61	1	After plaster completed, POP/ Neeru / Putty is done in order to get the smooth finished wall?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
47b1d14e-4550-479f-8252-67d1d01c5a87	00202a1a-ee98-481e-b54f-4565ec9dda61	2	Scrubbing / rubbing is done for smooth finished surface?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9e0b7eb2-f710-4b94-a95c-2fc20ca15042	00202a1a-ee98-481e-b54f-4565ec9dda61	3	Painting scheme/ approved make / brand approved by Architect consultant.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dbee5d16-6a85-41d2-8ded-ed2e1074bd8c	00202a1a-ee98-481e-b54f-4565ec9dda61	4	Applied 1st coat of primer on the prepared surface properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6630805a-f1f9-46da-afd9-e66b2795ca8e	00202a1a-ee98-481e-b54f-4565ec9dda61	5	All opened hair-line cracks are properly filled with 1st Quality of POP paste?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
011a2e89-b534-4ba8-822b-32a1afdcab05	00202a1a-ee98-481e-b54f-4565ec9dda61	6	Applied 1st coat of Lambi-Plaster (Putty) to the surface (as touch-up coat)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
886053ac-4c21-40ac-ae22-8fd8d4535dec	00202a1a-ee98-481e-b54f-4565ec9dda61	7	Ensured of all dhars & junction in line & wall surface is in level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
25ac363f-db5b-4ad4-bba8-5dd93362f8c0	00202a1a-ee98-481e-b54f-4565ec9dda61	8	Applied 2nd coat of Lambi-Plaster (Putty) to the prepared surface (as finish coat).	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b1a5e334-e263-491c-a82e-b551b7c4ed5c	00202a1a-ee98-481e-b54f-4565ec9dda61	9	Applied 2nd coat of primer to the prepared surface of wall & ceilings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
80d07146-1efd-45fa-ba45-167accc6be53	00202a1a-ee98-481e-b54f-4565ec9dda61	10	All electrical accessories are fixed as per specification & covered with glue tape.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0eb43846-4a8e-41e1-a9bc-527be70bbd82	00202a1a-ee98-481e-b54f-4565ec9dda61	11	Applied 1st coat of paint on the prepared surface of the wall.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c0daa699-1a7b-413e-bfe7-e210007815ca	00202a1a-ee98-481e-b54f-4565ec9dda61	12	Applied 2nd coat of the paint on prepared surface, after undercoat has dried?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
12f8fd2d-8d40-4cc8-93c8-5c6551cf6145	00202a1a-ee98-481e-b54f-4565ec9dda61	13	Applied 2nd coat of paint  on prepared surface, after below coat has dried.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2c4e5152-e550-49b8-b40b-4d359eae69b0	da822b15-66e7-441f-bb4d-6f009249d2a4	1	Before start of plaster, RCC surfaces is cleaned properly and checked for any nails , binding wires , loose concrete etc present on floor surface?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
957e0adb-c1ea-408f-b758-8ec10fe31f01	da822b15-66e7-441f-bb4d-6f009249d2a4	2	Applied the Chemical on RCC surfaces like beams, columns before start of plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b198d6b1-45e7-40d6-9d8c-6cbe878d7c23	da822b15-66e7-441f-bb4d-6f009249d2a4	3	All Electrical pipelines and Electrical boxes are fixed properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
da85db3a-52ce-41ab-b5c8-a1746d010e37	da822b15-66e7-441f-bb4d-6f009249d2a4	4	Is brick wall/surface is properly cleaned before commencement of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4cd84599-f249-485c-9905-b5e0078ecd54	da822b15-66e7-441f-bb4d-6f009249d2a4	5	Observed any efflorescence to brick?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
e3a8646c-7cb9-48bb-bc3b-02b005a72495	da822b15-66e7-441f-bb4d-6f009249d2a4	6	Is gypsum dhada done with line-level (plumb) not exceeding total thickness of 15mm (gypsum+ plaster)?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
afeb1efa-49e4-4f54-83a7-9cbe3bd5877b	da822b15-66e7-441f-bb4d-6f009249d2a4	7	After Electrical pipelines fixed packing is done with rich mortar?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6c3c218a-3140-4615-9bc5-e668a1e3cc63	da822b15-66e7-441f-bb4d-6f009249d2a4	8	Chicken mesh to be fixed at all composite junctions properly	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c2768132-0f07-4478-a861-44ed90c8e71e	da822b15-66e7-441f-bb4d-6f009249d2a4	9	Plumbing line pressure is checked, before commencement of toilet internal plaster?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
60532122-7157-43e6-8385-250e3224d761	da822b15-66e7-441f-bb4d-6f009249d2a4	10	Plastering is done w.r.to gypsum dhada considering gypsum as 6-8mm, in line-level?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
eb54681d-9fc4-46a7-ade4-db9afe1262b9	da822b15-66e7-441f-bb4d-6f009249d2a4	11	Line, level, Edges & offsets of plastering for Beams, columns are checked ?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6768be24-2c65-49a2-98b9-943e63146154	da822b15-66e7-441f-bb4d-6f009249d2a4	12	200mm of gap of skirting is kept from floor level while doing plaster on wall?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
588435c4-891b-475b-b3d9-febad3852731	da822b15-66e7-441f-bb4d-6f009249d2a4	13	Mixing of CM 1: 4 is done in tray only and ensured water content is as per specification?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
52622dc4-34eb-4a87-9348-aae2592b1563	da822b15-66e7-441f-bb4d-6f009249d2a4	14	All the loose and waste plaster materials are cleaned/removed on the same day?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bf55652c-6635-4e30-b6f4-996612ce09e9	da822b15-66e7-441f-bb4d-6f009249d2a4	15	House keeping is done upon completion of plaster work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
936a3f5f-9448-4bf0-883d-f591ca0b2b3d	da822b15-66e7-441f-bb4d-6f009249d2a4	16	Tie rod holes are filled with GP2 at skirting level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
42d5627d-a693-4c9e-bdcf-51ebc2dbb643	4bf1ed86-6171-4463-8683-e78469039eb2	1	M10 concrete filled in gap at beam junctions of Electrical Items?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6a272ce7-fa0a-454d-97a7-5c826b7b61be	4bf1ed86-6171-4463-8683-e78469039eb2	2	Size of element in LxBxH is as per drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bbd24482-b559-44d7-8294-6c5a6e829f05	4bf1ed86-6171-4463-8683-e78469039eb2	3	Plumb or verticality, twists of alignment of elements	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5b747918-3284-4c02-a453-e7d4ac4c0a9a	4bf1ed86-6171-4463-8683-e78469039eb2	4	Date of casting written on element with Paint	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b0daf177-cf52-45d1-b992-c604fe5836a8	4bf1ed86-6171-4463-8683-e78469039eb2	5	Hessian cloth wrapped around RCC element for curing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3166fd67-32a3-4756-a88c-176bc1b96121	4bf1ed86-6171-4463-8683-e78469039eb2	6	Steel reinforcement is in position as per drawing in starter?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
2d9fd7eb-2e84-4724-8cae-3df7157bba63	4bf1ed86-6171-4463-8683-e78469039eb2	7	Any joggling of rebars is observed?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
6c5800c8-8122-4612-91fe-f970f03bd49d	4bf1ed86-6171-4463-8683-e78469039eb2	8	Alignment of electrical boxes in walls is correct?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5b5e3727-94b4-4cdd-8dc4-ce20fea82a2c	4bf1ed86-6171-4463-8683-e78469039eb2	9	Column surface affected on the exposed surface due to shuttering oil?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bce505a8-b904-4006-8102-f195d57a338a	4bf1ed86-6171-4463-8683-e78469039eb2	10	All tie rod, pvc pipes removed?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
c5ee296d-8f9a-4292-8e03-406c48ea6481	4bf1ed86-6171-4463-8683-e78469039eb2	11	Grouting of tie rod with GP2 done?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
62a596bc-0e57-4138-8b70-425d25fa1e0f	4bf1ed86-6171-4463-8683-e78469039eb2	12	Loose binding wires, shuttering Nails, Masking tapes and any cement bags are removed?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
4c69ee7f-7302-4a63-b8ac-f66806ddead9	4bf1ed86-6171-4463-8683-e78469039eb2	13	Is bulging encountered in any structure?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
986062e6-b282-4a78-805d-c4b3ec354ea1	4bf1ed86-6171-4463-8683-e78469039eb2	14	Is oil spilled-out in bottom of slab surface?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
6732d265-726c-40c0-887b-bbfebee31af4	4bf1ed86-6171-4463-8683-e78469039eb2	15	Grinding of RCC elements at effected area?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
abc2c583-9da7-4907-a60c-8545d501dada	4bf1ed86-6171-4463-8683-e78469039eb2	16	Is extra concrete fallen on floor/beams/ chajjas?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
97180318-200b-4523-8352-4e88b689e670	4bf1ed86-6171-4463-8683-e78469039eb2	17	Dowels for extension slab left as per drawings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1fe2f134-a615-4f6c-a14b-03111fe8b576	4bf1ed86-6171-4463-8683-e78469039eb2	18	Exposed dowells are treated with chemical?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eeddf6bd-646f-42ab-a761-b6a0cb3b55ee	4bf1ed86-6171-4463-8683-e78469039eb2	19	Staircase dowels and steps are as per drawings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ae1d6f38-005b-468f-9ace-9ac84733e0bd	4bf1ed86-6171-4463-8683-e78469039eb2	20	Internal dimensions checked for tower crane parking, car lifts and regular lifts?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
9f9cda9b-38e9-492b-b672-074dcb1ab199	4bf1ed86-6171-4463-8683-e78469039eb2	21	Any leakages / improper finish of slab is identified?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
1d9d2bc2-2eb1-4e81-bec2-52ef8c196b57	4bf1ed86-6171-4463-8683-e78469039eb2	22	Any gaps found below beam junction of Eletrical items?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
48654a67-1939-4047-8a49-1ffe50148000	4bf1ed86-6171-4463-8683-e78469039eb2	23	Honeycombing encountered in element?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c6f5071e-6976-4f3f-9466-9226b8470294	6a2e6c08-4f89-4751-99a2-b650e978ccd0	1	Closing of outlet opening in wall of WC & Nani trap as per slope and plumbing drawing?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
44ff42d5-17c5-4bfa-a470-63e184348a7b	6a2e6c08-4f89-4751-99a2-b650e978ccd0	2	Curing for 2-3 days	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c83c9d96-5a96-4db3-976b-14f2543809aa	6a2e6c08-4f89-4751-99a2-b650e978ccd0	3	Provision of wash basin outlet drop in nani trap provided at correct location?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7c6f1f22-a130-4731-933e-4b6efa922d96	6a2e6c08-4f89-4751-99a2-b650e978ccd0	4	All the joints of plumbing work is checked for leakages if any. (by pressuree testing )	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
206d21d2-f38a-4746-8b9a-c4f12a83d680	6a2e6c08-4f89-4751-99a2-b650e978ccd0	5	Filling of brickbats in wet CM with chemical.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a4ff9cc2-fa48-4f2e-addf-8e3457fb9fcc	6a2e6c08-4f89-4751-99a2-b650e978ccd0	6	Curing for first coat is done for atleast 2-3 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
29b36287-342d-4ebd-9753-dd58222a9ad9	6a2e6c08-4f89-4751-99a2-b650e978ccd0	7	Observed Any leakages after 1st coat i.e Base coat in sunk.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
70550bbe-a750-4ca4-ad51-264d54e4070b	6a2e6c08-4f89-4751-99a2-b650e978ccd0	8	Upon completion of 3rd coat, curing is done for atleast 2-3 days?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
21739bc7-58df-4eb4-9eaa-9d9f180f76dd	6a2e6c08-4f89-4751-99a2-b650e978ccd0	9	Finishing of top layer, 3rd coat with cement mortar (IPS) as per specification.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b8808c1f-ddce-4301-b13c-793254994074	6a2e6c08-4f89-4751-99a2-b650e978ccd0	10	Any leakages after 2nd brickbat filling coat in sunk?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
31fa497c-fe68-4377-96a0-baa7e3aed3a4	6a2e6c08-4f89-4751-99a2-b650e978ccd0	11	Before start of water proofing in sunk, rcc surfaces are properly cleaned and ensured that any nails, binding wires, loose concrete etc. is not present?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b3026217-140d-47a3-b2c3-01d870a5318d	6a2e6c08-4f89-4751-99a2-b650e978ccd0	12	Gadai is done after cleaning of sunk?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f911e442-ce3c-4e1f-9896-6d71bd8ed936	6a2e6c08-4f89-4751-99a2-b650e978ccd0	13	Ensured mixing of Cement Mortar is done in tray?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d9714b1d-ad48-4dc4-be7b-eb536cea0ccf	6a2e6c08-4f89-4751-99a2-b650e978ccd0	14	Ensured mixing of chemical as per quantity of cement mortar in tray?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
509c07a9-b0f0-4474-9aa0-5374e9a0a004	6a2e6c08-4f89-4751-99a2-b650e978ccd0	15	1st coat of waterproofing base-coat is done as per specifications?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
da07ee73-15cf-45d1-b880-360ae04b94e7	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	1	Machine is operated by competent person?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
07b9a647-24dc-4a34-919c-6cee1b6a63f2	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	2	Operating switch is free from defects? e.g. uninsulated & broken, etc.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
91101007-9de6-46e1-a327-8bf79eb7b540	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	3	Power cable is free from damages?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f4194989-36a0-4737-838b-88d66a757645	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	4	Physical condition of body is good & sound?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
dc2e1c45-7549-42ec-bdcb-bd09b54ae8ed	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	5	Electrical connection is taken through industrial plug in proper manner?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6ea6fbee-2094-471f-bb50-7d12244c666a	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	6	On/Off or other switches are free from defects? e.g. uninsulated & broken, etc.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8598e455-2382-4ae5-aca1-33b74ad2ad16	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	7	Emergency stop button is mushroom headed with red colour?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
362b3588-b609-46af-a154-01b455f4a4a3	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	8	Bar support is properly fitted with machine?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bd41b2e2-db9c-4fd1-878a-28525e192efd	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	9	Pins is free from loose fitting?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
29704323-392f-4264-a823-f7a30fd80dfb	0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	10	Machine is grounded as per IS 3043:1987?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
906e5301-06c1-4a6d-8def-9b71e29a0c15	6ce6d447-e42c-4b94-999d-7144c252a66a	1	Operating leaver is insulated with non-conductive material?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
eb8c3760-0ff4-4b7f-b684-833d6352447f	6ce6d447-e42c-4b94-999d-7144c252a66a	2	Physical condition of body is good & sound?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2d196f27-1f31-42c0-a1f0-435a226c4ec9	6ce6d447-e42c-4b94-999d-7144c252a66a	3	Rotating part of machine is covered by fixed guard?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e970d1c2-d40b-4c92-8178-b0341aafa750	6ce6d447-e42c-4b94-999d-7144c252a66a	4	Junction box of motor is full packed/covered?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c182190d-d9b2-496d-a48b-ea41b2e60c48	6ce6d447-e42c-4b94-999d-7144c252a66a	5	Machine is operated by competent person?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c3c4eb37-d64b-41eb-a8a5-68058beb9756	6ce6d447-e42c-4b94-999d-7144c252a66a	6	Power cable is free from damages and connection taken through industrial plug?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8057c7af-5497-4eab-8a4e-3dcf14fb8040	6ce6d447-e42c-4b94-999d-7144c252a66a	7	Machine is grounded as per IS 3043:1987?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
7cf84e46-1477-4801-96f7-79cf7f4ef921	6ce6d447-e42c-4b94-999d-7144c252a66a	8	Bar guard is fixed with machine?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0c9dd728-e928-461e-820b-98b321956c78	01092560-1d18-4d95-8450-0261c57f4f04	1	Third party inspection done after location change	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f58d7ee4-3b2f-4957-9809-b404ba6278c8	01092560-1d18-4d95-8450-0261c57f4f04	2	Hoist Wire rope condition is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cbc1905e-9f63-4e70-a5ed-1323fb2ee322	01092560-1d18-4d95-8450-0261c57f4f04	3	Safe wire rope condition is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
30970521-f784-4e18-986c-c60926f81a42	01092560-1d18-4d95-8450-0261c57f4f04	4	Safe device condition is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
baa7aeb6-998d-46ad-a27b-a2d9866feabb	01092560-1d18-4d95-8450-0261c57f4f04	5	Wire rope clamp condition is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
cf2845c4-5e7a-4f55-9dca-9006b34e0720	01092560-1d18-4d95-8450-0261c57f4f04	6	Counter Weight Lockin System	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f016b265-ce02-43d4-aca9-2ec6659d7a7a	01092560-1d18-4d95-8450-0261c57f4f04	7	Braking System is in good condition and working?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2ca7d1c2-9f76-47af-a137-d0dcfffc20bf	01092560-1d18-4d95-8450-0261c57f4f04	8	Machine Barricating Condition is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cc7781e8-6ee9-45e2-a3dc-a3404cad8d68	01092560-1d18-4d95-8450-0261c57f4f04	9	Buffer Wheels Condition is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e110e730-6718-478b-af98-422837944f83	01092560-1d18-4d95-8450-0261c57f4f04	10	Electrical Pannel Condition is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
502b7bc0-2894-4ffb-babc-a28604f142d5	01092560-1d18-4d95-8450-0261c57f4f04	11	Boom & Nut Bolts are in good condition?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d8e32fe5-3f3d-4bc5-9726-50f958f4e924	01092560-1d18-4d95-8450-0261c57f4f04	12	Remote Condition is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9c89bd7b-eb47-4166-9359-e6f77c2a74ab	01092560-1d18-4d95-8450-0261c57f4f04	13	Machine Foundation Supports is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bd4c3412-7455-494f-9a88-e54ef67025aa	01092560-1d18-4d95-8450-0261c57f4f04	14	Gear Box Condition is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
bda7481b-9232-4aa0-b0d0-7a633614fe01	01092560-1d18-4d95-8450-0261c57f4f04	15	Guard For Moving Parts is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
0e05cd46-13c0-410f-8261-f14a42e27a23	01092560-1d18-4d95-8450-0261c57f4f04	16	Pulley Condition is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
449fe3b5-96e3-4e16-9fd9-2c05a7905980	01092560-1d18-4d95-8450-0261c57f4f04	17	Upper Limit Switch is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
022aba03-5660-410b-a87f-7f05a2a7a377	01092560-1d18-4d95-8450-0261c57f4f04	18	Structure Supports From Flooring is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ea924b30-35b3-47f2-8fc7-1eb3bbc2b03e	01092560-1d18-4d95-8450-0261c57f4f04	19	Overload Cut Off System is good?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
667111bb-9c17-487b-a515-d734edf38636	01092560-1d18-4d95-8450-0261c57f4f04	20	Electrical Cable Condition is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
347835e2-1e54-4dc1-afdc-39b05c1eda5b	01092560-1d18-4d95-8450-0261c57f4f04	21	Trolley Base Condition is good enogh?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
979eb5e3-cff7-496b-9c49-6e1287f901c3	01092560-1d18-4d95-8450-0261c57f4f04	22	Male-Female Joints of Cables is properly done ?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
47f4107c-01cc-4be9-b4ec-cd7815651e78	01092560-1d18-4d95-8450-0261c57f4f04	23	Trolley Wheels Condition is good?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3feb93ce-e43c-451b-a0ba-23db72a5a517	32acb3eb-4932-450b-89fb-baeab137006e	1	Are utilities and underground services located, marked & protected?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f8a7122e-9bf8-47b3-9eaf-935b941a2468	32acb3eb-4932-450b-89fb-baeab137006e	2	Are workers provided with & wearing appropriate Personal Protective Equipment?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c69ef9c0-5786-4b3d-81d5-b55a0854e1d8	32acb3eb-4932-450b-89fb-baeab137006e	3	Are all open pits or trenches either covered or barricaded?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d3434c1c-c8d8-4caf-b08d-30792e486c86	32acb3eb-4932-450b-89fb-baeab137006e	4	Are excavation sites with depths of more than 1.2m provided with access located at suitable intervals & free of obstruction?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
287e2aab-7cd2-4210-994a-c95120c7bc6d	32acb3eb-4932-450b-89fb-baeab137006e	5	Have ground condition been checked for changes, particularly after rainfall?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
75f17a26-ec86-432c-9062-1399c315fd22	32acb3eb-4932-450b-89fb-baeab137006e	6	Are sides of excavation made safe by:	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5997dc26-8ea0-4607-9082-6b94259483b8	32acb3eb-4932-450b-89fb-baeab137006e	7	Are all shoring of adequate size and securely located?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d0b0f146-683f-4e03-8492-002238225d27	32acb3eb-4932-450b-89fb-baeab137006e	8	Have workers been informed of procedure & issued safety instructions?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
338a46f3-a98b-4f57-96aa-9e0bb6930fc2	32acb3eb-4932-450b-89fb-baeab137006e	9	Are there adequate warning signs posted/ displayed?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a71fade4-3d4c-4fab-bb23-7a93599b6114	a79ca340-7d53-4bf3-8b4e-0812b78658ea	1	Available fire extinguisher/s are expired?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
3562220c-6174-4015-a0dc-e4c091eab809	a79ca340-7d53-4bf3-8b4e-0812b78658ea	2	Shell of extinguisher is in good condition?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a4ca3722-4c07-4ae2-ae6e-f217210e2665	a79ca340-7d53-4bf3-8b4e-0812b78658ea	3	Hose/ Horn is in good condition?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f012850b-f987-4b2b-abb7-114e9cd0b07a	a79ca340-7d53-4bf3-8b4e-0812b78658ea	4	Nozzle is perfect and in good condition?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
35c2f7e3-54fd-4836-8fe2-3936d17efd6b	a79ca340-7d53-4bf3-8b4e-0812b78658ea	5	Servicing tag/sticker is present on the extinguisher?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d648e75f-6c24-45e7-995b-5bf42a76d7d4	a79ca340-7d53-4bf3-8b4e-0812b78658ea	6	Seal of the fire extinguisher is broken?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
dd50ffd5-1a1d-43ef-b05a-d86641401bc0	a79ca340-7d53-4bf3-8b4e-0812b78658ea	7	Pressure gauge is clearly visible?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
e72ef719-a4d8-417a-9c5a-f8812a1c1f9a	a79ca340-7d53-4bf3-8b4e-0812b78658ea	8	Accessibility	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5d7175c4-40f9-4a9e-9cf0-30524ce20a26	a79ca340-7d53-4bf3-8b4e-0812b78658ea	9	Obstruction Free	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
e69eb790-928d-41c7-ac7d-7c65d7fdf1ea	a79ca340-7d53-4bf3-8b4e-0812b78658ea	10	Is extinguisher missing on site or not in place ?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
e5abcadc-7037-4cb5-86e0-3e6ec9e1bc19	a79ca340-7d53-4bf3-8b4e-0812b78658ea	11	Any extinguisher is empty ?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d505aaed-43d1-4e41-8489-2fce9479725e	227f532e-bf0a-4898-9edb-3b58340f31ff	1	Are collective measures in place to stop workers and objects from falling – netting, scaffolding etc.?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
89b63d4b-36e7-439b-aa31-43bffb198426	227f532e-bf0a-4898-9edb-3b58340f31ff	2	Have workers been given Tool Box Talks (TBT), instructed and trained on safe manual handling?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d0537bb4-4c10-4e26-a0bc-8c320d7136f3	227f532e-bf0a-4898-9edb-3b58340f31ff	3	Are First-Aid facilities in place and do workers know where they are?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
64392d39-5a60-47bf-a421-6e75c14480f0	227f532e-bf0a-4898-9edb-3b58340f31ff	4	Are appropriate safety signs in place, large and clearly visible at eye-level?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5ad7f69d-6277-41b4-b606-25008e34c07b	227f532e-bf0a-4898-9edb-3b58340f31ff	5	Are vehicles operating in and out of the premises equipped with visual and reversing aids like reversing camera, horns, sensors, convex mirrors?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6c388ede-4c40-4722-a789-75257c8d414d	227f532e-bf0a-4898-9edb-3b58340f31ff	6	is the site well laid-out? Do workers have a safe route of entry to and exit from (including emergency exit) their place of work?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
652ce213-345d-480d-b0bc-7fbff5be2800	227f532e-bf0a-4898-9edb-3b58340f31ff	7	Are the public passing by the site and workers within the premises protected from falling materials, moving machines, deep excavations?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
ffa09c7c-1039-43aa-b1c6-564805156f9e	227f532e-bf0a-4898-9edb-3b58340f31ff	8	Is the project/construction site fenced and secure to restrict public access and unauthorized entry.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
619f64a9-b25c-4c8c-8e54-4b6fbdad50fc	227f532e-bf0a-4898-9edb-3b58340f31ff	9	Is midplatform provided in lift shaft at every 4th floor	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b717858e-5fe3-4568-9746-a980dd2aae6b	227f532e-bf0a-4898-9edb-3b58340f31ff	10	Is top plug provided to electrical cable	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d6900fec-37b8-4c60-b02e-805db12cb892	227f532e-bf0a-4898-9edb-3b58340f31ff	11	Is provided RCCB to elecrical board	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
77be70ee-f121-48da-be1d-3da1c4d2e144	227f532e-bf0a-4898-9edb-3b58340f31ff	12	Is Safety net provided at 6mtr height	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c7097a75-147b-49f1-b2a2-8dba603efbd2	227f532e-bf0a-4898-9edb-3b58340f31ff	13	Is barricade provided to building edge	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
83e85060-39c9-4896-a3c1-ed6ff1caa0bc	227f532e-bf0a-4898-9edb-3b58340f31ff	14	All shaft cutout should be close with jali mesh	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
919aa608-4b71-4b21-8280-cf8317593c00	227f532e-bf0a-4898-9edb-3b58340f31ff	15	Are all employees informed and educated about potential risks and control measures in a language and at a level that they understand?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e15fae53-20c2-4aec-99c3-69bedf97694b	227f532e-bf0a-4898-9edb-3b58340f31ff	16	Are suitable protective measures being used to prevent or reduce exposure to dusts like wood, cement, silica, etc.?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
9e5ad81d-4a74-4186-bdef-4af9fd9fbf33	227f532e-bf0a-4898-9edb-3b58340f31ff	17	Have lifts and hoists been properly installed, certified and checked by competent authorities?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
84141b17-2005-4b64-9781-478678cf9a8f	227f532e-bf0a-4898-9edb-3b58340f31ff	18	Where collective fall protection measures are not possible, are persons working at height using appropriate fall arrest/restraint equipment?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
953aa41c-65e3-4747-b73c-5f370567dbd6	227f532e-bf0a-4898-9edb-3b58340f31ff	19	Are scaffolds erected, altered and dismantled by competent and certified workers/contractors?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
28b81633-a331-4d6c-aa9c-4d554307ea0b	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	1	Is proper lighting arrangement provided at labour camps?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9821871f-40c2-460d-b5b4-ae899c0abb85	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	2	Are pesticides sprayed every fortnight after removing eatables from the place of application?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8f8bca15-49b4-4525-aa0a-9042eb8015f3	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	3	Is fogging done every week to prevent mosquitoes?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
bf17ddba-472f-43f5-8ac3-6998d699d913	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	4	Are emergency contact numbers displayed in labour camps?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
213f1198-59ec-4220-b224-8909b211ebad	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	5	Are separate electrical sockets provided for each room at labour camp?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
95b0963a-b77b-4d93-b9e8-b2f1cb419627	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	6	Authorised vendor is appointed for removal waste food, and pest control?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f5a8dd51-26b6-4b7a-a525-05a783c5efb3	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	7	Is register maintained for drinking water cleaning,	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a5062d45-cc55-4211-8b24-8be4bf6fc7d5	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	8	Is labour camp safety ensured like sheds are constructed properly, roof sheets are properly locked, Fire Extinguishers availability etc?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
cb4d1c8d-39c7-4bba-a3c6-7db525c95eed	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	9	Are welfare facilities such as basic amenities like drinking water, proper sanitation facilities provided at labour camp?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2a9e4a28-cbac-4070-9668-1c4d5ffaa566	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	10	Are hygienic conditions ensured at labour camps by maintaining cleanliness?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f6fd6499-1538-4920-a332-cedf8987c32d	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	11	Are first aid facilities are available in labour camps?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
d528bbab-9819-4526-a095-099a420831eb	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	12	Are sufficient fire extinguishers are available in the labour camps?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
8e870f15-3509-43af-92db-b06c489a621c	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	13	Is the security and labour contractor sufficiently trained in firefighting in case of a fire outbreak in labour camp?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
2f519bb3-9fc0-47c8-8c5c-80ce1489fabc	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	14	Is drainage system found to be efficient in labour camp?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ce86c681-40ad-4fb9-91db-8a373a843155	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	15	Is medical check-up done periodically to prevent the spread of diseases?	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
fd8c9afc-da8b-47fc-b627-bf51ae0fc714	d0b93775-c41b-41b3-b7c8-3ed15a4407e4	16	Are toilets in labour camp ensured separately for male and female workers and maintained properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
b9eb2660-c5fb-46d5-a91c-2cc4f428f869	c444670f-c286-49fa-84f4-c017fb483378	1	Relocate all switch board located on ground floor and open staircase where possibility of water/water ingress exists.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
758ab2d2-ef56-43f3-8ef5-b065a765b5a5	c444670f-c286-49fa-84f4-c017fb483378	2	Trench/slope should be made for proper flow of water towrds SWD without obstructions.	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
8138895b-fa19-472a-bbad-57879cd692bc	c444670f-c286-49fa-84f4-c017fb483378	3	Any expose tree which can fallen, take a prior permission for cutting or trimming.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
f1e796f8-53b3-4bb0-bb88-23728f14fc9b	c444670f-c286-49fa-84f4-c017fb483378	4	Compound wall is checked on regular basis?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
c24914a9-c1a5-4a3b-9b1d-636266e4219f	c444670f-c286-49fa-84f4-c017fb483378	5	Support of 35 feet metal sheet is checked on regular basis?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
882f5afc-a3a6-457d-a6e4-29a46f06aac0	c444670f-c286-49fa-84f4-c017fb483378	6	The labour camp is kept clean and in hygienic condition?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5d93b47c-1474-42a2-845c-fd8149a332c7	c444670f-c286-49fa-84f4-c017fb483378	7	Cleaning of all safety net and ensured that it's tied properly?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
80ef0759-2668-4602-b8de-ac75741dd768	c444670f-c286-49fa-84f4-c017fb483378	8	Prevent contamination of drinking water.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1319bd11-4404-4a9b-94e0-999c1c6192df	c444670f-c286-49fa-84f4-c017fb483378	9	Malaria prevention precaution taken at site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
24c86028-27fe-4f37-8790-c7d96e365609	c444670f-c286-49fa-84f4-c017fb483378	10	Unserviceable/damage helmet, tin, tea cup, drum, removed from site?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
53b791e7-7f60-48d6-9eef-2821fb05cd1b	c444670f-c286-49fa-84f4-c017fb483378	11	Emergency contact numbers of all the personal/ department of local bodies etc. are displayed at important location?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
7f02a6b7-2396-4bb2-9014-b6514d3f7a3c	c444670f-c286-49fa-84f4-c017fb483378	12	Earth position of all electrical boards are checked for its properness?	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
fed7ba7a-7593-4914-8d6a-b5a0665edb47	c444670f-c286-49fa-84f4-c017fb483378	13	All electrical installations open to weather are covered /shed of bricks work should be constructed for the same.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5e1c4b8d-37e3-4793-ba28-94d9392ae843	c444670f-c286-49fa-84f4-c017fb483378	14	All excavated area are is barricaded and proper access made to the area?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
871ac2e0-5e96-4f6c-adf1-a13782ae781a	c444670f-c286-49fa-84f4-c017fb483378	15	All chemical/oil/cement store is shifted under the proper roof or confined room to avoid spillage due to rain?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
69e675c1-57d6-416d-b95d-9dedb9ffd4dd	c444670f-c286-49fa-84f4-c017fb483378	16	Adequate number of pumps for draining out logged water should be arrange and kept ready for use in emergency.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5d58574c-ccb5-459e-9108-46f94d9fd962	c444670f-c286-49fa-84f4-c017fb483378	17	Any opening to the basements area to be closed or covered properly.	yes_no	t	t	2026-07-06 11:21:56.481385+05:30
bdf6c282-2e8b-4973-8e32-c20b745bbb77	c444670f-c286-49fa-84f4-c017fb483378	18	Ramps to be closed such way that rain water should not enter in to the basements area through it.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
6624a869-b59d-4430-a97d-7ca16fe448c4	c444670f-c286-49fa-84f4-c017fb483378	19	STP tanks open to weather are covered before monsoon arrives?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d81bb821-2026-44fe-9744-02a19cca6284	c444670f-c286-49fa-84f4-c017fb483378	20	All duct projecting outside the building structure are covered properly?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5d90f1ab-9e9b-4445-a0d7-889277b44dea	c444670f-c286-49fa-84f4-c017fb483378	21	Storm water drainage checked for blockage & require cleaning? if necessary.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
64499d19-52e7-4bc1-9561-26db1ef5466f	c444670f-c286-49fa-84f4-c017fb483378	22	All roads (nearby site) leading to the site are cleaned and dust free.	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
2ddccab6-dafa-435a-891f-656b992052ee	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	1	Width of working platform is less than 600mm?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
f53d3e0d-0e59-48c0-a1ea-0fa10b573b5a	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	2	Floor of working platform is fixed with closely placed plank to eliminate the risk of tripping?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
1459d4e0-6cd9-479c-8c89-8cf455285073	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	3	Is there a qualified scaffold supervisor around to supervise the erection of the scaffold?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
712c21e0-2664-43b5-adf7-09b7bc38f68c	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	4	For scaffold erected above building entrance or exit, protective canopy such as rackers or frame support are provided for overhead protection?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
99f33c33-b3ce-494b-88e4-3d2255d4dfbe	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	5	Member for construction scaffold are in good condition with sufficient ties and bracings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
57eaf379-22df-428e-8f23-ac02ac143745	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	6	Have any overhead hazards such as power transmission lines, telephone wires, etc., in the vicinity of the scaffold been noted and allowed for?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3c0e4c4c-d314-496d-bc20-8fd888c45752	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	7	Have precautions been taken to allow for any possible future excavations which may endanger the scaffold or access to it?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
3152d569-bd45-4aa9-8196-a792709946e8	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	8	Have any open excavation near to the scaffold which may endanger its stability or access to it, been noted and allowed for?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
8fb07b66-c8ae-4fdc-8bdc-fbc170ec4e69	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	9	Is the ground where the scaffold is to be erected firm and not water-logged?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
175b920b-6790-4282-aacb-179fdd423970	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	10	No waste and loose material shall be on scaffold	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
5270fe90-1789-45bd-aa5c-20f1fd82e948	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	11	Provision of safe access and egress from scaffold	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
a014cd6c-6c8c-4e0f-83f9-ef6b7cbd8122	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	12	Are the Bamboo placed at their correct distances from each other and from the structure they are servicing?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
95794f38-66ab-44ea-bf19-c069d5c9ea6e	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	13	Is bamboo truly horizontal and correctly spaced, particularly at decking-out level?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
59a45165-1090-4d7f-94c2-3b942b669d83	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	14	If over-lapping boards are used, are the over-laps at least 300mm and fillet pieces fitted of adequate cross-section so that the change in level is gradual?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
23218be1-9ba3-4f18-a917-8ce28b7ae285	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	15	Are guardrails fitted and connected to bamboo?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e195c04b-8e88-435a-bcba-09db5b5f999c	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	16	At every floor internal support is giving?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
74d3cacb-ae0a-45a5-967d-8b433b2e3254	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	17	If the scaffold is erected over a public access has a safety net of close-mesh wire or a fan of boards been erected to prevent articles and debris dislodged from the scaffold falling on to the public access?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
1d572164-2e2c-4e9d-be6d-db530792df83	7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	18	Fall arresting system and personal protective equipment is sufficient and in good condition?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a8bab395-7b36-4716-93e5-d00554921fb3	952c07d1-49f6-4911-9219-c7b2bb8b3e57	1	Brake Mechanism & clutch checked for function	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
4d8a4e0c-c40b-4f30-8235-ad0e9eea0a67	952c07d1-49f6-4911-9219-c7b2bb8b3e57	2	No abnormal sound noticed	yes_no	f	t	2026-07-06 11:21:56.481385+05:30
4814a09e-76bc-4b36-9ec1-d06c9d3a1f26	952c07d1-49f6-4911-9219-c7b2bb8b3e57	3	Tower Guarding / Fencing checked for wear,  damage, corrosion, cracking	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
38ae9776-109f-4280-bace-c19c53c5de30	952c07d1-49f6-4911-9219-c7b2bb8b3e57	4	All limit switches are in working condition: Load	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
edda384f-27f3-430d-9d41-61762c2b2d3e	952c07d1-49f6-4911-9219-c7b2bb8b3e57	5	Oil level checked for: Gear box oil	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
ffeb18fc-3fd0-446d-80e8-a060cc67ee12	952c07d1-49f6-4911-9219-c7b2bb8b3e57	6	All U & D Clamps are in condition & tight	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
6ef36afd-0232-4fd5-8c36-756350129b77	952c07d1-49f6-4911-9219-c7b2bb8b3e57	7	Oil leakages not observed in: Hydraulic system	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
d83a03a4-36bd-4bec-88c9-1d61cc546db6	952c07d1-49f6-4911-9219-c7b2bb8b3e57	8	Oil leakages not observed in: Gear box assembly	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
625be389-7555-4c80-913c-fa7958124645	952c07d1-49f6-4911-9219-c7b2bb8b3e57	9	Oil level checked for: Hydraulic oil	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b80c5b5d-438d-48a3-b1db-4b981d12d91a	952c07d1-49f6-4911-9219-c7b2bb8b3e57	10	Lubrication (Oiling/ greasing): Wire rope	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
15315b5d-4043-4775-98f2-6fa447b0d7c5	952c07d1-49f6-4911-9219-c7b2bb8b3e57	11	Lubrication (Oiling/ greasing): Pulleys	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
de89af9f-4e4b-4003-bd41-7ec6902fe87f	952c07d1-49f6-4911-9219-c7b2bb8b3e57	12	Pulley & Pins checked for damage & alignment	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c528980b-fd92-4743-a552-a1c1a724afd5	952c07d1-49f6-4911-9219-c7b2bb8b3e57	13	Smooth to & fro motion of trolley	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
dc92f758-8c81-4ef9-98ea-1e7c31b769e0	952c07d1-49f6-4911-9219-c7b2bb8b3e57	14	Wire Ropes checked for damage & alignment	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
01496121-416b-4938-9b0c-37dd84f0fb2b	952c07d1-49f6-4911-9219-c7b2bb8b3e57	15	All limit switches are in working condition: Swing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
5ef181a3-8181-40fb-8787-1ef836605ea7	952c07d1-49f6-4911-9219-c7b2bb8b3e57	16	All limit switches are in working condition: Travel	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
38491516-8811-424b-9440-c98a38135b6d	952c07d1-49f6-4911-9219-c7b2bb8b3e57	17	Condition of electrical connection & earthing	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
c785a1e0-6168-4486-9781-47f51cf67b7a	952c07d1-49f6-4911-9219-c7b2bb8b3e57	18	Smooth functioning of joysticks	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
0cd527a5-8589-44fb-9cae-ba17f2a12898	a080e0db-432d-43fa-a8f7-5eff69926e10	1	Operating liver is free from defects?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
b75aa831-13fb-46bd-b096-94003ca4df7b	a080e0db-432d-43fa-a8f7-5eff69926e10	2	Rope drum have sufficient space to roll-in full slings?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
37cfdd55-87bb-4424-baad-6d4bef98a5de	a080e0db-432d-43fa-a8f7-5eff69926e10	3	Wire sling is free from damages?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
75d07e3f-7bfb-47b2-8fa1-d0b3bc078da7	a080e0db-432d-43fa-a8f7-5eff69926e10	4	Sling is knotted in proper manner?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
a852334e-2ee7-44fb-8fc0-842535d30e9a	a080e0db-432d-43fa-a8f7-5eff69926e10	5	Safety latch is properly placed in hook?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
67c1b4ef-bab6-4cb1-a6b4-5269217665ba	a080e0db-432d-43fa-a8f7-5eff69926e10	6	Winch is grounded as per IS 3043:1987 ?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
9377aacf-e33e-4c15-8c49-72c4af971363	a080e0db-432d-43fa-a8f7-5eff69926e10	7	Winch machine is properly fixed with hard structure?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
82bcb097-bc68-48e3-ad4a-0efbb55d0d28	a080e0db-432d-43fa-a8f7-5eff69926e10	8	Power cable is free from damages and connection taken through industrial plug?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
e4beb79c-c25f-4979-a935-5033aa417f95	a080e0db-432d-43fa-a8f7-5eff69926e10	9	SWL should be written.	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
22e6f2bc-440c-4e54-a195-c9eb66e2e622	a080e0db-432d-43fa-a8f7-5eff69926e10	10	Rotating part is covered with fixed guard?	yes_no	t	f	2026-07-06 11:21:56.481385+05:30
73c41e97-24ad-4455-8b9b-572475d99604	a080e0db-432d-43fa-a8f7-5eff69926e10	11	Winch is in good, working condition and certified by TPI?	yes_no	f	f	2026-07-06 11:21:56.481385+05:30
\.


--
-- Data for Name: library_stages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.library_stages (id, library_checklist_id, sr_no, name, created_at) FROM stdin;
646eddb7-f0e0-4704-8bc1-316d93224ff1	c8280a4a-43cc-44e2-943b-32454afb6f17	1	Single Stage	2026-07-06 11:21:56.481385+05:30
a7bcbab1-8d49-4595-9e0e-500257b4fe5b	d5f86495-5de6-4a5b-889e-5272c5ecf9ec	1	Single Stage	2026-07-06 11:21:56.481385+05:30
ef42131d-54e8-4f4d-8855-78527112fc80	f15a8c51-9aa0-44af-92db-0cadb3a32555	1	Single Stage	2026-07-06 11:21:56.481385+05:30
4d2718b3-f6cb-4ce6-b91e-637dccc8ff59	5587bb61-5e08-4f82-aaae-a52e50706ace	1	Single Stage	2026-07-06 11:21:56.481385+05:30
9f2ac407-dd0b-48da-aa94-e4d94cc975ee	e1fec4ba-4f5c-410f-b6a1-091a3b60fcb4	1	Single Stage	2026-07-06 11:21:56.481385+05:30
c93e4a9c-2d32-4bce-9003-71c93ff7bbe9	92862c74-8a71-41c0-a9b7-6f4ff221912f	1	Single Stage	2026-07-06 11:21:56.481385+05:30
0cd9c0f2-008c-42b3-b3f8-815cddcf3008	87aea2ae-e23a-4569-8f46-143eea1b1941	1	Single Stage	2026-07-06 11:21:56.481385+05:30
77b7b8f5-6b55-4a91-b448-7d3dc3825955	aeb43c59-0460-4674-b0c2-c64c57633a2b	1	Single Stage	2026-07-06 11:21:56.481385+05:30
763c67ca-8003-45d7-8975-ca0b3d63a1f2	59c830c5-6699-430a-8bff-caf84ed6ae5d	1	Single Stage	2026-07-06 11:21:56.481385+05:30
4880302f-a0af-415f-bdee-05aaf2000922	1f7485c5-7034-43b2-b7a7-e1ad4568c4bc	1	Kitchen Area	2026-07-06 11:21:56.481385+05:30
cf477e15-8e16-4920-b977-34684003db72	1f7485c5-7034-43b2-b7a7-e1ad4568c4bc	2	Toilet Area	2026-07-06 11:21:56.481385+05:30
9c8a5b14-13cf-4e1d-ae7a-9bcce4331dfc	18c698e4-8775-47ec-8bfb-8a2962c8f899	1	Single Stage	2026-07-06 11:21:56.481385+05:30
6bd6b9d3-078d-45a1-a59f-996a905db302	10fab9ac-6fff-497f-81f8-c06179df42a3	1	Post	2026-07-06 11:21:56.481385+05:30
4baf4c4c-e2b3-45f7-a338-18ac3b07c543	742eddf1-504c-4475-a826-bedda20d0e22	1	Single Stage	2026-07-06 11:21:56.481385+05:30
7d89274d-b4fc-448c-99e4-9d5538b93615	98fb718e-42cb-4ba0-8252-c16d8bd179e9	1	Single Stage	2026-07-06 11:21:56.481385+05:30
a853ccf7-15fc-4bdc-9cd9-cfff8cff42d7	45ebd06b-5be5-4892-ab93-a23a367d9304	1	Single Stage	2026-07-06 11:21:56.481385+05:30
1abef4d6-a329-44d7-acd4-bd110b214acc	2ed13e4e-17f7-4466-826e-6c7340777539	1	Single Stage	2026-07-06 11:21:56.481385+05:30
01830c47-566c-4941-8486-09bc594859da	9fcd8ac1-7cba-4687-ae95-2b3bb9afef0c	1	Single Stage	2026-07-06 11:21:56.481385+05:30
3896f7c0-754c-4f98-9480-1a8289ba3351	b3a62112-24fd-4fec-852d-62580d3e28fc	1	Single Stage	2026-07-06 11:21:56.481385+05:30
553fbdb2-0c27-4223-8c9d-d942c7fb82cc	2ecdfb8d-a31f-4814-9377-1083c2bf6f5d	1	Single Stage	2026-07-06 11:21:56.481385+05:30
cb390a82-c157-4d0c-88ef-e1f55819df0d	9e178af2-d2c5-498e-80d3-7f70cbef0e79	1	Single Stage	2026-07-06 11:21:56.481385+05:30
7cfca77d-6fe9-467a-93d4-e55066a143bc	47e00e25-f99d-4d6b-b84c-981d9b09e3e9	1	Single Stage	2026-07-06 11:21:56.481385+05:30
c29821e3-bede-44ab-90dd-ad73cb014326	4c8f81bd-2ab8-46d3-8eef-dd46beff44d4	1	Single Stage	2026-07-06 11:21:56.481385+05:30
2ed0102b-af78-429a-b749-5c5757e58264	6f135421-1121-4205-849b-5ca2ace578de	1	Single Stage	2026-07-06 11:21:56.481385+05:30
24c72128-ab76-4670-97f5-93ea87ea4de5	2b6cc42a-603f-45d3-ba0e-71a24dd0860b	1	Single Stage	2026-07-06 11:21:56.481385+05:30
b32bdc1a-bef2-4cb7-9056-7519979005f4	017d2bf0-040b-4b08-a2d9-3c9b8f6bf534	1	Single Stage	2026-07-06 11:21:56.481385+05:30
64e5b9dc-8403-424e-870a-e9b5f33faf53	3cd1015c-099e-40b4-bbcc-b828eb2d9b6e	1	During	2026-07-06 11:21:56.481385+05:30
c8fe4528-e11e-44f0-9ff1-1f236b7cb886	7793d1af-a33e-459f-af13-a77225295c31	1	Single Stage	2026-07-06 11:21:56.481385+05:30
1938356f-8657-4474-b630-c01a64c1a7c9	3cda3739-7f5b-45b5-bd53-ed8890e4db22	1	Single Stage	2026-07-06 11:21:56.481385+05:30
c92fa4a1-e942-4903-acc2-c1743c40cfa5	e6f3b9cf-7f4d-4d53-8698-da4d88963b2d	1	Single Stage	2026-07-06 11:21:56.481385+05:30
feae58ec-7cd3-4c21-8fd5-9b0c10c20096	16630486-a11b-4859-ad8e-8d4380d0652c	1	Post Stage	2026-07-06 11:21:56.481385+05:30
d8ad2108-b5e1-41dc-ab14-53302493b41b	16630486-a11b-4859-ad8e-8d4380d0652c	2	Pre Stage	2026-07-06 11:21:56.481385+05:30
e1f58988-4e99-48d6-88ab-7d093db9c800	98aef4b2-f67f-48cd-9d3e-4f4ddf84c2c8	1	Post	2026-07-06 11:21:56.481385+05:30
f12d555f-63e3-487d-be86-46a1ab9b659d	42adba39-1405-4e16-a14e-175a063ba999	1	Single Stage	2026-07-06 11:21:56.481385+05:30
d6e07473-b6e5-4b9f-a353-622d66979a70	8e938c9d-b2c9-4e68-80eb-4bb5385a7a6a	1	Pre Stage	2026-07-06 11:21:56.481385+05:30
dd84bc2b-f739-4b5e-b480-69f538246259	8e938c9d-b2c9-4e68-80eb-4bb5385a7a6a	2	Post	2026-07-06 11:21:56.481385+05:30
22d367a0-af6e-40ca-b86d-25400e0dad70	8e938c9d-b2c9-4e68-80eb-4bb5385a7a6a	3	During	2026-07-06 11:21:56.481385+05:30
cd039638-780f-428e-84f4-3905a4ebcea7	828722c5-8a28-4592-a26b-361527e9066e	1	Pre and During Stage	2026-07-06 11:21:56.481385+05:30
26f2bedf-f677-4772-a25f-03bbae21c315	6f2fd049-b04c-4f6c-bf5a-0b76012e4dc9	1	Pre Stage	2026-07-06 11:21:56.481385+05:30
9f31f73d-8c96-40eb-8d84-00c6cfa0c237	6f2fd049-b04c-4f6c-bf5a-0b76012e4dc9	2	During	2026-07-06 11:21:56.481385+05:30
14147d71-f82c-463b-b625-321aa24218e1	6f2fd049-b04c-4f6c-bf5a-0b76012e4dc9	3	Post	2026-07-06 11:21:56.481385+05:30
13870e5c-1427-473e-9b7f-cf4c46014568	a37616d8-9d11-4f9a-b013-3ab1e10bea36	1	During	2026-07-06 11:21:56.481385+05:30
5e83c85d-1cba-41db-9d3d-6fbee268b297	f7a51cfe-033d-476a-b833-a1bebfa2ad25	1	Pre Stage	2026-07-06 11:21:56.481385+05:30
58e274b9-0277-44ba-982b-d0dbeb4b66d3	f7a51cfe-033d-476a-b833-a1bebfa2ad25	2	During	2026-07-06 11:21:56.481385+05:30
f31b2979-9b86-4ccd-948f-66193c5d9bfb	f7a51cfe-033d-476a-b833-a1bebfa2ad25	3	Post	2026-07-06 11:21:56.481385+05:30
791a54e9-e2f4-4240-b750-8daec45739bd	76af30ef-0341-4199-8589-3fb786f06318	1	Single Stage	2026-07-06 11:21:56.481385+05:30
8af01961-1751-4ca3-9a1e-213b16e0ab60	8db6f1d0-7e42-4060-b636-6cd830711eb1	1	During 2nd Coat	2026-07-06 11:21:56.481385+05:30
973bc5f3-6735-48f8-878c-872649192e94	8db6f1d0-7e42-4060-b636-6cd830711eb1	2	Surface Prep	2026-07-06 11:21:56.481385+05:30
73b261f1-6857-4798-8eb6-f80327652110	8db6f1d0-7e42-4060-b636-6cd830711eb1	3	During 1st Coat	2026-07-06 11:21:56.481385+05:30
eed181c3-7a6e-4fa0-9273-30879e57ef96	8db6f1d0-7e42-4060-b636-6cd830711eb1	4	Post	2026-07-06 11:21:56.481385+05:30
ef2378be-cb17-4b72-8db9-ab6a5ca9dff5	f39e003a-48df-4f59-a3e3-68ee12498eca	1	Single Stage	2026-07-06 11:21:56.481385+05:30
f09600b4-e029-455f-8475-467b972d250f	48469534-b36c-4fbd-8feb-b2d6716f048a	1	Single Stage	2026-07-06 11:21:56.481385+05:30
6deccf9d-877b-46c9-a86c-4ab1719bc254	2c4d7812-6bb5-4594-b83b-bef793417d69	1	Single Stage	2026-07-06 11:21:56.481385+05:30
ea17adf4-5fbd-4746-97f8-e7c585e1478d	86588f18-47c3-407f-b2b8-41d8e4f370b5	1	Pre Stage	2026-07-06 11:21:56.481385+05:30
ec4174f5-f2a5-4a98-a7a1-6d77d892af22	86588f18-47c3-407f-b2b8-41d8e4f370b5	2	Post	2026-07-06 11:21:56.481385+05:30
717bfb35-caa8-4fe2-8471-14dcc5a753cc	86588f18-47c3-407f-b2b8-41d8e4f370b5	3	During	2026-07-06 11:21:56.481385+05:30
18bbd26f-c1a9-4394-89aa-6e3baf14f302	1b7574e6-57bb-4c77-ae1b-fe39b02a5289	1	Post	2026-07-06 11:21:56.481385+05:30
6a041e2b-61ff-40ce-ab29-11d330f0f0c2	1b7574e6-57bb-4c77-ae1b-fe39b02a5289	2	During	2026-07-06 11:21:56.481385+05:30
46f5e189-4431-440a-b6d5-996e165a9f91	1b7574e6-57bb-4c77-ae1b-fe39b02a5289	3	Pre Stage	2026-07-06 11:21:56.481385+05:30
f7dd8e05-6d7a-44eb-b545-38ac9200bb02	a12ef426-f6ec-495d-87b0-cd3bb216437e	1	During	2026-07-06 11:21:56.481385+05:30
0bb6033c-2b1a-40c0-ba7e-5cf9cc97fc1d	a12ef426-f6ec-495d-87b0-cd3bb216437e	2	Post	2026-07-06 11:21:56.481385+05:30
25a37899-e02d-4245-83f9-6daad5a10e1f	a12ef426-f6ec-495d-87b0-cd3bb216437e	3	Pre	2026-07-06 11:21:56.481385+05:30
364ab464-9b59-4beb-bbe4-0fb8a874eaf1	666e42d3-7efe-4cf3-82c4-4eabec78ca25	1	Single Stage	2026-07-06 11:21:56.481385+05:30
ef10d18e-61ad-40f3-8cd8-59c778eff614	42271156-30f4-45ae-b0eb-7b20f1c2242b	1	Single Stage	2026-07-06 11:21:56.481385+05:30
2aab857c-0358-47a4-8194-8f1c86cd00d4	792a0bde-2d5d-485f-8283-00d963dcbe98	1	Post Stage	2026-07-06 11:21:56.481385+05:30
80597c05-7a19-42c4-8224-4eb2d8d7f601	72cd4b98-357f-45ee-9b39-9655b877bf88	1	Post	2026-07-06 11:21:56.481385+05:30
38d90a1c-a0a5-4ac4-aeec-41d84ca9d5e6	c6ebe001-0495-45dd-b845-2cb0e78cbd49	1	Pre Stage	2026-07-06 11:21:56.481385+05:30
26fded38-319e-488d-81ee-765edb9458eb	b276e9d9-2e70-4a5c-836e-c0fb21cd20ff	1	Pre	2026-07-06 11:21:56.481385+05:30
154bd2e7-f9b8-4a37-8b03-8d2ba79ef2d9	1533149d-f841-4b28-afee-e196c2a25ef3	1	Post Concrete	2026-07-06 11:21:56.481385+05:30
e35fb518-2d5b-408a-8d59-6684073bccbd	1533149d-f841-4b28-afee-e196c2a25ef3	2	Pre Concrete	2026-07-06 11:21:56.481385+05:30
7f16c8c0-01c8-43ed-90fe-2e8b6a27223c	1329fd9c-fee7-402a-a8e8-74e9df97b8a2	1	During Stage	2026-07-06 11:21:56.481385+05:30
474a36dd-e493-4a48-a94a-f464fa73b721	1329fd9c-fee7-402a-a8e8-74e9df97b8a2	2	Pre Stage	2026-07-06 11:21:56.481385+05:30
6a329d14-e6c8-4f29-abbd-d78ea7ade328	0ac981a1-d7c1-4a20-95b7-1d44b415a5f6	1	Single Stage	2026-07-06 11:21:56.481385+05:30
b2bbee98-a9ba-46e5-80d5-c4336de5fa7c	7a8322bd-094e-46dc-b403-b96d78efdb5c	1	Pre Stage	2026-07-06 11:21:56.481385+05:30
c376fe59-d38e-4c98-b42a-77748f13eefb	7a8322bd-094e-46dc-b403-b96d78efdb5c	2	Post	2026-07-06 11:21:56.481385+05:30
5b3193b1-396b-4aae-ac09-d275c133575d	7a8322bd-094e-46dc-b403-b96d78efdb5c	3	During	2026-07-06 11:21:56.481385+05:30
60e0678f-ddf8-45e7-a207-3b9fc9d0695a	a4905f55-9bfd-4141-b7c8-21f770465327	1	Post	2026-07-06 11:21:56.481385+05:30
bad50300-ece0-444d-9439-66b781ed1e23	a4905f55-9bfd-4141-b7c8-21f770465327	2	Brickbat	2026-07-06 11:21:56.481385+05:30
eda771f6-bb6a-43e5-be25-3b13c68457b3	a4905f55-9bfd-4141-b7c8-21f770465327	3	Basecoat	2026-07-06 11:21:56.481385+05:30
e103f4ba-82f4-406e-ad13-d557da4e0538	a4905f55-9bfd-4141-b7c8-21f770465327	4	Chemical Coat	2026-07-06 11:21:56.481385+05:30
5f182586-39d5-49c3-8a76-2250f003e861	a4905f55-9bfd-4141-b7c8-21f770465327	5	Surface Prep	2026-07-06 11:21:56.481385+05:30
cb12a13f-dd76-46b2-82b4-03320c39d3cc	a4905f55-9bfd-4141-b7c8-21f770465327	6	Finishing	2026-07-06 11:21:56.481385+05:30
86f08d5b-ee02-4b44-a082-513128211755	c745418a-e322-42b6-8233-6088a10e2d6f	1	Single Stage	2026-07-06 11:21:56.481385+05:30
bd12dac1-463d-4a1c-b961-4974b7a6b264	a70dc7bb-c12e-40f9-8cda-18dc9b5531d1	1	Single Stage	2026-07-06 11:21:56.481385+05:30
d92af795-8645-47df-b8a1-d267ab31063e	5d523088-88e0-4728-8ac7-ebe8092c2ee1	1	Single Stage	2026-07-06 11:21:56.481385+05:30
b89741db-03cb-4a34-9a6b-787485aa1b20	e930bcd9-c856-4ccd-a59c-045e9d6c37c2	1	Single Stage	2026-07-06 11:21:56.481385+05:30
0d3a63b2-5be5-4260-b61f-69c2ecd100da	10fab9ac-6fff-497f-81f8-c06179df42a3	2	Preparation	2026-07-06 11:21:56.481385+05:30
00202a1a-ee98-481e-b54f-4565ec9dda61	10fab9ac-6fff-497f-81f8-c06179df42a3	3	During	2026-07-06 11:21:56.481385+05:30
da822b15-66e7-441f-bb4d-6f009249d2a4	3c2df3be-cccf-4dc5-9e2b-165a736d1277	1	Single Stage	2026-07-06 11:21:56.481385+05:30
4bf1ed86-6171-4463-8683-e78469039eb2	caa18b3e-692f-41c6-85e9-19e5e0122967	1	Single Stage	2026-07-06 11:21:56.481385+05:30
6a2e6c08-4f89-4751-99a2-b650e978ccd0	9a5d2516-3325-42af-8064-b27064a26400	1	Single Stage	2026-07-06 11:21:56.481385+05:30
0b3b6c49-0f3f-42db-b67a-b4ec5e557c73	082344f2-4591-41c0-96e0-7ab29f518230	1	Single Stage	2026-07-06 11:21:56.481385+05:30
6ce6d447-e42c-4b94-999d-7144c252a66a	c7647262-73f3-4057-aaee-42b92b29fa74	1	Single Stage	2026-07-06 11:21:56.481385+05:30
01092560-1d18-4d95-8450-0261c57f4f04	8b9c0382-3c2e-4dba-ac6b-b2306f619cd5	1	Single Stage	2026-07-06 11:21:56.481385+05:30
32acb3eb-4932-450b-89fb-baeab137006e	d74ffbc6-a781-46b9-a4c1-1f8939ca702b	1	Single Stage	2026-07-06 11:21:56.481385+05:30
a79ca340-7d53-4bf3-8b4e-0812b78658ea	e2decbcf-d08a-4507-a289-403eb409af41	1	Single Stage	2026-07-06 11:21:56.481385+05:30
227f532e-bf0a-4898-9edb-3b58340f31ff	bc9b944a-e878-42ea-96e6-c6df89e7f95c	1	Single Stage	2026-07-06 11:21:56.481385+05:30
d0b93775-c41b-41b3-b7c8-3ed15a4407e4	c1bd6056-bc68-42ac-a0aa-3b4808ce6f5b	1	Single Stage	2026-07-06 11:21:56.481385+05:30
c444670f-c286-49fa-84f4-c017fb483378	27489418-c13c-441f-ae0f-aa6777a0390f	1	Single Stage	2026-07-06 11:21:56.481385+05:30
7a2b16a3-7b0c-4ba3-9148-5461d7e561ba	89fd3cf4-f125-46e0-adca-4a5a4e7e47f1	1	Single Stage	2026-07-06 11:21:56.481385+05:30
952c07d1-49f6-4911-9219-c7b2bb8b3e57	033dbd87-7f76-48aa-bc8b-75846087289a	1	Single Stage	2026-07-06 11:21:56.481385+05:30
a080e0db-432d-43fa-a8f7-5eff69926e10	631bd041-a390-4f78-9a2e-09648c45a879	1	Single Stage	2026-07-06 11:21:56.481385+05:30
\.


--
-- Data for Name: org_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.org_members (id, user_id, organization_id, role, status, created_at) FROM stdin;
3008cae6-782b-49c2-b516-74beb340d154	b7da0036-d176-43f1-96da-694743dc435f	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	admin	active	2026-06-24 15:27:02.132599+05:30
d6215bd9-cf6b-4c2c-9201-af27d0fb0de9	b7da0036-d176-43f1-96da-694743dc435f	26cfa4bf-6230-4f4e-9952-023365b566eb	admin	active	2026-06-24 15:27:02.142004+05:30
6ee3dc86-a5c4-44a7-b4c5-83a13e8fc3f3	d0803f60-820a-4586-abea-edd1c4f5340c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	member	active	2026-07-07 11:40:21.369945+05:30
\.


--
-- Data for Name: organizations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.organizations (id, name, user_limit, licensing, expiry_date, logo_url, console_uses, created_at) FROM stdin;
9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	City Hospital	50	Enterprise	2026-12-31		12	2026-06-19 15:43:11.724024+05:30
759c6272-0e4c-42b8-8895-34d1299c0640	Green Ross Infrastructure	30	Professional	2026-06-30		8	2026-06-19 15:43:11.724024+05:30
033cd246-486e-48d4-aa63-1301d7f3e3e6	Lakeside Construction	20	Starter	2026-09-15		5	2026-06-19 15:43:11.724024+05:30
b06b1858-3131-4904-b098-e4bdfd1aa5bb	TechBuild Systems	100	Enterprise	2027-06-30		45	2026-06-19 15:43:11.724024+05:30
72cbc322-5594-40e8-aa14-7235080e73b8	SafeConstruct Ltd	60	Professional	2026-11-15		28	2026-06-19 15:43:11.724024+05:30
8943b028-79f9-4f0e-9c65-6c7a20ed1d07	AAAA	10	Starter	2025-12-21	abcdef.com	0	2026-06-19 15:54:43.14909+05:30
26cfa4bf-6230-4f4e-9952-023365b566eb	Green Build Corp	30	Professional	2026-06-30		8	2026-06-24 15:27:02.126096+05:30
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.projects (id, organization_id, name, nomenclature, instruction, profile, image_url, status, created_at) FROM stdin;
af4ea901-0707-4bba-b7ae-998e5db68766	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Block-A Foundation	BLK-A-FND-001	Inspect all RCC work per IS:456	Civil structural	https://images.pexels.com/photos/1216589/pexels-photo-1216589.jpeg?auto=compress&w=800	active	2026-06-19 15:43:11.730724+05:30
1aa76c85-fa87-4600-91d0-b883d499a4ac	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	MEP Installation Ph1	MEP-PH1-002	Verify electrical & plumbing routes	MEP services	https://images.pexels.com/photos/3862379/pexels-photo-3862379.jpeg?auto=compress&w=800	active	2026-06-19 15:43:11.730724+05:30
d94808bd-0c11-4a99-9ea3-4d00d5d1d366	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Facade Cladding QC	FAC-CLD-003	Check joint tolerances & waterproofing	Architectural finish	https://images.pexels.com/photos/323705/pexels-photo-323705.jpeg?auto=compress&w=800	completed	2026-06-19 15:43:11.730724+05:30
f5060fd9-1226-436f-9b26-8ea27e598890	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Rooftop Waterproofing	RTF-WP-004	Flood test all terrace zones	Waterproofing specialist	https://images.pexels.com/photos/2219024/pexels-photo-2219024.jpeg?auto=compress&w=800	active	2026-06-19 15:43:11.730724+05:30
af869344-cdb0-4fb9-8042-ff85222e6fe2	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	HVAC Commissioning	HVAC-COM-005	Balance airflow per design specs	HVAC engineer	https://images.pexels.com/photos/442150/pexels-photo-442150.jpeg?auto=compress&w=800	on_hold	2026-06-19 15:43:11.730724+05:30
\.


--
-- Data for Name: super_admins; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.super_admins (id, organization_id, name, email, mobile_no, roles, created_at) FROM stdin;
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.teams (id, organization_id, name, type, team_lead_name, spoc_name, created_at) FROM stdin;
45e203a3-c4d6-4551-80d0-76e591fcb3e4	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	QC Team Alpha	inspection	Rajesh Kumar	Priya Singh	2026-06-19 15:43:11.727476+05:30
d3676778-ba7b-4888-8954-98a5af4712a8	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Structural Review	audit	Amit Patel	Sunita Verma	2026-06-19 15:43:11.727476+05:30
060975b7-00a0-4948-b4ca-22bc844f178c	9c1299dd-0dbe-4d5e-bca3-cb6d7cf9e27a	Safety Compliance	compliance	Vikram Sharma	Meera Nair	2026-06-19 15:43:11.727476+05:30
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (id, name, email, password_hash, avatar_url, created_at, updated_at) FROM stdin;
b7da0036-d176-43f1-96da-694743dc435f	Admin User	admin@digiqc.com	$2b$12$vnqIrJjUe8rB19oOt1XqI.6vAcJK6WsSJGpGq/qCgYdd82vbuVImi		2026-06-24 15:27:02.115925+05:30	2026-06-24 15:27:02.115925+05:30
d0803f60-820a-4586-abea-edd1c4f5340c	Priya Singh	member@digiqc.com	$2b$12$IDD2e.PISd4hYEoz1HBsPub60bOI7giGN.t3V/XQV60LFpEls0nCe		2026-07-07 11:40:21.35438+05:30	2026-07-07 11:40:21.35438+05:30
\.


--
-- Name: contacts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.contacts_id_seq', 5, true);


--
-- Name: issues_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.issues_id_seq', 4, true);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_project_ref_unique; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.checklists
    ADD CONSTRAINT checklists_project_ref_unique UNIQUE (project_id, reference_number);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages stages_checklist_name_unique; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.checklist_stages
    ADD CONSTRAINT stages_checklist_name_unique UNIQUE (checklist_id, name);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: checklist_stages checklist_stages_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.checklist_stages
    ADD CONSTRAINT checklist_stages_pkey PRIMARY KEY (id);


--
-- Name: checklists checklists_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.checklists
    ADD CONSTRAINT checklists_pkey PRIMARY KEY (id);


--
-- Name: checkpoints checkpoints_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.checkpoints
    ADD CONSTRAINT checkpoints_pkey PRIMARY KEY (id);


--
-- Name: eqcs eqcs_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.eqcs
    ADD CONSTRAINT eqcs_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: members members_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.members
    ADD CONSTRAINT members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_project_id_user_id_key; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_members
    ADD CONSTRAINT project_members_project_id_user_id_key UNIQUE (project_id, user_id);


--
-- Name: project_nomenclature project_nomenclature_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_nomenclature
    ADD CONSTRAINT project_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: project_targets project_targets_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_targets
    ADD CONSTRAINT project_targets_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_teams
    ADD CONSTRAINT project_teams_pkey PRIMARY KEY (id);


--
-- Name: project_teams project_teams_project_id_team_id_key; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_teams
    ADD CONSTRAINT project_teams_project_id_team_id_key UNIQUE (project_id, team_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: register_entries register_entries_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.register_entries
    ADD CONSTRAINT register_entries_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: contacts contacts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT contacts_pkey PRIMARY KEY (id);


--
-- Name: eqc_items eqc_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eqc_items
    ADD CONSTRAINT eqc_items_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: library_checklists library_checklists_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_checklists
    ADD CONSTRAINT library_checklists_pkey PRIMARY KEY (id);


--
-- Name: library_checklists library_checklists_reference_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_checklists
    ADD CONSTRAINT library_checklists_reference_number_key UNIQUE (reference_number);


--
-- Name: library_checkpoints library_checkpoints_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_checkpoints
    ADD CONSTRAINT library_checkpoints_pkey PRIMARY KEY (id);


--
-- Name: library_stages library_stages_library_checklist_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_stages
    ADD CONSTRAINT library_stages_library_checklist_id_name_key UNIQUE (library_checklist_id, name);


--
-- Name: library_stages library_stages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_stages
    ADD CONSTRAINT library_stages_pkey PRIMARY KEY (id);


--
-- Name: org_members org_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_members
    ADD CONSTRAINT org_members_pkey PRIMARY KEY (id);


--
-- Name: org_members org_members_user_id_organization_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_members
    ADD CONSTRAINT org_members_user_id_organization_id_key UNIQUE (user_id, organization_id);


--
-- Name: organizations organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_pkey PRIMARY KEY (id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: super_admins super_admins_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.super_admins
    ADD CONSTRAINT super_admins_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_aaaa; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_aaaa.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_aaaa; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_aaaa.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_aaaa; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_aaaa.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_aaaa; Owner: -
--

CREATE INDEX project_members_project_idx ON org_aaaa.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_aaaa; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_aaaa.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_aaaa; Owner: -
--

CREATE INDEX register_project_idx ON org_aaaa.register_entries USING btree (project_id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_city_hospital; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_city_hospital.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_city_hospital; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_city_hospital.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_city_hospital; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_city_hospital.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_city_hospital; Owner: -
--

CREATE INDEX project_members_project_idx ON org_city_hospital.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_city_hospital; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_city_hospital.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_city_hospital; Owner: -
--

CREATE INDEX register_project_idx ON org_city_hospital.register_entries USING btree (project_id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_green_build_corp; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_green_build_corp.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_green_build_corp; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_green_build_corp.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_green_build_corp; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_green_build_corp.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_green_build_corp; Owner: -
--

CREATE INDEX project_members_project_idx ON org_green_build_corp.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_green_build_corp; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_green_build_corp.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_green_build_corp; Owner: -
--

CREATE INDEX register_project_idx ON org_green_build_corp.register_entries USING btree (project_id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_green_ross_infrastructure.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_green_ross_infrastructure.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_green_ross_infrastructure.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE INDEX project_members_project_idx ON org_green_ross_infrastructure.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_green_ross_infrastructure.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_green_ross_infrastructure; Owner: -
--

CREATE INDEX register_project_idx ON org_green_ross_infrastructure.register_entries USING btree (project_id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_lakeside_construction; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_lakeside_construction.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_lakeside_construction; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_lakeside_construction.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_lakeside_construction; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_lakeside_construction.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_lakeside_construction; Owner: -
--

CREATE INDEX project_members_project_idx ON org_lakeside_construction.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_lakeside_construction; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_lakeside_construction.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_lakeside_construction; Owner: -
--

CREATE INDEX register_project_idx ON org_lakeside_construction.register_entries USING btree (project_id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_safeconstruct_ltd.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_safeconstruct_ltd.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_safeconstruct_ltd.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE INDEX project_members_project_idx ON org_safeconstruct_ltd.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_safeconstruct_ltd.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_safeconstruct_ltd; Owner: -
--

CREATE INDEX register_project_idx ON org_safeconstruct_ltd.register_entries USING btree (project_id);


--
-- Name: eqcs_project_rfi_idx; Type: INDEX; Schema: org_techbuild_systems; Owner: -
--

CREATE INDEX eqcs_project_rfi_idx ON org_techbuild_systems.eqcs USING btree (project_id) WHERE (rfi_id IS NOT NULL);


--
-- Name: eqcs_project_status_idx; Type: INDEX; Schema: org_techbuild_systems; Owner: -
--

CREATE INDEX eqcs_project_status_idx ON org_techbuild_systems.eqcs USING btree (project_id, status);


--
-- Name: issues_project_status_idx; Type: INDEX; Schema: org_techbuild_systems; Owner: -
--

CREATE INDEX issues_project_status_idx ON org_techbuild_systems.issues USING btree (project_id, status);


--
-- Name: project_members_project_idx; Type: INDEX; Schema: org_techbuild_systems; Owner: -
--

CREATE INDEX project_members_project_idx ON org_techbuild_systems.project_members USING btree (project_id);


--
-- Name: projects_org_unique_code_idx; Type: INDEX; Schema: org_techbuild_systems; Owner: -
--

CREATE UNIQUE INDEX projects_org_unique_code_idx ON org_techbuild_systems.projects USING btree (organization_id, unique_code) WHERE (unique_code IS NOT NULL);


--
-- Name: register_project_idx; Type: INDEX; Schema: org_techbuild_systems; Owner: -
--

CREATE INDEX register_project_idx ON org_techbuild_systems.register_entries USING btree (project_id);


--
-- Name: idx_eqc_items_project; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_eqc_items_project ON public.eqc_items USING btree (project);


--
-- Name: idx_issues_project; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_issues_project ON public.issues USING btree (project);


--
-- Name: idx_issues_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_issues_status ON public.issues USING btree (status);


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_aaaa.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_aaaa; Owner: -
--

ALTER TABLE ONLY org_aaaa.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_aaaa.projects(id) ON DELETE CASCADE;


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_city_hospital.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_city_hospital; Owner: -
--

ALTER TABLE ONLY org_city_hospital.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_city_hospital.projects(id) ON DELETE CASCADE;


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_green_build_corp.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_build_corp; Owner: -
--

ALTER TABLE ONLY org_green_build_corp.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_build_corp.projects(id) ON DELETE CASCADE;


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_green_ross_infrastructure.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_green_ross_infrastructure; Owner: -
--

ALTER TABLE ONLY org_green_ross_infrastructure.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_green_ross_infrastructure.projects(id) ON DELETE CASCADE;


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_lakeside_construction.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_lakeside_construction; Owner: -
--

ALTER TABLE ONLY org_lakeside_construction.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_lakeside_construction.projects(id) ON DELETE CASCADE;


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_safeconstruct_ltd.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_safeconstruct_ltd; Owner: -
--

ALTER TABLE ONLY org_safeconstruct_ltd.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_safeconstruct_ltd.projects(id) ON DELETE CASCADE;


--
-- Name: eqcs eqcs_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.eqcs
    ADD CONSTRAINT eqcs_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: project_members project_members_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_members
    ADD CONSTRAINT project_members_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: project_nomenclature project_nomenclature_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_nomenclature
    ADD CONSTRAINT project_nomenclature_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: project_targets project_targets_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_targets
    ADD CONSTRAINT project_targets_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_teams
    ADD CONSTRAINT project_teams_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: project_teams project_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.project_teams
    ADD CONSTRAINT project_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES org_techbuild_systems.teams(id) ON DELETE CASCADE;


--
-- Name: register_entries register_entries_project_id_fkey; Type: FK CONSTRAINT; Schema: org_techbuild_systems; Owner: -
--

ALTER TABLE ONLY org_techbuild_systems.register_entries
    ADD CONSTRAINT register_entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES org_techbuild_systems.projects(id) ON DELETE CASCADE;


--
-- Name: eqc_items eqc_items_project_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eqc_items
    ADD CONSTRAINT eqc_items_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;


--
-- Name: issues issues_project_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT issues_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;


--
-- Name: library_checkpoints library_checkpoints_library_stage_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_checkpoints
    ADD CONSTRAINT library_checkpoints_library_stage_id_fkey FOREIGN KEY (library_stage_id) REFERENCES public.library_stages(id) ON DELETE CASCADE;


--
-- Name: library_stages library_stages_library_checklist_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.library_stages
    ADD CONSTRAINT library_stages_library_checklist_id_fkey FOREIGN KEY (library_checklist_id) REFERENCES public.library_checklists(id) ON DELETE CASCADE;


--
-- Name: org_members org_members_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_members
    ADD CONSTRAINT org_members_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: org_members org_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_members
    ADD CONSTRAINT org_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: projects projects_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: super_admins super_admins_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.super_admins
    ADD CONSTRAINT super_admins_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: teams teams_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.teams
    ADD CONSTRAINT teams_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--


