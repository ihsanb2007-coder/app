# Security Architecture — FOCUS HQ

## 1. Security Philosophy
FOCUS HQ does **not** claim to be "100% unhackable" or impossible to bypass at the OS level. On any user-owned Android or iOS device, the device owner ultimately controls OS settings, Safe Mode, and uninstall pathways. Instead, FOCUS HQ implements **defense-in-depth**, **transparent friction**, **server-authoritative validation**, and **privacy-first data isolation**.

## 2. Authentication & Session Management
- **Provider:** Supabase Auth (Email + Password with mandatory email verification, PKCE OAuth, secure password reset).
- **Token Handling:** Short-lived JWT access tokens + rotating refresh tokens stored in platform-encrypted storage (`FlutterSecureStorage` — Android Keystore / iOS Keychain).
- **Biometric App Lock:** Optional local biometric gate (`local_auth`) protecting strict-mode settings, mood journal, and privacy controls.
- **No Embedded Secrets:** Only the public `SUPABASE_URL` and `SUPABASE_ANON_KEY` are supplied via `--dart-define` at build time. The `service_role` key is strictly confined to Supabase Edge Functions.

## 3. Data Isolation & Row Level Security (RLS)
- Every user-owned table in PostgreSQL has `ENABLE ROW LEVEL SECURITY`.
- Standard policy: `auth.uid() = user_id` for `SELECT`, `INSERT`, `UPDATE`, `DELETE`.
- **Multiplayer Focus Rooms:** Group data is scoped by explicit membership in `focus_room_members`. Private device app-usage logs (`app_usage_summaries`, `mood_entries`, `notification_summaries`) are **never** exposed to room members or accountability partners.
- **Server-Side Leaderboard & XP Integrity:** Clients submit signed/timestamped session completion events to an Edge Function (`validate-focus-session`) that checks duration plausibility, overlap, and daily healthy caps before awarding XP or updating `focus_streaks`.

## 4. Encryption & Local Privacy
- **In Transit:** TLS 1.2+ enforced for all Supabase REST, Realtime, Storage, and Edge Function calls.
- **At Rest:** PostgreSQL AES-256 storage encryption + client-side encryption for `mood_entries` private notes before sync (or local-only storage when sync is disabled).
- **On-Device Processing:** Android `AccessibilityService` window inspection and `NotificationListenerService` classification run **100% locally** on-device. Raw accessibility trees and notification body text are never logged or transmitted to backend servers.

## 5. AI Endpoint Protection
- **Explicit Consent Gate:** `user_consents.ai_coaching_enabled` must be `true` before any aggregated usage summary is sent to the `ai-focus-coach` Edge Function.
- **Prompt Injection Defense:** User-supplied text (session notes, planner tasks, chat messages) is strictly separated from system instructions, length-bounded, sanitized, and validated against structured JSON schemas.
- **Rate Limiting:** Per-user sliding-window rate limits enforced in Edge Functions.

## 6. Account Deletion & Data Export
- **Export:** `export-user-data` Edge Function compiles all user tables into a downloadable JSON archive.
- **Deletion:** `delete-user-account` Edge Function verifies the user's JWT, deletes storage objects, cascades/purges all PostgreSQL rows, and removes the `auth.users` record.
