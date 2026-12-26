import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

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

    // Enforce explicit AI consent
    const { data: consent } = await userClient
      .from("user_consents")
      .select("ai_coaching_enabled")
      .eq("user_id", user.id)
      .maybeSingle();

    if (!consent?.ai_coaching_enabled) {
      return new Response(
        JSON.stringify({ error: "AI coaching is disabled. Enable it in Privacy Centre to continue." }),
        { status: 403 },
      );
    }

    const { prompt } = await req.json();
    const sanitizedPrompt = String(prompt ?? "").slice(0, 600).replace(/[\r\n]+/g, " ").trim();

    // Fetch real aggregated user data (never invent stats)
    const [{ data: sessions }, { data: usage }] = await Promise.all([
      userClient.from("focus_sessions").select("actual_duration_seconds, status, started_at").order("started_at", { ascending: false }).limit(14),
      userClient.from("app_usage_summaries").select("display_name, category, usage_seconds, blocked_attempts").order("usage_date", { ascending: false }).limit(20),
    ]);

    const completedMinutes = Math.round(
      (sessions ?? []).filter((s) => s.status === "completed").reduce((acc, s) => acc + (s.actual_duration_seconds ?? 0), 0) / 60,
    );
    const abortedCount = (sessions ?? []).filter((s) => s.status === "aborted").length;
    const topDistraction = (usage ?? []).sort((a, b) => (b.usage_seconds ?? 0) - (a.usage_seconds ?? 0))[0];

    const advice = [
      `Based on your recent ${sessions?.length ?? 0} sessions, you logged ${completedMinutes} focused minutes.`,
      abortedCount > 1
        ? `You had ${abortedCount} interrupted sessions recently—consider shortening your block to 25 minutes with a 5-minute breathing break.`
        : "Your session completion consistency is steady.",
      topDistraction
        ? `Your highest-usage app in recent logs is ${topDistraction.display_name} (${Math.round((topDistraction.usage_seconds ?? 0) / 60)} min). Scheduling a Study Mode block before peak distraction hours can help.`
        : "No distraction usage spikes detected in your synced summaries.",
    ];

    if (sanitizedPrompt) {
      advice.push(`Regarding "${sanitizedPrompt}": prioritize one 25-minute Deep Work block first before checking notifications.`);
    }

    return new Response(
      JSON.stringify({ recommendation: advice.join(" "), grounded: true }),
      { headers: { "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), { status: 500 });
  }
});
