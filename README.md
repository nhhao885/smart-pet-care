# 🐾 SmartPetCare

[![Flutter CI](https://github.com/nhhao885/Smart-Pet-Care/actions/workflows/ci.yml/badge.svg)](https://github.com/nhhao885/Smart-Pet-Care/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.44%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.12%2B-0175C2?logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/State-Riverpod%203-00B4AB)
![Firebase](https://img.shields.io/badge/Backend-Firebase-FFCA28?logo=firebase&logoColor=black)
![Gemini AI](https://img.shields.io/badge/AI-Gemini%202.5%20Flash-8E75B2?logo=googlegemini&logoColor=white)
![Tests](https://img.shields.io/badge/Tests-217%20Passing-2ECC71)
![License](https://img.shields.io/badge/License-MIT-blue)

**SmartPetCare** is a cross-platform **Flutter** pet health management application built with **Feature-First Clean Architecture**, **Riverpod 3**, **Firebase (Auth & Cloud Firestore)**, **QR Pet Profiles**, **Local Notifications**, and a **Hybrid AI Veterinary Advisor** combining an offline 13-rule clinical engine with **Google Gemini 2.5 Flash**.

---

## ✨ Engineering Highlights

- **Feature-First Clean Architecture**: Domain entities, repository contracts, remote/mock data sources, and presentation controllers are cleanly separated across 10 feature modules.
- **Modern State Management (Riverpod 3)**: Built with `Notifier`, `AsyncNotifier`, and `AsyncNotifierProvider.family` for scoped per-pet reactive state without boilerplate or memory leaks.
- **Functional Error Handling (`fpdart`)**: Repositories encapsulate exceptions into typed `Either<Failure, T>` responses with localized Firebase Auth error translation.
- **Hybrid AI Architecture (Offline-First + LLM)**: Runs a deterministic 13-rule veterinary engine (`PetAiEngine`) offline and seamlessly upgrades to **Gemini 2.5 Flash** (via `x-goog-api-key` header with automatic fallback on timeout or network failure).
- **Owner-Scoped Cloud Security**: Strict Cloud Firestore security rules enforce per-user document isolation across `users`, `pets`, and all pet-linked medical, vaccine, weight, and reminder collections.
- **Multi-Platform Resilience**: Uses Dart conditional imports (`dart.library.io` vs Web stub) for platform-safe `NotificationService` initialization and scheduling.
- **Automated Quality Gate**: **217 automated unit & integration tests** and **0 analyzer issues** enforced on every push via GitHub Actions CI.

---

## 📱 Core Features

| Module | Capabilities |
| :--- | :--- |
| **Authentication** | Email/password sign-in & registration, Google Sign-In, password reset, form validation, and user profile management |
| **Health Dashboard** | Real-time pet switcher, automated **Health Score (0–100)** indicator, urgent vaccine alerts, upcoming reminders, and daily AI tips |
| **Pet Management** | Full CRUD for multiple pets (species, breed presets, gender, birth date/age calculation, weight, coat color, avatar URL) with cascade deletion |
| **Health Tracking** | Weight history logs (with auto-sync to pet profile & delta %), daily health status logs, and structured veterinary medical records |
| **Vaccination Tracker** | Automatic status computation (`Completed` / `Due Soon ≤ 30d` / `Overdue`), completion progress bar, clinic notes, and overdue prioritization |
| **Reminders & Notifications** | One-time and recurring care schedules (medication, checkup, bath, grooming, vaccine) with local push notifications and live tab badge counts |
| **Weight Analytics** | Interactive `fl_chart` trend curves with min/max/current weight summaries per pet |
| **QR Pet Profile** | Generate JSON-encoded QR ID cards per pet and scan pet profiles via camera (`mobile_scanner`) for quick clinic lookup |
| **Hybrid AI Advisor** | Analyzes age, breed weight ranges, 30-day weight spikes (>15%), vaccine status, symptom streaks, overdue baths, and seasons — powered by `PetAiEngine` + optional Gemini 2.5 Flash |
| **Theming** | Material 3 Light & Dark themes persisted with `SharedPreferences` |

---

## 🏗️ System Architecture

```mermaid
flowchart TD
    UI["Presentation Layer (Screens, Widgets, Riverpod AsyncNotifiers)"] --> Domain["Domain Layer (Entities, Repository Contracts, PetAiEngine)"]
    UI --> CoreSvc["Core Services (GeminiService, NotificationService)"]
    Domain --> Data["Data Layer (Models, Repository Impls, DataSources)"]
    Data --> Firebase["Firebase Backend (Auth + Cloud Firestore + Owner Rules)"]
    Data --> LocalMock["Local Fallback / Mock Layer (MockDatabase + SharedPreferences)"]
    CoreSvc --> GeminiAPI["Google Gemini 2.5 Flash REST API"]
    CoreSvc --> LocalNotif["Platform Local Notifications + Timezone"]
```

### Project Structure

```text
lib/
├── core/
│   ├── constants/          # Species, breed presets, and coat color constants
│   ├── dev/                # Opt-in debug seed service (guarded by ENABLE_DEV_SEED)
│   ├── errors/             # Typed Failure hierarchy (ServerFailure, CacheFailure)
│   ├── services/           # GeminiService & cross-platform NotificationService
│   ├── theme/              # Material 3 Light/Dark themes & AppColors
│   ├── utils/              # Validators, Firebase error mapper, MockDatabase/DataSources
│   └── widgets/            # Reusable EmptyState & ShimmerLoading widgets
├── features/
│   ├── ai_recommendation/  # 13-rule PetAiEngine + Gemini recommendation UI
│   ├── authentication/     # Domain / Data / Presentation for Auth flows
│   ├── dashboard/          # Health Score, pet carousel, vaccine banner, AI tip
│   ├── health_tracking/    # Weight logs, health logs, and medical records
│   ├── pet_management/     # Pet CRUD, pet detail tabs, and pet cards
│   ├── profile/            # Account settings, profile editing, theme toggle
│   ├── qr_profile/         # QR card generator, camera scanner, and profile viewer
│   ├── reminder/           # Care reminders, repeat schedules, notification hooks
│   ├── statistics/         # Interactive fl_chart weight trend visualizations
│   └── vaccine/            # Vaccine history, status calculation, completion tracker
├── firebase_options.dart.example
├── main.dart
└── main_screen.dart

test/
├── unit/                   # Validators, Models (Timestamp & ISO-8601), Error Helper, Vaccine Status, 13 AI Rules
├── integration/            # 6 composite AI scenarios, MockDatabase CRUD/isolation, Reminder flow
└── widget_test.dart        # Core domain smoke tests
```

---

## 🛠️ Tech Stack

| Category | Technologies |
| :--- | :--- |
| **Framework & Language** | Flutter 3.44+, Dart 3.12+, Material 3 |
| **State Management** | `flutter_riverpod` (`Notifier`, `AsyncNotifier`, `Family`, `StreamProvider`) |
| **Functional Programming** | `fpdart` (`Either<Failure, T>`) |
| **Backend & Auth** | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in` |
| **AI Integration** | Custom 13-rule Dart Engine + Google Gemini 2.5 Flash REST API |
| **Visualization & Hardware** | `fl_chart`, `qr_flutter`, `mobile_scanner`, `flutter_local_notifications`, `timezone` |
| **Storage & UI Utilities** | `shared_preferences`, `google_fonts`, `shimmer`, `intl`, `uuid` |
| **CI/CD & Quality** | GitHub Actions (`flutter analyze --fatal-infos` + `flutter test`), `flutter_lints` |

---

## 🔒 Security & Firestore Data Model

Real Firebase credentials (`lib/firebase_options.dart`, `android/app/google-services.json`, `firebase.json`) are intentionally excluded via `.gitignore`.

### Firestore Collections

- `users/{userId}` — owner profile metadata
- `pets/{petId}` — pet profiles linked via `ownerId == request.auth.uid`
- `weight_logs/{docId}`, `health_logs/{docId}`, `medical_records/{docId}`, `vaccines/{docId}`, `reminders/{docId}` — pet-linked records verified via `ownsPet(petId)`

All collections are protected in [firestore.rules](firestore.rules) with strict owner-based authorization and a default-deny fallback for unknown paths.

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK** `3.44+` (Dart `^3.12.0`)
- **Firebase CLI** & **FlutterFire CLI** (for connecting your own Firebase project)

### 1. Clone & Install Dependencies

```bash
git clone https://github.com/nhhao885/Smart-Pet-Care.git
cd Smart-Pet-Care
flutter pub get
```

### 2. Configure Firebase

**Option A — Connect your own Firebase project (Recommended):**

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This generates your local `lib/firebase_options.dart`, `firebase.json`, and platform config files (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`). Then enable **Email/Password** (and optionally **Google Sign-In** with your Android SHA-1 fingerprint) in Firebase Authentication, and deploy Firestore security rules:

```bash
firebase deploy --only firestore:rules
```

**Option B — Quick Local Analysis / Test Setup (No Firebase Account Needed):**

```bash
cp lib/firebase_options.dart.example lib/firebase_options.dart
```

*(On Windows PowerShell: `Copy-Item lib/firebase_options.dart.example lib/firebase_options.dart`)*

### 3. Run the Application

```bash
flutter run
```

- **Optional Debug Seed Data**: Development seeding is disabled by default to protect production databases. To seed sample pets and 12-month health histories in debug mode:
  ```bash
  flutter run --dart-define=ENABLE_DEV_SEED=true
  ```
- **Optional Gemini AI Activation**: Open the **AI Health Advisor** screen inside the app and enter a free API key from [Google AI Studio](https://aistudio.google.com/). Without a key, the app automatically uses the offline 13-rule `PetAiEngine`.

---

## 🧪 Testing & Verification

Run static analysis and the full automated test suite locally:

```bash
flutter analyze --fatal-infos
flutter test --reporter expanded
```

### Test Coverage Breakdown (**217 Tests Passing**)

| Test Suite | Tests | Scope |
| :--- | :---: | :--- |
| `test/unit/validators_test.dart` | 44 | Email, password, confirm password, name, positive numbers, required fields |
| `test/unit/ai_engine_test.dart` | 39 | All 13 veterinary rules (R01–R13), priority invariants, boundary cases |
| `test/integration/ai_scenario_test.dart` | 32 | 6 multi-rule real-world pet scenarios (puppy, senior, overweight, overdue, healthy baseline) |
| `test/unit/models_test.dart` | 28 | Entity inheritance, Firestore `Timestamp` & ISO-8601 JSON round-trips |
| `test/integration/mock_db_test.dart` | 17 | Multi-user data isolation, CRUD operations, cascade cleanup, reminder filtering |
| `test/unit/error_helper_test.dart` | 16 | Firebase Auth error code localization & prefix sanitization |
| `test/integration/reminder_flow_test.dart` | 15 | Creation, status bucketing, badge count updates, overdue bath trigger |
| `test/unit/vaccine_status_test.dart` | 13 | Boundary checks for `Completed` / `Due Soon` / `Overdue` status |
| `test/widget_test.dart` | 13 | Core domain entities, failures, models, AI, and validator smoke checks |

---

## 🗺️ Roadmap

- [ ] Migrate navigation to declarative `GoRouter` with deep-link support for QR Pet Profiles
- [ ] Integrate `image_picker` + Firebase Storage for direct pet/user photo uploads
- [ ] Move Gemini API key storage to `flutter_secure_storage` or proxy calls via Firebase Cloud Functions
- [ ] Complete repository abstraction parity for `vaccine` and `reminder` modules
- [ ] Expand Dark Mode token consistency across all secondary screens and add Widget/Golden tests

---

## 📄 License

Distributed under the **MIT License**. See [LICENSE](LICENSE) for details.

---

## 👤 Author

**nhhao885** — Flutter / Mobile Developer
GitHub: [@nhhao885](https://github.com/nhhao885)
