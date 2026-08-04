import { Contact, Issue, EqcItem, LocationNode } from '../types';

export const INITIAL_ORGANIZATIONS = [
  "Techsec Global Private Ltd",
  "PCPL Construction",
  "Acme Cyber Defense",
  "Northwind Logistics",
  "BlueShield Healthcare",
  "Pranav Constructions Limited"
];

export const INITIAL_CHECKLISTS = [
  "Safety Audit Checklist",
  "Concrete Strength Inspection",
  "HVAC Operational Verification",
  "Electrical Systems Compliance",
  "Final Finish & Polish Punchlist",
  "Structural Weld Integrity",
  "Execution - Internal Plaster",
  "Arch - Column Starter",
  "Arch - Plumbing Checklist"
];

export const INITIAL_CONTACTS: Contact[] = [
  { id: 1, name: "Deepesh Dhavan", phone: "+91 98201 12345", company: "Pranav Constructions", isPhoneContact: false },
  { id: 2, name: "Pankti Mehta", phone: "+91 98765 43210", company: "Techsec Digital", isPhoneContact: false },
  { id: 3, name: "Amit Sharma", phone: "+91 99100 88776", company: "PCPL Buildtech", isPhoneContact: true },
  { id: 4, name: "Rahul Verma", phone: "+91 98222 33445", company: "BlueShield Infra", isPhoneContact: true },
  { id: 5, name: "Rohan Kulkarni", phone: "+91 97654 11223", company: "Acme Cyber Security", isPhoneContact: false }
];

export const INITIAL_ISSUES: Issue[] = [
  {
    id: 101,
    project: "Training Project",
    locationPath: "TP / Wing - NA / F1 / Flat 101 / Living Room / Lights",
    status: "Raised",
    description: "Electrical fitting wiring exposed near switchboard. Immediate safety inspection required.",
    deadline: "Sun, 12 July 10:11 AM",
    category: "Safety",
    assignee: "Amit Sharma",
    reporter: "Saharsh Sathyanarayanan",
    imageUri: "https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=500&auto=format&fit=crop",
    timestamp: Date.now() - 3600000
  },
  {
    id: 102,
    project: "Training Project",
    locationPath: "TP / Wing - A / F2 / Flat 204 / Bathroom / Tile Alignment",
    status: "To Do",
    description: "Wall tiles showing 3mm grout gap discrepancy along wet wall section.",
    deadline: "Tue, 14 July 02:30 PM",
    category: "Quality",
    assignee: "Pankti Mehta",
    reporter: "Deepesh Dhavan",
    imageUri: "https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=500&auto=format&fit=crop",
    timestamp: Date.now() - 7200000
  },
  {
    id: 103,
    project: "ANKUR",
    locationPath: "ANKUR / Ground Floor Lobby / Main Entry / Column Starter",
    status: "Draft",
    description: "Rebar spacing deviation noticed near column base joint C3.",
    deadline: "Wed, 15 July 05:00 PM",
    category: "Material",
    assignee: "Rahul Verma",
    reporter: "Saharsh Sathyanarayanan",
    imageUri: "https://images.unsplash.com/photo-1504307651254-35680f356dfd?w=500&auto=format&fit=crop",
    timestamp: Date.now() - 10800000
  },
  {
    id: 104,
    project: "Training Project",
    locationPath: "TP / 1st Floor B Wing / Corridor / Plaster Finish",
    status: "Raised",
    description: "Uneven surface curvature on wall panel adjacent to lift shaft.",
    deadline: "Thu, 16 July 11:00 AM",
    category: "Quality",
    assignee: "Amit Sharma",
    reporter: "Pankti Mehta",
    imageUri: null,
    timestamp: Date.now() - 14400000
  }
];

export const INITIAL_EQC_ITEMS: EqcItem[] = [
  {
    id: "1",
    title: "TP / Wing - NA / F1 / F1 - Lobby Area / Lobby",
    checklistName: "Execution - Internal Plaster",
    inspectStage: "Inspect Stage - During (2/3)",
    inspector: "Pankti Mehta",
    dateTime: "18/01/2026 11:43 AM",
    status: "Available",
    project: "Training Project"
  },
  {
    id: "2",
    title: "TP / 1st floor b wing",
    checklistName: "Execution - Internal Plaster",
    inspectStage: "Inspect Stage - During (2/3)",
    inspector: "Pankti Mehta",
    dateTime: "12/11/2025 04:41 PM",
    status: "Available",
    project: "Training Project"
  },
  {
    id: "3",
    title: "TP / First floor",
    checklistName: "Execution - Internal Plaster",
    inspectStage: "Inspect Stage - During (2/3)",
    inspector: "Pankti Mehta",
    dateTime: "08/04/2025 03:38 PM",
    status: "Available",
    project: "Training Project"
  },
  {
    id: "4",
    title: "ANKUR / Ground Floor Lobby",
    checklistName: "Arch - Plumbing Checklist",
    inspectStage: "Inspect Stage - During (2/3)",
    inspector: "Pankti Mehta",
    dateTime: "15/02/2026 09:15 AM",
    status: "Approval",
    project: "ANKUR"
  }
];

export const LOCATION_HIERARCHY: LocationNode = {
  id: "TP",
  name: "TP (Training Project)",
  children: [
    {
      id: "Wing - NA",
      name: "Wing - NA",
      children: [
        {
          id: "F1",
          name: "Floor 1 (F1)",
          children: [
            {
              id: "Flat 101",
              name: "Flat 101",
              children: [
                { id: "Living Room", name: "Living Room" },
                { id: "Bedroom 1", name: "Bedroom 1" },
                { id: "Kitchen", name: "Kitchen" },
                { id: "Bathroom", name: "Bathroom" }
              ]
            },
            {
              id: "Flat 102",
              name: "Flat 102",
              children: [
                { id: "Living Room", name: "Living Room" },
                { id: "Kitchen", name: "Kitchen" }
              ]
            },
            { id: "F1 - Lobby Area", name: "F1 - Lobby Area" }
          ]
        },
        {
          id: "F2",
          name: "Floor 2 (F2)",
          children: [
            { id: "Flat 201", name: "Flat 201" },
            { id: "Flat 202", name: "Flat 202" }
          ]
        }
      ]
    },
    {
      id: "Wing - A",
      name: "Wing - A",
      children: [
        { id: "Ground Floor", name: "Ground Floor" },
        { id: "1st Floor", name: "1st Floor" }
      ]
    }
  ]
};

export const DEV_HUB_SNIPPETS = {
  appRouter: `// 1. Create app/api/login/route.ts
import { NextResponse } from 'next/server';
import { Pool } from 'pg';
import bcrypt from 'bcrypt';

const pool = new Pool({
  connectionString: process.env.DATABASE_URL
});

export async function POST(request: Request) {
  try {
    const { username, password, organization } = await request.json();
    
    // Find organisation by name or slug
    const orgRes = await pool.query(
      'SELECT * FROM organisations WHERE org_name = $1 OR slug = $2', 
      [organization, organization]
    );
    if (orgRes.rows.length === 0) {
      return NextResponse.json({ success: false, message: 'Organisation not found' });
    }
    const org = orgRes.rows[0];

    // Check central users table
    const userRes = await pool.query('SELECT * FROM users WHERE username = $1', [username]);
    if (userRes.rows.length > 0) {
      const user = userRes.rows[0];
      const match = await bcrypt.compare(password, user.password);
      const isPlaintextMatch = password === user.password;
      
      if ((match || isPlaintextMatch) && user.org_ids.includes(org.id)) {
        return NextResponse.json({
          success: true,
          message: 'Authentication successful',
          username: user.username,
          organization: org.org_name
        });
      }
    }

    return NextResponse.json({ success: false, message: 'Invalid credentials or unauthorized' });
  } catch (err: any) {
    return NextResponse.json({ success: false, message: err.message }, { status: 500 });
  }
}

// 2. Create app/api/checklists/route.ts
export async function GET() {
  try {
    const result = await pool.query('SELECT name, category FROM checklists ORDER BY name ASC');
    return NextResponse.json(result.rows);
  } catch (err: any) {
    return NextResponse.json({ error: err.message }, { status: 500 });
  }
}

// 3. Create app/api/organizations/route.ts
export async function GET() {
  try {
    const result = await pool.query('SELECT org_name AS name, slug AS code FROM organisations ORDER BY org_name ASC');
    return NextResponse.json(result.rows);
  } catch (err: any) {
    return NextResponse.json({ error: err.message }, { status: 500 });
  }
}`,

  pagesRouter: `// 1. Create pages/api/login.ts
import type { NextApiRequest, NextApiResponse } from 'next';
import { Pool } from 'pg';
import bcrypt from 'bcrypt';

const pool = new Pool({
  connectionString: process.env.DATABASE_URL
});

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== 'POST') return res.status(405).json({ message: 'Method Not Allowed' });
  try {
    const { username, password, organization } = req.body;
    const orgRes = await pool.query('SELECT * FROM organisations WHERE org_name = $1 OR slug = $2', [organization, organization]);
    if (orgRes.rows.length === 0) return res.status(200).json({ success: false, message: 'Organisation not found' });
    const org = orgRes.rows[0];

    const userRes = await pool.query('SELECT * FROM users WHERE username = $1', [username]);
    if (userRes.rows.length > 0) {
      const user = userRes.rows[0];
      if ((await bcrypt.compare(password, user.password) || password === user.password) && user.org_ids.includes(org.id)) {
        return res.status(200).json({ success: true, message: 'Authentication successful', username: user.username, organization: org.org_name });
      }
    }
    res.status(200).json({ success: false, message: 'Invalid credentials' });
  } catch (err: any) {
    res.status(500).json({ success: false, message: err.message });
  }
}`,

  databaseSql: `-- ============================================================
-- PostgreSQL database setup for 'digiqc_new' / 'digiQC'
-- Run: psql -U postgres -d digiqc_new -f setup.sql
-- ============================================================
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Shared public schema tables
CREATE TABLE IF NOT EXISTS public.organizations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  user_limit integer DEFAULT 10,
  licensing text DEFAULT '',
  expiry_date date,
  logo_url text DEFAULT '',
  console_uses integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  email text NOT NULL UNIQUE,
  password_hash text NOT NULL,
  avatar_url text DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.org_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'member' CHECK (role IN ('admin', 'member')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'invited', 'disabled')),
  created_at timestamptz DEFAULT now(),
  UNIQUE(user_id, organization_id)
);

-- Shared checklist library (normalized)
CREATE TABLE IF NOT EXISTS public.library_checklists (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  reference_number text UNIQUE NOT NULL,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.library_stages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  library_checklist_id uuid NOT NULL REFERENCES public.library_checklists(id) ON DELETE CASCADE,
  sr_no integer NOT NULL DEFAULT 1,
  name text NOT NULL,
  created_at timestamptz DEFAULT now(),
  UNIQUE (library_checklist_id, name)
);

CREATE TABLE IF NOT EXISTS public.library_checkpoints (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  library_stage_id uuid NOT NULL REFERENCES public.library_stages(id) ON DELETE CASCADE,
  sr_no integer NOT NULL DEFAULT 1,
  question text NOT NULL,
  input_type text NOT NULL DEFAULT 'yes_no',
  drawing_required boolean DEFAULT false,
  witness_required boolean DEFAULT false,
  created_at timestamptz DEFAULT now()
);

-- Per-org schema provisioning function
CREATE OR REPLACE FUNCTION public.create_org_schema(org_id uuid)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE schema_name text;
BEGIN
  SELECT 'org_' || lower(regexp_replace(name, '[^a-zA-Z0-9]+', '_', 'g'))
    INTO schema_name FROM public.organizations WHERE id = org_id;
  EXECUTE format('CREATE SCHEMA IF NOT EXISTS %I', schema_name);
  -- Creates teams, members, projects, checklists, eqcs, issues, etc.
END;
$$;`,

  envLocal: `# Place these in .env.local at the root of your project
PG_HOST=localhost
PG_PORT=5432
PG_DATABASE=digiqc_new
PG_USER=postgres
PG_PASSWORD=root
DATABASE_URL=postgresql://postgres:root@localhost:5432/digiqc_new`,

  flutterStructure: `FLUTTER_APPLICATION_1/
├── android/
├── ios/
├── windows/
├── pubspec.yaml
├── setup.sql
│
└── lib/
    ├── main.dart                   # Entry point & MaterialApp setup
    ├── constants/
    │   └── app_colors.dart         # Theme colors & styling constants
    ├── models/
    │   ├── user_model.dart         # User data model
    │   └── organization_model.dart # Org data model
    ├── services/
    │   └── api_service.dart        # Next.js / PostgreSQL HTTP service
    ├── screens/
    │   ├── sign_in_screen.dart     # Login & Connection UI
    │   └── dashboard_screen.dart   # CISO Main Dashboard UI
    └── widgets/
        ├── custom_text_field.dart  # Styled input text field
        └── server_config_card.dart # 10.0.2.2 / LAN IP switcher`,

  setupGuide: `1. Save the 'setup.sql' file created at the project root to your computer.

2. Run the database setup script in cmd/PowerShell:
   psql -U postgres -d postgres -f "C:\\setup.sql"

3. Install dependencies in your project:
   npm install pg bcrypt
   npm install --save-dev @types/pg @types/bcrypt

4. Add your database configuration in '.env.local' and run:
   npm run dev

5. To connect this app client to your running backend:
   - LOCAL DEV: Select "Next.js Local API (10.0.2.2:3000)" or "Express API".
   - PHYSICAL / NETWORK DEVICE: Ensure on same Wi-Fi, select "Custom IP Address/Port", input:
     http://YOUR_PC_IP:3000
     and click "Connect & Verify".`
};
