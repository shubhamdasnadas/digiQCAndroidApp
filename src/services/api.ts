/**
 * Centralized API service layer for DigiQC.
 * All database interactions go through this module.
 */

const BASE_URL = '';

// ─── Types matching database responses ───────────────────────

export interface ApiOrganization {
  id: string;
  name: string;
  code: string;
  logo_url: string;
}

export interface ApiChecklist {
  id: string;
  name: string;
  reference_number: string;
  category: string;
}

export interface ApiStage {
  id: string;
  sr_no: number;
  name: string;
  witness_required: boolean;
  drawing_required: boolean;
  checkpoints?: ApiCheckpoint[];
}

export interface ApiCheckpoint {
  id: string;
  sr_no: number;
  question: string;
  input_type: string;
  drawing_required: boolean;
  witness_required: boolean;
  photo_required?: boolean;
  remark_required?: boolean;
}

export interface ApiProject {
  id: string;
  organization_id: string;
  name: string;
  nomenclature: string;
  instruction: string;
  profile: string;
  image_url: string;
  status: string;
  client_name: string;
  description: string;
  created_at: string;
}

export interface ApiTeam {
  id: string;
  organization_id: string;
  name: string;
  type: string;
  team_lead_name: string;
  spoc_name: string;
}

export interface ApiMember {
  id: string;
  organization_id: string;
  name: string;
  email: string;
  phone: string;
  access_type: string;
  active: boolean;
  default_role: string;
  teams: string;
}

export interface ApiEQC {
  id: string;
  project_id: string;
  project_name: string;
  location: string;
  status: string;
  stage_index: number;
  total_stages: number;
  stage_result: string;
  notes: string;
  created_at: string;
}

export interface ApiIssue {
  id: string;
  project_id: string;
  project_name: string;
  title: string;
  description: string;
  severity: string;
  status: string;
  due_date: string;
  created_at: string;
}

export interface ApiProjectChecklist {
  id: string;
  project_id: string;
  name: string;
  reference_number: string;
  uom: string;
  status: string;
  created_at: string;
}

export interface LoginResponse {
  success: boolean;
  message: string;
  username: string;
  email: string;
  organization: string;
  role: string;
}

// ─── Auth & Organizations ────────────────────────────────────

export const apiFetchOrganizations = async (): Promise<ApiOrganization[]> => {
  const res = await fetch(`${BASE_URL}/api/organizations`);
  if (!res.ok) throw new Error(`Failed to fetch organizations: ${res.status}`);
  return res.json();
};

export const apiFetchChecklists = async (): Promise<ApiChecklist[]> => {
  const res = await fetch(`${BASE_URL}/api/checklists`);
  if (!res.ok) throw new Error(`Failed to fetch checklists: ${res.status}`);
  return res.json();
};

export const apiFetchChecklistStages = async (checklistId: string): Promise<ApiStage[]> => {
  const res = await fetch(`${BASE_URL}/api/checklists/${checklistId}/stages`);
  if (!res.ok) throw new Error(`Failed to fetch checklist stages: ${res.status}`);
  return res.json();
};

export const apiLogin = async (
  username: string,
  password: string,
  organization: string
): Promise<LoginResponse> => {
  const res = await fetch(`${BASE_URL}/api/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username, password, organization }),
  });
  if (!res.ok) throw new Error(`Login failed: ${res.status}`);
  return res.json();
};

// ─── Per-Org Data ────────────────────────────────────────────

export const apiFetchProjects = async (organization: string): Promise<ApiProject[]> => {
  const res = await fetch(`${BASE_URL}/api/projects?organization=${encodeURIComponent(organization)}`);
  if (!res.ok) throw new Error(`Failed to fetch projects: ${res.status}`);
  return res.json();
};

export const apiFetchTeams = async (organization: string): Promise<ApiTeam[]> => {
  const res = await fetch(`${BASE_URL}/api/teams?organization=${encodeURIComponent(organization)}`);
  if (!res.ok) throw new Error(`Failed to fetch teams: ${res.status}`);
  return res.json();
};

export const apiFetchMembers = async (organization: string): Promise<ApiMember[]> => {
  const res = await fetch(`${BASE_URL}/api/members?organization=${encodeURIComponent(organization)}`);
  if (!res.ok) throw new Error(`Failed to fetch members: ${res.status}`);
  return res.json();
};

export const apiFetchEqcs = async (organization: string): Promise<ApiEQC[]> => {
  const res = await fetch(`${BASE_URL}/api/eqcs?organization=${encodeURIComponent(organization)}`);
  if (!res.ok) throw new Error(`Failed to fetch EQCs: ${res.status}`);
  return res.json();
};

export const apiFetchIssues = async (organization: string): Promise<ApiIssue[]> => {
  const res = await fetch(`${BASE_URL}/api/issues?organization=${encodeURIComponent(organization)}`);
  if (!res.ok) throw new Error(`Failed to fetch issues: ${res.status}`);
  return res.json();
};

export const apiFetchProjectChecklists = async (
  organization: string,
  projectId?: string
): Promise<ApiProjectChecklist[]> => {
  const params = new URLSearchParams({ organization });
  if (projectId) params.set('project_id', projectId);
  const res = await fetch(`${BASE_URL}/api/project-checklists?${params.toString()}`);
  if (!res.ok) throw new Error(`Failed to fetch project checklists: ${res.status}`);
  return res.json();
};

export const apiFetchProjectChecklistStages = async (
  organization: string,
  checklistId: string
): Promise<ApiStage[]> => {
  const res = await fetch(
    `${BASE_URL}/api/project-checklists/${checklistId}/stages?organization=${encodeURIComponent(organization)}`
  );
  if (!res.ok) throw new Error(`Failed to fetch project checklist stages: ${res.status}`);
  return res.json();
};

// ─── Mutations ───────────────────────────────────────────────

export const apiCreateIssue = async (organization: string, issue: {
  project_id: string;
  title: string;
  description: string;
  severity: string;
  status: string;
  due_date?: string;
}): Promise<ApiIssue> => {
  const res = await fetch(`${BASE_URL}/api/issues?organization=${encodeURIComponent(organization)}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(issue),
  });
  if (!res.ok) throw new Error(`Failed to create issue: ${res.status}`);
  return res.json();
};

export const apiUpdateIssueStatus = async (
  organization: string,
  issueId: string,
  status: string
): Promise<ApiIssue> => {
  const res = await fetch(
    `${BASE_URL}/api/issues/${issueId}?organization=${encodeURIComponent(organization)}`,
    {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ status }),
    }
  );
  if (!res.ok) throw new Error(`Failed to update issue status: ${res.status}`);
  return res.json();
};

export const apiDeleteIssue = async (organization: string, issueId: string): Promise<void> => {
  const res = await fetch(
    `${BASE_URL}/api/issues/${issueId}?organization=${encodeURIComponent(organization)}`,
    { method: 'DELETE' }
  );
  if (!res.ok) throw new Error(`Failed to delete issue: ${res.status}`);
};

export const apiCreateEQC = async (organization: string, eqc: {
  project_id: string;
  location: string;
  status: string;
  notes?: string;
}): Promise<ApiEQC> => {
  const res = await fetch(`${BASE_URL}/api/eqcs?organization=${encodeURIComponent(organization)}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(eqc),
  });
  if (!res.ok) throw new Error(`Failed to create EQC: ${res.status}`);
  return res.json();
};

export const apiCreateMember = async (organization: string, member: {
  name: string;
  email?: string;
  phone?: string;
  access_type?: string;
  default_role?: string;
  teams?: string;
}): Promise<ApiMember> => {
  const res = await fetch(`${BASE_URL}/api/members?organization=${encodeURIComponent(organization)}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(member),
  });
  if (!res.ok) throw new Error(`Failed to create member: ${res.status}`);
  return res.json();
};