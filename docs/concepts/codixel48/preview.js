const M = require("./pet.js"), { P, render, walkPose, sitPose, headParts, tailParts, ell, cap, GROUND } = M;
function sleepPose(sp, t) {
  const br = 0.45 * Math.sin(2 * Math.PI * t);
  const h = headParts(sp, 32, 35.5 + br * 0.3, 0.15, { closed: true });
  return { legs: [], body: [ell(22, GROUND - 6.5 - br * 0.5, 13, 6.5 + br * 0.5, 0)],
    tail: [cap(10, GROUND - 2.5, 20, GROUND - 1.2, 2, 1.8), cap(20, GROUND - 1.2, 28, GROUND - 1.5, 1.8, 1.5)], tailBehind: false, ...h };
}
// hang: front paws hooked over a bar at y=5, body below, back legs dangling, gentle swing
function hangPose(sp, t) {
  const sw = 1.0 * Math.sin(2 * Math.PI * t), bx = 24 + sw * 0.4, bar = 6.5;
  const legs = [
    { far: false, args: [bx - 4.5, 26, bx - 9, bar, 9, 9, 1, 1.8] },
    { far: false, args: [bx + 4.5, 26, bx + 9, bar, 9, 9, -1, 1.8] },
    { far: true, args: [bx - 2.5 + sw * 0.5, 39, bx - 3 + sw * 1.4, 45.5, 3.8, 3.8, 1, 1.8] },
    { far: false, args: [bx + 2.5 + sw * 0.5, 39, bx + 3 + sw * 1.4, 45.5, 3.8, 3.8, -1, 1.8] },
  ];
  const h = headParts(sp, bx - 0.5, 21, 0, {});
  return { legs, body: [ell(bx + sw * 0.3, 34, 7, 7.5, 0.05 * sw)], tail: tailParts(sp, bx - 3, 40, t, 0.8), tailBehind: true, armsFront: true, ...h };
}
const bar = (b) => { for (let x = 2; x < 46; x++) for (const [y, c] of [[6, P.rgb(120, 96, 80)], [7, P.rgb(84, 64, 56)]]) if (!(b.get(x, y) >>> 24)) b.pset(x, y, c); };
const changed = (a, b) => { let n = 0, s = 0; for (let i = 0; i < a.px.length; i++) { if (a.px[i] >>> 24 || b.px[i] >>> 24) s++; if (a.px[i] !== b.px[i]) n++; } return n / s; };
const out = process.argv[2], rows = [], report = [];
for (const sp of ["cat", "dog"]) {
  const walk = [...Array(8)].map((_, i) => render(sp, walkPose(sp, i / 8)));
  const sleep = [...Array(4)].map((_, i) => render(sp, sleepPose(sp, i / 4)));
  const hang = [...Array(4)].map((_, i) => { const f = render(sp, hangPose(sp, i / 4)); bar(f); return f; });
  const sit = render(sp, sitPose(sp, 0));
  walk.forEach((f, i) => rows.push({ buf: f, label: sp + " walk " + i }));
  rows.push({ buf: walk[0], label: "walk 0 again" });
  rows.push({ buf: sit, label: sp + " sit" });
  sleep.forEach((f, i) => rows.push({ buf: f, label: "sleep " + i }));
  hang.forEach((f, i) => rows.push({ buf: f, label: "hang " + i }));
  const e = P.edgeCheck(walk[0]), cc = P.colorCount(walk[0]);
  report.push(`${sp}: edge nubs ${e.nubs.length} strips ${e.strips.length} holes ${e.holes.length}; top colour share ${(cc[0].share * 100 | 0)}%; walk change/frame ` +
    walk.map((f, i) => (changed(f, walk[(i + 1) % 8]) * 100 | 0) + "%").join(" ") + `; sleep change ${(changed(sleep[0], sleep[1]) * 100 | 0)}%`);
  for (const [name, fr, d] of [["walk", walk, 110], ["sleep", sleep, 450], ["hang", hang, 260]])
    require("fs").writeFileSync(`${out}/${sp}-${name}.gif`, P.gif(fr, { delay: d, scale: 4 }));
  // 1x strip on cream paper to check the shape reads at real size
  const paper = new P.Buf(48 * 4 + 12, 52); paper.clear([246, 242, 228]);
  [walk[0], sit, sleep[0], hang[0]].forEach((f, i) => { for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) { const c = f.px[y * 48 + x]; if (c >>> 24) paper.px[(y + 2) * paper.w + x + 2 + i * 51] = c; } });
  rows.push({ buf: paper, label: sp + " at 1x", scale: 1 });
}
P.save(P.sheet(rows, { cols: 9, scale: 3 }), out + "/preview.png");
console.log(report.join("\n"));
