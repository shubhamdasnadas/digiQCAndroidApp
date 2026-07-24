import express from "express";
import path from "path";
import { createServer as createViteServer } from "vite";

async function startServer() {
  const app = express();
  const PORT = 3000;

  app.use(express.json());

  // API endpoints expected by Valid8 backend
  app.get("/api/health", (req, res) => {
    res.json({ status: "ok", timestamp: new Date().toISOString() });
  });

  app.get("/api/organizations", (req, res) => {
    res.json([
      { name: "Pranav Constructions Limited", code: "pranav" },
      { name: "Techsec Global Private Ltd", code: "techsec" },
      { name: "PCPL Construction", code: "pcpl" },
      { name: "Acme Cyber Defense", code: "acme" },
      { name: "Northwind Logistics", code: "northwind" },
      { name: "BlueShield Healthcare", code: "blueshield" }
    ]);
  });

  app.get("/api/checklists", (req, res) => {
    res.json([
      { name: "Safety Audit Checklist", category: "Safety" },
      { name: "Concrete Strength Inspection", category: "Quality Control" },
      { name: "HVAC Operational Verification", category: "HVAC" },
      { name: "Electrical Systems Compliance", category: "Electrical" },
      { name: "Final Finish & Polish Punchlist", category: "Final Delivery" },
      { name: "Structural Weld Integrity", category: "Structural" },
      { name: "Execution - Internal Plaster", category: "Execution" },
      { name: "Arch - Column Starter", category: "Architectural" },
      { name: "Arch - Plumbing Checklist", category: "Architectural" }
    ]);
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
