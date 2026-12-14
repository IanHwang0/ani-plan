// Soft art style for ani-plan: the same poses as the 48px pixel set (scripts/codixel48/gen.js),
// rendered smooth instead: pastel fur with gentle shading, no outline, round dot eyes, blush.
// Run: node scripts/soft/gen.js Assets/SpritesSoft [action] [kinds]
// Writes <out>/<kind>/<action>.png: 144px frames left to right, facing left like the pixel set.
// 144px = the 72pt pet at 2x, so the app draws it with smooth interpolation and no scaling.
const fs = require("fs");
const M = require("../../docs/concepts/codixel48/pet.js"), { P, leg, SPECIES } = M;
const { ACTIONS, hoodFor } = require("../codixel48/gen.js");

const R = 6, OUT = 144, BIG = OUT * 2;      // render at 6 units per art pixel, keep half
const k4 = R / 4;                            // pose primitives come in 4x units

// Pastel looks, one per kind. fur: [shade, light]; dark: legs/rings; mask: face patches.
const SOFT = {
  cat:      { fur: [[214, 196, 186], [255, 250, 244]], ear: [250, 192, 204], eye: [70, 58, 72], nose: [240, 150, 168], blush: [252, 176, 190] },
  dog:      { fur: [[214, 160, 116], [252, 226, 196]], ear: [196, 138, 104], eye: [66, 48, 44], nose: [92, 66, 64], blush: [250, 170, 160], muzzle: [255, 244, 230] },
  redpanda: { fur: [[214, 112, 78], [252, 178, 132]], dark: [[96, 62, 56], [150, 104, 92]], ear: [255, 246, 236], eye: [62, 40, 36], nose: [80, 52, 50], blush: [255, 158, 150], mask: [255, 248, 240] },
  rabbit:   { fur: [[208, 204, 224], [255, 255, 255]], ear: [252, 190, 206], eye: [76, 66, 92], nose: [244, 150, 172], blush: [252, 182, 198] },
};

// The raincoat (gen.js drawCoat): soft butter yellow.
const COAT = [[232, 172, 56], [255, 230, 132]];
const lerp = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));
const ramp = ([a, b], n = 48) => [...Array(n)].map((_, i) => lerp(a, b, i / (n - 1)));
const scale = (q) => q.e ? { ...q, x: q.x * k4, y: q.y * k4, rx: q.rx * k4, ry: q.ry * k4 }
                         : { ...q, ax: q.ax * k4, ay: q.ay * k4, bx: q.bx * k4, by: q.by * k4, ra: q.ra * k4, rb: q.rb * k4 };
const S = (list) => (list || []).map(scale);
// soft light: high ambient, so pastel never turns muddy
const shade = (buf, prims, pal, dark = 1) => prims.length && P.solid(buf, prims, pal, { ambient: 0.55, k: 0.8 * k4, cut: 0.12 * k4, dark });

// ---- drawing at BIG resolution (1 geometry unit = R px) ----
function blend(buf, x, y, c, a) {
  if (x < 0 || y < 0 || x >= buf.w || y >= buf.h || a <= 0) return;
  const i = y * buf.w + x, o = buf.px[i], oa = (o >>> 24) / 255;
  if (!oa) return; // paint only on the body (faces, masks)
  const m = (s, d) => Math.round(s * a + d * (1 - a));
  buf.px[i] = P.rgb(m(c[0], o & 255), m(c[1], (o >>> 8) & 255), m(c[2], (o >>> 16) & 255));
}
function ellipse(buf, cx, cy, rx, ry, c, alpha = 1, rot = 0) {
  cx *= R; cy *= R; rx *= R; ry *= R;
  const co = Math.cos(rot), si = Math.sin(rot), r = Math.max(rx, ry) + 1;
  for (let y = Math.floor(cy - r); y <= Math.ceil(cy + r); y++)
    for (let x = Math.floor(cx - r); x <= Math.ceil(cx + r); x++) {
      const dx = x + 0.5 - cx, dy = y + 0.5 - cy, u = (dx * co + dy * si) / rx, v = (-dx * si + dy * co) / ry;
      const d = Math.sqrt(u * u + v * v), edge = (1 - d) * Math.min(rx, ry); // px inside the rim
      if (edge > -0.7) blend(buf, x, y, c, alpha * Math.min(1, edge + 0.7));
    }
}
function stroke(buf, pts, w, c) { // round-capped polyline in geometry units
  for (let i = 0; i < pts.length - 1; i++) {
    const [ax, ay] = pts[i], [bx, by] = pts[i + 1], n = Math.ceil(Math.hypot(bx - ax, by - ay) * R / 1.5) + 1;
    for (let j = 0; j <= n; j++) ellipse(buf, ax + (bx - ax) * j / n, ay + (by - ay) * j / n, w / 2, w / 2, c);
  }
}
const arc = (cx, cy, rx, ry, a0, a1, n = 8) => [...Array(n + 1)].map((_, i) => { const a = a0 + (a1 - a0) * i / n; return [cx + rx * Math.cos(a), cy + ry * Math.sin(a)]; });

// Face from the head's spec (pet.js headParts / gen.js frontHead), in geometry units.
function face(buf, sp, f) {
  const s = SOFT[sp], k = SPECIES[sp], o = f.opt || {};
  const front = f.view === "front", cx = f.cx, cy = f.cy + 0.5;
  const eyes = front ? [cx - 4, cx + 4] : [cx, cx + 5.6];
  const nose = front ? [cx, cy + 2.6] : [cx + 3.6, cy + 2.4];
  if (s.mask) {
    const spots = front ? [[cx, cy + 3.4, 4.6, 2.8], [cx - 6.2, cy + 2.4, 2.4, 2], [cx + 6.2, cy + 2.4, 2.4, 2], [cx - 3.6, cy - 2.8, 1.4, 1], [cx + 3.6, cy - 2.8, 1.4, 1]]
                        : [[cx + 4, cy + 3.2, 4.4, 2.8], [cx - 2.6, cy + 2.6, 2.4, 1.9], [cx - 0.4, cy - 2.6, 1.3, 1], [cx + 5.6, cy - 2.6, 1.3, 1]];
    for (const [x, y, rx, ry] of spots) ellipse(buf, x, y, rx, ry, s.mask);
  }
  if (s.muzzle && k.snout) ellipse(buf, front ? cx : cx + 4.2, cy + 3.2, 3.6, 2.4, s.muzzle, 0.9);
  const by = cy + 2.2;
  for (const bx of front ? [cx - 6.6, cx + 6.6] : [cx - 3.4, cx + 8.2]) ellipse(buf, bx, by, 1.7, 1.0, s.blush, 0.75);
  for (const ex of eyes) {
    if (o.closed) stroke(buf, arc(ex, cy - 0.2, 1.1, 0.8, 0.15 * Math.PI, 0.85 * Math.PI), 0.5, s.eye);
    else if (o.happy) stroke(buf, arc(ex, cy + 0.6, 1.1, 0.9, 1.15 * Math.PI, 1.85 * Math.PI), 0.5, s.eye);
    else if (o.half) { ellipse(buf, ex, cy + 0.2, 0.95, 0.6, s.eye); }
    else { ellipse(buf, ex, cy, 0.95, 1.2, s.eye); ellipse(buf, ex - 0.3, cy - 0.45, 0.36, 0.36, [255, 255, 255]); }
  }
  ellipse(buf, nose[0], nose[1], 0.8, 0.55, s.nose);
  if (o.open) ellipse(buf, nose[0], nose[1] + 1.4, 0.8, 0.7, [214, 104, 118]);
  else stroke(buf, [[nose[0] - 1, nose[1] + 1.1], [nose[0], nose[1] + 0.7], [nose[0] + 1, nose[1] + 1.1]], 0.32, s.eye);
}

function renderSoft(sp, pose, coat = false) {
  if (pose.layers) return renderSoftLayers(sp, pose.layers, coat);
  if (pose.extra) pose = { ...pose, armsFront: true, legs: [], _extra: pose.extra }; // raised arms, drawn over the head
  const s = SOFT[sp], k = SPECIES[sp], big = new P.Buf(BIG, BIG);
  const fur = ramp(s.fur), legs = s.dark ? ramp(s.dark) : fur, darkR = s.dark ? ramp(s.dark) : fur;
  const far = pose.legs.filter((l) => l.far), near = pose.legs.filter((l) => !l.far);
  const tail = (list, d) => { if (!k.ringEvery) return shade(big, S(list), fur, d); list.forEach((c, i) => shade(big, S([c]), Math.floor(i / k.ringEvery) % 2 ? darkR : fur, d)); };
  for (const l of far) shade(big, S(leg(...l.args)), legs, 0.9);
  if (pose.tailBehind && pose.tail) tail(pose.tail, 0.95);
  shade(big, S(pose.body), coat ? ramp(COAT) : fur);
  if (pose.limbs) shade(big, S(pose.limbs), legs);
  if (!pose.armsFront) for (const l of near) shade(big, S(leg(...l.args)), legs);
  if (!pose.tailBehind && pose.tail) tail(pose.tail);
  if (pose.ears && pose.earsBehind && !coat) shade(big, S(pose.ears), fur);
  shade(big, S(pose.head), fur);
  if (coat && pose.faceSpec) shade(big, S(hoodFor(sp, pose.faceSpec)), ramp(COAT));
  if (pose.ears && coat) shade(big, S(pose.ears), fur, pose.earsBehind ? 1 : 0.92); // ears poke through the hood
  else if (pose.ears && !pose.earsBehind) shade(big, S(pose.ears), fur, 0.92);
  if (pose.armsFront) for (const l of near) shade(big, S(leg(...l.args)), legs);
  if (pose.inner) shade(big, S(pose.inner), ramp([lerp(s.ear, [120, 80, 90], 0.15), s.ear], 6));
  if (pose._extra) shade(big, S(pose._extra), pose.extraDark ? legs : fur);
  rim(big, lerp(s.fur[0], s.rim || [90, 80, 100], 0.35));
  if (pose.faceSpec) face(big, sp, pose.faceSpec);
  return half(big);
}
// A back view comes in layers (gen.js hangPose): each one gets its own rim, so the arms,
// head and tail still read against the body in the same fur colour.
function renderSoftLayers(sp, layers, coat = false) {
  const s = SOFT[sp], k = SPECIES[sp], fur = ramp(s.fur), legs = s.dark ? ramp(s.dark) : fur, all = new P.Buf(BIG, BIG);
  layers.forEach((L, i) => {
    const big = new P.Buf(BIG, BIG);
    if (L.tail) { if (!k.ringEvery) shade(big, S(L.tail), fur); else L.tail.forEach((c, i) => shade(big, S([c]), Math.floor(i / k.ringEvery) % 2 ? legs : fur)); }
    const hood = coat && L.headAt;
    if (L.ears && L.earsBehind && !hood) shade(big, S(L.ears), fur);
    if (L.fur) shade(big, S(L.fur), coat && i === 0 ? ramp(COAT) : fur);
    if (hood) { shade(big, S(hoodFor(sp, { view: "back", cx: L.headAt[0], cy: L.headAt[1] })), ramp(COAT)); shade(big, S(L.ears), fur, L.earsBehind ? 1 : 0.92); }
    else if (L.ears && !L.earsBehind) shade(big, S(L.ears), fur, 0.92);
    if (L.leg) shade(big, S(L.leg), legs);
    if (L.pink) shade(big, S(L.pink), ramp([lerp(s.ear, [120, 80, 90], 0.15), s.ear], 6));
    rim(big, lerp(s.fur[0], s.rim || [90, 80, 100], 0.35));
    big.px.forEach((c, i) => { const a = (c >>> 24) / 255; if (!a) return; const o = all.px[i], oa = (o >>> 24) / 255, na = a + oa * (1 - a);
      const ch = (sh) => Math.round((((c >>> sh) & 255) * a + ((o >>> sh) & 255) * oa * (1 - a)) / na);
      all.px[i] = ((Math.round(na * 255) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0)) >>> 0; });
  });
  return half(all);
}
// faint tinted rim: pixels within ~1 art px of the silhouette edge lean toward c,
// so white fur still reads on a pale planner without a hard pixel outline
function rim(b, c, width = 5) {
  const W = b.w, H = b.h, d = new Float32Array(W * H).fill(1e6);
  for (let i = 0; i < W * H; i++) if (!(b.px[i] >>> 24)) d[i] = 0;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (!d[i]) continue;
    d[i] = Math.min(d[i], x ? d[i - 1] + 1 : 1, y ? d[i - W] + 1 : 1, x && y ? d[i - W - 1] + 1.414 : 1, y && x < W - 1 ? d[i - W + 1] + 1.414 : 1); }
  for (let y = H - 1; y >= 0; y--) for (let x = W - 1; x >= 0; x--) { const i = y * W + x; if (!d[i]) continue;
    d[i] = Math.min(d[i], x < W - 1 ? d[i + 1] + 1 : 1, y < H - 1 ? d[i + W] + 1 : 1, x < W - 1 && y < H - 1 ? d[i + W + 1] + 1.414 : 1, y < H - 1 && x ? d[i + W - 1] + 1.414 : 1); }
  for (let i = 0; i < W * H; i++) if (d[i] && d[i] <= width) blend(b, i % W, Math.floor(i / W), c, 0.55 * (1 - (d[i] - 1) / width));
}
// 2x2 box filter with alpha, so edges come out smooth
function half(b) {
  const o = new P.Buf(OUT, OUT);
  for (let y = 0; y < OUT; y++) for (let x = 0; x < OUT; x++) {
    let r = 0, g = 0, bl = 0, a = 0;
    for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) {
      const c = b.px[(y * 2 + dy) * b.w + x * 2 + dx], al = c >>> 24;
      r += (c & 255) * al; g += ((c >>> 8) & 255) * al; bl += ((c >>> 16) & 255) * al; a += al;
    }
    if (!a) continue;
    o.px[y * OUT + x] = (((Math.round(a / 4) << 24) | (Math.round(bl / a) << 16) | (Math.round(g / a) << 8) | Math.round(r / a)) >>> 0);
  }
  return o;
}
const flip = (b) => { const o = new P.Buf(b.w, b.h); for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) o.px[y * b.w + b.w - 1 - x] = b.px[y * b.w + x]; return o; };

module.exports = { renderSoft, SOFT };
if (require.main === module) {
  const out = process.argv[2], only = process.argv[3], kinds = (process.argv[4] || Object.keys(SOFT).join(",")).split(",");
  for (const sp of kinds) {
    fs.mkdirSync(`${out}/${sp}`, { recursive: true });
    for (const [name, make] of Object.entries(ACTIONS)) {
      if (only && only !== name) continue;
      const frames = make(sp).map((pose) => flip(renderSoft(sp, pose)));
      const strip = new P.Buf(OUT * frames.length, OUT);
      frames.forEach((f, i) => { for (let y = 0; y < OUT; y++) for (let x = 0; x < OUT; x++) strip.px[y * strip.w + i * OUT + x] = f.px[y * OUT + x]; });
      P.save(strip, `${out}/${sp}/${name}.png`);
      const coats = make(sp).map((pose) => flip(renderSoft(sp, pose, true)));
      const cs = new P.Buf(OUT * coats.length, OUT);
      coats.forEach((f, i) => { for (let y = 0; y < OUT; y++) for (let x = 0; x < OUT; x++) cs.px[y * cs.w + i * OUT + x] = f.px[y * OUT + x]; });
      P.save(cs, `${out}/${sp}/${name}-coat.png`);
    }
  }
}
