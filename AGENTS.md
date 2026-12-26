# AGENTS.md — FOCUS HQ Maintenance & Engineering Guide

## 1. Project Overview
**FOCUS HQ** is a cross-platform Digital Wellbeing, Focus & Productivity Ecosystem built with:
- **Mobile & Web UI:** Flutter (Dart 3.14+, Material 3, Calm Minimalist design system in `lib/core/theme/app_theme.dart`)
- **Android Native Engine:** Kotlin (`MainActivity.kt`, `FocusAccessibilityService.kt`, `FocusNotificationService.kt`, `BlockOverlayActivity.kt`, `BootReceiver.kt`)
- **iOS Native Engine:** Swift (`AppDelegate.swift`, `DeviceActivityMonitorTemplate.swift` for `FamilyControls`, `ManagedSettings`, `DeviceActivity`)
- **Backend:** Supabase (PostgreSQL with 24 normalized tables + RLS, Supabase Auth, Edge Functions in `supabase/functions/`)

## 2. Engineering Rules
1. **Inspect before editing:** Always read affected files and `git status` before modifying code.
2. **Preserve existing functionality:** Never replace the working app with a skeleton; make minimal, incremental, verified edits.
3. **Zero hardcoded secrets:** Read `SUPABASE_URL` and `SUPABASE_ANON_KEY` exclusively via `--dart-define` (`String.fromEnvironment`). Never place `service_role` keys in `lib/` or `android/` or `ios/`.
4. **Honest platform parity:** Never fake OS-level blocking with UI-only timers, and never claim iOS supports Android-only capabilities (in-app Reels/Shorts feed inspection, 3rd-party notification reading).
5. **Mandatory verification before commit:**
   ```bash
   dart format lib test
   flutter analyze
   flutter test test/wellbeing_engine_test.dart
   ```
6. **Database migrations:** Add new numbered SQL files under `supabase/migrations/` (`YYYYMMDDHHMMSS_description.sql`). Every user table must have `ENABLE ROW LEVEL SECURITY` and `auth.uid()` isolation.
7. **Release builds:** Pushes to `main` trigger `.github/workflows/build-apk.yml`, which runs tests, signs the release APK using GitHub Actions Secrets (`ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`), and publishes to GitHub Releases.
