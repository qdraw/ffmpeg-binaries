# ffmpeg-binaries

Minimal, hardened FFmpeg builds (see `.github/workflows/build.yml` for the configure flags) for
linux-x64, linux-arm64, linux-armhf, macos-x64, macos-arm64 and windows-x64.exe.

## Release flow

```mermaid
flowchart TD
    A[Weekly schedule / manual run<br/>update-ffmpeg.yml] --> B{Newer stable<br/>FFmpeg tag?}
    B -- no --> Z[Nothing to do]
    B -- yes --> C[Open PR: bump FFMPEG_VERSION]
    C --> D[build.yml on PR:<br/>build + linkage check + smoke tests]
    D --> E{Review and merge}
    E --> F[tag-release.yml:<br/>create tag vVERSION]
    F --> G[build.yml on tag:<br/>build + test]
    G --> H[release job:<br/>GitHub release with binaries + sha256]
```

1. `FFMPEG_VERSION` holds the FFmpeg tag to build (e.g. `v7.1.1`; FFmpeg's own git tag is `n7.1.1`, the workflows convert). It is the single source of truth.
2. **Check** - `update-ffmpeg.yml` runs weekly (Mondays 06:17 UTC) and finds the newest **stable**
   FFmpeg tag (`nX.Y` / `nX.Y.Z`; no `-dev`/`-rc`). If it is newer than `FFMPEG_VERSION`, it opens
   a PR `Update FFmpeg to <tag>` on branch `update-ffmpeg-<tag>` (skipped if that branch exists).
3. **Verify** - `build.yml` runs on the PR: builds all six targets, checks linkage (Linux fully
   static, macOS only system libraries, Windows only system DLLs) and smoke-tests the binaries
   natively (linux-x64, macos-arm64, macos-x64 via Rosetta, windows-x64.exe).
4. **Approve** - you review and merge the PR. Merging is the approval step.
5. **Tag** - the merge changes `FFMPEG_VERSION`, which triggers `tag-release.yml`. It creates the
   annotated tag with the same name as `FFMPEG_VERSION` (e.g. `v7.1.1`). Skipped if the tag exists.
6. **Release** - the tag push triggers `build.yml`: build, test, then the `release` job publishes
   a GitHub release named after the tag with all binaries and `.sha256` files. A failed build or
   test means no release.

### Workflows

| Workflow | Triggers | Purpose |
|---|---|---|
| `update-ffmpeg.yml` | weekly, manual | Detect a new stable FFmpeg and open the bump PR |
| `build.yml` | PR, push to `master`, tags `v*`, manual | Build, check and test; release on tag pushes only |
| `tag-release.yml` | push to `master` touching `FFMPEG_VERSION`, manual | Create the `v<version>` tag |

Pushes to `master` build and test but never release. Only tag pushes publish releases.

### Manual operation

- **Build another version without releasing:** Actions -> Build FFmpeg -> Run workflow, and enter
  a version such as `v7.1.1` (`n7.1.1` also works; empty uses `FFMPEG_VERSION`). Artifacts are attached to the run.
- **Release a specific FFmpeg version:** change `FFMPEG_VERSION` via a PR; the flow does the rest.
- **Release by hand:** push a tag `v*` (e.g. `v7.1.1`); it builds the version in `FFMPEG_VERSION`
  and publishes a release with that tag name.
- **Check for updates now:** Actions -> Update FFmpeg version -> Run workflow.

### Recovery

- **Build or tests failed after tagging:** no release was created, but the tag exists. Fix the
  problem on `master`, delete the tag (`git push origin :refs/tags/v<version>`), then run
  Actions -> Tag FFmpeg release (or re-run the failed tag build if no code change was needed).
- **Release was published but is bad:** delete the release and the tag, fix, and re-tag the same way.
- **Weekly job fails at checkout with `Input required and not supplied: token`:** the
  `FFMPEG_BINARIES_UPDATE_PAT` secret is missing or misnamed (see below).
- **Weekly job starts failing with 401/403 after months:** the token expired; create a new one and
  update the secret.

## Required setup

### Secret: `FFMPEG_BINARIES_UPDATE_PAT` (required for the automatic flow)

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

It is used by `update-ffmpeg.yml` (open the PR) and `tag-release.yml` (push the tag, so that it starts the release build). Store it as a repository secret named `FFMPEG_BINARIES_UPDATE_PAT` (Settings → Secrets and variables → Actions).
Alternatively use a GitHub App token with the same permissions.

### Tokens that need no setup

- The release job uses the built-in `GITHUB_TOKEN` with `contents: write` (declared in
  `build.yml`).

### Optional variable: `FFMPEG_TRACK`

Repository variable to stay on one release line, e.g. `v7.1` (only 7.1.x) or `v7` (any 7.x).
Leave it unset to follow the newest stable release, including new major versions.
