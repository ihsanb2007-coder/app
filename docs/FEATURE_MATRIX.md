# Feature Matrix — Competitors vs. FOCUS HQ

Legend: **Yes** = Documented native capability | **Partial** = Limited or platform-restricted | **No** = Not supported | **FOCUS HQ** = Planned & implemented in this codebase.

| Capability | Regain | Opal | One Sec | StayFree | Forest | FOCUS HQ (Android) | FOCUS HQ (iOS) |
|---|---|---|---|---|---|---|---|
| App Blocking (Sessions & Schedules) | Yes | Yes | Partial | Yes | Partial | **Yes** (`Accessibility` + `UsageStats`) | **Yes** (`FamilyControls` / `ManagedSettings`) |
| Daily & Weekly App Quotas | Daily | Yes | Partial | Yes | No | **Yes** (Daily + Weekly + Weekday/Weekend) | **Yes** (`DeviceActivity` thresholds) |
| Blocking Profiles (Light → Detox) | Partial | Yes | No | Partial | No | **Yes** (7 profiles + Custom) | **Yes** (7 profiles + Custom) |
| Strict Mode + Delayed Exit | Strict (no exit) | Deep Focus | Friction | PIN/QR | Allowlist | **Yes** (Delayed exit + Partner + Emergency) | **Yes** (Locked `ManagedSettings` + Delayed exit) |
| Website Domain & Category Blocking | Yes | Yes | No | Yes | Extension | **Yes** (Browser URL bar + Allowlist/Denylist) | **Yes** (`ManagedSettings` WebContentFilter) |
| In-App Reels & Shorts Blocking | Yes (Android) | No | Partial | Yes (Android) | No | **Yes** (`AccessibilityService` node detection) | **Fallback** (App-level shield / Safari extension; honest UI) |
| Focus Timer (Pomodoro, Deep Work, Stopwatch) | Yes | Yes | No | Basic | Yes | **Yes** (Full suite + background recovery) | **Yes** (Full suite + background recovery) |
| Smart Notification Triage & Summaries | Basic mute | No | No | No | No | **Yes** (`NotificationListenerService` + AI summary) | **Partial** (Focus-session quiet periods; no 3rd-party reading) |
| AI Focus Coach & Trigger Prediction | Basic nudges | Focus Score | No | No | No | **Yes** (Opt-in, grounded in real usage) | **Yes** (Opt-in, grounded in real usage) |
| AI Daily Planner & Timetable | Schedule only | No | No | No | No | **Yes** (Editable AI timetable + tasks) | **Yes** (Editable AI timetable + tasks) |
| Mood, Energy & Mindfulness Journal | No | No | Breathing | No | No | **Yes** (Encrypted journal + breathing) | **Yes** (Encrypted journal + breathing) |
| Multiplayer Focus Rooms & Challenges | Yes | Leaderboards | No | No | Yes | **Yes** (Server-validated rooms & streaks) | **Yes** (Server-validated rooms & streaks) |
| Gamification (XP, Levels, Badges) | Streaks | Streaks | Streaks | No | Trees/Coins | **Yes** (Healthy XP, no overwork rewards) | **Yes** (Healthy XP, no overwork rewards) |
| Privacy & Permission Health Monitor | No | No | No | No | No | **Yes** (Live permission + tamper audit) | **Yes** (Live Screen Time auth + tamper audit) |
| Secure Export & Account Deletion | Request-based | Request-based | Local | Export | Request-based | **Yes** (1-tap JSON/CSV export & hard delete) | **Yes** (1-tap JSON/CSV export & hard delete) |
