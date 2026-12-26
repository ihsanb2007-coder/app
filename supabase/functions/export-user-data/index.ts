import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const EXPORT_TABLES = [
  "profiles",
  "user_preferences",
  "focus_profiles",
  "focus_sessions",
  "focus_schedules",
  "app_restrictions",
  "app_usage_summaries",
  "website_rules",
  "daily_goals",
  "tasks",
  "habits",
  "mood_entries",
  "achievements",
  "user_xp",
  "focus_streaks",
  "user_consents",
];

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405 });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Missing authorization" }), { status: 401 });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: userError } = await userClient.auth.getUser();
    if (userError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401 });
    }

    const exportBundle: Record<string, unknown> = {
      exported_at: new Date().toISOString(),
      user_id: user.id,
      email: user.email,
    };

    for (const table of EXPORT_TABLES) {
      const col = table === "profiles" ? "id" : "user_id";
      const { data } = await userClient.from(table).select("*").eq(col, user.id);
      exportBundle[table] = data ?? [];
    }

    await userClient.from("audit_events").insert({
      user_id: user.id,
      event_type: "data_exported",
      metadata: { table_count: EXPORT_TABLES.length },
    });

    return new Response(JSON.stringify(exportBundle, null, 2), {
      headers: {
        "Content-Type": "application/json",
        "Content-Disposition": `attachment; filename="focushq-export-${user.id}.json"`,
      },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), { status: 500 });
  }
});
