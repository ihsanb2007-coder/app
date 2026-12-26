import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const DAILY_XP_CAP = 600;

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
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user }, error: userError } = await userClient.auth.getUser();
    if (userError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401 });
    }

    const { session_id, actual_duration_seconds } = await req.json();
    if (!session_id || typeof actual_duration_seconds !== "number" || actual_duration_seconds < 60 || actual_duration_seconds > 28800) {
      return new Response(JSON.stringify({ error: "Invalid session parameters" }), { status: 400 });
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: session, error: sessionErr } = await adminClient
      .from("focus_sessions")
      .select("*")
      .eq("id", session_id)
      .eq("user_id", user.id)
      .single();

    if (sessionErr || !session) {
      return new Response(JSON.stringify({ error: "Session not found" }), { status: 404 });
    }
    if (session.status === "completed") {
      return new Response(JSON.stringify({ error: "Session already validated" }), { status: 409 });
    }

    // Plausibility check against wall clock
    const elapsedSeconds = Math.floor((Date.now() - new Date(session.started_at).getTime()) / 1000);
    const verifiedDuration = Math.min(actual_duration_seconds, elapsedSeconds + 30);

    // Prevent parallel-session XP farming (reject if another completed session overlaps)
    const { data: overlapping } = await adminClient
      .from("focus_sessions")
      .select("id")
      .eq("user_id", user.id)
      .eq("status", "completed")
      .neq("id", session_id)
      .gt("ended_at", session.started_at)
      .limit(1);

    if (overlapping && overlapping.length > 0) {
      return new Response(
        JSON.stringify({ error: "Overlapping focus session detected" }),
        { status: 409 },
      );
    }

    // Healthy XP formula: 2 XP per minute + 20% strict bonus, capped to prevent unhealthy overwork
    const baseXp = Math.floor((verifiedDuration / 60) * 2);
    const strictBonus = session.strict_mode ? Math.floor(baseXp * 0.2) : 0;
    const rawXp = Math.min(baseXp + strictBonus, 300);

    const today = new Date().toISOString().slice(0, 10);
    const { data: xpRow } = await adminClient.from("user_xp").select("*").eq("user_id", user.id).maybeSingle();

    const currentDailyXp = xpRow?.daily_xp_reset_date === today ? xpRow.daily_xp_earned : 0;
    const grantedXp = Math.max(0, Math.min(rawXp, DAILY_XP_CAP - currentDailyXp));
    const newTotalXp = (xpRow?.total_xp ?? 0) + grantedXp;
    const newLevel = Math.floor(newTotalXp / 500) + 1;

    await adminClient
      .from("focus_sessions")
      .update({
        status: "completed",
        actual_duration_seconds: verifiedDuration,
        ended_at: new Date().toISOString(),
        xp_awarded: grantedXp,
      })
      .eq("id", session_id);

    await adminClient.from("user_xp").upsert({
      user_id: user.id,
      total_xp: newTotalXp,
      current_level: newLevel,
      daily_xp_earned: currentDailyXp + grantedXp,
      daily_xp_reset_date: today,
    });

    return new Response(
      JSON.stringify({ verified_duration: verifiedDuration, xp_awarded: grantedXp, total_xp: newTotalXp, level: newLevel }),
      { headers: { "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), { status: 500 });
  }
});
