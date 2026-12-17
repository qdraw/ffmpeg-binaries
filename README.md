# ffmpeg-binaries

Minimal, hardened FFmpeg builds (see `.github/workflows/build.yml` for the configure flags) for
linux-x64, linux-arm64, linux-armhf, macos-x64, macos-arm64 and windows-x64.exe.

## How versions are kept up to date

1. `FFMPEG_VERSION` holds the FFmpeg tag to build (e.g. `n7.1.1`).
2. `update-ffmpeg.yml` runs weekly (Mondays) and finds the newest **stable** FFmpeg tag
   (`nX.Y` / `nX.Y.Z`, no `-dev`/`-rc`). If it is newer, it opens a PR bumping `FFMPEG_VERSION`.
3. `build.yml` builds all six targets on that PR (including linkage and smoke checks).
4. Merging the PR to `master` builds again and publishes a release named `ffmpeg-<version>`.
   If a release for that version already exists, nothing is published.

Pushing a `v*` tag also builds and publishes a release with that tag name. Builds can be started
manually (Actions → Build FFmpeg → Run workflow) with an optional FFmpeg tag override.

## Required setup

### Secret: `FFMPEG_BINARIES_UPDATE_PAT` (required for automatic updates)

Pull requests and pushes made with the default `GITHUB_TOKEN` do **not** trigger other workflows,
so the update PR would never get its build. The update workflow therefore needs a personal token.

Create a **fine-grained personal access token** (GitHub → Settings → Developer settings →
Personal access tokens → Fine-grained tokens):

- Resource owner: the account/org that owns this repository
- Repository access: *Only select repositories* → this repository
- Repository permissions:
  - **Contents: Read and write** (push the bump branch)
  - **Pull requests: Read and write** (open the PR)
  - Metadata: Read-only (added automatically)
- Set an expiry (e.g. 1 year) and put a reminder in your calendar; when it expires the weekly
  job fails.

Store it as a repository secret named `FFMPEG_BINARIES_UPDATE_PAT` (Settings → Secrets and variables → Actions).
Alternatively use a GitHub App token with the same permissions.

### Tokens that need no setup

- The release job uses the built-in `GITHUB_TOKEN` with `contents: write` (declared in
  `build.yml`).

### Optional variable: `FFMPEG_TRACK`

Repository variable to stay on one release line, e.g. `n7.1` (only 7.1.x) or `n7` (any 7.x).
Leave it unset to follow the newest stable release, including new major versions.
