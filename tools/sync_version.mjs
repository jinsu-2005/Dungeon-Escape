// Version Synchronization Helper for Dungeon Mode: The Escape
// Usage: node tools/sync_version.mjs <semver> [androidVersionCode]
// Example: node tools/sync_version.mjs 1.0.0 10

import fs from "node:fs";
import path from "node:path";

const rawArg = (process.argv[2] || "").replace(/^v/i, "").trim();
if (!/^\d+\.\d+\.\d+$/.test(rawArg)) {
  console.error("Usage: node tools/sync_version.mjs <major.minor.patch> [androidVersionCode]");
  process.exit(1);
}

const [maj, min, pat] = rawArg.split(".").map(Number);
// Default Android versionCode starts at 10 for v1.0.0 and scales monotonically for every semver bump
const computedCode = maj * 10000 + min * 100 + pat - 9990;
const versionCode = process.argv[3] ? Number(process.argv[3]) : Math.max(10, computedCode);
const winQuad = `${rawArg}.0`;
const root = process.cwd();

function patchFile(relPath, replacer) {
  const full = path.join(root, relPath);
  if (!fs.existsSync(full)) return;
  const before = fs.readFileSync(full, "utf8");
  const after = replacer(before);
  if (before !== after) {
    fs.writeFileSync(full, after, "utf8");
    console.log(`[VersionSync] Updated ${relPath} -> v${rawArg} (code ${versionCode})`);
  }
}

patchFile("project.godot", (s) =>
  s.replace(/config\/version="[^"]*"/, `config/version="${rawArg}"`)
);

patchFile("export_presets.cfg", (s) =>
  s
    .replace(/application\/file_version="[^"]*"/g, `application/file_version="${winQuad}"`)
    .replace(/application\/product_version="[^"]*"/g, `application/product_version="${winQuad}"`)
    .replace(/version\/code=\d+/g, `version/code=${versionCode}`)
    .replace(/version\/name="[^"]*"/g, `version/name="${rawArg}"`)
    .replace(/application\/short_version="[^"]*"/g, `application/short_version="${rawArg}"`)
    .replace(/application\/version="[^"]*"/g, `application/version="${rawArg}"`)
);

patchFile("scripts/ui/main_menu.gd", (s) =>
  s.replace(/ver\.text = "v\d+\.\d+\.\d+/, `ver.text = "v${rawArg}`)
);

patchFile("packaging/windows/installer.iss", (s) =>
  s.replace(/#define AppVersion "[^"]*"/, `#define AppVersion "${rawArg}"`)
);

patchFile("packaging/msix/AppxManifest.xml", (s) =>
  s.replace(/Version="\d+\.\d+\.\d+\.\d+"/, `Version="${winQuad}"`)
);

console.log(`[VersionSync] Complete: v${rawArg} (Windows/MSIX ${winQuad}, Android versionCode ${versionCode})`);
