---
trigger: always_on
---

# Git Signing, Hygiene & Release Rules (`goldvault`)

1. **Personal GitHub Account Only**:
   - `origin` MUST remain `git@github-personal:santiago-jv/goldvault.git` (branch `master`).
   - NEVER use `gh` CLI (authenticated to a different account). Use `git` over SSH only.

2. **Mandatory SSH Signatures on Commits & Release Tags**:
   - Always sign commits (`git commit -S -m "..."`) and annotated release tags (`git tag -s vX.Y.Z -m "..."`).
   - NEVER pass `--no-gpg-sign` or disable `commit.gpgsign`.
   - Always verify `Good "git" signature` via `git log -1 --show-signature`.
   - Always append the Gemini co-author trailer (separated by a blank line) so GitHub renders the official Gemini icon:
     `Co-authored-by: Gemini (Antigravity) <176961590+gemini-code-assist[bot]@users.noreply.github.com>`

3. **Untracked Artifact Hygiene**:
   - NEVER stage or commit `build/`, `marketing/`, or `pubspec.lock`.
   - Always inspect `git status --short` and stage explicit files/folders only.

4. **Release Tag Version Lockstep**:
   - Every user-facing or shippable change on `goldvault` requires bumping `version: X.Y.Z+BUILD` in `pubspec.yaml`, validating with `RELEASE_TAG=vX.Y.Z python3 scripts/check_release_version.py`, and pushing both `master` and signed tag `vX.Y.Z`.
