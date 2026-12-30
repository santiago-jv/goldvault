# GoldVault Flutter App — Gemini Context (`GEMINI.md`)

This repository is the multi-platform Flutter 3 client for **GoldVault**. Read [AGENTS.md](./AGENTS.md) as the canonical architecture handbook; this file provides the fast-start Gemini contract, rules, workflows, and runbooks.

@AGENTS.md

## Quick Rules for Gemini

1. **Language policy**: Code, comments, identifiers, tests, commits, and docs are strictly **English**. User-facing app copy (UI labels, SnackBars, error messages, parsers) is strictly **Spanish**.
2. **Financial business rules**: Preserve all 12 canonical rules in [.agents/rules/financial-business-rules.md](./.agents/rules/financial-business-rules.md) (`Disponible real` on active cycle only, custom cycles `1–28`, mandatory expense origin, excluded accounts, goal `tracking_mode`s, signed centavo adjustments).
3. **Typed domain enums only**: All domain state/kind checks MUST use the Dart 3 enhanced enums in `lib/models/enums.dart` (`MovementType`, `MovementStatus`, `PaymentMethod`, `AccountType`, `CurrencyCode`, `ThemePreference`, `MovementFilter`, `SummaryTab`, `PendingSyncKind`, `SyncEntityFamily`). Raw domain string comparisons (`== 'paid'`, `== 'expense'`, etc.) are forbidden and enforced by `test/domain_enums_and_architecture_test.dart`.
4. **Wire parity with `goldvault-api`**: Every `.wireValue` in `lib/models/enums.dart` MUST match `../goldvault-api/app/domain/enums.py` 1-to-1.
5. **Design system, SOLID & UI hygiene**:
   - Follow [docs/DESIGN_SYSTEM.md](./docs/DESIGN_SYSTEM.md): use `GVColors.of(context)` (`ThemeExtension`), `GVSpacing.*`, `GVRadius.*`, `GVTxt.*`, and `lib/design_system/` primitives (`showGVSheet`, `GVChip`, `GVTextField`, `showGVConfirmDialog`, `showGVToast`, `GVListRow`, `GVToggleRow`, `GVEmptyState`, `GVSkeleton`). Anti-drift tests block raw literals/Material widgets outside `lib/theme/` and `lib/design_system/`.
   - Keep cloud/network adapters in `lib/services/cloud_adapter.dart` and Home submodules inside `lib/screens/home/`.
   - Keep modal bottom sheets in dedicated modules (`ledger_sheets.dart`, `space_modals.dart`, `api_keys_sheet.dart`, `movement_sheet.dart`) and dispose every `TextEditingController` in `.whenComplete(...)`.
   - Verify zero `RenderFlex` overflows at `360px`/`390px`/`1280px` (`textScaler: 1.3`) and respect `MediaQuery.disableAnimationsOf(context)`.
   - Scope all user-specific `SharedPreferences` keys by `uid`.
6. **Mandatory verification before finishing any code change**:
   ```bash
   FLUTTER=/Users/santiago-jv/development/flutter/bin/flutter
   DART=/Users/santiago-jv/development/flutter/bin/dart
   $DART format --output=none --set-exit-if-changed lib test
   $FLUTTER analyze --fatal-infos
   $FLUTTER test
   ```
7. **Git signing, release-on-every-change & hygiene**:
   - Every shippable change MUST bump `pubspec.yaml`, pass `scripts/check_release_version.py`, and push a signed annotated tag (`git tag -s vX.Y.Z -m "Release vX.Y.Z: ..."`).
   - Always use SSH-signed commits (`git commit -S -m "..."`) with the Gemini co-author trailer.
   - Never use `--no-gpg-sign` or `gh` CLI.
   - Never stage untracked local `build/`, `marketing/`, or `pubspec.lock`.

## Modular Rules & Runbooks

- Rules:
  - [.agents/rules/financial-business-rules.md](./.agents/rules/financial-business-rules.md)
  - [.agents/rules/architecture-and-solid.md](./.agents/rules/architecture-and-solid.md)
  - [.agents/rules/ui-language-and-responsive.md](./.agents/rules/ui-language-and-responsive.md)
  - [.agents/rules/git-signing-and-release.md](./.agents/rules/git-signing-and-release.md)
- Operational Runbooks:
  - [docs/RUNBOOKS.md](./docs/RUNBOOKS.md)
  - [.agents/skills/release-goldvault/SKILL.md](./.agents/skills/release-goldvault/SKILL.md)
  - [.agents/skills/sync-api-contract/SKILL.md](./.agents/skills/sync-api-contract/SKILL.md)
- CI/CD Pipeline: [.github/workflows/build-apk.yml](./.github/workflows/build-apk.yml)
- Production Web: `https://goldvault-app.vercel.app` (API: `https://goldvault-api.vercel.app`)
