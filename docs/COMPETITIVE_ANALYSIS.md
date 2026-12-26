# Competitive Analysis — FOCUS HQ

> **Scope & Accuracy Note:** Every competitor capability listed below is grounded in publicly documented product descriptions, official websites, app store listings, and platform API documentation. Unverified claims are excluded, and FOCUS HQ enhancements are explicitly separated from existing competitor features.

## 1. Competitor Landscape

| Product | Primary Focus | Core Platform Strength | Known Limitations & User Pain Points |
|---|---|---|---|
| **Regain** (EpowerX Labs) | Study timer, app & feed blocker, multiplayer study rooms | Android: Accessibility-based Reels/Shorts blocking, YouTube Study Mode, Browser Study Mode, Strict Mode, Focus Groups | iOS app is significantly smaller (cannot block in-app Reels/Shorts due to Apple Screen Time API limits); aggressive Strict Mode can frustrate users in edge cases; lacks AI behaviour/trigger prediction, mood/wellbeing correlation, and adaptive daily planning |
| **Apple Screen Time** | OS-level iOS/macOS parental & personal limits | Deep system integration (`FamilyControls`, `ManagedSettings`, `DeviceActivity`), app & web domain shielding, downtime | Easy for the device owner to bypass ("Ignore Limit"); no Pomodoro/deep-work workflow, no in-app Reels/Shorts filtering, no cross-platform Android sync |
| **Android Digital Wellbeing** | OS-level Android screen time & app timers | Native `UsageStatsManager` accuracy, Focus Mode, Bedtime Mode, notification summary/silencing | Basic app timers only; no strict lock with delayed exit, no YouTube Shorts/Reels-only blocking, no multiplayer or AI coaching |
| **One Sec** | Mindful friction & breathing pause before opening apps | iOS Shortcuts + Screen Time integration, Android Accessibility intervention; scientifically framed delay/breathing prompt | Friction-focused rather than a full study planner, analytics suite, or multiplayer focus ecosystem |
| **Forest** | Gamified Pomodoro timer | Visual tree-growing metaphor, allowlist mode, group planting rooms, Chrome extension | Weak OS-level blocking on its own; minimal screen-time analytics, no Reels/Shorts feed blocking, no AI coach or notification triage |
| **Opal** | Premium iOS/Android focus sessions & Screen Time wrapper | Polished UI, Focus Score, scheduled blocks, "Deep Focus" protection on iOS via FamilyControls | High subscription cost; iOS Screen Time API limits still prevent in-app feed blocking; occasional Screen Time extension sync issues |
| **Freedom** | Cross-platform device & website blocker | Syncs blocks across macOS, Windows, iOS, Android; Locked Mode; ambient sounds | VPN/DNS-based blocking on mobile can conflict with corporate/other VPNs; no AI daily planner or mood/habit correlation |
| **StayFree** | Detailed usage analytics & quota-based limits | Granular per-app/per-category usage stats, in-app Reels/Shorts blocking (Android), cross-device web/extension | Less cohesive focus timer & study-room experience; UI feels utility-heavy rather than calm/minimalist |
| **ScreenZen** | Free/accessible mindful interruption & streak tracker | Highly configurable open delays, daily open counts, streak tracking, iOS & Android support | Steeper configuration UX; lacks AI coaching, unified study planner, and multiplayer accountability rooms |

## 2. Key Market Gaps & FOCUS HQ Opportunities

1. **Honest Cross-Platform Architecture:** Many blockers advertise identical features on Android and iOS, leading to 1-star iOS reviews when Reels-only blocking does not work on iPhone. FOCUS HQ explicitly implements an **Android Capability Engine** (`UsageStatsManager`, `AccessibilityService`, `NotificationListenerService`, `WorkManager`) and an **iOS Capability Engine** (`FamilyControls`, `ManagedSettings`, `DeviceActivity`) with transparent platform fallbacks.
2. **Humane, Tamper-Aware Strict Mode:** Competitors either make Strict Mode too easy to bypass or lock users out without safe recovery. FOCUS HQ introduces **Delayed Exit**, **Accountability Partner Approval**, **Tamper/Time-Jump Detection**, and **Guaranteed Emergency Access** (emergency dialer, accessibility tools, critical calls).
3. **Closed-Loop Intelligence (AI Focus Coach + Planner + Mood):** Existing tools track screen time in isolation. FOCUS HQ correlates **actual usage + focus session outcomes + mood/energy/stress check-ins** to detect distraction triggers and propose realistic, user-editable daily schedules—while keeping all AI processing opt-in and privacy-preserving.
4. **Privacy-First Local Architecture + Verified Cloud Sync:** Accessibility and notification data never leave the device; only user-consented aggregated summaries, schedules, tasks, and room progress sync to Supabase with strict Row Level Security (RLS).
