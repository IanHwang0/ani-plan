// Full 48px action set for ani-plan, built on the approved codixel concept (pet.js).
// Run: node scripts/codixel48/gen.js Assets/Sprites   (needs the codixel skill in ~/.claude/skills)
// Writes <out>/<kind>/<action>.png (frames left to right, facing left like the old set)
// and <action>.txt (palette letters for photo pets: K W O D C P B .).
const fs = require("fs");
const M = require("../../docs/concepts/codixel48/pet.js"), { P, render, walkPose, sitPose, headParts, tailParts, paintMask, solidTail, ell, cap, leg, SPECIES, GROUND } = M;
const G = GROUND;

// ---------- front view ----------
const box = (b, x0, y0, x1, y1, c) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) b.pset(x, y, c); };
function frontFace(cx, cy, opt = {}) {
  return (b, k) => {
    const X = Math.round(cx - 0.5), Y = Math.round(cy), L = P.col(k.line), W = P.rgb(255, 255, 255);
    const eyes = [X - 4, X + 4]; // 2px wide eyes, symmetric about X + 0.5
    paintMask(b, k, [[X + 1, Y + 3.4, 4.6, 2.6], [X - 6, Y + 2.4, 2.2, 1.8], [X + 7, Y + 2.4, 2.2, 1.8], [X - 3.5, Y - 2.8, 1.3, 0.9], [X + 4.5, Y - 2.8, 1.3, 0.9]]);
    for (const ex of eyes) {
      if (opt.closed) { b.pset(ex - 1, Y, L); b.pset(ex, Y + 1, L); b.pset(ex + 1, Y + 1, L); b.pset(ex + 2, Y, L); }
      else if (opt.happy) { b.pset(ex - 1, Y + 1, L); b.pset(ex, Y, L); b.pset(ex + 1, Y, L); b.pset(ex + 2, Y + 1, L); }
      else if (opt.half) { box(b, ex, Y, ex + 1, Y + 1, L); b.pset(ex - 1, Y, L); b.pset(ex + 2, Y, L); }
      else { box(b, ex, Y - 1, ex + 1, Y + 1, L); b.pset(ex, Y - 1, W); }
    }
    b.pset(X, Y + 2, P.col(k.nose)); b.pset(X + 1, Y + 2, P.col(k.nose));
    b.pset(X - 1, Y + 3, L); b.pset(X + 2, Y + 3, L); b.pset(X, Y + 3, L); b.pset(X + 1, Y + 3, L);
    if (opt.open) { box(b, X, Y + 4, X + 1, Y + 5, P.col(k.nose)); b.pset(X - 1, Y + 4, L); b.pset(X + 2, Y + 4, L); }
    box(b, X - 7, Y + 2, X - 6, Y + 2, P.col(k.blush)); box(b, X + 7, Y + 2, X + 8, Y + 2, P.col(k.blush));
  };
}
function frontHead(sp, cx, cy, opt = {}) {
  const k = SPECIES[sp], parts = [ell(cx, cy, 10, 8.4, opt.tilt || 0)];
  if (k.snout) parts.push(ell(cx, cy + 3.4, 4.4, 2.9));
  let ears, inner = null;
  if (k.ears === "point") {
    ears = [cap(cx - 5.5, cy - 4.5, cx - 7.5, cy - 11.5, 3.4, 0.8), cap(cx + 5.5, cy - 4.5, cx + 7.5, cy - 11.5, 3.4, 0.8)];
    inner = [cap(cx - 5.8, cy - 6, cx - 7.1, cy - 10, 1.4, 0.5), cap(cx + 5.8, cy - 6, cx + 7.1, cy - 10, 1.4, 0.5)];
  } else if (k.ears === "long") { // near the frame top the ears splay outward instead of clipping
    const e = (s, x0, y0, x1, y1, r0, r1) => { const over = Math.max(0, 3.2 - y1); return cap(x0, y0, x1 + s * over, y1 + over, r0, r1); };
    ears = [e(-1, cx - 4, cy - 6, cx - 5.5, cy - 16, 2.7, 2.1), e(1, cx + 4, cy - 6, cx + 5.5, cy - 16, 2.7, 2.1)];
    inner = [e(-1, cx - 4.2, cy - 8, cx - 5.4, cy - 14.8, 1.1, 0.9), e(1, cx + 4.2, cy - 8, cx + 5.4, cy - 14.8, 1.1, 0.9)];
  } else if (k.ears === "round") {
    ears = [cap(cx - 6, cy - 4.5, cx - 8, cy - 9.8, 3.6, 2.6), cap(cx + 6, cy - 4.5, cx + 8, cy - 9.8, 3.6, 2.6)];
    inner = [cap(cx - 6.2, cy - 6, cx - 7.6, cy - 9.3, 1.7, 1.2), cap(cx + 6.2, cy - 6, cx + 7.6, cy - 9.3, 1.7, 1.2)];
  } else ears = [cap(cx - 8, cy - 5.5, cx - 10.8, cy + 1.5, 2.8, 2.4), cap(cx + 8, cy - 5.5, cx + 10.8, cy + 1.5, 2.8, 2.4)];
  return { head: parts, ears, inner, earsBehind: k.ears !== "flop", face: frontFace(cx, cy + 0.5, opt), faceSpec: { view: "front", cx, cy, opt },
           chest: k.snout ? [[cx, cy + 3.4, 4.4, 2.9]] : [] };
}
// Bushy ringed tail along a polyline, cut into short caps so solidTail can alternate rings.
function bushy(pts, n = 7, r0 = 2.7, r1 = 2.1) {
  const segs = pts.slice(1).map((q, i) => Math.hypot(q[0] - pts[i][0], q[1] - pts[i][1])), total = segs.reduce((a, b) => a + b, 0);
  const at = (d) => { for (let i = 0; i < segs.length; i++) { if (d <= segs[i] || i === segs.length - 1) { const u = Math.min(1, d / segs[i]); return [pts[i][0] + (pts[i + 1][0] - pts[i][0]) * u, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * u]; } d -= segs[i]; } };
  const caps = [];
  for (let i = 0; i < n; i++) caps.push(cap(...at(total * i / n), ...at(total * (i + 1) / n), r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n));
  return caps;
}
// The cat and dog keep their own tails; a bushy-tailed species swaps in a ringed tail on the same path.
const puff = ([x, y]) => [cap(x, y, x - 0.6, y - 0.4, 2.6, 2.4)];
const tailOn = (sp, caps, pts) => SPECIES[sp].tail === "bushy" ? bushy(pts) : SPECIES[sp].tail === "puff" ? puff(pts[0]) : caps;
const frontTail = (sp, t, lift = 0) => SPECIES[sp].tail === "puff" ? puff([31.5, G - 3 - lift])
  : SPECIES[sp].tail === "bushy"
  ? bushy([[30, G - 2.5], [37, G - 3.5 - lift], [40 + Math.sin(t * 6.28) * 0.8, G - 11 - lift]])
  : SPECIES[sp].tail === "up"
  ? [cap(31, G - 2, 36.5, G - 3 - lift, 1.9, 1.8), cap(36.5, G - 3 - lift, 39, G - 8 - lift, 1.8, 1.6), cap(39, G - 8 - lift, 38 + Math.sin(t * 6.28), G - 13 - lift, 1.6, 1.4)]
  : [cap(30.5, G - 4, 34, G - 7, 1.9, 1.7), cap(34, G - 7, 33 + Math.sin(t * 6.28) * 0.8, G - 10, 1.7, 1.4)];
const paw = (x, y, r = 2.2) => ell(x, y, r, r * 0.75);
function frontSit(sp, t, o = {}) {
  const up = o.up || 0, hx = 24, hy = 21 + (o.headDrop || 0) - up, by = 34 - up;
  const legs = [], body = [ell(hx, by, 8.6, 9.2), ell(hx - 6, G - 3.5 - up, 4.8, 4), ell(hx + 6, G - 3.5 - up, 4.8, 4)];
  const fl = [[hx - 3, by - 2, hx - 3, G - 1.5 - up], [hx + 3, by - 2, hx + 3, G - 1.5 - up]];
  if (o.armsUp) { fl[0] = [hx - 5, by - 3, hx - 9.5, by - 13 - o.armsUp]; fl[1] = [hx + 5, by - 3, hx + 9.5, by - 13 - o.armsUp]; }
  if (o.lick) fl[1] = [hx + 4, by - 2, hx + 2 + o.lick, hy + 6];
  const arms = fl.map(([ax, ay, bx, by2]) => [cap(ax, ay, bx, by2, 2.1, 1.9), paw(bx, by2 + (o.armsUp ? -0.5 : -0.3))]).flat();
  const h = frontHead(sp, hx, hy, o.face || {});
  const dark = !!SPECIES[sp].dark, down = o.armsUp || o.lick ? [] : arms;
  return { legs: [], body: [...body, ...(dark ? [] : down)], limbs: dark ? down : null, extra: o.armsUp || o.lick ? arms : null,
           tail: frontTail(sp, t, up), tailBehind: true, ...h,
           chest: [[hx, by - 3, 4, 4.5], ...h.chest] };
}
function frontLoaf(sp, t, opt = {}) {
  const br = 0.4 * Math.sin(2 * Math.PI * t);
  const h = frontHead(sp, 24, 30.5 - br * 0.4, opt);
  return { legs: [], body: [ell(24, G - 5.5, 14, 5.6 + br * 0.4), paw(19.5, G - 1.5, 2.4), paw(28.5, G - 1.5, 2.4)],
           tail: tailOn(sp, [cap(36, G - 2, 42, G - 3.5, 1.9, 1.6)], [[34, G - 2.5], [44, G - 3.5]]), tailBehind: true, ...h, chest: h.chest };
}
// ---------- side poses (facing right; mirrored on export) ----------
const legArgs = (hx, hy, fx, fy, dir, far, r = 1.85, l = 5.2) => ({ far, args: [hx + (far ? 1.5 : 0), hy, fx + (far ? 1.5 : 0), fy, l, l, dir, r] });
const sideChest = (hx, hy) => [[hx - 1.5, hy + 7, 3.2, 3.6]];
function sideBody(sp, { hipX = 14.5, shX = 28, by = 33.5, feet, tilt = -0.04, head = [33.5, 23], headOpt = {}, tailT = 0, tailAmp = 1, bodyLen = 11.5 }) {
  const legs = feet.map(([which, fx, fy]) => {
    const front = which[1] === "F", far = which[0] === "L";
    return legArgs(front ? shX : hipX, by + 1, fx, fy, front ? -1 : 1, far);
  });
  const h = headParts(sp, head[0], head[1], 0, headOpt);
  const k = SPECIES[sp];
  return { legs, body: [ell((hipX + shX) / 2, by - 1, bodyLen, 6.6, tilt)], tail: tailParts(sp, hipX - 3.5, by - 3, tailT, tailAmp), tailBehind: true, ...h,
           chest: [...sideChest(head[0], head[1]), ...(k.snout ? [[head[0] + 4.5, head[1] + 3.7, 4.2, 3]] : [])] };
}
function run(sp, i) {
  // rotary gallop, 6 frames: [front foot dx, lift], [hind foot dx, lift], body rise
  const F = [[-4, 0, 5, 0, 0], [6, 3, -6, 0, 0.6], [7, 1.5, -7, 1.5, 1.8], [3, 0, -3, 3, 1], [-2, 0, 2, 3, 0.3], [-5, 2.5, 5, 0.5, 0.2]][i];
  const by = 33.5 - F[4], hipX = 13.5, shX = 29;
  return sideBody(sp, { hipX, shX, by, bodyLen: 12.5, tilt: [0.05, -0.04, -0.08, 0.06, 0.08, 0.02][i], head: [35, 23.5 - F[4] * 0.7], tailT: i / 6, tailAmp: 1.4,
    feet: [["LH", hipX + F[2] + 1, G - 1 - F[3]], ["RH", hipX + F[2] - 1, G - 1 - F[3]], ["LF", shX + F[0] + 1, G - 1 - F[1]], ["RF", shX + F[0] - 1, G - 1 - F[1]]] });
}
// Hop for a rabbit, 8 frames: gather, push, stretch, fall, land on the front paws, bring the
// hind feet under, settle twice. Body stays centred so the window moves the rabbit along.
function hop(sp, i) {
  const H = [ // by, tilt, [hind dx, lift], [front dx, lift], head [x, y]
    [35, 0.02, [3, 0], [0, 0], [34, 25]], [32, -0.22, [-4, 0], [4, 3], [35, 20.5]], [29, -0.1, [-6, 2.5], [6, 4], [36, 18.5]],
    [29.5, 0.14, [-4, 4.5], [6, 1.5], [36.5, 21]], [32.5, 0.24, [0, 4.5], [4, 0], [36, 24.5]], [34.5, 0.1, [3, 1.5], [2, 0], [35, 25.5]],
    [35, 0.02, [3, 0], [0.5, 0], [34, 25]], [35, 0.02, [3, 0], [0, 0], [34, 24.6]]][i];
  const [by, tilt, [hx, hl], [fx, fl], head] = H, hipX = 15, shX = 28;
  return sideBody(sp, { hipX, shX, by, tilt, head, tailT: i / 8, bodyLen: 11,
    feet: [["LH", hipX + hx + 1, G - 1 - hl], ["RH", hipX + hx - 1, G - 1 - hl], ["LF", shX + fx + 1, G - 1 - fl], ["RF", shX + fx - 1, G - 1 - fl]] });
}
const stride = (sp, t) => SPECIES[sp].gait === "hop" ? hop(sp, Math.round(t * 8) % 8) : walkPose(sp, t);
function crouch(sp, rump = 0, headOpt = {}, wig = 0) {
  return sideBody(sp, { hipX: 14, shX: 29, by: 37, tilt: -0.22 - rump * 0.05, head: [35, 30], headOpt, tailT: wig, tailAmp: 1.6, bodyLen: 11.5,
    feet: [["LH", 11 + wig, G - 1], ["RH", 13 + wig, G - 1], ["LF", 34, G - 1], ["RF", 36, G - 1]] });
}
function bow(sp, depth, headOpt = {}) {
  const d = depth;
  return sideBody(sp, { hipX: 15, shX: 28, by: 33.5 + d * 2, tilt: -0.05 - d * 0.28, head: [33 + d * 2, 23 + d * 8], headOpt, tailT: 0.2, bodyLen: 11.5,
    feet: [["LH", 14, G - 1], ["RH", 16, G - 1], ["LF", 30 + d * 8, G - 1], ["RF", 32 + d * 8, G - 1]] });
}
function leapSide(sp, rot = -0.45, up = 6) {
  return sideBody(sp, { hipX: 14, shX: 29, by: 31 - up, tilt: rot, head: [35, 17 - up], tailT: 0.3, bodyLen: 13,
    feet: [["LH", 6, 36 - up], ["RH", 7, 37 - up], ["LF", 38, 26 - up], ["RF", 39, 27.5 - up]] });
}
function lie(sp, t, opt = {}) {
  const k = SPECIES[sp], br = 0.3 * Math.sin(2 * Math.PI * t);
  const h = headParts(sp, 34, 32.5 + (opt.headDrop || 0), 0, opt.face || {});
  return { legs: [], body: [ell(22, G - 5.5, 13, 5.5 + br, 0), cap(30, G - 1.5, 40, G - 1.2, 1.9, 1.7)],
    tail: tailOn(sp, [cap(10, G - 3, 4, G - 1.5 - (opt.flick || 0), 1.9, 1.5)], [[11, G - 3], [3.5, G - 2.5 - (opt.flick || 0)]]), tailBehind: true, ...h,
    chest: k.snout ? [[38.5, 36.2 + (opt.headDrop || 0), 4.2, 3]] : [] };
}
function onBack(sp, a, kick) {
  // a: 0 on side .. 1 belly up. Legs point up as the roll goes over.
  const k = SPECIES[sp], by = G - 6;
  const up = (x, l) => cap(x, by - 3, x + kick * (l % 2 ? 1 : -1), by - 3 - 6 * a, 1.8, 1.6);
  const legsUp = a > 0.2 ? [up(16, 0), up(19, 1), up(27, 2), up(30, 3)].concat([16, 19, 27, 30].map((x, i) => paw(x + kick * (i % 2 ? 1 : -1), by - 3.5 - 6 * a, 1.9))) : [];
  const h = headParts(sp, 35, 35, 0.3 * a, { happy: true });
  return { legs: [], body: [ell(23, by, 12.5, 5.8, 0)], extra: legsUp, tail: tailOn(sp, [cap(11, G - 3, 4, G - 2 - 2 * a, 1.9, 1.5)], [[12, G - 3], [3.5, G - 2.5 - 2 * a]]), tailBehind: true, ...h,
    chest: a > 0.5 ? [[23, by - 2.5, 8, 2.8]] : [] };
}
// ---------- render, mark, export ----------
function draw(sp, pose) {
  if (pose.layers) return { buf: renderLayers(sp, pose.layers), chest: [] };
  const extra = pose.extra; // parts drawn on top of the head (raised arms)
  if (extra) { pose = { ...pose, armsFront: true, legs: [] }; }
  // render() draws near legs after the head when armsFront; push extra in as legs-free solids
  const buf = extra ? renderWithExtra(sp, pose, extra) : render(sp, pose);
  return { buf, chest: pose.chest || [] };
}
function renderWithExtra(sp, pose, extra) {
  // append extra caps to the body so they are drawn and shaded in one pass, then on top
  const p2 = { ...pose, body: pose.body, legs: [] };
  p2.inner = pose.inner;
  const orig = p2.face;
  p2.face = orig;
  // trick: draw extra after head by treating it as near legs with armsFront
  p2.armsFront = true;
  p2.legs = []; p2._extra = extra;
  return renderX(sp, p2);
}
function renderX(sp, pose) {
  const k = SPECIES[sp], Z = 4, F = 48, big = new P.Buf(F * Z, F * Z), pal = k.ramp, legPal = k.dark || pal;
  if (pose.tailBehind && pose.tail) solidTail(big, k, pose.tail, pal, { dark: 0.9 });
  P.solid(big, pose.body, pal);
  if (pose.limbs) P.solid(big, pose.limbs, legPal);
  if (!pose.tailBehind && pose.tail) solidTail(big, k, pose.tail, pal); // a back view shows the tail over the rump
  if (pose.ears && pose.earsBehind) P.solid(big, pose.ears, pal);
  P.solid(big, pose.head, pal);
  if (pose.ears && !pose.earsBehind) P.solid(big, pose.ears, pal, { dark: 0.82 });
  if (pose.inner) P.solid(big, pose.inner, [k.nose, k.ear, k.blush], { ambient: 0.6 });
  P.solid(big, pose._extra, pose.extraDark ? legPal : pal); // raised arms over the face stay in fur colour
  let small = P.resize(big, F, F);
  small = P.quantize(small, 8 + (k.dark ? k.dark.length : 0), { palette: [...pal, ...(k.dark || []), P.col(k.ear), P.col(k.blush), P.col(k.nose)], dither: 0.2 }).buf;
  small = P.smoothEdge(small); small = P.cleanup(small, { tol: 20 });
  let out = P.selout(P.rimLight(small, pal), k.lit, k.line);
  out = P.crop(out, 1, 1, F, F);
  if (pose.face) pose.face(out, k);
  return out;
}
function letters(sp, buf, chest) {
  const k = SPECIES[sp], map = new Map();
  map.set(P.col(k.line), "K"); map.set(P.col(k.lit), "K"); map.set(P.rgb(255, 255, 255), "W");
  map.set(P.col(k.ear), "P"); map.set(P.col(k.blush), "B"); map.set(P.col(k.nose), k.snout ? "K" : "P");
  k.ramp.forEach((c, i) => { if (!map.has(P.col(c))) map.set(P.col(c), i === 0 ? "D" : "O"); });
  (k.dark || []).forEach((c) => { if (!map.has(P.col(c))) map.set(P.col(c), "D"); });
  if (k.mask && !map.has(P.col(k.mask))) map.set(P.col(k.mask), "W");
  COAT.forEach((c, i) => { if (!map.has(P.col(c))) map.set(P.col(c), i < 2 ? "R" : "Y"); }); // raincoat: R shade, Y yellow
  const keys = [...map.keys()];
  const near = (c) => { const [r, g, b] = P.unpack(c); let best = keys[0], bd = 1e9; for (const q of keys) { const [r2, g2, b2] = P.unpack(q); const d = (r - r2) ** 2 + (g - g2) ** 2 + (b - b2) ** 2; if (d < bd) { bd = d; best = q; } } return map.get(best); };
  const inChest = (x, y) => chest.some(([cx, cy, rx, ry]) => ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1);
  const rows = [];
  for (let y = 0; y < 48; y++) {
    let s = "";
    for (let x = 0; x < 48; x++) {
      const c = buf.px[y * 48 + x];
      if (!(c >>> 24)) { s += "."; continue; }
      let L = map.get(c) ?? near(c);
      if ((L === "O" || L === "D") && inChest(x, y)) L = "C";
      s += L;
    }
    rows.push(s);
  }
  return rows;
}
// dog: chest and muzzle in the light end of the ramp, as the old set had
function lightChest(sp, buf, chest) {
  const k = SPECIES[sp]; if (!k.snout || k.mask) return; // a masked face keeps its own colours
  const ramp = k.ramp.map(P.col), light = ramp[ramp.length - 1], mid = ramp[ramp.length - 2];
  for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) {
    const c = buf.px[y * 48 + x], i = ramp.indexOf(c);
    if (i < 0 || !chest.some(([cx, cy, rx, ry]) => ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1)) continue;
    buf.px[y * 48 + x] = i >= 2 ? light : mid;
  }
}
const flip = (b) => { const o = new P.Buf(48, 48); for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) o.px[y * 48 + 47 - x] = b.px[y * 48 + x]; return o; };
const flipRows = (rows) => rows.map((r) => [...r].reverse().join(""));

const ACTIONS = {
  idle: (sp) => [0, 1].map((i) => frontSit(sp, i * 0.25)),
  walk: (sp) => [...Array(8)].map((_, i) => stride(sp, i / 8)),
  run: (sp) => [...Array(6)].map((_, i) => run(sp, i)),
  sleep: (sp) => [0, 1, 2, 3].map((i) => {
    const br = 0.45 * Math.sin(2 * Math.PI * i / 4), h = headParts(sp, 32, 35.5 + br * 0.3, 0.15, { closed: true });
    return { legs: [], body: [ell(22, G - 6.5 - br * 0.5, 13, 6.5 + br * 0.5, 0)], tail: tailOn(sp, [cap(10, G - 2.5, 20, G - 1.2, 2, 1.8), cap(20, G - 1.2, 28, G - 1.5, 1.8, 1.5)], [[9, G - 3], [19, G - 1.8], [29, G - 2.2]]), tailBehind: false, ...h, chest: [] };
  }),
  drowsy: (sp) => [0, 1].map((i) => frontSit(sp, 0, { headDrop: i, face: { half: i === 0, closed: i === 1 } })),
  done: (sp) => [0, 1].map((i) => frontLoaf(sp, i / 2, { happy: true })),
  cheer: (sp) => [{ up: 0, armsUp: 0.01, face: { happy: true } }, { up: 3, armsUp: 2, face: { happy: true, open: true } }, { up: 5, armsUp: 3, face: { happy: true, open: true } }, { up: 1.5, armsUp: 1, face: { happy: true } }]
    .map((o, i) => frontSit(sp, i / 4, o)),
  groom: (sp) => [0, 1, 2, 3].map((i) => frontSit(sp, i / 4, { lick: [0, 1, 0, -1][i], face: { closed: true, open: i % 2 === 1 } })),
  stretch: (sp) => [bow(sp, 0), bow(sp, 0.5), bow(sp, 1, { closed: true }), bow(sp, 1, { happy: true })],
  hang: (sp) => [0, 1, 2, 3].map((i) => hangPose(sp, i / 4)),
  peek: (sp) => [lie(sp, 0), lie(sp, 0.5, { flick: 2 })],
  jump: (sp) => [crouch(sp, 0), leapSide(sp), frontSit(sp, 0, { up: 4, armsUp: 4, face: {} }), frontSit(sp, 0.5, { armsUp: 1, face: { happy: true } })],
  turn: (sp) => [stride(sp, 0), frontSit(sp, 0.1, { up: 1 }), frontSit(sp, 0.2)],
  pounce: (sp) => [crouch(sp, 0), crouch(sp, 1, {}, 0.5), crouch(sp, 0, {}, -0.5), leapSide(sp, -0.15, 3), crouch(sp, 0, { happy: true }), sitPose(sp, 0)],
  roll: (sp) => [lie(sp, 0), onBack(sp, 0.4, 0.5), onBack(sp, 1, 1), onBack(sp, 1, -1), onBack(sp, 0.4, -0.5), lie(sp, 0.25)],
};
// Back view, hung by the front paws from the planner's top edge (bar): the back of the head
// with the ears up, a round rump, hind legs and tail dangling, pink toe pads on the soles.
// The whole body swings a little from the paws. With no face to tell the parts apart, the pose
// comes in layers (body, hind legs, tail, head, arms), each outlined on its own and stacked in that order.
function hangPose(sp, t) {
  const sw = Math.sin(2 * Math.PI * t), bar = 6.5, cx = 24, hy = 16.5;
  const x = (y) => cx + sw * 1.4 * (y - bar) / 38; // swing grows with distance from the paws
  const h = frontHead(sp, x(hy), hy, {});
  const foot = (s) => x(43) + s * 4.4 + sw * 0.4;
  const tx = x(36), tail = tailOn(sp, // cat and dog: out past the leg, down, tip curled up
    [cap(tx + 1, 34.5, tx + 6 + sw * 0.4, 37, 1.8, 1.7), cap(tx + 6 + sw * 0.4, 37, tx + 8.5 + sw * 0.8, 40.5, 1.7, 1.7),
     cap(tx + 8.5 + sw * 0.8, 40.5, tx + 9.5 + sw, 44, 1.7, 1.6), cap(tx + 9.5 + sw, 44, tx + 11.5 + sw * 1.2, 42, 1.6, 1.4)],
    [[tx, 34.5], [tx + sw, 38.5], [tx + 1.5 + sw * 1.6, 42]]);
  return { layers: [
    { fur: [ell(x(28), 28, 8, 8, 0.04 * sw), ell(x(34), 34, 9.2, 6.4, 0.04 * sw)] },
    { leg: [-1, 1].flatMap((s) => [cap(x(36) + s * 4, 36, foot(s), 42.5, 2.2, 2), paw(foot(s), 43.6, 2.3)]),
      pink: [-1, 1].map((s) => ell(foot(s), 44, 1.1, 0.8)) },
    { tail },
    { earsBehind: SPECIES[sp].ears !== "flop", ears: h.ears, fur: [ell(x(hy), hy, 9.6, 8.2)], headAt: [x(hy), hy] },
    { leg: [-1, 1].flatMap((s) => [cap(x(23) + s * 8.5, 23, cx + s * 12.5, bar, 2.6, 2.3), paw(cx + s * 12.5, bar - 1.3, 2.7)]) },
  ] };
}
// One outlined pixel layer: the same pipeline as renderX, for a few parts at a time.
// coat and hood are drawn in the raincoat's yellow; ears go over the hood (they poke through).
function renderLayer(sp, L) {
  const k = SPECIES[sp], Z = 4, F = 48, big = new P.Buf(F * Z, F * Z), pal = k.ramp, legPal = k.dark || pal;
  const solid = (list, p, o) => list && list.length && P.solid(big, list, p, o);
  const o = L.dark ? { dark: L.dark } : undefined;
  if (L.tail) solidTail(big, k, L.tail, pal, o);
  if (L.earsBehind && !L.hood) solid(L.ears, pal);
  solid(L.fur, pal, o);
  solid(L.coat, COAT, o);
  solid(L.hood, COAT);
  if (L.ears && L.hood) solid(L.ears, pal, L.earsBehind ? undefined : { dark: 0.82 });
  else if (L.ears && !L.earsBehind) solid(L.ears, pal, { dark: 0.82 });
  solid(L.inner, [k.nose, k.ear, k.blush], { ambient: 0.6 });
  solid(L.leg, legPal, o);
  solid(L.pink, [k.nose, k.ear, k.blush], { ambient: 0.6 });
  const coat = L.coat || L.hood ? COAT : [];
  let small = P.resize(big, F, F);
  small = P.quantize(small, 8 + (k.dark ? k.dark.length : 0) + coat.length, { palette: [...pal, ...(k.dark || []), ...coat, P.col(k.ear), P.col(k.blush), P.col(k.nose)], dither: 0.2 }).buf;
  small = P.smoothEdge(small); small = P.cleanup(small, { tol: 20 });
  small = P.rimLight(small, pal);
  return P.crop(P.selout(coat.length ? P.rimLight(small, COAT) : small, k.lit, k.line), 1, 1, F, F);
}
function renderLayers(sp, layers) {
  const out = new P.Buf(48, 48);
  for (const L of layers) { const b = renderLayer(sp, L); b.px.forEach((c, i) => { if (c >>> 24) out.px[i] = c; }); }
  return out;
}
// ---------- raincoat ----------
// A yellow raincoat with the hood up, worn in the rain instead of holding an umbrella. The coat
// covers the body; the hood covers the top of the head and frames the face, ears poking through.
const COAT = P.hueRamp(5, { hue: 46, sat: 0.9, shift: 12, light: [0.5, 0.88] });
function hoodFor(sp, f) {
  const { cx, cy } = f, k = SPECIES[sp], rx = (k.head && k.head.rx) || 10;
  if (f.view === "back") return [ell(cx, cy - 0.6, 10.4, 9)];
  if (f.view === "front") return [ell(cx, cy - 5.4, 11, 4.6), cap(cx - 9.4, cy - 4, cx - 8.8, cy + 4, 2.3, 1.9), cap(cx + 9.4, cy - 4, cx + 8.8, cy + 4, 2.3, 1.9)];
  return [ell(cx - 0.8, cy - 5.4, rx + 1, 4.6), cap(cx - 8.6, cy - 4, cx - 8, cy + 4, 2.5, 2)]; // side: the flap hangs at the back of the head
}
// The same pose dressed in the coat, as outlined layers so the coat's edge reads against the fur.
function coatLayers(sp, pose) {
  if (pose.layers) return pose.layers.map((L, i) => i === 0 ? { coat: L.fur } : L.headAt ? { ...L, hood: hoodFor(sp, { view: "back", cx: L.headAt[0], cy: L.headAt[1] }) } : L);
  const k = SPECIES[sp], legs = (list) => list.flatMap((l) => leg(...l.args));
  const far = pose.legs.filter((l) => l.far), near = pose.legs.filter((l) => !l.far);
  const extra = pose.extra || pose._extra;
  const armsFront = pose.armsFront || !!extra;
  const L = [];
  if (far.length) L.push({ leg: legs(far), dark: 0.78 });
  if (pose.tailBehind && pose.tail) L.push({ tail: pose.tail, dark: 0.9 });
  L.push({ coat: pose.body });
  if (pose.limbs) L.push({ leg: pose.limbs });
  if (!armsFront && near.length) L.push({ leg: legs(near) });
  if (!pose.tailBehind && pose.tail) L.push({ tail: pose.tail });
  L.push({ fur: pose.head, ears: pose.ears, earsBehind: pose.earsBehind, inner: pose.inner, hood: pose.faceSpec ? hoodFor(sp, pose.faceSpec) : null });
  if (armsFront && near.length) L.push({ leg: legs(near) });
  if (extra) L.push(pose.extraDark ? { leg: extra } : { fur: extra });
  return L;
}
function drawCoat(sp, pose) {
  const buf = renderLayers(sp, coatLayers(sp, pose));
  if (pose.face) pose.face(buf, SPECIES[sp]);
  return { buf, chest: pose.layers ? [] : pose.chest || [] }; // chest light only lands on fur, not the coat
}
module.exports = { ACTIONS, draw, drawCoat, coatLayers, hoodFor, COAT, letters, lightChest, flip, flipRows };
if (require.main === module) {
  const out = process.argv[2], only = process.argv[3], kinds = (process.argv[4] || "cat,dog,redpanda,rabbit").split(",");
  for (const sp of kinds) {
    fs.mkdirSync(`${out}/${sp}`, { recursive: true });
    for (const [name, make] of Object.entries(ACTIONS)) {
      if (only && only !== name) continue;
      const frames = make(sp).map((pose) => { const { buf, chest } = draw(sp, pose); lightChest(sp, buf, chest); return { buf: flip(buf), rows: flipRows(letters(sp, buf, chest)) }; });
      const strip = new P.Buf(48 * frames.length, 48);
      frames.forEach((f, i) => { for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) strip.px[y * strip.w + i * 48 + x] = f.buf.px[y * 48 + x]; });
      P.save(strip, `${out}/${sp}/${name}.png`);
      fs.writeFileSync(`${out}/${sp}/${name}.txt`, frames.map((f) => f.rows.join("\n")).join("\n\n") + "\n");
      const coats = make(sp).map((pose) => { const { buf, chest } = drawCoat(sp, pose); lightChest(sp, buf, chest); return { buf: flip(buf), rows: flipRows(letters(sp, buf, chest)) }; });
      const cs = new P.Buf(48 * coats.length, 48);
      coats.forEach((f, i) => { for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) cs.px[y * cs.w + i * 48 + x] = f.buf.px[y * 48 + x]; });
      P.save(cs, `${out}/${sp}/${name}-coat.png`);
      fs.writeFileSync(`${out}/${sp}/${name}-coat.txt`, coats.map((f) => f.rows.join("\n")).join("\n\n") + "\n");
    }
  }
}
