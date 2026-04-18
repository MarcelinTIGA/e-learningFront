# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Install dependencies
flutter pub get

# Generate code (run after modifying models, providers, or freezed classes)
flutter pub run build_runner build --delete-conflicting-outputs

# Watch mode for code generation during development
flutter pub run build_runner watch --delete-conflicting-outputs

# Run the app
flutter run

# Run tests
flutter test

# Static analysis
flutter analyze

# Build
flutter build apk        # Android
flutter build ios        # iOS
```

## Architecture

Flutter e-learning app (Cameroon market, XAF currency, Mobile Money payments) with a Django REST backend.

**State management:** Riverpod exclusively — `AsyncNotifier` for mutable state, `FutureProvider` for read-only async data. Never use `setState` or other state management libraries.

**Feature structure** (`lib/features/<feature>/`):
- `data/` — repository class that calls the API via `ApiClient`
- `presentation/providers/` — `AsyncNotifier` or `NotifierProvider` wrapping repository calls
- `presentation/screens/` — screens watching providers via `ref.watch()`
- `presentation/widgets/` — feature-specific widgets

**Core layer** (`lib/core/`):
- `api/api_client.dart` — Dio instance with JWT interceptor; automatically refreshes token on 401, then retries the request; on refresh failure, logs out
- `api/token_storage.dart` — `FlutterSecureStorage` wrapper (AES-256 on Android, Keychain on iOS)
- `router/app_router.dart` — GoRouter; reads `authProvider` and redirects based on user role: `apprenant` → `/catalogue`, `formateur` → `/dashboard/formateur`, `administrateur` → `/dashboard/admin`
- `constants/api_constants.dart` — all backend endpoints; base URL targets Android emulator (`10.0.2.2:8000`) — change here for device or production
- `constants/app_constants.dart` — `AppColors`, `AppSpacing`, `AppRadius`, `AppDuration`, and enum-like classes (`UserRole`, `EnrollmentStatus`, `PaymentProvider`, `FormationLevel`, `LessonContentType`) — always use these instead of hardcoded strings or values

**Shared models** (`lib/shared/models/`) are plain Dart classes with `fromJson` factories (json_serializable). Run `build_runner` after modifying them.

## Backend API contracts

**Login/Register response** — tokens nested: `data['tokens']['access']` and `data['tokens']['refresh']`, user at `data['user']`. Register uses `password1`/`password2` fields.

**UserModel** — `avatar`, `phone`, `bio` come from a nested `profile` object in the JSON. The `isAlsoAdmin` flag grants formateur/admin permissions independently of the `role` field — always use the model getters (`isFormateur`, `isAdministrateur`) rather than comparing `role` directly.

**Profile update** — PATCH `/users/me/` with fields nested: `{ profile: { phone, bio, avatar } }`. Top-level accepts `first_name` and `last_name` directly.

**Formateur dashboard** — formations list items use `nb_apprenants`, `revenus`, `taux_completion` (not `enrolled`/`revenue`).

**Admin dashboard** — returns `total_users` (not `total_utilisateurs`), plus `total_formateurs`, `certificates_issued`, `total_enrollments`. Uses `permissions.IsAdminUser` (Django `is_staff=True`), not just `role='administrateur'` — the admin user must have `is_staff=True` in the database.

**Admin `recent_enrollments`** — each item has `user` (full name), `formation` (title), `montant` (price), `type` (`"inscription"` or `"completion"`), `date`.

## Auth flow

`SplashScreen` → `authProvider.build()` calls `getMe()` → redirect based on role or to login. Login/register save tokens to secure storage; 401 triggers auto-refresh via `_AuthInterceptor`, then retries the original request; on refresh failure, tokens are cleared.

## UI conventions

**Language:** French throughout (formation, leçon, quiz, certificat, tableau de bord, etc.).

**Lesson content types:** video (Chewie player), PDF (flutter_pdfview), text.

**Payments:** Orange Money and MTN MoMo — payment confirmation is a stub (always succeeds); no real async webhook handling yet.
