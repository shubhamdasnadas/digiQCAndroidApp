import { Pool } from "pg";

export const pool = new Pool({
  host: process.env.PG_HOST || "localhost",
  port: Number(process.env.PG_PORT) || 5432,
  database: process.env.PG_DATABASE || "digiQC",
  user: process.env.PG_USER || "postgres",
  password: process.env.PG_PASSWORD || undefined,
});
