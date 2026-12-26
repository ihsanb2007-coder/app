# Threat Model — FOCUS HQ

| Threat ID | Category (STRIDE) | Attack Vector | Impact | Mitigation |
|---|---|---|---|---|
| T-01 | Spoofing / Tampering | Client submits fake 12-hour focus sessions to inflate XP & multiplayer leaderboard | Unfair leaderboard, gamification abuse | Server-side validation in `validate-focus-session` Edge Function: checks `ended_at - started_at`, prevents overlapping sessions, caps daily XP |
| T-02 | Information Disclosure | IDOR / Cross-user query on `mood_entries`, `tasks`, or `app_usage_summaries` | Exposure of private mental health & usage data | Mandatory PostgreSQL RLS (`auth.uid() = user_id`) on all 24 tables; no `service_role` key in mobile client |
| T-03 | Tampering | User changes device system clock or timezone to bypass Strict Mode or extend daily app quotas | Early exit from Strict Mode or quota reset | Compare wall-clock deltas against monotonic elapsed uptime (`SystemClock.elapsedRealtime()` on Android) & server UTC timestamps; log `audit_events` |
| T-04 | Denial of Service / Bypass | User revokes `AccessibilityService` or `UsageStats` permission during Strict Mode | Blocking silently stops working | Permission Health Monitor + `WorkManager` periodic check immediately detects revocation, logs tamper event, and alerts user / notifies accountability partner (if configured) |
| T-05 | Information Disclosure | Accessibility or NotificationListener leaks sensitive screen text / OTPs / messages | Severe privacy breach | Raw screen text and notification bodies are never persisted or transmitted; classification runs in-memory on-device |
| T-06 | Elevation of Privilege / Prompt Injection | Malicious prompt inside AI Coach chat or task title attempts to exfiltrate system prompt or other users' data | AI abuse or data leakage | Edge Function isolates user input, strips control tokens, enforces `auth.uid()` scoping on all DB queries |
| T-07 | Repudiation / Accidental Lockout | Strict Mode locks user out of emergency calls or accessibility tools | Safety risk | Emergency dialer, system Settings (for emergency), and accessibility tools are explicitly allowlisted and never blocked |
