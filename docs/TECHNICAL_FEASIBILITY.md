# Technical Feasibility & Platform Capability Matrix — FOCUS HQ

## 1. Core Architectural Principle
Android and iOS enforce fundamentally different OS-level sandboxes for digital wellbeing. FOCUS HQ **never** fakes blocking with UI-only timers and **never** claims unsupported cross-platform parity. All native capabilities are routed through typed Flutter `MethodChannel` / `EventChannel` bridges (`com.focushq.app/wellbeing` and `com.focushq.app/events`).

## 2. Android Capability Matrix (Kotlin — API 26+)

| Feature | Android API / Mechanism | Play Store Policy & Limitations | Fallback Behaviour |
|---|---|---|---|
| Installed Apps List | `PackageManager.getInstalledApplications` (`QUERY_ALL_PACKAGES` or launcher intent query) | Play Store requires justification for `QUERY_ALL_PACKAGES`; querying `Intent.ACTION_MAIN` + `CATEGORY_LAUNCHER` is policy-friendlier | Show launcher-visible user apps |
| Usage Tracking | `UsageStatsManager.queryUsageStats` & `queryEvents` | Requires `PACKAGE_USAGE_STATS` (user grants in Special App Access) | Prompt user via Permission Health Monitor; disable usage-based charts honestly |
| App Blocking | `AccessibilityService` (`TYPE_WINDOW_STATE_CHANGED`) + `SYSTEM_ALERT_WINDOW` / blocking `Activity` | Requires explicit user consent & prominent disclosure for AccessibilityService | Fall back to reminder notifications if overlay/accessibility is revoked |
| Reels / Shorts / Spotlight Blocking | `AccessibilityService` window content inspection (`AccessibilityNodeInfo`) for target package IDs (`com.instagram.android`, `com.google.android.youtube`, etc.) | Works only when AccessibilityService is enabled; app UI updates by Meta/Google can change view IDs | Offer whole-app blocking if feed-level detection is disabled or unsupported |
| Website Blocking | `AccessibilityService` browser address-bar URL inspection (Chrome, Edge, Brave, Firefox) or local VPN DNS filter | Accessibility URL inspection works on supported browsers without consuming the single Android VPN slot | Prompt user with supported browser list; explain unsupported browsers |
| Notification Triage & Summaries | `NotificationListenerService` | Requires user-authorized Notification Access; sensitive data must stay on-device unless explicitly consented | Quiet-hour Do Not Disturb scheduling via `NotificationManager` |
| Background Session Recovery | `WorkManager` + `ForegroundService` + `BOOT_COMPLETED` receiver | Android 12+ restricts background service starts; foreground notification required during active Strict Mode | Revalidate session end timestamps against monotonic/wall clock on app launch |

## 3. iOS Capability Matrix (Swift — iOS 16+)

| Feature | iOS API / Framework | App Store & Entitlement Limitations | Fallback Behaviour |
|---|---|---|---|
| App & Category Selection | `FamilyControls` (`FamilyActivityPicker`) | Requires `com.apple.developer.family-controls` entitlement (Apple approval required for distribution). App sees opaque `ApplicationToken`s, not raw bundle IDs | Display Apple's native `FamilyActivityPicker` sheet |
| App & Website Blocking | `ManagedSettings` (`ManagedSettingsStore.shield.applications`, `.webDomains`, `.webContent.blockedByFilter`) | System-enforced shield; cannot be bypassed without revoking Screen Time authorization | Show clear authorization status in Permission Health Monitor |
| Scheduled & Quota Monitoring | `DeviceActivity` (`DeviceActivityCenter`, `DeviceActivityMonitor` extension) | Runs in an isolated App Extension with tight memory limits (~6 MB) | App Group `UserDefaults` shared state + main app reconciliation |
| In-App Reels / Shorts Blocking | **Not available natively** | Apple does not allow 3rd-party apps to inspect or block sub-views inside Instagram/YouTube | Honestly inform user; offer whole-app shielding or Safari Web Extension for mobile web |
| Notification Reading / Triage | **Not available natively** | iOS has no public API to read other apps' notifications | Provide FOCUS HQ Focus-session reminders, quiet-period schedules, and iOS Focus mode guidance |
| Background Timer Recovery | Local `UNUserNotificationCenter` + persisted `start_at` / `target_end_at` timestamps | iOS suspends background timers | Recompute remaining time deterministically from persisted UTC timestamps on resume |

## 4. Web & Future Admin Dashboard
- Flutter Web build serves as the responsive companion & verification surface, using an offline-first local store + Supabase client, with native OS blocking controls gracefully marked as mobile-only.
