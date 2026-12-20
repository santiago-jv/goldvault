---
name: release-goldvault
description: Runbook to bump pubspec.yaml, verify format/analyze/tests and release version lockstep, create a signed SSH commit and signed annotated tag vX.Y.Z, and push to trigger multi-platform builds and Vercel web production deploy.
---

# Runbook: Release GoldVault (`goldvault`)

Follow these steps in order whenever cutting a new GoldVault app release.

## 1. Bump Version in `pubspec.yaml`
Update `version: X.Y.Z+BUILD` (increment both semantic version and integer build number `+BUILD`).

## 2. Run Full Flutter Quality Gate
Use full SDK paths (not on default `$PATH` in non-interactive shells):
```bash
cd /Users/santiago-jv/Desktop/personal/projects/goldvault
/Users/santiago-jv/development/flutter/bin/dart format lib test
/Users/santiago-jv/development/flutter/bin/dart format --output=none --set-exit-if-changed lib test
/Users/santiago-jv/development/flutter/bin/flutter analyze --fatal-infos
/Users/santiago-jv/development/flutter/bin/flutter test
RELEASE_TAG=vX.Y.Z python3 scripts/check_release_version.py
```

## 3. Stage Only Tracked Source Files (Clean Hygiene)
NEVER stage `build/`, `marketing/`, or `pubspec.lock`.
```bash
git status --short
git add lib/ test/ pubspec.yaml AGENTS.md .agents/
```

## 4. Create Signed Commit & Signed Annotated Release Tag
```bash
git commit -S -m "<type>: <concise English summary>"
git log -1 --show-signature
git tag -s vX.Y.Z -m "Release vX.Y.Z: <concise summary>"
git tag -v vX.Y.Z
```
Verify both outputs show `Good "git" signature`. NEVER use `--no-gpg-sign`.

## 5. Push Branch & Tag Over SSH
```bash
git push origin master
git push origin vX.Y.Z
```
Pushing `vX.Y.Z` automatically triggers `.github/workflows/build-apk.yml` to build Android APK, Web, iOS unsigned IPA, macOS DMG, Windows EXE, deploy Web to `https://goldvault-app.vercel.app`, and publish the GitHub Release.
