## CI + Release workflow (simple guide)

This repo uses GitHub Actions (`.github/workflows/build.yml`) to:

- Build a ZIP artifact for every PR / branch push (**CI build**)
- Build and publish a GitHub Release when you push a version tag (**release build**)
- Optionally create a **pre-release** (safe “test release”) when the tag is not on the default branch

This document explains:

- When a release is built
- How to trigger a **real release**
- How to trigger a **pre-release**
- How to test CI/workflow changes safely

---

## What runs when (high-level)

### CI build (“build” job)

Runs when:

- You push commits to `master`/`main`
- You open/update a PR targeting `master`/`main`
- You manually click **Run workflow** (workflow_dispatch) on any branch

Does:

- Builds the Magisk module ZIP using `build.sh`
- Uploads the ZIP as a workflow artifact

Does **not**:

- Create a GitHub Release
- Update `module.prop`/`update.json`/`CHANGELOG.md`
- Create PRs

### Release build (“release” job)

Runs when:

- You push a git tag that matches `v*` (example: `v1.0.4`)

Does:

- Updates version files (in the runner workspace)
- Builds ZIP
- Publishes a GitHub Release with the ZIP + `update.json`
- If this tag is on the default branch: opens a version-bump PR and enables auto-merge

---

## Important rules for tags (versions)

### Use numeric `v*` tags only

The workflow assumes tags are numeric, for example:

- Good: `v1.0.4`
- Good (prerelease/test style): `v1.0.4.99`
- Avoid: `v1.0.4-rc1` (this breaks `versionCode` generation, because `versionCode` must be an integer)

### `versionCode` generation

`versionCode` is created by removing `v` and dots from the tag:

- `v1.0.4` → `104`
- `v1.2.30` → `1230`
- `v1.0.4.99` → `10499`

---

## How to trigger a real release (stable release)

### Preconditions

- Your release commit must be on the **default branch** (currently `master`)
- Working tree should be clean
- You should already have pushed the commits you want included

### Step-by-step (PowerShell)

```powershell
# From a repo clone:
cd path\to\tcp-buffer-boost

git checkout master
git pull --ff-only

# Pick the next version
git tag -a v1.0.5 -m "Release v1.0.5"
git push origin v1.0.5
```

### Step-by-step (bash)

```bash
cd path/to/tcp-buffer-boost

git checkout master
git pull --ff-only

git tag -a v1.0.5 -m "Release v1.0.5"
git push origin v1.0.5
```

### What will happen automatically

When you push the tag:

- The **release job runs** (CI build job is skipped for tags).
- It updates these files in the runner workspace:
  - `module/module.prop` (`version=` + `versionCode=`)
  - `update.json` (points to the ZIP in this tag’s GitHub Release)
  - `CHANGELOG.md` (new entry generated from commits)
- It builds `TCP_Buffer_Boost_<tag>.zip`
- It creates a **GitHub Release** for that tag and uploads:
  - `TCP_Buffer_Boost_<tag>.zip`
  - `update.json`
- Because the tag commit is on the default branch, the workflow then:
  - Creates a branch `version-bump/<tag>`
  - Opens a PR into the default branch
  - Enables auto-merge (squash)
  - Deletes the `version-bump/<tag>` branch after the PR merges

Result: `master` ends up containing the updated `module.prop`, `update.json`, and `CHANGELOG.md`.

---

## How to trigger a pre-release (safe test release)

“Pre-release” is meant for testing the release pipeline or sharing a test build **without** changing `master`.

### How it works

The workflow checks whether the tag commit is contained in the default branch history:

- If **yes** → stable release behavior (creates version-bump PR)
- If **no** → it marks the GitHub Release as **pre-release** and **skips** the version-bump PR

### Step-by-step (PowerShell)

```powershell
cd path\to\tcp-buffer-boost

# Create a feature branch and commit something you want to test
git checkout -b test/prerelease-pipeline
# ... make changes ...
git commit -am "test: prerelease pipeline"
git push -u origin test/prerelease-pipeline

# Create a numeric prerelease tag from THIS branch/commit
git tag -a v1.0.5.99 -m "Pre-release test v1.0.5.99"
git push origin v1.0.5.99
```

### What to expect

- A GitHub Release `v1.0.5.99` will be created as **pre-release**
- ZIP + `update.json` will be attached
- No version-bump PR will be created
- `master` will not be modified

### Why this is safe for OTA

`module/module.prop` points `updateJson` to `.../releases/latest/download/update.json`.

GitHub’s `releases/latest` does **not** pick pre-releases, so OTA stays on the last stable release.

---

## How to test CI/workflow changes (recommended)

### Goal

Validate changes to `.github/workflows/build.yml` without cutting a real release.

### Option A (recommended): open a PR

1. Create a branch and push workflow changes.
2. Open a PR into `master`.
3. GitHub Actions will run the **build** job.
4. Confirm:
   - build job ✅
   - release job is skipped ✅

### Option B: manual workflow_dispatch run

1. Push your branch.
2. Go to GitHub → **Actions** → **Build Magisk Module**
3. Click **Run workflow**
4. Pick your branch

This will run the **build** job and upload an artifact.

### Where to find the artifact

1. Go to GitHub → **Actions**
2. Click the workflow run
3. Scroll to **Artifacts**
4. Download the ZIP artifact

### What artifact you get

- The CI job uploads a ZIP artifact.
- The artifact name includes `-dev` (example: `TCP_Buffer_Boost_v1.0.4-dev`).
- The ZIP filename inside the artifact is produced by `build.sh` and uses the `version=` from `module/module.prop`.

---

## Changelog generation (release job)

On tag releases, the workflow auto-generates a changelog entry using commit messages.

- It finds the previous tag and lists commits since then.
- It ignores merge commits.
- It ignores commits containing `[version-bump]` (so the auto-generated PR merge doesn’t pollute the next release notes).

Commit message categories:

- `feat:` → **Added**
- `fix:` → **Fixed**
- `chore:`, `refactor:`, `perf:`, `style:`, `docs:`, `test:`, `ci:`, `build:` → **Changed**
- anything else → **Other**

---

## Cleanup (mistakes happen)

### Delete a bad tag + release

If you accidentally pushed a wrong tag, you can remove it:

- Delete the GitHub Release and remote tag (GitHub CLI):

```bash
gh release delete v1.0.5 --yes --cleanup-tag
```

- Delete your local tag too:

```bash
git tag -d v1.0.5
```

---

## Troubleshooting (common issues)

### Release job didn’t run

- Make sure you pushed a tag that matches `v*` (example: `v1.0.5`)
- Make sure the tag exists on GitHub (`git push origin <tag>`)

### Version-bump PR not created on a stable tag

- If the tag was created from a commit not reachable from the default branch, it is treated as a pre-release test and skips the PR.
- Confirm the tag commit is on `master`:
  - `git branch --contains <tag>`

### Auto-merge didn’t happen / branch wasn’t deleted

Auto-merge can be blocked by:

- Required reviews / branch protection rules
- Required checks not passing
- Repository settings disabling auto-merge

In that case the PR will still be created, but you may need to merge it manually.

---

## Where to look in the repo

- Workflow: `.github/workflows/build.yml`
- Build scripts: `build.sh` (bash) / `build.ps1` (PowerShell)
- Module metadata: `module/module.prop`
- OTA metadata: `update.json`
- Human-facing changelog: `CHANGELOG.md`

