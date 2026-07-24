import "dotenv/config";
import express from "express";
import path from "path";
import { createServer as createViteServer } from "vite";
import { pool } from "./src/server/db";

async function startServer() {
  const app = express();
  const PORT = Number(process.env.PORT) || 3000;

  app.use(express.json());

  // API endpoints backed by the digiQC PostgreSQL database
  app.get("/api/health", async (req, res) => {
    try {
      await pool.query("SELECT 1");
      res.json({ status: "ok", timestamp: new Date().toISOString() });
    } catch (err: any) {
      res.status(500).json({ status: "error", message: err.message });
    }
  });

  app.get("/api/organizations", async (req, res) => {
    try {
      const result = await pool.query(
        "SELECT id, name, licensing, user_limit FROM organizations ORDER BY name ASC"
      );
      res.json(result.rows);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.get("/api/projects", async (req, res) => {
    try {
      const result = await pool.query(
        "SELECT id, organization_id, name, status FROM projects ORDER BY name ASC"
      );
      res.json(result.rows);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.get("/api/checklists", async (req, res) => {
    try {
      const result = await pool.query(
        `SELECT name, reference_number, split_part(name, ' - ', 1) AS category
         FROM library_checklists ORDER BY name ASC`
      );
      res.json(result.rows);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.get("/api/contacts", async (req, res) => {
    try {
      const result = await pool.query(
        `SELECT id, name, phone, company, is_phone_contact AS "isPhoneContact"
         FROM contacts ORDER BY id ASC`
      );
      res.json(result.rows);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.post("/api/contacts", async (req, res) => {
    try {
      const { name, phone, company, isPhoneContact } = req.body || {};
      const result = await pool.query(
        `INSERT INTO contacts (name, phone, company, is_phone_contact)
         VALUES ($1, $2, $3, $4)
         RETURNING id, name, phone, company, is_phone_contact AS "isPhoneContact"`,
        [name, phone, company, !!isPhoneContact]
      );
      res.status(201).json(result.rows[0]);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.get("/api/issues", async (req, res) => {
    try {
      const result = await pool.query(
        `SELECT id, project, location_path AS "locationPath", status, description,
                deadline, category, assignee, reporter, image_uri AS "imageUri",
                (EXTRACT(EPOCH FROM created_at) * 1000)::float8 AS "timestamp"
         FROM issues ORDER BY created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.post("/api/issues", async (req, res) => {
    try {
      const {
        project,
        locationPath,
        status,
        description,
        deadline,
        category,
        assignee,
        reporter,
        imageUri,
      } = req.body || {};
      const result = await pool.query(
        `INSERT INTO issues (project, location_path, status, description, deadline, category, assignee, reporter, image_uri)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         RETURNING id, project, location_path AS "locationPath", status, description,
                   deadline, category, assignee, reporter, image_uri AS "imageUri",
                   (EXTRACT(EPOCH FROM created_at) * 1000)::float8 AS "timestamp"`,
        [project, locationPath, status || "Raised", description, deadline, category, assignee, reporter, imageUri || null]
      );
      res.status(201).json(result.rows[0]);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.patch("/api/issues/:id", async (req, res) => {
    try {
      const { status } = req.body || {};
      const result = await pool.query(
        `UPDATE issues SET status = $1 WHERE id = $2
         RETURNING id, project, location_path AS "locationPath", status, description,
                   deadline, category, assignee, reporter, image_uri AS "imageUri",
                   (EXTRACT(EPOCH FROM created_at) * 1000)::float8 AS "timestamp"`,
        [status, req.params.id]
      );
      if (result.rows.length === 0) return res.status(404).json({ error: "Issue not found" });
      res.json(result.rows[0]);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.delete("/api/issues/:id", async (req, res) => {
    try {
      await pool.query("DELETE FROM issues WHERE id = $1", [req.params.id]);
      res.status(204).end();
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.get("/api/eqc-items", async (req, res) => {
    try {
      const result = await pool.query(
        `SELECT id, project, title, checklist_name AS "checklistName", inspect_stage AS "inspectStage",
                inspector, date_time AS "dateTime", status
         FROM eqc_items ORDER BY created_at DESC`
      );
      res.json(result.rows);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.post("/api/eqc-items", async (req, res) => {
    try {
      const { id, project, title, checklistName, inspectStage, inspector, dateTime, status } = req.body || {};
      const result = await pool.query(
        `INSERT INTO eqc_items (id, project, title, checklist_name, inspect_stage, inspector, date_time, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
         RETURNING id, project, title, checklist_name AS "checklistName", inspect_stage AS "inspectStage",
                   inspector, date_time AS "dateTime", status`,
        [id || String(Date.now()), project, title, checklistName, inspectStage, inspector, dateTime, status || "Available"]
      );
      res.status(201).json(result.rows[0]);
    } catch (err: any) {
      res.status(500).json({ error: err.message });
    }
  });

  app.post("/api/login", (req, res) => {
    const { username, password, organization } = req.body || {};
    if (!username) {
      return res.status(400).json({ success: false, message: "Username, email or phone is required" });
    }

    return res.json({
      success: true,
      message: `Authentication successful for ${username}`,
      username: username,
      organization: organization || "Pranav Constructions Limited"
    });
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
    app.get("*", (req, res) => {
      res.sendFile(path.join(distPath, "index.html"));
    });
  }

  app.listen(PORT, "0.0.0.0", () => {
    console.log(`Valid8 Server running on http://0.0.0.0:${PORT}`);
  });
}

startServer();
