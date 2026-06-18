# Git Setup Notes

This project is ready to become a private Git repository. The safest first milestone is source control only; remote publishing and release automation can come next.

## Local Repo

This workspace has already been initialized on the `main` branch. If you are
repeating this setup in a fresh copy, initialize the repo first:

```powershell
git init -b main
git config --global --add safe.directory <path-to-project>
```

Stage the source import:

```powershell
git add .
git status --short
git commit -m "Initial Spirit Stone Remake source import"
```

Before committing, review `git status --short` and make sure no generated
folders, APKs, EXEs, ZIPs, signing keys, or local scratch files are staged. The
current `.gitignore` keeps build output, Godot import caches, Android build
folders, local secrets, temporary captures, and one-off scratch files out of the
import.

## Remote Repo

Recommended remote settings:

- Visibility: private
- Repo name: `godot-spirit-stone-remake`
- Large build artifacts: GitHub Releases, not git commits
- Main branch: `main`

After creating the remote:

```powershell
git branch -M main
git remote add origin https://github.com/<owner>/godot-spirit-stone-remake.git
git push -u origin main
```

## Release Artifacts

Use GitHub Releases for files like:

```text
SpiritStone-android-v0.1.0.apk
SpiritStone-windows-v0.1.0.zip
version.json
SHA256SUMS.txt
```

The Notice tab now has an Update Center that reads a release manifest, compares
the current build version, and opens the matching platform download.

After the private GitHub repo exists, set these fields in
`data/update/update_config.json`:

```json
{
  "manifest_url": "https://github.com/sogyboi/game1/releases/latest/download/release_manifest.json",
  "release_page_url": "https://github.com/sogyboi/game1/releases"
}
```

The included GitHub Actions skeleton publishes `release_manifest.json`,
`SHA256SUMS.txt`, the APK, and the Windows ZIP on version tags like
`v0.4.1-alpha`.

## Android Notes

Android updates require:

- same package name
- higher `version/code`
- same signing certificate
- Android Internet permission enabled in the export preset
- user confirmation through the system installer for sideloaded builds

The game can open the APK download from the Notice tab, but Android still owns
the final install confirmation.

Do not put signing keys or passwords in git.

## Windows Notes

Use a separate updater/launcher for Windows. The running game should download and verify the update, then hand off to the launcher so it can close the game, replace files, and relaunch.

For this first pass, the Notice tab opens the Windows ZIP/release page. A later
launcher can automate close, replace, and relaunch.
