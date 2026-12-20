# GoldVault App — Operational Runbooks

All commands assume macOS with Flutter installed at `/Users/santiago-jv/development/flutter/bin/flutter` (not on default non-interactive `$PATH`).

## 1. Local Setup & Quality Gate

```bash
export FLUTTER=/Users/santiago-jv/development/flutter/bin/flutter
export DART=/Users/santiago-jv/development/flutter/bin/dart

$FLUTTER pub get
$DART format lib test
$DART format --output=none --set-exit-if-changed lib test
$FLUTTER analyze --fatal-infos
$FLUTTER test
```

If any enum or model wire value changed, verify `test/domain_enums_and_architecture_test.dart` passes (it enforces both wire parity and zero raw domain string comparisons in `lib/`).

## 2. Syncing Contract with `goldvault-api`

Detailed guide: [../.agents/skills/sync-api-contract/SKILL.md](../.agents/skills/sync-api-contract/SKILL.md).

1. Update enums in `../goldvault-api/app/domain/enums.py` first.
2. Mirror exact `.wireValue` strings in `lib/models/enums.dart`.
3. Update `CloudSnapshot` / `ApiCloudAdapter` in `lib/services/cloud_adapter.dart` and models in `lib/models/models.dart`.
4. Run both repositories' full test suites before committing.

## 3. Signed Commit Workflow

```bash
# Always stage explicit files — never stage build/, marketing/, or pubspec.lock
git status -s
git add lib/ test/ GEMINI.md .gemini/ docs/
git commit -S -m "refactor(enums): replace raw domain strings with typed enums"
git log -1 --show-signature
git push origin master
```

Never pass `--no-gpg-sign` and never use `gh` CLI.

## 4. Release Workflow (`vX.Y.Z`)

Detailed guide: [../.agents/skills/release-goldvault/SKILL.md](../.agents/skills/release-goldvault/SKILL.md).

1. Bump `version: X.Y.Z+BUILD` in `pubspec.yaml`.
2. Run:
   ```bash
   RELEASE_TAG=vX.Y.Z python3 scripts/check_release_version.py
   ```
3. Run the full quality gate (Section 1).
4. Commit and sign tag:
   ```bash
   git add pubspec.yaml
   git commit -S -m "chore(release): bump version to vX.Y.Z"
   git tag -s vX.Y.Z -m "Release vX.Y.Z: <summary>"
   git push origin master vX.Y.Z
   ```
5. `.github/workflows/build-apk.yml` automatically validates, builds APK / Web / unsigned IPA / DMG / EXE, deploys Web to `https://goldvault-app.vercel.app`, and publishes the GitHub Release.

## 5. Troubleshooting

- **`flutter: command not found`**: Always invoke `/Users/santiago-jv/development/flutter/bin/flutter` and `/Users/santiago-jv/development/flutter/bin/dart`.
- **Raw string test failure**: Replace `== 'paid'`, `== 'expense'`, etc. with the corresponding getter on `MovementModel`, `AccountItem`, `PendingSyncOp`, or `MovementFilter`.
- **`RenderFlex` overflow at `360px`**: Wrap dynamic text in `Expanded`/`Flexible` with `TextOverflow.ellipsis` or numeric readouts in `FittedBox(fit: BoxFit.scaleDown)`.
