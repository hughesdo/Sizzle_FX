// Per-frame SAM 2 selection into a new mask track, for objects SAM tracking loses (hard cuts, several objects).
// Each prompt holds ONE object; results are max-combined and soft-thresholded. Runs in the page (not awaited).
//   window.__spkCfg = { name: 'speakers', from: 133.0, to: 151.6, step: 1,
//                       prompts: [[{x:.12,y:.55,label:1},{x:.06,y:.8,label:1}], [{x:.88,y:.55,label:1},{x:.94,y:.8,label:1}]] }
//   then evaluate this file; poll window.__spk ({done,total,finished,err}); then
//   await __sfx.masks.adopt(window.__spkTrack) and save the project. Points are normalised, top-left origin.
(() => {
  const A = window.__sfx, M = A.masks, fps = M.info.fps, C = window.__spkCfg;
  const st = window.__spk = { done: 0, total: 0, err: null, finished: false };
  (async () => {
    const { MaskTrack } = await import('/src/mask/maskTrack.js');
    const ref = M.tracks[0];
    let tr = M.tracks.find((t) => t.name === C.name);
    if (!tr) {
      tr = new MaskTrack({ id: 'm' + Date.now().toString(36) + 'pf', name: C.name, provider: 'sam2', width: ref.width, height: ref.height, frames: ref.frames, params: { from: C.from, to: C.to } });
      const z = new Uint8Array(tr.width * tr.height);
      for (let i = 0; i < tr.frames; i++) tr.setFrame(i, z);
    }
    window.__spkTrack = tr;
    const f0 = Math.round(C.from * fps), f1 = Math.round(C.to * fps), step = C.step || 1;
    st.total = Math.ceil((f1 - f0) / step);
    const soft = (v) => { const x = Math.min(1, Math.max(0, (v - 90) / 80)); return Math.round(255 * x * x * (3 - 2 * x)); };
    for (let f = f0; f < f1; f += step) {
      const out = new Uint8Array(tr.width * tr.height);
      for (const pts of C.prompts) {
        const r = await M.select(f, pts, C.level ?? 0);
        const a = new Uint8Array(r.alpha);
        for (let i = 0; i < a.length; i++) { const v = soft(a[i]); if (v > out[i]) out[i] = v; }
      }
      for (let k = 0; k < step && f + k < f1; k++) tr.setFrame(f + k, out);
      st.done++;
    }
    st.finished = true;
  })().catch((e) => { st.err = String(e && e.stack || e); });
  return 'started';
})()
