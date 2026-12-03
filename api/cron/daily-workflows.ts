import { createClient } from "@supabase/supabase-js";

export const config = { maxDuration: 60 };

// This function is invoked only by the private Vercel Schedule trigger.
export default async function handler(req: any, res: any) {
  const cronSecret = process.env.CRON_SECRET;
  const authorization = String(req.headers.authorization || "");
  if (!cronSecret || authorization !== `Bearer ${cronSecret}`) {
    console.error("Daily workflow runner rejected a request without the configured cron authorization.");
    return res.status(cronSecret ? 401 : 503).json({
      error: cronSecret ? "Unauthorized." : "Daily workflow runner is not configured.",
    });
  }

  const supabaseUrl = process.env.VITE_SUPABASE_URL || process.env.SUPABASE_URL;
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.SUPABASE_SECRET_KEY;

  if (!supabaseUrl || !serviceRoleKey) {
    console.error("Daily workflow runner is missing server-side Supabase credentials.");
    return res.status(503).json({ error: "Daily workflow runner is not configured." });
  }

  const db = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const { data, error } = await db.rpc("run_autointel_daily_workflows");
    if (error) {
      console.error("Daily workflow runner failed:", error.message);
      return res.status(500).json({ error: "Daily workflow processing failed." });
    }
    return res.status(200).json(data);
  } catch (error) {
    console.error("Daily workflow runner exception:", error);
    return res.status(500).json({ error: "Daily workflow processing failed." });
  }
}
