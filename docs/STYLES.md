# Styles

A style is a reusable recipe for dressing a music video with Sizzle FX: which effects to reach for,
how long they last, and what the music has to be doing before they fire. When Don asks for another
video "in the ROCKS style" (or names a new style), start from the recipe here, then build on it.
Add new styles as their own section; refine a style when Don gives notes on a cut.

Every style shares the method in "Workflow" at the bottom.

---

## ROCKS (rock / Halloween music video, Don, 2026-10-30)

Born on the Halloween cut of `sizzle_3c1bd67e3305 VIDEO1.mp4` (2:37.7, 161 BPM). Don's verdict on
v3: "amazing", loved the body glows. His notes for the next cut became the rules below.

**The music video comes first, the effects are seasoning.** Every effect must earn its spot.

### Camera motion is punctuation, not a texture

- `kick-zoom`, `st-camera-shake`, `st-beat-drop-shake`, `st-bass-wobble-screen-shake` and similar
  screen movers fire ONLY on big low-end hits at a musical change (drop, section entrance, the first
  hit after a break), in short bursts: about 1 to 3 s, a handful per song.
- Prefer moments with no vocal (instrumental hits, breaks). Find them by separating the vocal
  (`python -m demucs --two-stems=vocals`) and checking vocal energy around the hit.
- Never lay a shaker across a whole section or the whole song. v3 did (kick-zoom on every kick for
  2:37) and it read as "constantly shaking".
- Same rule for wobbles and other whole-frame distortions (`st-wave-distort`, `st-liquid-splash`,
  `st-heat-distortion`, `mirror-echo`, `st-kaleidoscope-effect`): nice in spots, short.

### Light on people and things is the signature, use it all over

- Body glows are the star: `subject-aura`, `neon-outline`, `rotational-clone`, `silhouette-echo`,
  `pulse-clone`, `rgb-split-clone`, `spotlight`, `rim-light` (two-tone edge light), `subject-rays`
  (beams from behind the silhouette).
- Sprinkle them across the whole video, one look per shot or phrase (about 4 to 10 s each), changing
  colour/look with the scene. Not one look for a minute.
- Match the glow colour to the set (orange/purple in a gothic room, green/orange with pumpkins,
  blue/violet with a blue prop). Keep intensity moderate on bright backgrounds: an aura + glow on a
  light wall washed out to white in v3.
- The trippiest body moment (rotational clones + silhouette echo) goes on the biggest chorus.

### Supporting touches (moderate, scene-matched)

- `glow` / `st-light-rays` / `halation` on bright sources (sun, fire, orbs, lasers), driven by bass.
- `star-glint` (star filter, drive = hat) on candles, chandeliers, jewels, sparkle and water; lower it
  (threshold ~0.87, intensity ~0.7) when the shot is full of highlights.
- `light-leak` (warm film leaks, drive = bass) on flat or graphic shots (phone screens, close-ups).
- `slice-glitch` 0.4 s tears into the big section entrances only.
- `lightning` on a couple of hits (fire, finale), never a whole section.
- `rgb-split` / `st-chromatic-aberration` low and short; on busy footage they double the image.
- A whole-video `film-grade` (grain ~0.03, vignette ~0.28) + light `halation` ties shots together.

### Variety between cuts

Each new cut in a style should bring different light touches, not repeat the last one. v3 used
aura/outline/clones + glow; v4 added rim light, subject rays, star glint and light leaks, and cut
camera motion to 7 short punches (12.3, 48.3, 69.3, 111.9, 127.0, 140.9, 150.3 s on VIDEO1).

### Pumping is also motion (v5 note)

Even with few camera punches, v4 still felt "too constant": nearly every glow pumped on every kick and
the whole-video halation pulsed with the bass, and this song has bass hits all the way through. In v5 the
glows follow `level` (they breathe with the song) at ~40% of the old push, halation and scene glows are
steady, and kick-pumping is kept only for the two peaks (ballroom clones, coffin neon). Camera punches: 5.
Leave room for a human pass: Don tunes the hits by eye in the app (project "Halloween VIDEO1 ROCKS",
lane "CAMERA HITS").

### Compare (before/after)

Optional second cut: side-by-side "Just Sizzle | Sizzle FX" (Chiller, orange) over 16 beats of the
best body-FX moment, both full frames on a blurred, darkened FX backdrop, starting and ending on the
beat. The audio is never touched. The clean cut is the one to post.

### Deliverables

1080p master (lanczos upscale of the 1280x704 source), server render x264 `max`, then X copies with
`-crf 17 -maxrate 20M -bufsize 40M` (X caps uploads at 512 MB). Full-decode every output and md5 the
audio stream against the source.

---

## SPICE (the default for every style, Don, 2026-11-01)

**Don's verdict on the v2 cut: "Yes! Yes! That is awesome. Whatever you did there, that's it!"**
Use this nearly every time unless he adds to it. Build from `demo2/adobe/make_plan.py`.

Don on the first "Adobe out TRIP" cut, which ran a trip look over every shot: "The effects are not the
video. The video is good as is. The effects are spice that add a little flavor." It washed out colour,
went grey in places and lost the original. This rule sits on top of every style, ROCKS included, and
holds even when he says "trip out".

- Additive only: glow, star-glint, rim light, outlines, rays, body FX. Never a filter that repaints or
  desaturates the frame over a shot (st-trippy, candy-flipping, hue-rotate, color-cycle, psychedelic
  trails, full-frame kaleido/twist/warp/slit-scan, whole-video grade).
- Kicks, not textures: accents start ON a big low hit (librosa low-band peak-pick), last ~1.5-5 s,
  `audioBand: kick`, fade out ~1 s. Quiet passages get nothing.
- Isolate: people via RVM; objects via SAM baked over ONE shot (`params: {from, to}` frames, ~1 min per
  shot); otherwise let a brightness threshold isolate (glow / star-glint on eyes, sparkles, windows).
- SAM on stylised AI art is hit and miss: a dark bird on a dark sky and a skull in flowers both failed,
  and a mask that is partial inside the object hazes it with aura/outline. Check the alpha (dump frames)
  before using it; if it's speckled, use a threshold light instead.
- Audition every accent next to the SOURCE frame (render the same times with the timeline emptied).
  Body FX are the favourite; at most 3 camera hits (the drops / the peak), one 0.4 s tear per drop.

Light version (Don, 2026-11-06, "lightly sizzle FX ... mostly audio reactive + the body outline with a glow
pattern"): same rules, fewer and quieter pieces. Body outline = `neon-outline` rainbow, width 5, glow 30,
intensity 1.7, audioPush 2.0, audioBand kick, only on clean RVM runs (solidity check, see CLAUDE.md "Driving the
app"). Audio reactive = glow / star-glint accents on the big hits whose thresholds are tuned by measuring the
difference vs the source (about 2-5 mean abs, additive). Skip scenes the source already blows out (fire, sun glow).
Reference build: `demo2/losing/make_plan.py` -> project "Losing It FX".

First cut: `demo2/adobe/make_plan.py` -> project "Adobe out TRIP" (v2, 30 segments, ~67 s of accents
over 181 s). v1 (the over-trippy one) is `demo2/adobe/make_plan_v1_trip.py`, kept as the what-not-to-do.

---

## DARK ROCK variant of SPICE (Don, 2026-11-17, "More Bots Than AI")

Same SPICE rules, tuned for a dark, hard, "manly" rock tune (the opposite of the girly pop one).
- More kicks, still not constant: about 14 `kick-zoom` hits over 232 s (zoom .04-.07, shake .006) on the big low hits at
  section changes and peaks, plus two 0.4 s slice tears into the drops. Pop/light songs stay at 2-3.
- Body glow is GHOSTLY, never rainbow: `silhouette-echo` palette "two colour" ice blue #bfeaff -> cold violet #9a8cff,
  opacity ~.34, plus a low `rgb-split-clone` (amount .011) on the hits. Dial it in and out with 1-2 s fades; leave gaps.
- "Ghostly trippy chromatic aberration" = short `rgb-split` accents (amount .0025, push .013, ~2 s, kick-driven) on a few
  hits, not a colour filter.
- Body FX only on the person he names; skip every shot where that person shares the frame with someone else.
- A tail/outro shot he names (e.g. a crying close-up) gets NOTHING, no accents, no kicks.
- A one-off title gag (wavy water drop = `st-ripple`, amp .012, 3.4 s, centre low in the frame) goes at the very start only.
  Ripple distortion pulls black slivers in at the frame edges: add a `kick-zoom` baseZoom .03 on the lane above, same fade.
Reference build: `demo2/bots/make_plan.py` -> project "More Bots Than AI FX".

---

## SPLASH variant of SPICE (Don, 2026-12-05, "Digital Bone Head" v4)

Don: "audio reactive color splashes. No body glows in this one. Something a little different than normal but still
sparsely hitting. Dial into the effect and then dial out of it." Use it when he asks for colour without body FX.
- `core/color-splash` only: paint splats (core + tendrils + drops + drips, then a break-up into specks) on the hits, blend
  "paint" so they take the wall's light and shading. Never screen-blend them on pastel walls (pale ghosts).
- Moments, not textures: ~10 moments of ~6-7 s (about 30 % of the song), each starting ON a big low hit, fadeIn/fadeOut
  1.5 s. Lane 1 kick splats (threshold .7, cooldown .5, size .2, life 2, 10 tendrils); in the loudest half a lane 2 of
  small snare splats (size .07, perHit 2, life 1). One palette per moment, matched to the shot (vapor, sunset, ice...).
- Keep them OFF people: scope background with the RVM track as the keep-out. Smoky/soft RVM alpha must be boosted,
  temporally maxed, dilated and blurred first (`demo2/dbh/boostmask.js`, `blurmask.js`), and RVM gaps held from good
  neighbour frames, or the paint shows through the singer.
  Then check the RENDER for paint on him (frames every 1 s inside the moments with |new - source| outlined, zoom the close
  calls): hands, mics, raised arms and whipping hair are where RVM fails. `robustmask.js` + `boxmask.js` are the fix.
- Skip what the source already does: full-screen shader bursts, room-shader stretches, quiet passages, the ending.
- Measure: 3-13 % of the pixels changed on a splat frame, mean abs diff vs the source ~3-4 inside a moment, ~0 outside.
Reference build: `demo2/dbh/make_plan.py` -> project "Digital Bone Head v4 FX".

---

## BASS variant of SPICE (Don, 2026-12-13, DJ D$ V1/V2)

Heavy-bass EDM, bass in portions. Same SPICE rules plus:
- Speakers in shot get `core/speaker-quake` on a per-frame SAM "speakers" mask (one prompt per stack): they swell, rattle,
  churn and throw shockwave rings on the kick for the whole shot. Colours from the set (pink/cyan rooftop, orange/cyan studio).
- Body glows: about 3 moments per video + a stacked ending (clones -> echo -> outline), kick-driven, 1-1.6 s fades.
  On busy rainbow backdrops use an ice-white outline (rainbow vanishes there).
- Motion: 6 kick-zooms on the drops / section hits, 2 short `st-bass-wobble-screen-shake` (1.4-1.6 s, intensities .008), a 0.4 s
  tear into each drop.
Reference build: `demo2/bass/make_plan.py` -> projects "V1 Bass FX", "V2 Bass FX".

---

## Workflow (all styles)

1. Probe; 1 fps contact sheets; scene cuts (`select='gt(scene,0.2)'`). Write a shot map.
2. Audio: librosa beats/tempo, RMS + low band per 2 s (section energy), demucs vocal stem
   (where she sings vs instrumental). Mark the big hits at section changes.
3. Make the 1080p master, open it in the app, bake RVM (people) or key (green screen).
4. Write the timeline as a generator script (`demo2/<name>/tools/make_plan.py` -> `plan.json`),
   body effects on the lowest lanes (masks line up with the untouched source), look lanes on top.
5. Audition sheets in the page (`demo2/tools/audition.js`: `loadPlan`, `sheet`), fix what's too hot.
6. Server render (`serverExport({..., preset:'max', encoder:'x264'})`), full-decode, X copies, compare cut.
