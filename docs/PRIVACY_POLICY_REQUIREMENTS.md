# Privacy Policy & Store Compliance Requirements — FOCUS HQ

## 1. Google Play AccessibilityService & UsageStats Disclosure
- Prominent in-app disclosure before requesting `AccessibilityService` explaining:
  1. Why it is needed (detecting distracting apps, browser URLs, and Reels/Shorts feeds).
  2. That **no** accessibility data, keystrokes, passwords, or screen content leaves the device or is sold/shared.
  3. Users can revoke permission at any time in Android Settings.
- `NotificationListenerService` is strictly optional and used only for on-device priority classification and optional user-approved summaries.

## 2. Apple App Store FamilyControls Disclosure
- Clearly explain that Screen Time authorization (`FamilyControls`) is managed by Apple iOS, and FOCUS HQ cannot see private app activity outside user-authorized summaries.
- Honestly disclose that iOS does not permit in-app Reels/Shorts feed blocking or reading third-party notifications.

## 3. Data Collection, Retention & User Rights
- **Local-First Principle:** Raw app usage events, mood journal private notes, and notification content remain local unless the user opts into encrypted cloud sync.
- **Granular Consents (`user_consents`):** Separate toggles for Cloud Sync, AI Coaching, Analytics Telemetry, and Multiplayer Visibility.
- **User Rights:** In-app **Privacy Centre** provides 1-click JSON data export, AI memory reset, and permanent account deletion.
