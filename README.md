# Eloto

Eloto is a local-first garage management and predictive vehicle maintenance tracking application built with Flutter. Eloto enable users to manage their personal fleets, automate daily mileage tracking with fail-safe rollback triggers, and track maintenance lifecycles.

---

## Key Features

### 1. Unified Garage State
* **Multi-Vehicle Fleet Management:** Organize and track cars, motorbikes, and bicycles in a single page.

### 2. Predictive Maintenance Lifecycles
* **Dual-Trigger Thresholds:** Configure maintenance tracking cycles using cumulative distance milestones (e.g., replace oil every 5,000 km) or chronological time constraints (e.g., brake flush every 6 months).
* **Dynamic Proximity Indicators:** Rebuilding visual component cards that display linear progress tracking (0% to 100%+) towards service deadlines.

### 3. Immutable Transaction Ledger & Action Audits
* **Preserved System Telemetry:** Every data transition is stored as an unalterable checkpoint log.
* **State Classification:** Logs are mapped using clear operational descriptors:
  * `user_adjustment`: Manual dashboard overrides.
  * `auto_add`: Automated mileage updates.
  * `cancel_auto_add`: Rollback/rewind actions.
  * `maintenance_completed`: Service fulfillment stamps containing historical metadata records.

### 4. Automated Mileage & Intelligent Rollbacks
* **Autonomous Catch-Up Engine:** Failsafe when device is powered down for prolonged time.
* **Live Foreground Monitoring:** In-app background timers track time-of-day constraints, updating state data instantly on screen.
* **Fail-Safe Undo Triggers:** Rich system notification banners let you cancel an accidental auto-add execution instantly, safely logging a reversal row without corrupting historical database entries.

### 5. Proactive Notification Nudges
* **Reminders:** Intelligent local alarms nudge you to record manual updates based on daily or weekly configuration windows.

### 6. Personalization & Seamless Syncing
* **Adaptive Theme Engine:** Features fluid transitions between light, dark, and system-defined appearance configurations.
* **Data Portability:** Local JSON serialization engine supporting easy manual backups and data migration imports.

---

## Tech Stack & Architecture

* **Framework:** Flutter (Dart)
* **State Management:** ChangeNotifier (Coordinator Pattern with isolated, single-responsibility logic engines)
* **Storage Layer:** Local JSON File System Persistent Write Queues & SharedPreferences
* **Notification Engine:** Flutter Local Notifications & Native OS AlarmManager bindings
* **Time Tracking Contexts:** Timezone DB Latest Compile

---

## Project Directory Structure

```text
lib/
├── main.dart
├── models
│   └── models.dart
├── services
│   ├── automated_mileage_helper.dart
│   ├── maintenance_notification_helper.dart
│   ├── notification_service.dart
│   └── storage_service.dart
├── state
│   └── garage_state.dart
├── theme
│   ├── theme.dart
│   └── theme_notifier.dart
└── views
    ├── garage_screen.dart
    ├── maintenance_screen.dart
    ├── odometer_history_screen.dart
    ├── settings_screen.dart
    ├── vehicle_detail_screen.dart
    ├── vehicle_dialogs.dart
    └── widgets.dart

6 directories, 16 files
```