# Microsoft Store Partner Center Submission Kit — Dungeon Mode: The Escape

Ready-to-copy listing details, system requirements, graphics checklist, and MSIX build steps for submitting **Dungeon Mode: The Escape** to Microsoft Partner Center.

---

## 1. Core Store Identity & Classification

| Partner Center Field | Value |
|---|---|
| **Product Name** | `Dungeon Mode: The Escape` |
| **Publisher / Developer** | `Jinsu J` |
| **Category** | `Games` → `Action & adventure` |
| **Pricing** | `Free` (No in-app purchases, no ads) |
| **Website URL** | `https://jinsu-2005.github.io/Dungeon-Mode-The-Escape-Game/` |
| **Privacy Policy URL** | `https://jinsu-2005.github.io/Dungeon-Mode-The-Escape-Game/privacy.html` |
| **Support URL** | `https://github.com/jinsu-2005/Dungeon-Mode-The-Escape-Game/issues` |

---

## 2. Short Description *(173 / 200 characters max)*

```text
Trapped beneath a sealed fortress, fight through 7 handcrafted acts, 52 rooms, and 6 bosses to escape. Offline 3D dungeon action with Boss Rush, Endless Abyss, and zero ads.
```

---

## 3. Full Store Description

```text
Trapped deep beneath a sealed fortress, Alden has only one way out: fight straight up through the dungeon and reach the golden Escape Portal.

Dungeon Mode: The Escape is a 3D fantasy action-adventure dungeon crawler built for fast combat, rewarding exploration, and pure offline play. Slash through enemies, time your blocks and skills, dodge deadly traps, upgrade your gear, and face 6 multi-phase bosses standing between you and freedom.

EXPLORE 7 DISTINCT ACTS
Battle across 52 handcrafted rooms spanning 7 unique biomes — Stone Vaults, Molten Causeway, Ossuary Crypts, Frozen Catacombs, Abyssal Forge, Blighted Mire, and Astral Sanctum. Every act brings new hazards, enemies, quests, loot chests, and a boss waiting at the end.

STORY FLASHBACK & FINALE SURPRISE
Start with a quick atmospheric story flashback that sets up Alden's capture, then fight all the way to the Escape Portal to unlock a hidden post-game reward and finale cliffhanger.

REPLAYABLE MODES & DIFFICULTIES
Choose Easy, Hard, or Hell to match your playstyle. Once you clear the dungeon — or whenever you want a fresh challenge — jump into:
• Boss Rush: Take on all 6 bosses back-to-back and earn completion medals.
• Endless Abyss: Descend through procedural dungeon floors as far as you can survive.
• New Game+: Carry your experience into a tougher run.

PLAY YOUR WAY — 100% OFFLINE
• Full Keyboard & Mouse and Game Controller support on Windows 10 & 11.
• Completely offline single-player experience with local save files.
• Free to play with zero ads, zero microtransactions, and zero telemetry or tracking.
```

---

## 4. Key Product Features *(6 Store Feature Slots)*

1. `7 handcrafted acts and 52 dungeon rooms filled with traps, secrets, and loot`
2. `6 multi-phase boss battles across distinct dark fantasy biomes`
3. `Pre-play story flashback plus an unlockable post-game finale surprise`
4. `Easy, Hard, and Hell difficulties plus Boss Rush, Endless Abyss, and New Game+`
5. `Full keyboard, mouse, and game controller support on Windows 10 and 11`
6. `100% offline and free with zero ads, zero tracking, and local saves`

---

## 5. Search Terms *(7 Store Keywords — Max 7 allowed, ≤ 30 chars each)*

1. `dungeon crawler`
2. `3D action adventure`
3. `offline RPG`
4. `boss rush`
5. `fantasy hack and slash`
6. `indie dungeon game`
7. `single player action`

---

## 6. System Requirements (Windows 10 / 11 x64)

| Component | Minimum | Recommended |
|---|---|---|
| **Operating System** | Windows 10 version 2004 (Build 19041.0) or higher (64-bit) | Windows 10 (64-bit) or Windows 11 (64-bit) |
| **Architecture** | x64 | x64 |
| **Processor** | Dual-core 64-bit CPU (Intel Core i3 / AMD Ryzen 3 or equivalent) | Quad-core 64-bit CPU (Intel Core i5 / AMD Ryzen 5 or better) |
| **Memory** | 4 GB RAM | 8 GB RAM |
| **Graphics** | Direct3D 12 or Vulkan 1.2 compatible GPU with 2 GB VRAM (e.g., Intel UHD 630 / NVIDIA GTX 750 Ti / AMD RX 460) | Dedicated Direct3D 12 / Vulkan GPU with 4 GB VRAM (e.g., NVIDIA GTX 1060 / AMD RX 580 or better) |
| **Storage** | 500 MB available space | 500 MB available SSD space |
| **Input** | Keyboard & Mouse (Game Controller optional) | Keyboard & Mouse or Xbox / XInput Controller |

---

## 7. Store Graphics & Screenshots Checklist

### Desktop Screenshots (`packaging/ms_store/screenshots/`)
Upload all 5 captured 1920×1080 (16:9) PNG screenshots under **Store listings → English (United States) → Screenshots → Desktop**:

- [ ] `packaging/ms_store/screenshots/01_main_menu_1920x1080.png` — *Main Menu & Title Screen*
- [ ] `packaging/ms_store/screenshots/02_guard_barracks_1920x1080.png` — *Stone Vaults / Guard Barracks*
- [ ] `packaging/ms_store/screenshots/03_frozen_catacombs_boss_1920x1080.png` — *Frozen Catacombs Boss Battle*
- [ ] `packaging/ms_store/screenshots/04_molten_causeway_1920x1080.png` — *Molten Causeway Dungeon*
- [ ] `packaging/ms_store/screenshots/05_astral_sanctum_boss_1920x1080.png` — *Astral Sanctum Boss Battle*

### Promotional & Store Logos (`packaging/ms_store/promotional/` & `packaging/msix/Assets/`)
Upload the matching promotional images from `packaging/ms_store/promotional/` under **Store logos & artwork**:

- [ ] **Poster Art (2:3)** — `packaging/ms_store/promotional/720x1080_Poster_Art.png` (`720 × 1080`)
- [ ] **Box Art (1:1)** — `packaging/ms_store/promotional/1080x1080_Box_Art.png` (`1080 × 1080`)
- [ ] **Super Hero Art (16:9)** — `packaging/ms_store/promotional/1920x1080_Hero_Art.png` (`1920 × 1080`)
- [ ] **Featured Promo Art (16:9)** — `packaging/ms_store/promotional/1920x1080_Action_Showcase.png` (`1920 × 1080`)
- [ ] **App Tile & Splash Assets** — Already embedded inside the `.msix` from `packaging/msix/Assets/` (`StoreLogo`, `Square44x44Logo`, `Square150x150Logo`, `Wide310x150Logo`, `Square310x310Logo`, `SplashScreen`)

---

## 8. MSIX Package & GitHub Actions Store Build Checklist

The `.github/workflows/release.yml` workflow automatically builds `Dungeon-Mode-The-Escape-v<version>-Windows-x64.msix` using `packaging/msix/AppxManifest.xml`. Before uploading to Partner Center, plug your reserved Microsoft Store identity values into GitHub Secrets so the `.msix` matches your Partner Center account automatically:

1. **Reserve the App Name** in Microsoft Partner Center (`Dungeon Mode: The Escape`).
2. Open **Product Management → Product Identity** in Partner Center and copy:
   - `Package/Identity/Name` (for example: `12345JinsuJ.DungeonModeTheEscape`)
   - `Package/Identity/Publisher` (for example: `CN=XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX`)
3. In your GitHub repository, open **Settings → Secrets and variables → Actions → New repository secret** and add:
   - `MSIX_PACKAGE_NAME` → paste your exact `Package/Identity/Name`
   - `MSIX_PUBLISHER` → paste your exact `Package/Identity/Publisher`
   *(Optional: `MSIX_CERT_BASE64` and `MSIX_CERT_PASSWORD` are only needed for self-signed sideloading — Microsoft Partner Center signs Store `.msix` packages automatically during certification.)*
4. **Trigger a build** by pushing a version tag (e.g. `v1.0.0`) or running **Actions → Build & Release Dungeon Mode → Run workflow**.
5. **Download** `Dungeon-Mode-The-Escape-v1.0.0-Windows-x64.msix` from the release artifacts and upload it under **Packages** in Partner Center.
6. Confirm **Device Families**: check **Windows 10/11 Desktop** (`x64`).

### Quick Partner Center Questionnaire Reference

- **Age Rating (IARC):** Fantasy combat / mild fantasy violence only; no blood/gore realism, no profanity, no gambling, no user-to-user chat, no online multiplayer, no in-app purchases, no ads.
- **Privacy & Data Collection:** Collects **no** personal data, analytics, or telemetry. All save data stays locally on the user's Windows device.
- **Notes for Certification (optional helpful note):**
  > `Dungeon Mode: The Escape` is a standalone offline single-player 3D game built with Godot Engine. It uses `runFullTrust` solely to launch the packaged desktop game binary and stores save data locally with no network calls or background services.
