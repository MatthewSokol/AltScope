# Releasing AltScope

AltScope ships to CurseForge from a git tag. Versions are plain `X.Y.Z`; the first full release is 1.0.0, and every
version before it ships as a Beta.

**Beta, then promote:** every candidate ships as a **Beta** (`CF_RELEASE_TYPE` stays `beta`), pushed by Claude once
its `[beta]` rows in TESTING.md pass (the owner's standing OK, unless the check shows a blocking bug in core
functionality, the upgrade or the new functionality). A Beta reaches only players who opt in (CurseForge app or
WowUp: the addon's release type or channel set to Beta). After each upload the Release workflow makes a GitHub
prerelease for the tag with the zip and a `CurseForge file: <id>` line, since CurseForge's API can't list a project's
files. **Promoting** that Beta to Release needs the owner's go-ahead, and keeps the same file and version:
`gh workflow run promote.yml -f version=x.y.z -f dry_run=false` (`.github/workflows/promote.yml`) finds the id in the
GitHub release, switches the CurseForge file to Release (`tools/cf-promote.js`, the upload API's `update-file`) and
marks the GitHub release as a full release. Its default dry run only finds the id and checks the token.

## Steps

- 1 Merge the unit's PRs and make its candidate: `pipeline.js candidate <level>` (dev-routine).
- 2 Pass the candidate's `[beta]` rows in TESTING.md.
- 3 Tag the candidate commit on main with a lightweight tag and push it by name: `git tag vX.Y.Z <commit>`, then
   `git push origin vX.Y.Z`. Never `--tags`, and never an annotated tag (it records the real time).
- 4 The Release workflow (`.github/workflows/release.yml`) checks, builds with `package.ps1`, checks the zip, uploads
   it to CurseForge as a Beta, makes the GitHub prerelease, and lists on its summary page what's left by hand: the
   Description if README.md changed, the Images tab if the screenshots changed (the API can't edit either).
- 5 To promote to Release, on the owner's go-ahead: run `promote.yml` as a dry run, then with `dry_run=false`.

## Setup (once)

- 6 Repository variables: `CF_GAME_VERSION=1.60.1` (WoW Forever) and `CF_RELEASE_TYPE=beta`.
- 7 The secret `CF_API_KEY`: the owner's CurseForge API token, added on GitHub (Settings > Secrets and variables >
  Actions). Claude never handles it.
- 8 `## X-Curse-Project-ID` in the TOC (or a `CF_PROJECT_ID` variable).
- 9 CurseForge's own GitHub packaging webhook stays disconnected: the Release workflow is the only uploader.
- 10 A dry run (`gh workflow run release.yml`, or a branch push that touches the release files) builds and checks
  everything and uploads nothing.
