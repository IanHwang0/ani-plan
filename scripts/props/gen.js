// Generates 6 transparent RGBA pixel-art props in Assets/Props/,
// writes Assets/Props/props.json, and renders docs/props-preview.png.
// Usage: node scripts/props/gen.js  (Node built-ins only, no npm packages)

const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const ROOT = path.resolve(__dirname, "../..");
const SPRITES_DIR = path.join(ROOT, "Assets", "Sprites");
const OUT_DIR = path.join(ROOT, "Assets", "Props");
const PREVIEW_PATH = path.join(ROOT, "docs", "props-preview.png");

// ---------- Minimal pure-Node PNG encoder & decoder (8-bit RGBA) ----------

const CRC_TABLE = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
    t[n] = c >>> 0;
  }
  return t;
})();

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, "ascii");
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function encodePNG(width, height, rgba) {
  const sig = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // color type RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (stride + 1)] = 0; // filter None
    raw.set(rgba.subarray(y * stride, (y + 1) * stride), y * (stride + 1) + 1);
  }
  const idat = zlib.deflateSync(raw, { level: 9 });
  return Buffer.concat([
    sig,
    pngChunk("IHDR", ihdr),
    pngChunk("IDAT", idat),
    pngChunk("IEND", Buffer.alloc(0)),
  ]);
}

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

function decodePNG(buf) {
  let off = 8;
  let width = 0;
  let height = 0;
  let bitDepth = 0;
  let colorType = 0;
  const idats = [];

  while (off < buf.length) {
    const len = buf.readUInt32BE(off);
    const type = buf.toString("ascii", off + 4, off + 8);
    const data = buf.subarray(off + 8, off + 8 + len);
    off += 12 + len;
    if (type === "IHDR") {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      bitDepth = data[8];
      colorType = data[9];
    } else if (type === "IDAT") {
      idats.push(data);
    } else if (type === "IEND") {
      break;
    }
  }
  if (bitDepth !== 8 || (colorType !== 6 && colorType !== 2)) {
    throw new Error(`Unsupported PNG format: bitDepth=${bitDepth}, colorType=${colorType}`);
  }
  const bpp = colorType === 6 ? 4 : 3;
  const stride = width * bpp;
  const raw = zlib.inflateSync(Buffer.concat(idats));
  const recon = new Uint8Array(height * stride);

  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    const rowOff = y * stride;
    const rawOff = y * (stride + 1) + 1;
    for (let i = 0; i < stride; i++) {
      const x = raw[rawOff + i];
      const a = i >= bpp ? recon[rowOff + i - bpp] : 0;
      const b = y > 0 ? recon[rowOff - stride + i] : 0;
      const c = y > 0 && i >= bpp ? recon[rowOff - stride + i - bpp] : 0;
      let v = x;
      if (filter === 1) v = (x + a) & 0xff;
      else if (filter === 2) v = (x + b) & 0xff;
      else if (filter === 3) v = (x + ((a + b) >> 1)) & 0xff;
      else if (filter === 4) v = (x + paeth(a, b, c)) & 0xff;
      recon[rowOff + i] = v;
    }
  }

  if (colorType === 6) return { width, height, data: recon };
  const rgba = new Uint8Array(width * height * 4);
  for (let i = 0, j = 0; i < recon.length; i += 3, j += 4) {
    rgba[j] = recon[i];
    rgba[j + 1] = recon[i + 1];
    rgba[j + 2] = recon[i + 2];
    rgba[j + 3] = 255;
  }
  return { width, height, data: rgba };
}

function hexToRgba(hex) {
  const n = parseInt(hex.slice(1), 16);
  return [(n >> 16) & 0xff, (n >> 8) & 0xff, n & 0xff, 255];
}

// ---------- Prop definitions (editable character grids) ----------
// Lighting comes from top-right to match the 48px pets in Assets/Sprites.
// Every prop uses a 1px dark outline, 2-3 shades per colour, and binary alpha (0 or 255).

const PROPS = {
  "santa-hat": {
    overlap: 3,
    palette: {
      K: "#3b1c26", // dark burgundy outline
      d: "#a61c2e", // red shadow
      r: "#d92b3a", // red midtone
      h: "#f45d5d", // red highlight
      s: "#c8ccd8", // white trim shadow
      w: "#eef0f6", // white trim midtone
      W: "#ffffff", // white trim highlight
    },
    grid: [
      ".......KKKKK.......",
      ".....KKrrhhrKK.....",
      "....KdrrhhhrhrK....",
      "...KddrrrhhrrhrK...",
      "...KddrrrrrrrdrrK..",
      "..KddrrrrrrrKdKKKK.",
      "..KddrrrrrrK.KWWWK.",
      "..KdrrrrrrK..KswWWK",
      "..KdrrrrrrK..KsswK.",
      ".KKKddddrrKKKKKKK..",
      ".KswWWWWWWWWWWWwsK.",
      ".KssWWWWWWWWWWWWsK.",
      ".KsswwwwwwwwwwwssK.",
      "..KKKKKKKKKKKKKKK..",
    ],
  },

  "party-hat": {
    overlap: 2,
    palette: {
      K: "#2d2240", // dark plum-indigo outline
      o: "#d49022", // gold/pompom shadow
      y: "#f5c842", // gold/pompom midtone
      Y: "#fff199", // gold/pompom highlight
      q: "#b52b58", // pink shadow
      p: "#e84d7a", // pink midtone
      P: "#ff88ab", // pink highlight
      b: "#1f8a96", // cyan shadow
      c: "#32c4c4", // cyan midtone
      C: "#82f2ea", // cyan highlight
    },
    grid: [
      "....KKKK....",
      "...KoyYYK...",
      "...KooyYK...",
      "....KKKK....",
      "....KpPK....",
      "...KqpPPK...",
      "...KbcPPK...",
      "..KbbccCCK..",
      "..KoybcCCK..",
      ".KooyyYYCCK.",
      ".KqppyyYYYK.",
      "KqqppPPPYYYK",
      "KbbccCCCCPPK",
      ".KKKKKKKKKK.",
    ],
  },

  "witch-hat": {
    overlap: 3,
    palette: {
      K: "#1f152e", // deep midnight outline
      d: "#2f2147", // dark purple shadow
      p: "#4a326e", // witch purple midtone
      l: "#7350a3", // violet highlight
      o: "#b8651b", // band shadow
      a: "#eb9828", // band midtone
      g: "#ffe066", // buckle / band highlight
    },
    grid: [
      ".........KKKKK......",
      "........KplllpK.....",
      ".......KdpplKK......",
      ".......KdpplK.......",
      "......KddppllK......",
      "......KddppplK......",
      ".....KddppppllK.....",
      ".....KddppppllK.....",
      "....KooaagggaaaK....",
      "..KKKooagKggaaaKKK..",
      ".KddpKKaggggaKKpllK.",
      "KdddpppKKKKKKppplllK",
      ".KKddddppppppplllKK.",
      "...KKKKKKKKKKKKKK...",
    ],
  },

  heart: {
    overlap: -3,
    palette: {
      K: "#4a182c", // dark rose outline
      d: "#c72c58", // rose shadow
      r: "#f24b78", // cherry-pink midtone
      l: "#ff88ab", // light pink highlight
      W: "#ffffff", // specular dot
    },
    grid: [
      ".KK...KK.",
      "KrrK.KllK",
      "KdrlKlWlK",
      "KdrrlrrlK",
      ".KdrrrrK.",
      "..KdrdK..",
      "...KdK...",
      "....K....",
    ],
  },

  umbrella: {
    overlap: -2,
    palette: {
      K: "#222940", // dark navy outline
      R: "#2f4c7a", // rib line
      d: "#3c6fa8", // blue panel shadow
      b: "#5d9be0", // blue panel midtone
      l: "#8ec5fa", // blue panel highlight
      s: "#9ec2e6", // ice panel shadow
      c: "#c8e4fc", // ice panel midtone
      W: "#edf7ff", // ice panel highlight
      m: "#a6b4cc", // metal shaft
      u: "#8a4b26", // wood handle shadow
      h: "#c47a44", // wood handle midtone
      H: "#e6a66e", // wood handle highlight
    },
    grid: [
      ".............KKK.............",
      ".............KmK.............",
      ".........KKKKKKKKKKK.........",
      "......KKKbbRccRbllRWWKKK.....",
      "....KKddbbRcccRblllRWWcWKK...",
      "...KddbbbRccccRllllRWWWccWK..",
      "..KddbbbRscccRlllllRWWWcccWK.",
      ".KddbbbRsscccRlllllRWWWWcccK.",
      ".KddbbRssccccRllllllRWWWcccK.",
      "KddbbbRsscccRlllllllRWWWccccK",
      "KddbbbbRssccccRllllbbRWWccccK",
      "KdKKKKbKsKKKKcKbKKKKbKcKKKKcK",
      ".K....KKK....KmK....KKK....K.",
      ".............KmK.............",
      ".............KmK.............",
      ".............KmK.............",
      ".............KmK.............",
      ".............KhK.KKK.........",
      ".............KhK.KHK.........",
      ".............KuhKhHK.........",
      "..............KuuHK..........",
      "...............KKK...........",
    ],
  },

  "knit-hat": {
    overlap: 3,
    palette: {
      K: "#1e3338", // dark pine-slate outline
      s: "#c4ccd4", // cream pompom shadow
      w: "#eaeef2", // cream pompom midtone
      W: "#ffffff", // cream pompom highlight
      b: "#1c5459", // dark rib groove
      d: "#247073", // teal shadow
      t: "#359e99", // teal midtone
      l: "#68cfc4", // teal highlight
    },
    grid: [
      "......KKKKK......",
      ".....KswWWWK.....",
      ".....KsswwWK.....",
      "...KKKKKKKKKKK...",
      "..KddttttllllKK..",
      ".KddttttttlllllK.",
      ".KsswwwwWWWWWWWK.",
      ".KbbbbbbbbbbbbbK.",
      "KdbdbtbtdtltblblK",
      "KdbdbtbtdtltblblK",
      "KdbdbtbtdtltblblK",
      ".KKKKKKKKKKKKKKK.",
    ],
  },
};

function renderProp(name, def) {
  const height = def.grid.length;
  const width = def.grid[0].length;
  const rgba = new Uint8Array(width * height * 4);

  for (let y = 0; y < height; y++) {
    const row = def.grid[y];
    if (row.length !== width) {
      throw new Error(`Prop ${name} row ${y} has length ${row.length}, expected ${width}`);
    }
    for (let x = 0; x < width; x++) {
      const ch = row[x];
      if (ch === ".") continue;
      const hex = def.palette[ch];
      if (!hex) throw new Error(`Prop ${name} unknown char '${ch}' at (${x},${y})`);
      const [r, g, b, a] = hexToRgba(hex);
      const idx = (y * width + x) * 4;
      rgba[idx] = r;
      rgba[idx + 1] = g;
      rgba[idx + 2] = b;
      rgba[idx + 3] = a;
    }
  }
  return { name, width, height, overlap: def.overlap, data: rgba };
}

// ---------- Pet frame loader & anchor rule ----------

function loadPetFrame0(species) {
  const file = path.join(SPRITES_DIR, species, "idle.png");
  const img = decodePNG(fs.readFileSync(file));
  const frameSize = img.height; // square frames side by side
  const data = new Uint8Array(frameSize * frameSize * 4);
  for (let y = 0; y < frameSize; y++) {
    const srcOff = y * img.width * 4;
    const dstOff = y * frameSize * 4;
    data.set(img.data.subarray(srcOff, srcOff + frameSize * 4), dstOff);
  }
  return { species, width: frameSize, height: frameSize, data };
}

// Crown rule used by the app (PetProps.swift): the first row whose longest opaque run is
// at least CROWN_RUN art px is the top of the head, so ear tips do not count.
// Hats (overlap >= 0) sit on the crown and sink `overlap` px into it; floating props
// (overlap < 0) hang |overlap| px above the sprite's topmost pixel. Both centre on the crown run.
const CROWN_RUN = 10;
function findCrown(frame) {
  const { width, height, data } = frame;
  for (let y = 0; y < height; y++) {
    let best = 0, bestEnd = -1, cur = 0;
    for (let x = 0; x < width; x++) {
      if (data[(y * width + x) * 4 + 3] > 0) {
        cur++;
        if (cur > best) { best = cur; bestEnd = x; }
      } else cur = 0;
    }
    if (best >= CROWN_RUN) return { crownY: y, midX: bestEnd + 1 - best / 2 };
  }
  return null;
}

function placeProp(pet, prop) {
  const crown = findCrown(pet) || { crownY: pet.anchor.topY, midX: pet.anchor.midX };
  const x = Math.round(crown.midX - prop.width / 2);
  const y = prop.overlap >= 0
    ? crown.crownY + prop.overlap - prop.height
    : pet.anchor.topY + prop.overlap - prop.height;
  return { x, y };
}

// Original anchor rule from docs/ANTIGRAVITY-TASK-PROPS.md (kept for the log line):
// Find the topmost row with an opaque pixel, and the middle of the opaque run in that row.
function findHeadAnchor(frame) {
  const { width, height, data } = frame;
  for (let y = 0; y < height; y++) {
    let minX = -1;
    let maxX = -1;
    for (let x = 0; x < width; x++) {
      if (data[(y * width + x) * 4 + 3] > 0) {
        if (minX === -1) minX = x;
        maxX = x;
      }
    }
    if (minX !== -1) {
      return { topY: y, minX, maxX, midX: (minX + maxX + 1) / 2 };
    }
  }
  throw new Error(`No opaque pixels found in ${frame.species}`);
}

function measureHead(frame) {
  const { width, height, data } = frame;
  let crownY = -1;
  let crownWidth = 0;
  let maxHeadWidth = 0;
  let maxHeadY = -1;

  for (let y = 0; y < Math.min(26, height); y++) {
    let minX = -1;
    let maxX = -1;
    let bestRun = 0;
    let curRun = 0;
    for (let x = 0; x < width; x++) {
      if (data[(y * width + x) * 4 + 3] > 0) {
        if (minX === -1) minX = x;
        maxX = x;
        curRun++;
        if (curRun > bestRun) bestRun = curRun;
      } else {
        curRun = 0;
      }
    }
    if (crownY === -1 && bestRun >= 10) {
      crownY = y;
      crownWidth = maxX - minX + 1;
    }
    if (minX !== -1 && y >= 13 && y <= 24) {
      const w = maxX - minX + 1;
      if (w > maxHeadWidth) {
        maxHeadWidth = w;
        maxHeadY = y;
      }
    }
  }
  return { crownY, crownWidth, maxHeadWidth, maxHeadY };
}

// ---------- Tiny 3x5 bitmap font for preview labels ----------

const FONT = {
  a: ["010", "101", "111", "101", "101"],
  b: ["110", "101", "110", "101", "110"],
  c: ["011", "100", "100", "100", "011"],
  d: ["110", "101", "101", "101", "110"],
  e: ["111", "100", "110", "100", "111"],
  g: ["011", "100", "101", "101", "011"],
  h: ["101", "101", "111", "101", "101"],
  i: ["111", "010", "010", "010", "111"],
  k: ["101", "101", "110", "101", "101"],
  l: ["100", "100", "100", "100", "111"],
  m: ["101", "111", "111", "101", "101"],
  n: ["110", "101", "101", "101", "101"],
  o: ["010", "101", "101", "101", "010"],
  p: ["110", "101", "110", "100", "100"],
  r: ["110", "101", "110", "101", "101"],
  s: ["011", "100", "010", "001", "110"],
  t: ["111", "010", "010", "010", "010"],
  u: ["101", "101", "101", "101", "011"],
  w: ["101", "101", "111", "111", "101"],
  y: ["101", "101", "010", "010", "010"],
  "-": ["000", "000", "111", "000", "000"],
  " ": ["000", "000", "000", "000", "000"],
};

function drawText(buf, bw, bh, text, x0, y0, scale, color) {
  let cx = x0;
  for (const ch of text.toLowerCase()) {
    const glyph = FONT[ch] || FONT[" "];
    for (let gy = 0; gy < 5; gy++) {
      for (let gx = 0; gx < 3; gx++) {
        if (glyph[gy][gx] !== "1") continue;
        for (let sy = 0; sy < scale; sy++) {
          for (let sx = 0; sx < scale; sx++) {
            const px = cx + gx * scale + sx;
            const py = y0 + gy * scale + sy;
            if (px < 0 || py < 0 || px >= bw || py >= bh) continue;
            const idx = (py * bw + px) * 4;
            buf[idx] = color[0];
            buf[idx + 1] = color[1];
            buf[idx + 2] = color[2];
            buf[idx + 3] = 255;
          }
        }
      }
    }
    cx += 4 * scale;
  }
}

function fillRect(buf, bw, bh, x0, y0, w, h, color) {
  for (let y = Math.max(0, y0); y < Math.min(bh, y0 + h); y++) {
    for (let x = Math.max(0, x0); x < Math.min(bw, x0 + w); x++) {
      const idx = (y * bw + x) * 4;
      buf[idx] = color[0];
      buf[idx + 1] = color[1];
      buf[idx + 2] = color[2];
      buf[idx + 3] = 255;
    }
  }
}

function blitScaled(dst, dw, dh, src, sw, sh, dstX, dstY, scale) {
  for (let y = 0; y < sh; y++) {
    for (let x = 0; x < sw; x++) {
      const sIdx = (y * sw + x) * 4;
      if (src[sIdx + 3] === 0) continue;
      for (let sy = 0; sy < scale; sy++) {
        const py = dstY + y * scale + sy;
        if (py < 0 || py >= dh) continue;
        for (let sx = 0; sx < scale; sx++) {
          const px = dstX + x * scale + sx;
          if (px < 0 || px >= dw) continue;
          const dIdx = (py * dw + px) * 4;
          dst[dIdx] = src[sIdx];
          dst[dIdx + 1] = src[sIdx + 1];
          dst[dIdx + 2] = src[sIdx + 2];
          dst[dIdx + 3] = 255;
        }
      }
    }
  }
}

function renderPreview(pets, props) {
  const SCALE = 4;
  const HEADROOM = 26; // art px above the 48px pet frame so umbrella on rabbit never clips
  const PAD_X = 4;
  const PAD_BOTTOM = 4;
  const CELL_ART_W = 48 + PAD_X * 2;
  const CELL_ART_H = 48 + HEADROOM + PAD_BOTTOM;
  const CELL_W = CELL_ART_W * SCALE;
  const CELL_H = CELL_ART_H * SCALE;

  const GAP = 12;
  const HEADER_H = 36;
  const LEFT_W = 92;
  const MARGIN = 16;

  const imgW = MARGIN * 2 + LEFT_W + props.length * CELL_W + (props.length - 1) * GAP;
  const imgH = MARGIN * 2 + HEADER_H + pets.length * CELL_H + (pets.length - 1) * GAP;
  const buf = new Uint8Array(imgW * imgH * 4);

  const bgColor = [238, 241, 246];
  const cardBg = [255, 255, 255];
  const borderCol = [212, 219, 230];
  const labelCol = [55, 65, 85];

  fillRect(buf, imgW, imgH, 0, 0, imgW, imgH, bgColor);

  // Column headers
  for (let c = 0; c < props.length; c++) {
    const cx = MARGIN + LEFT_W + c * (CELL_W + GAP);
    const label = props[c].name;
    const textW = label.length * 4 * 2;
    drawText(buf, imgW, imgH, label, cx + Math.floor((CELL_W - textW) / 2), MARGIN + 10, 2, labelCol);
  }

  // Rows = pets, Columns = props
  for (let r = 0; r < pets.length; r++) {
    const pet = pets[r];
    const cy = MARGIN + HEADER_H + r * (CELL_H + GAP);
    drawText(buf, imgW, imgH, pet.species, MARGIN + 4, cy + Math.floor(CELL_H / 2) - 6, 2, labelCol);

    for (let c = 0; c < props.length; c++) {
      const prop = props[c];
      const cx = MARGIN + LEFT_W + c * (CELL_W + GAP);

      fillRect(buf, imgW, imgH, cx - 1, cy - 1, CELL_W + 2, CELL_H + 2, borderCol);
      fillRect(buf, imgW, imgH, cx, cy, CELL_W, CELL_H, cardBg);

      // Draw pet at (PAD_X, HEADROOM) in art pixels
      const petOriginX = cx + PAD_X * SCALE;
      const petOriginY = cy + HEADROOM * SCALE;
      blitScaled(buf, imgW, imgH, pet.data, pet.width, pet.height, petOriginX, petOriginY, SCALE);

      const { x: propArtX, y: propArtY } = placeProp(pet, prop);
      blitScaled(
        buf,
        imgW,
        imgH,
        prop.data,
        prop.width,
        prop.height,
        petOriginX + propArtX * SCALE,
        petOriginY + propArtY * SCALE,
        SCALE
      );
    }
  }

  return { width: imgW, height: imgH, data: buf };
}

// ---------- Main ----------

function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });
  fs.mkdirSync(path.dirname(PREVIEW_PATH), { recursive: true });

  const speciesList = ["cat", "dog", "rabbit", "redpanda"];
  const pets = speciesList.map((sp) => {
    const frame = loadPetFrame0(sp);
    const anchor = findHeadAnchor(frame);
    const head = measureHead(frame);
    console.log(
      `pet=${sp.padEnd(8)} topY=${String(anchor.topY).padStart(2)} topRun=${anchor.minX}..${anchor.maxX} ` +
        `midX=${anchor.midX.toFixed(1)} crownY=${head.crownY} crownW=${head.crownWidth} faceW=${head.maxHeadWidth}`
    );
    return { ...frame, anchor, head };
  });

  const propList = [];
  const propsJson = {};

  for (const [name, def] of Object.entries(PROPS)) {
    const prop = renderProp(name, def);
    propList.push(prop);
    propsJson[name] = { overlap: prop.overlap };
    const outPath = path.join(OUT_DIR, `${name}.png`);
    fs.writeFileSync(outPath, encodePNG(prop.width, prop.height, prop.data));
    console.log(`prop=${name.padEnd(10)} size=${prop.width}x${prop.height} overlap=${prop.overlap}`);
  }

  fs.writeFileSync(path.join(OUT_DIR, "props.json"), JSON.stringify(propsJson, null, 2) + "\n");

  const preview = renderPreview(pets, propList);
  fs.writeFileSync(PREVIEW_PATH, encodePNG(preview.width, preview.height, preview.data));
  console.log(`preview=${preview.width}x${preview.height} -> docs/props-preview.png`);
}

main();
