# Changelog — FOCUS HQ

## [1.0.0-b7] — 2026-12-26
- Added `AGENTS.md`, `CHANGELOG.md`, `docs/architecture/BACKEND_COMPARISON.md`, `docs/architecture/ARCHITECTURE_DECISION_RECORD.md`, `docs/deployment/RELEASE_CHECKLIST.md`, and `docs/testing/TEST_REPORT.md`.
- Added offline-first `SyncQueueService` with idempotent retry & conflict-resolution timestamps.
- Added optional Auth & Onboarding flow (`lib/features/auth/auth_onboarding_screen.dart`) supporting offline-first continuation or Supabase account sign-in.
- Expanded unit/edge-case/security test suite.

## [1.0.0-b6] — 2026-12-26
- Added `BlockOverlayActivity` warning screen + toast notifications for YouTube, Shorts, Instagram, Reels, and daily limit breaches.
- Added real `UsageStatsManager` daily app usage query and `PackageManager` installed-apps sync.

## [1.0.0-b5] — 2026-12-26
- Added live percentage (`0%–100%`) & background notification APK download progress via `EventChannel`.
- Added MCP & External App Integrations Hub, Gamification badges, Mindful Box Breathing, and per-app daily limit dropdowns.

## [1.0.0-b1..b4] — 2026-12-26
- Initial Clean Architecture Flutter app, 24-table Supabase schema + RLS + Edge Functions, Android Kotlin & iOS Swift native bridges, release keystore signing, and CI/CD APK pipeline.
