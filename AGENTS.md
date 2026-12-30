# GoldVault Multi-Platform Flutter App (`goldvault`)

> Canonical AI-agent handbook for Antigravity / Gemini and Codex.
> All code, comments, identifiers, commits, and docs are strictly **English**. All user-facing UI strings inside the app are strictly **Spanish**.

## 1. Purpose & Production Topology

GoldVault is a cross-platform personal finance & financial ledger client built with Flutter 3 (Web, Android, macOS, Windows, and unsigned iOS IPA) following Apple Human Interface Guidelines (Bento cards, hairline borders, tabular numerals, smooth spring motion).

- **Web Production URL**: `https://goldvault-app.vercel.app` (deployed automatically by GitHub Actions on release tags).
- **Backend API**: `https://goldvault-api.vercel.app` (sibling repository: `../goldvault-api`).
- **Auth**: Supabase Google OAuth JWT passed as `Authorization: Bearer <jwt>` to `goldvault-api`.
- **Offline-First Sync**: Local per-user cache (`gv_cache_<uid>`) + durable causal offline queue (`gv_pending_sync_ops_<uid>`) flushed via `GoldVaultCloudAdapter` (`ApiCloudAdapter`).

## 2. Clean Architecture & Directory Map

```text
goldvault/
├── lib/
│   ├── main.dart                     # App bootstrap, Supabase init, MaterialApp & theme binding
│   ├── models/
│   │   ├── enums.dart                # SINGLE SOURCE OF TRUTH: Dart 3 enhanced domain enums (1-to-1 with goldvault-api)
│   │   └── models.dart               # Domain entities (MovementModel, AccountItem, CreditCardItem, LoanItem, SpaceModel, GoalItem) + formatters + re-exports enums.dart
│   ├── services/
│   │   ├── analytics_service.dart    # PostHog event & global exception capture (no-op without POSTHOG_API_KEY)
│   │   ├── cloud_adapter.dart        # GoldVaultCloudAdapter port, ApiCloudAdapter, SupabaseCloudAdapter, CloudSnapshot, PendingSyncOp
│   │   └── web_push_bridge*.dart     # Conditional Web Push VAPID bridge (web + stub)
│   ├── state/
│   │   └── app_state.dart            # GoldVaultState (ChangeNotifier): session isolation, memoized derived caches, cycle math, real_available hero, sync queue
│   ├── theme/
│   │   └── gold_theme.dart           # GVColors (ThemeExtension), GVTxt, GVSpacing, GVRadius design tokens + GoldVaultLogo
│   ├── design_system/                # Modular canonical UI primitives + anti-drift contract (see docs/DESIGN_SYSTEM.md)
│   │   ├── design_system.dart        # Barrel exporting theme, motion, and all primitives
│   │   └── primitives/               # gv_surfaces, gv_buttons, gv_inputs, gv_sheets, gv_dialogs, gv_feedback, gv_navigation
│   ├── widgets/
│   │   ├── gv_components.dart        # Compatibility barrel re-exporting lib/design_system/design_system.dart
│   │   ├── gv_motion.dart            # Motion curves, durations, GVSpringTap (focus ring + spring), reduced-motion support
│   │   ├── charts.dart               # Donut & 6-cycle TrendChartWidget with Semantics & RepaintBoundary isolation
│   │   └── open_link.dart            # Cross-platform external URL launcher with showGVToast clipboard fallback
│   └── screens/
│       ├── home_and_shells.dart      # Navigation shell, desktop sidebar, GVGlassDock & specialized movement detail sheet
│       ├── home_tab.dart             # Dashboard orchestrator delegating to lib/screens/home/
│       ├── home/                     # Modular Home sections (hero, KPI, activity, overview/accounts/debts)
│       ├── ledger_sheets.dart        # Extracted modal sheets: showCycleBreakdownSheet, showAccountEditorSheet, showEditLoanSheet, showEditCardSheet
│       ├── movement_sheet.dart       # Add/Edit movement bottom sheet (enforces mandatory origin for expenses)
│       ├── movements_tab.dart        # Searchable, filterable ledger list using MovementFilter enum
│       ├── goals_tab.dart            # Savings goals tracking (account-linked, manual override, movement-based)
│       ├── settings_tab.dart         # Appearance (ThemePreference), account sync, email digest, Web Push, API keys, feedback & space customization
│       ├── api_keys_sheet.dart       # Per-user gv_live_... API key management & MCP setup instructions
│       ├── space_modals.dart         # Space switcher, cycle start day (1-28), goal editor & category/account/card customization sheets
│       ├── onboarding_screen.dart    # 3-step first-time setup (template, cycle day, ready)
│       ├── account_screens.dart      # GoogleLoginScreen, OfflineGuardScreen & SyncErrorScreen recovery views
│       └── quick_entry_parser.dart   # Natural-language Spanish quick-entry parser
├── test/
│   ├── widget_test.dart                            # Core shell, cycle math, money parsing, responsive 360px/390px/1280px tests
│   ├── sync_recovery_test.dart                     # Offline queue flush ordering, initial sync failure recovery
│   ├── ledger_parity_pockets_and_isolation_test.dart # Mandatory expense origin, savings pockets % E.A., multi-user isolation, 360px overflow checks
│   ├── domain_enums_and_architecture_test.dart     # Wire parity for Dart 3 enums + Design System anti-drift guardrails
│   └── design_system_responsive_test.dart          # ThemeExtension, WCAG AA contrast, primitives, 360px/390px/1280px & textScaler 1.3x matrix
├── scripts/
│   └── check_release_version.py      # Verifies release tag vX.Y.Z matches pubspec.yaml X.Y.Z+BUILD
├── .github/workflows/
│   └── build-apk.yml                 # CI/CD: validate → Android APK + Web → iOS IPA + macOS DMG + Windows EXE → Vercel Web prod → GitHub Release
└── .agents/                          # Antigravity / Gemini modular rules, runbooks & skills config
```

## 3. Non-Negotiable Architecture & Code Rules

1. **Typed Domain Enums Only (`lib/models/enums.dart`)**:
   - Every domain state/kind uses Dart 3 enhanced enums: `MovementType`, `MovementStatus`, `PaymentMethod`, `AccountType`, `CurrencyCode`, `ThemePreference`, `MovementFilter`, `SummaryTab`, `PendingSyncKind`, `SyncEntityFamily`.
   - NEVER compare raw magic strings (`== 'paid'`, `== 'expense'`, `== 'pocket'`, `== 'USD'`) when an enum getter (`statusEnum`, `typeEnum`, `currencyEnum`, `paymentMethodEnum`, `kindEnum`) exists.
   - All `.wireValue` strings MUST match `../goldvault-api/app/domain/enums.py` 1-to-1.
2. **SOLID & File Hygiene**:
   - Keep transport/cloud adapters in `lib/services/cloud_adapter.dart`, never inline inside `app_state.dart`.
   - Keep modal bottom sheets in dedicated modules (`ledger_sheets.dart`, `space_modals.dart`, `api_keys_sheet.dart`, `movement_sheet.dart`), never bloated inside `home_tab.dart`.
   - Every modal sheet that allocates `TextEditingController`s MUST dispose them in `.whenComplete(...)`.
3. **User-Facing Spanish & Responsive Safety**:
   - All user-visible strings, labels, SnackBars, and error messages MUST be natural **Spanish**.
   - Every new screen or card MUST render without `RenderFlex` overflow at `360px` mobile width (use `Expanded`, `Flexible`, `FittedBox(fit: BoxFit.scaleDown)`, `TextOverflow.ellipsis`).
   - Respect `MediaQuery.disableAnimationsOf(context)` for reduced motion.
   - External links (docs, Swagger) MUST use `openExternalLink(...)` from `lib/widgets/open_link.dart`.
4. **Multi-User Session Isolation**:
   - All `SharedPreferences` keys containing user data MUST be scoped by `uid` (e.g., `gv_cache_$uid`, `gv_pending_sync_ops_$uid`, `gv_webhook_token_$uid`) and cleared cleanly on `session` change.

## 4. Local SDK Paths & Verification Commands

> Flutter/Dart are NOT on the default macOS `$PATH` in non-interactive shells. Always invoke the full paths below:

```bash
FLUTTER=/Users/santiago-jv/development/flutter/bin/flutter
DART=/Users/santiago-jv/development/flutter/bin/dart

# Install dependencies
$FLUTTER pub get

# Mandatory quality gate (must pass 100% before every commit)
$DART format lib test
$DART format --output=none --set-exit-if-changed lib test
$FLUTTER analyze --fatal-infos
$FLUTTER test

# Validate release version before tagging (replace X.Y.Z with pubspec.yaml version)
RELEASE_TAG=vX.Y.Z python3 scripts/check_release_version.py

# Build web locally (optional)
$FLUTTER build web --release
```

## 5. Git Signing, Untracked Hygiene & Release Workflow

- **Remote**: `origin` is `git@github-personal:santiago-jv/goldvault.git` (branch `master`).
- **Signed Commits & Tags Required**:
  - Commit: `git commit -S -m "..."`
  - Annotated signed release tag: `git tag -s vX.Y.Z -m "Release vX.Y.Z: ..."`
  - Verify with `git log -1 --show-signature` (`Good "git" signature`).
- **Forbidden**:
  - NEVER use `--no-gpg-sign` and NEVER use `gh` CLI.
  - NEVER stage or commit untracked local folders/files: `build/`, `marketing/`, or `pubspec.lock`. Always stage explicit paths (`git add lib/ test/ pubspec.yaml ...`).
- **Release Pipeline (`.github/workflows/build-apk.yml`)**:
  - Every shippable change on `goldvault` MUST bump `pubspec.yaml` (`X.Y.Z+BUILD`) and push a signed tag `vX.Y.Z`.
  - Pushing `master` + signed tag `vX.Y.Z` triggers full CI validation → Android APK, Web bundle, unsigned iOS IPA, macOS DMG, Windows Setup EXE → automatic Vercel production web deploy (`goldvault-app.vercel.app`) → GitHub Release with all binaries attached.

## 6. Modular Rules & Runbooks

- Rules: `.agents/rules/financial-business-rules.md`, `.agents/rules/architecture-and-solid.md`, `.agents/rules/ui-language-and-responsive.md`, `.agents/rules/git-signing-and-release.md`
- Runbooks: `.agents/skills/release-goldvault/SKILL.md`, `.agents/skills/sync-api-contract/SKILL.md`
