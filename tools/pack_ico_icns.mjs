// Zero-dependency Windows .ico and macOS .icns binary packer (Node.js)
// Reads PNG frames emitted by tools/build_platform_icons.gd and outputs:
//   - assets/icons/app/app_icon.ico  (multi-size 16..256 PNG-in-ICO)
//   - assets/icons/app/app_icon.icns (multi-size 16..1024 modern PNG-in-ICNS)

import fs from "node:fs";
import path from "node:path";

const root = process.cwd();
const tmpDir = path.join(root, "assets", "icons", "app", "_pack_tmp");
const outDir = path.join(root, "assets", "icons", "app");

function buildIco() {
  const sizes = [16, 24, 32, 48, 64, 128, 256];
  const images = sizes.map((sz) => ({
    sz,
    buf: fs.readFileSync(path.join(tmpDir, `win_${sz}.png`)),
  }));

  const headerSize = 6;
  const entrySize = 16;
  let offset = headerSize + entrySize * images.length;

  const header = Buffer.alloc(headerSize);
  header.writeUInt16LE(0, 0); // Reserved
  header.writeUInt16LE(1, 2); // Type: 1 = ICO
  header.writeUInt16LE(images.length, 4);

  const entries = images.map(({ sz, buf }) => {
    const e = Buffer.alloc(entrySize);
    e.writeUInt8(sz >= 256 ? 0 : sz, 0); // Width (0 = 256)
    e.writeUInt8(sz >= 256 ? 0 : sz, 1); // Height (0 = 256)
    e.writeUInt8(0, 2); // Palette
    e.writeUInt8(0, 3); // Reserved
    e.writeUInt16LE(1, 4); // Color planes
    e.writeUInt16LE(32, 6); // Bits per pixel
    e.writeUInt32LE(buf.length, 8); // Image data size
    e.writeUInt32LE(offset, 12); // Offset
    offset += buf.length;
    return e;
  });

  const ico = Buffer.concat([header, ...entries, ...images.map((i) => i.buf)]);
  const outPath = path.join(outDir, "app_icon.ico");
  fs.writeFileSync(outPath, ico);
  console.log(`[PackIcons] Wrote ${outPath} (${ico.length} bytes, ${sizes.length} sizes)`);
}

function buildIcns() {
  // Modern macOS ICNS PNG icon types (macOS 10.7+ / Apple Silicon universal)
  const mappings = [
    { type: "icp4", file: "mac_16.png" },
    { type: "icp5", file: "mac_32.png" },
    { type: "icp6", file: "mac_64.png" },
    { type: "ic07", file: "mac_128.png" },
    { type: "ic08", file: "mac_256.png" },
    { type: "ic09", file: "mac_512.png" },
    { type: "ic10", file: "mac_1024.png" },
    { type: "ic11", file: "mac_32.png" },  // 16x16@2x
    { type: "ic12", file: "mac_64.png" },  // 32x32@2x
    { type: "ic13", file: "mac_256.png" }, // 128x128@2x
    { type: "ic14", file: "mac_512.png" }, // 256x256@2x
  ];

  const chunks = mappings.map(({ type, file }) => {
    const data = fs.readFileSync(path.join(tmpDir, file));
    const hdr = Buffer.alloc(8);
    hdr.write(type, 0, 4, "ascii");
    hdr.writeUInt32BE(8 + data.length, 4);
    return Buffer.concat([hdr, data]);
  });

  const totalLen = 8 + chunks.reduce((acc, c) => acc + c.length, 0);
  const fileHdr = Buffer.alloc(8);
  fileHdr.write("icns", 0, 4, "ascii");
  fileHdr.writeUInt32BE(totalLen, 4);

  const icns = Buffer.concat([fileHdr, ...chunks]);
  const outPath = path.join(outDir, "app_icon.icns");
  fs.writeFileSync(outPath, icns);
  console.log(`[PackIcons] Wrote ${outPath} (${icns.length} bytes, ${mappings.length} chunks)`);
}

buildIco();
buildIcns();
