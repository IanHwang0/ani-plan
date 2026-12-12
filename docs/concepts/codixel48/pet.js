// 48px pet built with codixel core: P.solid bodies, P.ik legs, drawn at 4x then reduced.
const P = require(process.env.HOME + "/.claude/skills/codixel/core/pixel.js");
const Z = 4, F = 48, GROUND = 44, EAR_TOP = 3.2; // long ears bend back above EAR_TOP

const SPECIES = {
  cat: { ramp: P.hueRamp(5, { hue: 40, sat: 0.22, shift: 50, light: [0.66, 0.985] }),
         line: [52, 44, 72], lit: [150, 140, 170], ear: [244, 160, 176], nose: [236, 120, 146], blush: [250, 190, 198],
         head: { r: 9.2, rx: 10, ry: 8.6 }, ears: "point", tail: "up", snout: 0 },
  dog: { ramp: P.hueRamp(5, { hue: 34, sat: 0.55, shift: 40, light: [0.46, 0.86] }),
         line: [58, 40, 36], lit: [150, 108, 84], ear: [196, 120, 84], nose: [52, 38, 40], blush: [244, 164, 150],
         head: { r: 9.2, rx: 10, ry: 8.6 }, ears: "flop", tail: "curl", snout: 1 },
  // Rust fur, dark brown legs and tail rings, a white mask (muzzle, cheeks, brow spots), round
  // ears with white inner fur.
  redpanda: { ramp: P.hueRamp(5, { hue: 20, sat: 0.72, shift: 22, light: [0.36, 0.74] }),
         line: [56, 30, 26], lit: [168, 96, 64], ear: [250, 244, 232], nose: [46, 30, 30], blush: [248, 160, 140],
         head: { r: 9.2, rx: 10.4, ry: 8.6 }, ears: "round", tail: "bushy", snout: 1,
         dark: P.hueRamp(3, { hue: 14, sat: 0.42, shift: 10, light: [0.15, 0.3] }),
         mask: [250, 244, 232], ringEvery: 1 },
  // White fur shaded cool grey, long upright ears with pink inside, a round puff tail, and a
  // hopping gait instead of the walk.
  rabbit: { ramp: P.hueRamp(5, { hue: 235, sat: 0.1, shift: 20, light: [0.64, 0.985] }),
         line: [68, 62, 90], lit: [160, 156, 184], ear: [246, 168, 186], nose: [232, 124, 150], blush: [250, 186, 198],
         head: { r: 9.2, rx: 10, ry: 8.6 }, ears: "long", tail: "puff", snout: 0, gait: "hop" },
};

// Paints the white mask onto a finished 48px frame: only fur pixels inside the ellipses change,
// so the outline and the eyes stay. Ellipses are [cx, cy, rx, ry] in frame pixels.
function paintMask(b, k, spots) {
  if (!k.mask) return;
  const fur = new Set([...k.ramp, ...(k.dark || [])].map(P.col)), white = P.col(k.mask);
  for (const [cx, cy, rx, ry] of spots)
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++)
      for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
        if (((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 > 1) continue;
        if (fur.has(b.get(x, y))) b.pset(x, y, white);
      }
}
// Draws a tail list cap by cap, every `ringEvery`-th cap in the dark ramp: a ringed tail.
function solidTail(big, k, tail, pal, opt) {
  if (!k.ringEvery) return P.solid(big, tail, pal, opt);
  tail.forEach((c, i) => P.solid(big, [c], Math.floor(i / k.ringEvery) % 2 ? k.dark : pal, opt));
}

// all geometry in 1x units, scaled by Z when drawn
const s = (v) => v * Z;
const cap = (ax, ay, bx, by, ra, rb) => P.cap(s(ax), s(ay), s(bx), s(by), s(ra), s(rb ?? ra));
const ell = (x, y, rx, ry, rot) => P.ell(s(x), s(y), s(rx), s(ry), rot || 0);

function leg(hx, hy, fx, fy, l1, l2, dir, r0) {
  const [kx, ky] = P.ik(hx, hy, fx, fy, l1, l2, dir);
  return [cap(hx, hy, kx, ky, r0, r0 * 0.85), cap(kx, ky, fx, fy - 0.6, r0 * 0.85, r0 * 0.75), ell(fx + 0.6, fy - 0.9, r0 * 1.05, r0 * 0.8)];
}

// one pose description -> 48x48 buffer
function render(sp, pose) {
  const k = SPECIES[sp], big = new P.Buf(F * Z, F * Z), pal = k.ramp;
  const far = pose.legs.filter((l) => l.far), near = pose.legs.filter((l) => !l.far);
  const legPal = k.dark || pal;
  for (const l of far) P.solid(big, leg(...l.args), legPal, { dark: 0.78 });
  if (pose.tailBehind) solidTail(big, k, pose.tail, pal, { dark: 0.9 });
  P.solid(big, pose.body, pal);
  if (pose.limbs) P.solid(big, pose.limbs, legPal);
  if (!pose.armsFront) for (const l of near) P.solid(big, leg(...l.args), legPal);
  if (!pose.tailBehind && pose.tail) solidTail(big, k, pose.tail, pal);
  if (pose.ears && pose.earsBehind) P.solid(big, pose.ears, pal);
  P.solid(big, pose.head, pal);
  if (pose.ears && !pose.earsBehind) P.solid(big, pose.ears, pal, { dark: 0.82 });
  if (pose.armsFront) for (const l of near) P.solid(big, leg(...l.args), legPal);
  if (pose.inner) P.solid(big, pose.inner, [k.nose, k.ear, k.blush], { ambient: 0.6 });
  // reduce: average each 4x4 block, snap to the ramp with a thin dither strip
  let small = P.resize(big, F, F);
  small = P.quantize(small, 8 + (k.dark ? k.dark.length : 0), { palette: [...pal, ...(k.dark || []), P.col(k.ear), P.col(k.blush), P.col(k.nose)], dither: 0.2 }).buf;
  small = P.smoothEdge(small);
  small = P.cleanup(small, { tol: 20 });
  // outline in the sprite's own colours, light from the top left
  let out = P.selout(P.rimLight(small, pal), k.lit, k.line);
  out = P.crop(out, 1, 1, F, F);
  if (pose.face) pose.face(out, k);
  return out;
}

// inclusive box
const box = (b, x0, y0, x1, y1, c) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) b.pset(x, y, c); };
// 3/4 face looking right: far eye nearer the middle, near eye to the right
function face(cx, cy, opt = {}) {
  return (b, k) => {
    const X = Math.round(cx), Y = Math.round(cy), L = P.col(k.line), W = P.rgb(255, 255, 255);
    const eyes = [X - 2, X + 4];
    paintMask(b, k, [[X + 3, Y + 3.2, 4.2, 2.6], [X - 3.5, Y + 2.6, 2.4, 1.8], [X - 1.5, Y - 2.6, 1.3, 0.9], [X + 4.8, Y - 2.6, 1.3, 0.9]]);
    if (opt.closed) for (const ex of eyes) { b.pset(ex, Y, L); b.pset(ex + 1, Y + 1, L); b.pset(ex + 2, Y, L); }
    else if (opt.happy) for (const ex of eyes) { b.pset(ex, Y + 1, L); b.pset(ex + 1, Y, L); b.pset(ex + 2, Y + 1, L); }
    else for (const ex of eyes) { box(b, ex, Y - 1, ex + 1, Y + 1, L); b.pset(ex, Y - 1, W); }
    const nx = X + 2;
    b.pset(nx, Y + 2, P.col(k.nose)); b.pset(nx + 1, Y + 2, P.col(k.nose));
    b.pset(nx, Y + 3, L); b.pset(nx + 1, Y + 3, L);
    box(b, X - 5, Y + 2, X - 4, Y + 2, P.col(k.blush)); box(b, X + 7, Y + 2, X + 8, Y + 2, P.col(k.blush));
  };
}

function headParts(sp, cx, cy, tilt = 0, opt = {}) {
  const k = SPECIES[sp], h = k.head, parts = [ell(cx, cy, h.rx, h.ry, tilt)];
  if (k.snout) parts.push(ell(cx + 3.5, cy + 3.2, 4.2, 3, 0));
  let ears, inner = null;
  if (k.ears === "point") {
    ears = [cap(cx - 5.5, cy - 4.5, cx - 7, cy - 11.5, 3.4, 0.8), cap(cx + 4.5, cy - 5, cx + 6.5, cy - 11.8, 3.4, 0.8)];
    inner = [cap(cx - 5.6, cy - 6, cx - 6.6, cy - 10, 1.4, 0.5), cap(cx + 4.8, cy - 6.4, cx + 6.2, cy - 10.2, 1.4, 0.5)];
  } else if (k.ears === "long") { // upright, leaning back a little; swept back near the frame top
    const e = (x0, y0, x1, y1, r0, r1) => { const over = Math.max(0, EAR_TOP - y1); return cap(x0, y0, x1 - over, y1 + over, r0, r1); };
    ears = [e(cx - 4, cy - 5.5, cx - 7.5, cy - 16.5, 2.7, 2.1), e(cx + 0.5, cy - 6.5, cx - 1.5, cy - 17.5, 2.7, 2.1)];
    inner = [e(cx - 4.6, cy - 7.5, cx - 7.2, cy - 15.2, 1.1, 0.9), e(cx + 0.2, cy - 8.5, cx - 1.3, cy - 16.2, 1.1, 0.9)];
  } else if (k.ears === "round") {
    ears = [cap(cx - 5.5, cy - 4.5, cx - 7.6, cy - 9.6, 3.6, 2.6), cap(cx + 4.8, cy - 5, cx + 6.8, cy - 9.8, 3.6, 2.6)];
    inner = [cap(cx - 5.8, cy - 6, cx - 7.2, cy - 9.2, 1.7, 1.2), cap(cx + 5, cy - 6.4, cx + 6.5, cy - 9.4, 1.7, 1.2)];
  } else ears = [cap(cx - 6.5, cy - 6.5, cx - 9.5, cy - 0.5, 2.8, 2.4), cap(cx + 6.5, cy - 6.5, cx + 9.6, cy - 0.8, 2.8, 2.4)];
  return { head: parts, ears, inner, earsBehind: k.ears !== "flop", face: face(cx + 1, cy + 0.5, opt),
           faceSpec: { view: "side", cx, cy, opt } }; // faceSpec: for the soft renderer
}

function tailParts(sp, bx, by, t, amp = 1) {
  const k = SPECIES[sp], pts = [];
  if (k.tail === "up") { // long tail rising in an S, tip sways
    for (let i = 0; i <= 5; i++) { const u = i / 5; pts.push([bx - 4 * Math.sin(u * 1.4) + amp * 1.6 * Math.sin(t * 2 * Math.PI + u * 2) * u, by - 12 * u]); }
  } else if (k.tail === "bushy") { // long thick tail sweeping back and up a little, ringed
    for (let i = 0; i <= 7; i++) { const u = i / 7; pts.push([bx - 9.5 * u + amp * 0.8 * Math.sin(t * 2 * Math.PI + u * 2) * u, by + 1 - 7 * u * u]); }
  } else { // short curl over the back
    for (let i = 0; i <= 4; i++) { const u = i / 4, a = Math.PI * 0.95 * u; pts.push([bx - 3.5 * Math.sin(a) + amp * 0.6 * Math.sin(t * 4 * Math.PI) * u, by - 3.5 * (1 - Math.cos(a)) - 2 * u]); }
  }
  if (k.tail === "puff") { const w = amp * 0.4 * Math.sin(t * 2 * Math.PI); return [cap(bx + 0.5, by + 1.5 + w, bx - 0.3, by + 1 + w, 2.6, 2.4)]; }
  const caps = [];
  const r0 = k.tail === "bushy" ? 2.9 : 1.9, dr = k.tail === "bushy" ? 0.06 : 0.12;
  for (let i = 0; i < pts.length - 1; i++) caps.push(cap(...pts[i], ...pts[i + 1], r0 - i * dr, r0 - (i + 1) * dr));
  return caps;
}

// walk: lateral sequence (LH, LF, RH, RF), each foot down 60% of the cycle
const STRIDE = 9, DUTY = 0.6;
function footX(t, phase) {
  const u = (t + phase) % 1;
  if (u < DUTY) return [STRIDE / 2 - STRIDE * (u / DUTY), 0];
  const v = (u - DUTY) / (1 - DUTY), e = P.ease.sine(v);
  return [-STRIDE / 2 + STRIDE * e, -2.6 * Math.sin(Math.PI * v)];
}
function walkPose(sp, t) {
  const bob = 0.5 * Math.cos(4 * Math.PI * t), hipX = 14.5, shX = 28, by = 33.5 + bob;
  const legs = [];
  const set = [["LH", 0, hipX, 1, true], ["LF", 0.25, shX, -1, true], ["RH", 0.5, hipX, 1, false], ["RF", 0.75, shX, -1, false]];
  for (const [, ph, x, dir, isFar] of set) {
    const [dx, lift] = footX(t, ph), off = isFar ? 1.5 : 0;
    legs.push({ far: isFar, args: [x + off, by + 1, x + off + dx + (dir > 0 ? -0.5 : 0.8), GROUND - 1 + lift, 5.2, 5.2, dir, 1.85] });
  }
  const h = headParts(sp, 33.5, 23 + bob * 0.6);
  return { legs, body: [ell(21.5, by - 1, 11.5, 6.6, -0.04)], tail: tailParts(sp, 11, by - 3, t), tailBehind: true, ...h };
}
function sitPose(sp, t) {
  const breathe = 0.35 * Math.sin(2 * Math.PI * t), by = 32;
  const legs = [
    { far: true, args: [28.5, by, 29.5, GROUND - 1, 5.6, 5.6, -1, 2] },
    { far: false, args: [27, by, 27.5, GROUND - 1, 5.6, 5.6, -1, 2.1] },
  ];
  const body = [ell(21, by + 2 - breathe, 9.5, 9 + breathe, 0.35), ell(17, GROUND - 4, 7.2, 4.6, 0)];
  const h = headParts(sp, 29, 21 - breathe * 0.7);
  return { legs, body, tail: tailParts(sp, 12, GROUND - 2, t * 0.5, 0.6).map((c) => c), tailBehind: true, ...h };
}

module.exports = { P, paintMask, solidTail, render, walkPose, sitPose, headParts, tailParts, face, ell, cap, leg, SPECIES, GROUND, STRIDE, DUTY };

if (require.main === module) {
  const out = process.argv[2], items = [];
  for (const sp of (process.argv[3] || "cat,dog").split(",")) {
    const frames = []; for (let i = 0; i < 8; i++) frames.push(render(sp, walkPose(sp, i / 8)));
    frames.forEach((f, i) => items.push({ buf: f, label: sp + " w" + i }));
    items.push({ buf: render(sp, sitPose(sp, 0)), label: sp + " sit" });
    require("fs").writeFileSync(out + "/" + sp + "-walk.gif", P.gif(frames, { delay: 110, scale: 4 }));
  }
  P.save(P.sheet(items, { cols: 9, scale: 4 }), out + "/sheet.png");
}
