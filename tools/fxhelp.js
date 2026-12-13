// In-page helpers for scripting the editor (paste or evaluate over CDP after the app has a video open).
// __h.setPlan(plan, nLanes): plan = [{fx, lane (1-based), start, dur, params, mask (track name), ...segment fields}]
// __h.frameAt(t, warm), __h.sheet(name, times, {cols, scale, warm}) -> saved via /__dev/save to test-media/_out
// __h.maskStats(name, step) -> [t, area %, solidity] per step
(() => {
const app = () => window.__sfx;
const H = {};
H.setPlan = (plan, nLanes) => {
  const A = app(), P = A.project;
  while (P.lanes.length < nLanes) A.timeline.addLane();
  const seen = new Set();
  P.lanes.forEach((l, i) => { while (seen.has(l.id)) l.id += String.fromCharCode(97 + i); seen.add(l.id); });
  // lanes beyond nLanes stay; remove nothing
  P.segments.length = 0;
  A.timeline.render();
  const miss = [];
  for (const p of plan) {
    const s = A.timeline.addSegment(p.fx, P.lanes[p.lane - 1].id, p.start, p.dur);
    if (!s) { miss.push(p.fx + '@' + p.start); continue; }
    const { fx, lane, start, dur, params, mask, ...rest } = p;
    Object.assign(s, rest);
    if (mask) s.maskTrackId = A.masks.tracks.find((t) => t.name === mask)?.id ?? null;
    if (params) Object.assign(s.params, params);
  }
  A.timeline.render?.();
  return { n: P.segments.length, lanes: P.lanes.length, uniqueLanes: new Set(P.lanes.map((l) => l.id)).size, miss };
};
const seek = async (t) => {
  const v = document.querySelector('#video');
  if (Math.abs(v.currentTime - t) < 1e-4) return;
  await new Promise((r) => { v.addEventListener('seeked', r, { once: true }); v.currentTime = t; });
  await new Promise((r) => { v.requestVideoFrameCallback?.(() => r()); setTimeout(r, 150); });
};
H.frameAt = async (t, warm = 0) => {
  const A = app(), fps = A.info.fps;
  for (let k = warm; k >= 0; k--) {
    const tt = Math.max(0, t - k / fps) + 0.5 / fps;
    await seek(tt);
    A.uploadVideoFrame();
    A.drawAt(tt);
  }
  const R = A.renderer, w = R.width, h = R.height, px = R.readPixels();
  const out = new ImageData(w, h);
  for (let y = 0; y < h; y++) out.data.set(px.subarray((h - 1 - y) * w * 4, (h - y) * w * 4), y * w * 4);
  return out;
};
H.sheet = async (name, times, { cols = 3, scale = 0.5, warm = 0 } = {}) => {
  const imgs = [];
  for (const t of times) imgs.push([t, await H.frameAt(t, warm)]);
  const w = Math.round(imgs[0][1].width * scale), h = Math.round(imgs[0][1].height * scale);
  const rows = Math.ceil(imgs.length / cols);
  const c = new OffscreenCanvas(w * cols, h * rows), g = c.getContext('2d');
  const tmp = new OffscreenCanvas(imgs[0][1].width, imgs[0][1].height), tg = tmp.getContext('2d');
  imgs.forEach(([t, im], i) => {
    tg.putImageData(im, 0, 0);
    const x = (i % cols) * w, y = Math.floor(i / cols) * h;
    g.drawImage(tmp, x, y, w, h);
    g.fillStyle = '#000a'; g.fillRect(x, y, 62, 20); g.fillStyle = '#ff0'; g.font = '14px monospace'; g.fillText(t.toFixed(2), x + 4, y + 15);
  });
  const blob = await c.convertToBlob({ type: 'image/jpeg', quality: 0.85 });
  const r = await fetch(`/__dev/save?name=${encodeURIComponent(name)}`, { method: 'POST', body: blob });
  return (await r.json()).saved;
};
// per-0.5s mask stats from the people track: [t, area%, solidity]
H.maskStats = (name = 'people', step = 0.5) => {
  const A = app(), tr = A.masks.tracks.find((t) => t.name === name);
  const fps = A.info.fps, out = [];
  for (let t = 0; t < A.info.duration; t += step) {
    const fi = Math.min(tr.frames - 1, Math.round(t * fps));
    if (fi >= tr.filled) { out.push([+t.toFixed(1), null]); continue; }
    const f = tr.frame(fi);
    let a = 0, s = 0, n = f.length;
    for (let i = 0; i < n; i++) { if (f[i] >= 30) a++; if (f[i] >= 220) s++; }
    out.push([+t.toFixed(1), +(100 * a / n).toFixed(1), a ? +(s / a).toFixed(2) : 0]);
  }
  return out;
};
window.__h = H;
})();
