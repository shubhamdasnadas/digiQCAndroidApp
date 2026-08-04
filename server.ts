import express from "express";
import path from "path";
import dotenv from "dotenv";
import { createServer as createViteServer } from "vite";
import { Pool } from "pg";
import bcrypt from "bcrypt";

// Load environment variables from .env.local
dotenv.config({ path: ".env.local" });

// ─────────────────────────────────────────────────────────────
// PostgreSQL connection pool
// Uses DATABASE_URL if present, otherwise falls back to the
// individual PG_HOST / PG_PORT / PG_DATABASE / PG_USER / PG_PASSWORD vars.
// ─────────────────────────────────────────────────────────────
const pool = new Pool(
  process.env.DATABASE_URL
    ? { connectionString: process.env.DATABASE_URL }
    : {
        host: process.env.PG_HOST || "localhost",
        port: Number(process.env.PG_PORT) || 5432,
        database: process.env.PG_DATABASE || "digiqc_new",
        user: process.env.PG_USER || "postgres",
        password: process.env.PG_PASSWORD || "root",
      }
);

// Test the connection once at boot so we surface errors early
pool.query("SELECT 1").then(
  () => console.log("✅ Connected to PostgreSQL database:", process.env.PG_DATABASE || "digiqc_new"),
  (err) => console.error("❌ PostgreSQL connection failed:", err.message)
);

// Helper: derive the per-org schema name (mirrors public.org_schema_name())
function deriveSchemaName(orgName: string): string {
  return "org_" + orgName.toLowerCase().replace(/[^a-z0-9]+/g, "_");
}

async function startServer() {
  const app = express();
  const PORT = Number(process.env.PORT) || 3001;
  const HOST = "0.0.0.0";

  app.use(express.json());

  // ─── Create project checklist (org_<name>.checklists) ───────
  app.post("/api/project-checklists", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    const { project_id, name, reference_number, uom, status } = req.body || {};
    if (!project_id || !name) {
      return res.status(400).json({ error: "project_id and name are required" });
    }
    try {
      const schema = deriveSchemaName(orgName);
      const result = await pool.query(
        `INSERT INTO ${schema}.checklists (project_id, name, reference_number, uom, status)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, project_id, name, reference_number, uom, status, created_at`,
        [project_id, name, reference_number || "", uom || "", status || "draft"]
      );
      res.status(201).json(result.rows[0]);
    } catch (err: any) {
      console.error("POST /api/project-checklists error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Health check ───────────────────────────────────────────
  app.get("/api/health", async (_req, res) => {
    try {
      const r = await pool.query("SELECT now() AS now");
      res.json({ status: "ok", timestamp: new Date().toISOString(), db: r.rows[0].now });
    } catch (err: any) {
      res.status(500).json({ status: "error", message: err.message });
    }
  });

  // ─── Organizations (public.organizations) ───────────────────
  app.get("/api/organizations", async (_req, res) => {
    try {
      const result = await pool.query(
        "SELECT id, name, logo_url FROM public.organizations ORDER BY name ASC"
      );
      const rows = result.rows.map((r) => ({
        id: r.id,
        name: r.name,
        code: r.name.toLowerCase().replace(/[^a-z0-9]+/g, ""),
        logo_url: r.logo_url || "",
      }));
      res.json(rows);
    } catch (err: any) {
      console.error("GET /api/organizations error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Checklists (public.library_checklists) ─────────────────
  app.get("/api/checklists", async (_req, res) => {
    try {
      const result = await pool.query(
        "SELECT id, name, reference_number FROM public.library_checklists ORDER BY name ASC"
      );
      const rows = result.rows.map((r) => ({
        id: r.id,
        name: r.name,
        reference_number: r.reference_number,
        category: "Library",
      }));
      res.json(rows);
    } catch (err: any) {
      console.error("GET /api/checklists error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Library stages + checkpoints for a checklist ───────────
  app.get("/api/checklists/:id/stages", async (req, res) => {
    try {
      const checklistId = req.params.id;
      const stagesRes = await pool.query(
        `SELECT id, sr_no, name, witness_required, drawing_required
         FROM public.library_stages
         WHERE library_checklist_id = $1
         ORDER BY sr_no ASC`,
        [checklistId]
      );

      const stages = [];
      for (const s of stagesRes.rows) {
        const cpRes = await pool.query(
          `SELECT id, sr_no, question, input_type, drawing_required, witness_required
           FROM public.library_checkpoints
           WHERE library_stage_id = $1
           ORDER BY sr_no ASC`,
          [s.id]
        );
        stages.push({ ...s, checkpoints: cpRes.rows });
      }
      res.json(stages);
    } catch (err: any) {
      console.error("GET /api/checklists/:id/stages error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Login (public.users + public.org_members) ──────────────
  app.post("/api/login", async (req, res) => {
    const { username, password, organization } = req.body || {};
    if (!username) {
      return res.status(400).json({ success: false, message: "Username, email or phone is required" });
    }

    try {
      // Resolve the organization by name (case-insensitive)
      const orgRes = await pool.query(
        "SELECT id, name FROM public.organizations WHERE name ILIKE $1",
        [organization || "%"]
      );
      if (orgRes.rows.length === 0) {
        return res.json({ success: false, message: "Organization not found" });
      }
      const org = orgRes.rows[0];

      // Look up the user by name / email
      const userRes = await pool.query(
        "SELECT id, name, email, password_hash FROM public.users WHERE name ILIKE $1 OR email ILIKE $1",
        [username]
      );
      if (userRes.rows.length === 0) {
        return res.json({ success: false, message: "User not found" });
      }
      const user = userRes.rows[0];

      // Verify membership of the user in the selected organization
      const memberRes = await pool.query(
        "SELECT role, status FROM public.org_members WHERE user_id = $1 AND organization_id = $2",
        [user.id, org.id]
      );
      if (memberRes.rows.length === 0) {
        return res.json({ success: false, message: "User is not a member of this organization" });
      }
      if (memberRes.rows[0].status === "disabled") {
        return res.json({ success: false, message: "User account is disabled" });
      }

      // Verify password (supports bcrypt hash or plaintext fallback)
      const hash = user.password_hash || "";
      const match = await bcrypt.compare(password || "", hash).catch(() => false);
      const plaintextMatch = (password || "") === hash;
      if (!match && !plaintextMatch) {
        return res.json({ success: false, message: "Invalid credentials" });
      }

      return res.json({
        success: true,
        message: `Authentication successful for ${user.name}`,
        username: user.name,
        email: user.email,
        organization: org.name,
        role: memberRes.rows[0].role,
      });
    } catch (err: any) {
      console.error("POST /api/login error:", err.message);
      return res.status(500).json({ success: false, message: err.message });
    }
  });

  // ─── Per-org projects (org_<name>.projects) ─────────────────
  app.get("/api/projects", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const result = await pool.query(
        `SELECT id, name, nomenclature, status, client_name, description, image_url
         FROM ${schema}.projects
         ORDER BY created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      console.error("GET /api/projects error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Per-org teams (org_<name>.teams) ───────────────────────
  app.get("/api/teams", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const result = await pool.query(
        `SELECT id, name, type, team_lead_name, spoc_name
         FROM ${schema}.teams
         ORDER BY created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      console.error("GET /api/teams error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Per-org members (org_<name>.members) ───────────────────
  app.get("/api/members", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const result = await pool.query(
        `SELECT id, name, email, phone, access_type, active, default_role, teams
         FROM ${schema}.members
         ORDER BY created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      console.error("GET /api/members error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Per-org EQCs (org_<name>.eqcs) ─────────────────────────
  app.get("/api/eqcs", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const result = await pool.query(
        `SELECT e.id, e.project_id, p.name AS project_name, e.location, e.status,
                e.stage_index, e.total_stages, e.stage_result, e.notes, e.created_at
         FROM ${schema}.eqcs e
         LEFT JOIN ${schema}.projects p ON p.id = e.project_id
         ORDER BY e.created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      console.error("GET /api/eqcs error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Per-org issues (org_<name>.issues) ─────────────────────
  app.get("/api/issues", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const result = await pool.query(
        `SELECT i.id, i.project_id, p.name AS project_name, i.title, i.description,
                i.severity, i.status, i.due_date, i.created_at
         FROM ${schema}.issues i
         LEFT JOIN ${schema}.projects p ON p.id = i.project_id
         ORDER BY i.created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      console.error("GET /api/issues error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Per-org project checklists (org_<name>.checklists) ─────
  app.get("/api/project-checklists", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    const projectId = req.query.project_id as string | undefined;
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const params: string[] = [];
      let query = `SELECT id, project_id, name, reference_number, uom, status, created_at
                   FROM ${schema}.checklists`;
      if (projectId) {
        params.push(projectId);
        query += ` WHERE project_id = $1`;
      }
      query += ` ORDER BY created_at DESC`;
      const result = await pool.query(query, params);
      res.json(result.rows);
    } catch (err: any) {
      console.error("GET /api/project-checklists error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // ─── Per-org checklist stages + checkpoints ─────────────────
  app.get("/api/project-checklists/:id/stages", async (req, res) => {
    const orgName = (req.query.organization as string) || "";
    const checklistId = req.params.id;
    if (!orgName) return res.status(400).json({ error: "organization query param is required" });
    try {
      const schema = deriveSchemaName(orgName);
      const stagesRes = await pool.query(
        `SELECT id, sr_no, name, witness_required, drawing_required
         FROM ${schema}.checklist_stages
         WHERE checklist_id = $1
         ORDER BY sr_no ASC`,
        [checklistId]
      );

      const stages = [];
      for (const s of stagesRes.rows) {
        const cpRes = await pool.query(
          `SELECT id, sr_no, question, input_type, drawing_required, witness_required,
                  photo_required, remark_required
           FROM ${schema}.checkpoints
           WHERE stage_id = $1
           ORDER BY sr_no ASC`,
          [s.id]
        );
        stages.push({ ...s, checkpoints: cpRes.rows });
      }
      res.json(stages);
    } catch (err: any) {
      console.error("GET /api/project-checklists/:id/stages error:", err.message);
      res.status(500).json({ error: err.message });
    }
  });

  // Vite middleware for development or static build serving in production
  if (process.env.NODE_ENV !== "production") {
    const vite = await createViteServer({
      server: { middlewareMode: true },
      appType: "spa",
    });
    app.use(vite.middlewares);
  } else {
    const distPath = path.join(process.cwd(), "dist");
    app.use(express.static(distPath));
    app.get("*", (_req, res) => {
      res.sendFile(path.join(distPath, "index.html"));
    });
  }

  app.listen(PORT, HOST, () => {
    console.log(`DigiQC Server running on:`);
    console.log(`  Local:   http://localhost:${PORT}`);
    console.log(`  Network: http://192.168.9.64:${PORT}`);
  });
}

startServer();