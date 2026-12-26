# Architecture Decision Record (ADR-001): FOCUS HQ Stack

**Status:** Accepted  
**Date:** 2026-12-26

## Context
FOCUS HQ requires a cross-platform mobile UI (Android & iOS), deep OS-level integrations (`UsageStatsManager` / `AccessibilityService` on Android; `FamilyControls` / `ManagedSettings` / `DeviceActivity` on iOS), offline-first reliability, strict privacy isolation, and server-validated multiplayer/AI features.

## Decisions
1. **Mobile UI:** **Flutter (Dart 3.14+, Material 3)** for a single responsive codebase across Android, iOS, and Web companion.
2. **Native Platform Layer:** **Kotlin** (Android) and **Swift** (iOS) invoked via typed `MethodChannel` (`com.focushq.app/wellbeing`) and `EventChannel` (`com.focushq.app/update_progress`) in [native_wellbeing_bridge.dart](file:///home/antigravity/ihsanb2007-coder/app/lib/platform/native_wellbeing_bridge.dart). Platform-specific behaviour is never faked in Dart.
3. **Backend & Database:** **Supabase (PostgreSQL + Auth + RLS + Deno Edge Functions)** per [BACKEND_COMPARISON.md](file:///home/antigravity/ihsanb2007-coder/app/docs/architecture/BACKEND_COMPARISON.md).
4. **Offline-First & Sync:** Local persistence (`SharedPreferences` + deterministic UTC session timestamps) paired with [SyncQueueService](file:///home/antigravity/ihsanb2007-coder/app/lib/core/services/sync_queue_service.dart) for idempotent queued cloud synchronization when online and authenticated.

## Consequences
- Core focus timers, blocking rules, tasks, and mood entries work **100% offline** with zero network dependency.
- Android and iOS capabilities remain cleanly decoupled and honestly surfaced to the user.
