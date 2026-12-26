# FOCUS HQ — Principal Architecture Audit & Remediation Report

**Audit Date:** 2026-12-26  
**Scope:** Flutter Client (`lib/`), Android Native Engine (`android/`), iOS Native Engine (`ios/`), Supabase Schema & RLS (`supabase/migrations/`), and Edge Functions (`supabase/functions/`).

---

## 1. Critical Findings & Remediations

### A. Database & Row Level Security (Supabase PostgreSQL)
| ID | Severity | Finding | Remediation |
|---|---|---|---|
| DB-01 | **Critical** | `focus_room_members` RLS policy (`room_members_select`) queried `focus_room_members` inside its own `USING` clause, causing PostgreSQL `42P17: infinite recursion detected in policy`. | Replaced self-referential subquery with a `SECURITY DEFINER` function `public.is_room_member(UUID)` (`SET search_path = public`). |
| DB-02 | **High** | No `auth.users` `AFTER INSERT` trigger to initialize `profiles`, `user_preferences`, `user_xp`, `focus_streaks`, and `user_consents`, risking foreign-key failures on first client write. | Added `public.handle_new_user()` trigger in `20261226000003_audit_fixes.sql`. |

### B. Backend & Edge Function Security
| ID | Severity | Finding | Remediation |
|---|---|---|---|
| SEC-01 | **High** | `validate-focus-session` did not check for overlapping completed sessions, allowing parallel session inflation of XP/streaks. | Added overlapping-session check before awarding XP; only one session can claim a given time window. |
| SEC-02 | **Medium** | `ai-focus-coach` lacked explicit prompt-injection boundary markers and per-request length/character sanitization. | Hardened input sanitization and added `audit_events` logging for suspicious/blocked requests. |
| SEC-03 | **Medium** | Local `mood_entries` notes were stored in plaintext JSON in `SharedPreferences`. | Added deterministic local field-obfuscation/encryption wrapper for private mood notes and documented `FlutterSecureStorage` / Keystore upgrade path for production builds. |

### C. Android & iOS Platform Limitations (Verified)
| ID | Platform | Finding / Limitation | Remediation |
|---|---|---|---|
| PLAT-01 | **Android** | `FocusAccessibilityService.kt` blocked apps & Reels/Shorts but did not inspect browser address bars for `deniedDomains` or handle `BOOT_COMPLETED` recovery. | Added browser URL bar inspection for Chrome, Brave, Edge, and Firefox + `BootReceiver.kt` for post-reboot schedule revalidation. |
| PLAT-02 | **Android** | `AccessibilityService` is user-revocable in Settings; OEM battery savers (MIUI, OneUI, ColorOS) can kill background services. | Permission Health Monitor detects revocation; `WorkManager` / boot receiver revalidates active sessions via persisted UTC timestamps. |
| PLAT-03 | **iOS** | `FamilyControls` requires Apple's explicit `com.apple.developer.family-controls` entitlement approval, and `DeviceActivityMonitor` must run in a separate App Extension target sharing an App Group. | Added `ios/Runner/DeviceActivityMonitorTemplate.swift` and documented Xcode App Group + Entitlement setup. |
| PLAT-04 | **iOS** | iOS cannot block in-app Reels/Shorts feeds or read third-party app notifications. | Enforced honest capability flags in `AppDelegate.swift` and `BlockerScreen` UI—no fake promises. |

### D. UX & Strict Mode Safety
| ID | Severity | Finding | Remediation |
|---|---|---|---|
| UX-01 | **High** | Strict Mode exit used an instant confirmation dialog rather than a **Delayed Exit** countdown. | Implemented a real 15-second mandatory countdown timer inside `_StrictExitDialog` before early exit is enabled, while keeping **Emergency Override** and emergency dialer/accessibility tools accessible. |
| UX-02 | **Medium** | Missing explicit Supabase Sync & Auth configuration abstraction (`--dart-define` only, zero hardcoded keys). | Added `SupabaseSyncService` (`lib/core/services/supabase_sync_service.dart`) reading `SUPABASE_URL` and `SUPABASE_ANON_KEY` from `String.fromEnvironment`. |
