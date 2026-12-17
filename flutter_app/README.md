# Keystroke Behavioral AI — Flutter Mobile Application (Phases 1 & 2)

Cross-platform Flutter mobile application for **Keystroke-Based AI Behavioral Analysis (Confidence Detection)**, built to integrate with the saved ML pipeline in `../FYP_PART1/`.

## 1. Implemented Features
### Phase 1 — Flutter Application
- **Splash Screen (`lib/screens/splash/splash_screen.dart`):** App branding, loading indicator, and auth-state routing.
- **Authentication (`lib/screens/authentication/`, `lib/services/authentication_service.dart`):** Login & Registration with form validation, password visibility toggle, error handling, and `AuthService` abstraction (`FirebaseAuthService` connected to Firebase project `fyp--project` for runtime; `LocalAuthService` available for offline unit/widget testing).
- **Home Dashboard (`lib/screens/dashboard/dashboard_screen.dart`):** Welcome card, research consent dialog, Start Assessment button, anonymous participant ID display, previous sessions list, CSV/JSON export controls, and logout.
- **Structured Question & Answer UI (`lib/screens/assessment/`):** One question at a time from `lib/core/constants/questions_data.dart` (category, difficulty, progress bar), distraction-free `AnswerInput` using `TextEditingController` + `ValueListenableBuilder` (no full-screen rebuild per keystroke), Next/Previous navigation with draft preservation, empty-submission prevention.

### Phase 2 — Real-Time Keystroke Capture & Feature Extraction
- **Keystroke Capture (`lib/services/keystroke_capture_service.dart`):**
  - Diffs `TextEditingValue` changes to record insertions, single deletions/backspaces, bulk deletions (`>= 3` chars), paste/bulk insertions (`>= 4` chars), replacements, IME/autocorrect composition updates, and non-sequential cursor jumps.
  - Also attaches `KeyboardListener` to detect physical hardware `KeyDownEvent`s when a hardware keyboard is connected.
- **Feature Extraction (`lib/services/feature_extraction_service.dart`):**
  - The training source is confidence_typing_features_8256.csv. Participant and question IDs are metadata. The training label is excluded from prediction inputs.
  - Exports 11 confidence inputs listed in AppConstants.confidenceFeatures. Each text change counts once, and a deletion-only change counts as one backspace. The backspace rate uses all observed changes as denominator.
  - Response start and completion use elapsed milliseconds from display to first edit and submission respectively. Typing duration covers first to last edit. Speed is 60,000 times interval count divided by duration. Interkey deviation uses population variance. Pauses include intervals of at least 1,000 ms.
  - The question supplies text_id. Features exclude answer text, labels and account UID. The app saves submitted answers separately. Legacy records remain separate. Use the Python predictor with JSON exports.

## 2. Mobile Platform Limitations & Firebase Setup Notes
1. Software keyboards can batch edits and autocorrections. Counts and intervals approximate physical keys.
2. **Autocorrect & Swipe Typing:** Mobile IMEs may commit whole words at once (`composing` range updates). `KeystrokeCaptureService` distinguishes `compositionUpdate` from `pasteOrBulkInsert` where `TextEditingValue.composing` is active.
3. **Firebase Console Activation & Admin Role Provisioning (`fyp--project`):**
   - Make sure **Authentication -> Email/Password** sign-in provider and **Cloud Firestore** database are enabled in the Firebase Console for `fyp--project`, then deploy `firestore.rules` (`firebase deploy --only firestore:rules --project=fyp--project`).
   - **Provisioning an Administrator:** Never hardcode admin credentials in Flutter. Create the admin account in Firebase Authentication, then either set custom claim `{ "admin": true, "role": "admin" }` via the Firebase Admin SDK or set `role: "admin"` on `users/{uid}` in the Firebase Console (normal users cannot self-assign `role: "admin"` due to `firestore.rules`).

### Phase 3 — Admin Test Management & Dynamic Test Library
- **Admin Module (`lib/screens/admin/`, `lib/providers/admin_provider.dart`):**
  - Role-protected Admin Dashboard with live statistics (total/published/draft/archived tests, total questions, total attempts).
  - Create, edit, preview, publish, unpublish, archive, and delete draft tests (`lib/models/test_model.dart`, `lib/services/test_bank_service.dart`).
  - Upload & validate **CSV**, **Excel (.xlsx)**, and **JSON** question banks (`lib/services/question_import_service.dart`) with downloadable CSV template, duplicate ID detection, row-by-row error preview, and confirmation step.
  - Paginated Question Management (`lib/screens/admin/manage_questions_screen.dart`) with search, filters, manual add/edit, deactivation, and deletion.
  - Automatic test versioning (`version` increments when published tests are edited; `AssessmentSession` stores `testVersion` and immutable `questionSnapshots`).
- **User Test Library (`lib/screens/dashboard/dashboard_screen.dart`, `lib/screens/assessment/test_details_screen.dart`):**
  - Displays only `published` tests with search, category filter chips, test details/instructions, and seamless integration with the existing `KeystrokeCaptureService` and `FeatureExtractionService`.

## 3. Running & Testing
```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```
