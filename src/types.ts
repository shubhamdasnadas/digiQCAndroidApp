export enum LoginMethod {
  PASSWORD = 'PASSWORD',
  OTP = 'OTP'
}

export enum Screen {
  SPLASH = 'SPLASH',
  SIGN_IN = 'SIGN_IN',
  OTP_VERIFY = 'OTP_VERIFY',
  LOGO_ANIMATION = 'LOGO_ANIMATION',
  HOME = 'HOME',
  ADD_LOCATION = 'ADD_LOCATION',
  ADD_TAGS = 'ADD_TAGS',
  ADD_DETAILS = 'ADD_DETAILS',
  ASSIGN_CONTACTS = 'ASSIGN_CONTACTS',
  ISSUE_REVIEW = 'ISSUE_REVIEW',
  ISSUE_SUCCESS = 'ISSUE_SUCCESS',
  EQC_CHECKLIST = 'EQC_CHECKLIST',
  EQC_SELECT_TEAM = 'EQC_SELECT_TEAM',
  EQC_SUCCESS = 'EQC_SUCCESS'
}

export enum BottomNavTab {
  DASHBOARD = 'DASHBOARD',
  INSPECTION = 'INSPECTION',
  INSTRUCTION = 'INSTRUCTION',
  TODO = 'TODO'
}

export enum InstructionStatusTab {
  TO_DO = 'TO_DO',
  RAISED = 'RAISED',
  DRAFT = 'DRAFT'
}

export enum TodoStatusTab {
  TO_BE_APPROVED = 'TO_BE_APPROVED',
  DRAFT = 'DRAFT'
}

export interface Contact {
  id: number;
  name: string;
  phone: string;
  company: string;
  isPhoneContact?: boolean;
}

export interface Issue {
  id: number;
  project: string;
  locationPath: string; // e.g. "TP / Wing - NA / F1 / Flat 101 / Living Room / Lights"
  status: 'To Do' | 'Raised' | 'Draft' | string;
  description: string;
  deadline: string;
  category: 'Quality' | 'Safety' | 'Material' | 'Other' | string;
  assignee: string;
  reporter: string;
  imageUri?: string | null;
  timestamp?: number;
}

export interface IssueCreationState {
  locationPath: string[]; // starts with e.g. ["TP"]
  category: string; // "Quality" | "Safety" | "Material" | "Other"
  description: string;
  deadline: string;
  assignee: string;
  assigneeCompany: string;
  assigneePhone: string;
  reporter: string;
  imageUri?: string | null;
  imageUris: string[];
}

export interface EqcItem {
  id: string;
  title: string;
  checklistName: string;
  inspectStage: string;
  inspector: string;
  dateTime: string;
  status: 'Available' | 'Paused' | 'Approval' | string;
  project: string;
}

export interface ActiveQuestion {
  id: number;
  text: string;
  answer: '' | 'Yes' | 'No' | 'Skip';
  remark: string;
  photosCount: number;
}

export interface LocationNode {
  id: string;
  name: string;
  children?: LocationNode[];
}
