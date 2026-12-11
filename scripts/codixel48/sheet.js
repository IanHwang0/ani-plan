const P = require(process.env.HOME + "/.claude/skills/codixel/core/pixel.js");
const [dir, out, sp] = process.argv.slice(2), rows = [];
for (const a of ["idle","walk","run","sleep","drowsy","done","cheer","groom","stretch","hang","peek","jump","turn","pounce","roll"]) {
  const strip = P.load(`${dir}/${sp}/${a}.png`), n = strip.w / 48;
  for (let i = 0; i < n; i++) { const b = new P.Buf(48, 48); b.clear([246,242,228]); for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) { const c = strip.px[y*strip.w + i*48 + x]; if (c>>>24) b.px[y*48+x] = c; } rows.push({ buf: b, label: `${a} ${i}` }); }
}
P.save(P.sheet(rows, { cols: 10, scale: 2 }), out);
