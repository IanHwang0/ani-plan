// Loops: run only on screen, pause on hover, focus and the button (WCAG 2.2.2).
const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
document.querySelectorAll('[data-loop]').forEach((el) => {
  const btn = el.querySelector('[data-loop-toggle]');
  const film = el.querySelector('[data-film]');
  const s = { seen: false, hover: false, focus: false, held: reduced };
  const sync = () => {
    const running = s.seen && !s.hover && !s.focus && !s.held;
    el.classList.toggle('is-running', running);
    if (film) running ? film.play().catch(() => {}) : film.pause();
    if (btn) btn.textContent = s.held ? 'Play' : 'Pause';
  };
  btn?.addEventListener('click', () => { s.held = !s.held; sync(); });
  [['pointerenter', 'hover', true], ['pointerleave', 'hover', false], ['focusin', 'focus', true], ['focusout', 'focus', false]]
    .forEach(([t, k, v]) => el.addEventListener(t, (e) => { if (k === 'focus' && e.target === btn) return; s[k] = v; sync(); }));
  new IntersectionObserver(([e]) => { s.seen = e.isIntersecting; sync(); }).observe(el);
});

// Try it: the same rule as the app. Every item checked, and the cat sleeps.
const cat = document.getElementById('try-cat');
const status = document.getElementById('try-status');
const boxes = [...document.querySelectorAll('[data-check]')];
const poses = {
  idle: { src: 'sprites/cat/idle.png', n: 2, dur: '2s' },
  cheer: { src: 'sprites/cat/cheer.png', n: 4, dur: '0.5s' },
  sleep: { src: 'sprites/cat/sleep.png', n: 4, dur: '2s' },
};
let cheerTimer;
const pose = (name) => {
  const p = poses[name];
  const img = cat.querySelector('img');
  cat.style.setProperty('--n', p.n);
  cat.style.setProperty('--dur', p.dur);
  img.src = p.src;
};
const words = ['None', 'One', 'Two', 'Three'];
boxes.forEach((b) => b.addEventListener('change', () => {
  const left = boxes.filter((x) => !x.checked).length;
  clearTimeout(cheerTimer);
  if (left === 0) {
    pose('cheer');
    status.textContent = 'All done. Asleep until tomorrow.';
    cheerTimer = setTimeout(() => pose('sleep'), reduced ? 0 : 1000);
  } else {
    status.textContent = `${words[left]} left. Still awake.`;
    if (b.checked && !reduced) { pose('cheer'); cheerTimer = setTimeout(() => pose('idle'), 1000); } else pose('idle');
  }
}));

// Coat: repaint the shipped letter grid in a sample coat, like the app's photo pets.
const canvas = document.getElementById('coat-canvas');
const grid = document.getElementById('cat-grid').textContent.trim().split('\n');
const css = getComputedStyle(document.documentElement);
const v = (name) => css.getPropertyValue(name).trim();
const paint = (coat) => {
  const ctx = canvas.getContext('2d');
  const map = {
    K: v('--coat-k'), W: v('--coat-w'), P: v('--coat-p'), B: v('--coat-b'),
    O: v(`--coat-${coat}-o`), D: v(`--coat-${coat}-d`), C: v(`--coat-${coat}-c`),
  };
  ctx.clearRect(0, 0, 48, 48);
  grid.forEach((row, y) => [...row].forEach((ch, x) => {
    if (!map[ch]) return;
    ctx.fillStyle = map[ch];
    ctx.fillRect(x, y, 1, 1);
  }));
  canvas.closest('.coat__stage').classList.add('is-painted');
};
document.querySelectorAll('input[name="coat"]').forEach((r) => r.addEventListener('change', () => paint(r.value)));
paint(document.querySelector('input[name="coat"]:checked').value);
