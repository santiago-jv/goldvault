# GoldVault Flutter App — Gemini Context (`GEMINI.md`)

This repository is the multi-platform Flutter 3 client for **GoldVault**. Read [AGENTS.md](./AGENTS.md) as the canonical architecture handbook; this file provides the fast-start Gemini contract, rules, workflows, and runbooks.

@AGENTS.md

## Quick Rules for Gemini

1. **Language policy**: Code, comments, identifiers, tests, commits, and docs are strictly **English**. User-facing app copy (UI labels, SnackBars, error messages, parsers) is strictly **Spanish**.
2. **Typed domain enums only**: All domain state/kind checks MUST use the Dart 3 enhanced enums in `lib/models/enums.dart` (`MovementType`, `MovementStatus`, `PaymentMethod`, `AccountType`, `CurrencyCode`, `ThemePreference`, `MovementFilter`, `SummaryTab`, `PendingSyncKind`, `SyncEntityFamily`). Raw domain string comparisons (`== 'paid'`, `== 'expense'`, etc.) are forbidden and enforced by `test/domain_enums_and_architecture_test.dart`.
3. **Wire parity with `goldvault-api`**: Every `.wireValue` in `lib/models/enums.dart` MUST match `../goldvault-api/app/domain/enums.py` 1-to-1.
4. **SOLID & UI hygiene**:
   - Keep cloud/network adapters in `lib/services/cloud_adapter.dart`.
   - Keep modal bottom sheets in dedicated modules (`ledger_sheets.dart`, `space_modals.dart`, `api_keys_sheet.dart`, `movement_sheet.dart`) and dispose every `TextEditingController` in `.whenComplete(...)`.
   - Verify zero `RenderFlex` overflows at `360px` width and respect `MediaQuery.disableAnimationsOf(context)`.
   - Scope all user-specific `SharedPreferences` keys by `uid`.
5. **Mandatory verification before finishing any code change**:
   ```bash
   FLUTTER=/Users/santiago-jv/development/flutter/bin/flutter
   DART=/Users/santiago-jv/development/flutter/bin/dart
   $DART format --output=none --set-exit-if-changed lib test
   $FLUTTER analyze --fatal-infos
   $FLUTTER test
   ```
6. **Git signing & hygiene**:
   - Always use SSH-signed commits (`git commit -S -m "..."`) and signed annotated tags (`git tag -s vX.Y.Z -m "Release vX.Y.Z: ..."`).
   - Never use `--no-gpg-sign` or `gh` CLI.
   - Never stage untracked local `build/`, `marketing/`, or `pubspec.lock`.

## Modular Rules & Runbooks

- Rules:
  - [.agents/rules/architecture-and-solid.md](./.agents/rules/architecture-and-solid.md)
  - [.agents/rules/ui-language-and-responsive.md](./.agents/rules/ui-language-and-responsive.md)
  - [.agents/rules/git-signing-and-release.md](./.agents/rules/git-signing-and-release.md)
- Operational Runbooks:
  - [docs/RUNBOOKS.md](./docs/RUNBOOKS.md)
  - [.agents/skills/release-goldvault/SKILL.md](./.agents/skills/release-goldvault/SKILL.md)
  - [.agents/skills/sync-api-contract/SKILL.md](./.agents/skills/sync-api-contract/SKILL.md)
- CI/CD Pipeline: [.github/workflows/build-apk.yml](./.github/workflows/build-apk.yml)
- Production Web: `https://goldvault-app.vercel.app` (API: `https://goldvault-api.vercel.app`)
