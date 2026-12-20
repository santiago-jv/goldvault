---
trigger: glob
globs:
  - "lib/**/*.dart"
  - "test/**/*.dart"
---

# Architecture, SOLID & Dart 3 Enum Rules (`goldvault`)

1. **Use Typed Domain Enums Everywhere**:
   - Always import domain enums from `package:goldvault/models/models.dart` (which re-exports `lib/models/enums.dart`).
   - Use exhaustive `switch` expressions on `MovementType`, `MovementStatus`, `PaymentMethod`, `AccountType`, `CurrencyCode`, `ThemePreference`, `MovementFilter`, `SummaryTab`, `PendingSyncKind`, and `SyncEntityFamily`.
   - Never compare raw domain strings (`== 'paid'`, `== 'expense'`, `== 'pocket'`, `== 'USD'`) in UI, charts, or state logic; use `.typeEnum`, `.statusEnum`, `.paymentMethodEnum`, `.currencyEnum`, `.kindEnum`.

2. **Layer Separation (SOLID)**:
   - `lib/models/`: pure immutable/serializable models, enums, and formatting/date helpers — zero HTTP or widget dependencies.
   - `lib/services/`: transport adapters (`GoldVaultCloudAdapter`, `ApiCloudAdapter`, `SupabaseCloudAdapter`, `PendingSyncOp`).
   - `lib/state/`: `GoldVaultState` ChangeNotifier orchestrating cache, optimistic updates, offline queue, and derived cycle KPIs.
   - `lib/screens/` & `lib/widgets/`: presentation only — never call `http` or `Supabase` directly from widgets.

3. **Zero Static Analysis Warnings**:
   - Every change MUST pass `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos`, and `flutter test`.
   - Dispose every `TextEditingController` created in stateful widgets or modal bottom sheets (`whenComplete`).

4. **Mandatory Accounting Parity with `goldvault-api`**:
   - Expenses require an explicit origin (`account` or `credit_card`) in `MovementSheet`.
   - `transfer`, `adjustment`, `card_payment`, and `loan_payment` are specialized types (`isSpecializedType`) and must NEVER inflate cycle `income` or `expense`.
   - Multi-user `SharedPreferences` entries must always be keyed by `$uid`.
