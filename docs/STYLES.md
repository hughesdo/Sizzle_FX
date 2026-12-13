# Styles

A style is a reusable recipe for dressing a music video with Sizzle FX: which effects to reach for, how long they
last, and what the music has to be doing before they fire. Start from SPICE, pick the variant that fits the genre,
then build on it. Every style shares the "Workflow" at the bottom.

---

## SPICE (the default for every style)

**The video is good as is. The effects are spice that add a little flavour.** A trip look over every shot washes
out the colour and loses the original; that is the failure to avoid.

- Additive only: glow, star-glint, rim light, outlines, rays, body FX. Never a filter that repaints or desaturates the
  frame over a whole shot (st-trippy, candy-flipping, hue-rotate, color-cycle, psychedelic trails, full-frame
  kaleido / twist / warp / slit-scan, a whole-video grade).
- Kicks, not textures: accents start ON a big low hit (librosa low-band peak-pick), last ~1.5-5 s,
  `audioBand: kick`, fade out ~1 s. Quiet passages get nothing.
- Isolate: people via RVM; objects via SAM 2 baked over ONE shot (`params: {from, to}` frames, ~1 min per shot), or
  per frame when the shot has hard cuts; otherwise let a brightness threshold isolate (glow / star-glint on eyes,
  sparkles, windows).
- SAM on stylised AI art is hit and miss, and a mask that is partial inside the object hazes it with aura/outline.
  Dump the alpha before using it; if it's speckled, use a threshold light instead.
- Audition every accent next to the SOURCE frame (the same times with the timeline emptied) and measure it: a light
  accent should change the frame by a mean abs diff of about 2-5. A threshold glow can be a silent no-op on a dim
  shot, and stacked glows on a bright shot blow out to flat white.
- Body FX are the star. Dial them in and out (1-2 s fades), leave gaps, change the look with the scene.
- Camera hits: a few, on the drops / the peak, one 0.4 s `slice-glitch` tear into each drop.

**Light version**: same rules, fewer and quieter pieces. A `neon-outline` (rainbow, width ~5, glow ~30, audioPush ~2,
kick) only where the person mask is a solid silhouette, plus glow / star-glint accents on the big hits. Skip scenes
the source already blows out (fire, sun glow).

---

## Camera motion is punctuation, not a texture

- `kick-zoom`, `st-camera-shake`, `st-beat-drop-shake`, `st-bass-wobble-screen-shake` fire ONLY on big low-end hits
  at a musical change (drop, section entrance, the first hit after a break), in bursts of ~1-3 s.
- Never lay a shaker across a whole section. Same for wobbles and whole-frame distortions (`st-wave-distort`,
  `st-liquid-splash`, `st-heat-distortion`, `mirror-echo`, `st-kaleidoscope-effect`): nice in spots, short.
- Pumping is motion too: if every glow pumps on every kick it still reads as constant. Let most glows follow `level`
  and keep kick-pumping for the peaks.
- Prefer hits without vocals (separate the vocal with `python -m demucs --two-stems=vocals`).

## Light on people and things

- Body effects: `subject-aura`, `neon-outline`, `rotational-clone`, `silhouette-echo`, `pulse-clone`,
  `rgb-split-clone`, `spotlight`, `rim-light`, `subject-rays`. One look per shot or phrase (4-10 s), changing with
  the scene; the trippiest stack (clones + echo) on the biggest chorus or the ending.
- Match glow colour to the set; keep intensity moderate on bright backgrounds (aura + glow on a light wall goes white).
- On busy rainbow backdrops a rainbow outline vanishes: use an ice-white outline. `silhouette-echo` is invisible on
  someone walking straight away from camera; use outline + `pulse-clone` there.
- Supporting touches: `glow` / `st-light-rays` / `halation` on bright sources; `star-glint` on candles, jewels,
  sparkle (lower the threshold when the shot is full of highlights); `light-leak` on flat or graphic shots;
  `lightning` on a couple of hits; `rgb-split` low and short.

## Match the genre

| Genre | Body glow | Camera hits | Notes |
|---|---|---|---|
| Pop / light | rainbow outlines and echoes | 2-3 per song | lots of breathing room |
| Hard / dark rock | ghostly two-colour echo (ice blue -> cold violet, opacity ~.34) + low `rgb-split-clone` | ~1 per 15 s on section hits | short `rgb-split` accents (amount ~.0025) for a ghostly chromatic edge; skip shots where the named person shares the frame |
| Bass-heavy EDM | ~3 trippy moments + a stacked ending (clones -> echo -> outline) | ~6 kick-zooms + 2 short `st-bass-wobble-screen-shake` (~1.5 s) | speakers in shot get `speaker-quake` on a per-frame SAM speaker mask |
| Colour without bodies | none | few | `color-splash` moments (~6-7 s, ~30 % of the song), paint blend, scoped to the background with a dilated + blurred person mask as keep-out |

## Variety between cuts

Each new cut should bring different touches than the last one, not repeat it. When a specific object deserves
something special (speakers, a guitar, a neon sign), write a purpose-built effect for it rather than forcing a
library effect: that is how `speaker-quake` and `color-splash` came about.

## Compare cut (optional)

Side-by-side "Just Sizzle | Sizzle FX" over 16 beats of the best body-FX moment, starting and ending on the beat.
The audio is never touched. The clean cut is the one to post.

## Deliverables

Server render x264 `max` (or NVENC), full-decode every output (`ffmpeg -v error -i f -f null -`), md5 the audio
stream against the source. X caps uploads at 512 MB: make an X copy with `-crf 17 -maxrate 20M -bufsize 40M`.

---

## Workflow (all styles)

1. Probe; 1 fps contact sheets; scene cuts (`select='gt(scene,0.2)'`, dissolves need finer strips). Write a shot map.
2. Audio: librosa tempo, RMS + low band per 4 s (section energy), low-band onset peak-pick for the big hits.
3. Open the video in the app, bake RVM (people) or key (green screen); SAM for objects.
4. Write the timeline as a generator script -> plan.json, body effects on the lowest lanes, looks on top.
   Load it in the page with `tools/fxhelp.js` (`setPlan`).
5. Audition sheets (`sheet`), measure, fix what's too hot or invisible.
6. Server render, verify, deliver.
