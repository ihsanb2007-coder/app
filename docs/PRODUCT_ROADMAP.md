# Product Roadmap — FOCUS HQ

## Phase 1: Foundation & Core Wellbeing Engine (Current Delivery)
- **Architecture & Design System:** Clean Architecture Flutter app with Calm Minimalist Material 3 Light/Dark theme, responsive navigation (Home, Focus, Blocker, Analytics, AI Coach, Planner, Profile).
- **Backend & Security:** Normalized 24-table Supabase PostgreSQL schema with Row Level Security (RLS), migrations, and Edge Functions (AI Coach, server-validated leaderboard/rooms, data export/delete).
- **Core Focus & Blocking:**
  - Focus Timer (Pomodoro, Deep Work, Study, Stopwatch, Custom) with deterministic timestamp-based background recovery.
  - 7 Blocking Profiles (Light, Normal, Strict, Deep Work, Study, Digital Detox, Custom), daily/weekly quotas, weekday/weekend schedules.
  - Website Blocker (Allowlist/Denylist, categories, import/export) & Reels/Shorts Blocker (Android Accessibility + iOS honest fallback).
  - Strict Mode with Delayed Exit, Tamper/Timezone-jump detection, and Emergency Access Management.

## Phase 2: Intelligence, Wellbeing & Social Accountability (Current Delivery)
- **AI Focus Coach & Daily Planner:** Opt-in distraction trigger analysis, focus risk detection, weekly summaries, and user-editable AI study/work timetables.
- **Smart Notification Management:** Android `NotificationListenerService` priority triage & quiet periods; iOS honest Focus-session quiet guidance.
- **Mood & Wellbeing:** Encrypted mood/stress/energy check-ins, guided breathing timer, and observational habit correlations.
- **Gamification & Multiplayer:** Healthy XP, streaks, levels, badges, and server-validated Focus Rooms & Accountability Partners.

## Phase 3: Production Hardening & Ecosystem Expansion (Next Milestones)
- **Apple Entitlement & Play Console Review:** Submit `FamilyControls` entitlement request to Apple and Accessibility Service declaration video to Google Play.
- **Real-Device QA:** Physical device battery profiling, OEM background-kill resilience testing (Xiaomi MIUI, Samsung OneUI, Oppo ColorOS), and iOS `DeviceActivityMonitor` memory profiling.
- **Web Admin & Desktop Companion:** Browser extension for Chrome/Firefox/Safari + Supabase-synced web dashboard.
