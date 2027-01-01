<p align="center">
  <img src="assets/icons/app/app_icon_512.png" alt="Dungeon Mode: The Escape" width="160" />
</p>

<h1 align="center">Dungeon Mode: The Escape</h1>

<p align="center">
  <strong>A 3D Fantasy Action-Adventure Dungeon Escape Game</strong><br />
  Built with Godot 4.8 &amp; Sculta 3D &nbsp;•&nbsp; <strong>Developer: Jinsu J</strong>
</p>

---

## Overview

Trapped deep beneath a sealed fortress, Alden must fight through **7 handcrafted acts**, **52 interconnected rooms**, deadly traps, and **6 multi-phase bosses** to break the seals and reach the golden Escape Portal.

- **Campaign Mode:** Explore 7 distinct biomes (Stone Vaults, Molten Causeway, Ossuary Crypts, Frozen Catacombs, Abyssal Forge, Blighted Mire, and Astral Sanctum) across **Easy**, **Hard**, and **Hell** difficulties.
- **Pre-Play Story Flashback & Finale Surprise:** Watch a quick atmospheric story flashback before starting, and unlock a secret post-game reward & cliffhanger reveal upon escaping.
- **Extra Modes:** **Endless Abyss** (procedural endless descent), **Boss Rush** (6-boss gauntlet with medals), and **New Game+**.
- **Cross-Platform Experience:** Full Desktop (Windows, macOS, Linux) and responsive **Android** touch gameplay (launcher title: **Dungeon Mode**).

---

## Controls (Desktop)

| Action | Key / Input |
|---|---|
| Move | `W A S D` / Arrow Keys |
| Light / Heavy Attack | `Left Click` / `Right Click` |
| Jump | `Space` |
| Block / Guard | `Q` |
| Interact / Use | `E` or `F` |
| Use Health Potion | `R` |
| Abilities (Spin / Fireball / Shield / Dash) | `1` `2` `3` `4` |
| Lock-On Target | `L` / Middle Click |
| Map | `M` *(also clickable in top-right HUD)* |
| Gear / Inventory | `I` *(also clickable in top-right HUD)* |
| Quests | `J` *(also clickable in top-right HUD)* |
| Pause | `ESC` *(also clickable in top-right HUD)* |

---

## Downloads & Automated Releases

All official builds are built and published automatically via **GitHub Actions** on every semantic version tag (`v*.*.*`)—no local exports required:

- **Windows Installer (`.exe`)** — Inno Setup installer with Start Menu & Desktop shortcuts
- **Windows Portable (`.zip`)** — Standalone `x86_64` executable
- **Microsoft Store / MSIX (`.msix`)** — Windows 10/11 Store-ready package
- **Android ARM64 (`.apk`)** — Lean 64-bit (`arm64-v8a`) APK for modern Android devices
- **Android Universal (`.apk`)** — Broad-compatibility (`armeabi-v7a` + `arm64-v8a`) APK
- **macOS Universal (`.dmg`)** — Apple Silicon & Intel `.app` bundle
- **Linux (`.tar.gz`)** — Standalone `x86_64` binary with `.desktop` launcher & icon

Check the **[Releases](../../releases)** tab for the latest packages and `SHA256SUMS.txt`.

### Triggering a New Release
```bash
node tools/sync_version.mjs 1.0.0
git add -A && git commit -m "release: v1.0.0"
git tag v1.0.0
git push origin main --tags
```
Or run **Actions → Build & Release Dungeon Mode → Run workflow** manually in GitHub.

### Optional Release Signing Secrets (GitHub Repository Secrets)
The workflow builds all 7 packages out-of-the-box without secrets (using an ephemeral Android keystore and an unsigned Partner-Center-ready MSIX). To sign releases with your own production keys, add:
- **Android:** `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`
- **Microsoft Store / MSIX:** `MSIX_PACKAGE_NAME`, `MSIX_PUBLISHER`, `MSIX_CERT_BASE64`, `MSIX_CERT_PASSWORD`

---

## Local Development & Tests

Requires **Godot 4.8-stable** and **Node.js 20+**:

```bash
# Import assets & run automated headless unit tests
godot --headless --path . --import
godot --headless --path . res://tests/test_suite.tscn
godot --headless --path . res://tests/test_desktop_e2e.tscn
```

---

## Credits & Licensing

- **Developer:** Jinsu J
- See [ASSET_LICENCES.md](ASSET_LICENCES.md) for the original asset ownership ledger and CC0 third-party asset list, and [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) for Godot Engine MIT notices.
