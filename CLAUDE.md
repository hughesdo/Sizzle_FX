# CLAUDE.md :: Sizzle FX

Read this whole file before doing anything. It is the source of truth. Update it at
the end of every working session (see "Session ritual").

Owner: Don (@OneHung). Windows, GTX 1080 Ti. Prefers direct honest communication,
no em dashes, complete working files over partial diffs, CLI/batch workflows.

## What this is

Sibling of Sizzle. User uploads a VIDEO, drags shader effects onto a multi-lane
timeline, sizes segments, clicks a segment to tune its uniforms in a side panel,
watches a live GPU preview, exports an MP4 that X/YouTube accept. Audio-reactive
effects listen to the video's own audio. The effects library grows by dropping
folders into `public/effects/` (no app changes).

## DEFAULT when Don says "use Sizzle FX on <video>" (any wording: "trip it out", "dress it", "add FX")

Don, 2026-11-01, on the "Adobe out TRIP" v2 cut: "Yes! Yes! That is awesome. Whatever you did there,
that's it!" This is what he wants nearly every time unless he adds to it. Full recipe: `docs/STYLES.md`
section SPICE. Reference build: `demo2/adobe/make_plan.py` (copy it as the starting point).

**The video is good as is. The effects are spice.**
1. Probe; contact sheet + scene cuts; shot map. librosa (py -3.11): RMS per 4 s (loud vs quiet), low-band
   peak-pick = the big hits.
2. Open the video in the app, bake RVM "people". SAM only for a hero object, baked over ONE shot
   (`params: {from, to}`); dump its alpha and drop it if speckled.
3. Write the plan as a generator script: short ADDITIVE accents that start on a big hit (1.5-5 s,
   `audioBand: kick`, fade out ~1 s). Body FX on people (his favourite). Glow / star-glint thresholds for
   bright things. At most 3 kick-zoom camera hits + a 0.4 s slice-glitch into each drop. Quiet parts: nothing.
4. Never a whole-shot or whole-video colour filter (no hue-rotate, candy, trippy, psychedelic trails,
   kaleido/twist/warp/slit-scan over a shot, no grade). That was v1 and he hated it: "washed out the original".
5. Audition each accent next to the SOURCE frame (`demo2/tools/audition.js`, timeline emptied for the
   source sheet). Cut anything that hazes, greys or hides the picture.
6. Save as a named project, open `?project=<name>` in his browser with the servers in their own windows,
   and leave it for his editing. Don't render unless asked.

## Locked decisions (2026-10-29, grilled with Don)

| Topic | Decision |
|---|---|
| Codebase | New vanilla JS (ES modules + Vite, no framework). NOT a SuperTool fork |
| Renderer | WebGL2, ONE context, RGBA16F ping-pong, real chaining, per-segment feedback state |
| Export v1 | Browser: Mediabunny decode -> same renderer -> WebCodecs H.264 High -> MP4 fastStart |
| Audio out | Copy source AAC-LC packets untouched; anything else re-encoded to AAC-LC 192k. Never Opus-in-MP4 |
| Server render | Phase 5: Python + ModernGL + ffmpeg running the SAME effect files. Toggle already in the header |
| Masking | v1 scope includes BOTH RVM (auto people) and SAM2 (click to select), baked into mask tracks |
| Scope | Every segment: Whole / Subject / Background (+ feather, choke). Compositor does it generically |
| Timeline | Multi-lane, bottom lane renders first, each lane above feeds on it |
| Audio analysis | Offline, once per video (Timewarp analysis.js port). Preview and export read the same data |

## Architecture (where things live)

- `src/render/glslLoader.js` the effect contract: preamble uniforms, SuperTool audio helpers,
  `maskAt()`, `historyTap()`, texture unit map. Change the contract HERE only.
- `src/render/renderer.js` the ONE frame builder. `render(frame)` = source -> lanes -> scope composite -> canvas.
  History ring (16 frames, half res, rgb=source, a=mask). Multi-pass effects get their own iFrame counter that resets on seek.
- `src/project.js` project model + `buildFrame()` (shared by preview and export). Autosave in localStorage.
- `src/ui/projects.js` + `server/projects.py` project library: named projects in Documents\Sizzle FX\Projects\<name>  (project.sfx.json + .bak + masks/), source videos once in Documents\Sizzle FX\Media (key = name__size.ext).
  `src/media/transfer.js`: uploads in 16 MB chunks (?offset=&total=), downloads via Range requests. Single 500+ MB
  requests/responses through the Vite proxy dropped or stalled. A retried LAST chunk must be a no-op on the server
  (it once re-created the finished file as zeros + the last chunk); masks are size-checked before their .json lands.
  Open = fetch media -> File with the saved lastModified (OPFS mask key still matches) -> openVideo(file,{project})
  -> masks missing from OPFS are adopted from the project folder. SIZZLEFX_HOME overrides the location.
- `src/audio/analysis.js` (+ `.worker.js`) bands, kick/snare/hat envelopes, beats, uFlow, peaks, and
  SuperTool-layout 512x2 iAudioFFT rows at 100 Hz.
- `src/media/source.js` probe (fps from PTS span, snapped), mono audio decode, timeline thumbnails.
- `src/media/export.js` export pipeline + presets + avc level picker.
- `src/timeline/timeline.js` multi-lane timeline (ported from Sizzle static/app.js).
- `src/ui/segmentModal.js` side panel, controls generated from effect.json.
- `src/ui/library.js`, `src/ui/renderMode.js` (capability detection).
- `scripts/build-registry.mjs` scans effects -> `public/effects/index.json` (Vite plugin reruns on change + live reload).
- `scripts/import-supertool.mjs` regenerates `public/effects/supertool/` from `../SuperTool`.
- `tools/compile-all.html` compiles + renders every effect (open in browser, read the JSON).
- `tools/e2e.js` in-page end-to-end test (open clip, stack effects, export, save via `/__dev/save`).
- `docs/EFFECTS.md` how to write an effect. Read it before adding effects.
- `docs/STYLES.md` reusable music-video STYLES (ROCKS = Don's rock/Halloween recipe + his rules: camera
  shake only on sparse big hits, body glows all over in moderate stretches). READ IT before dressing a video.

## Effect format

`public/effects/<group>/<id>/effect.json` + `main.glsl` (+ more passes). Shadertoy `mainImage`.
iChannel0 = chain input, iChannel1 = original source. Uniform types: float, int, bool, enum, color, vec2, text.
Full spec in `docs/EFFECTS.md`.

## Status

- [x] Phase 0 scaffold: Vite app, CLAUDE.md, docs/EFFECTS.md, start.bat, tests
- [x] Phase 1 core: open video + probe, audio analysis worker, multi-lane timeline (thumbs, waveform, beats,
      snap/magnet, drag between lanes, trim both edges), library, auto-generated segment panel, WebGL2 chain,
      scope composite (waits on masks), history ring, multi-pass + texture-asset channels, live preview
- [x] Phase 2 export: H.264 High + quantizer (CRF-like) w/ bitrate fallback, BT.709 tags, CFR timestamps,
      AAC copy / re-encode, fastStart, cancel, progress, timeline lock while rendering
- [x] Phase 3 library: 95 SuperTool effects imported + 34 originals = 129 (now 135 with color-splash, speaker-quake etc.). `core/` adds the full Timewarp
      post.glsl split (curved screen, smear, mirror echo, light bars, lens flare w/ follow-subject, lightning),
      slit-scan (15-frame history), thermal (mask = hot subject), bleach bypass, halation, chroma key with
      despill + backgrounds. Library cards show live thumbnails rendered from the user's own video
      (`src/ui/thumbs.js`, second small WebGL renderer, ~4.5 s for 129 effects, refreshed when the video,
      audio analysis, registry or finished masks change)
- [x] Phase 4 masking: three providers baked into mask tracks (◐ masks button under the preview):
      green-screen key (CPU), RVM auto person (WebGPU), SAM 2.1 tiny click-to-select with whole/part/detail
      + tracking. Per-segment Scope (whole/subject/background, feather, choke, which mask), iMask, per-frame
      centroid/bbox/area, history alpha = mask, mask check overlay. 9 Body effects in `public/effects/body/`:
      Rotational Clone, RGB Split Clone, Silhouette Echo, Neon Outline, Subject Aura, Background Swap,
      Spotlight, Subject Afterimage, Pulse Clone. (Beat Clone Stamp dropped: needs > 16 frames of history.)
- [x] Phase 5 server render: `server/` FastAPI + ModernGL + ffmpeg runs the SAME effect files; header
      "render" toggle offers "server gpu (python)" when /api/status answers (Vite proxies /api -> :8790).

## Server render notes (read before touching server/)

- `server/start.bat` (or `npm run server`): creates `server/.venv` (Python 3.11; pip needs
  `--use-feature=truststore` on this PC because Avast intercepts TLS), regenerates the contract, runs uvicorn on
  127.0.0.1:8790. The root `start.bat` launches it too when the venv exists. In production `app.py` also
  serves `dist/`.
- Single source of truth: `src/render/glslLoader.js`. `scripts/export-contract.mjs` -> `server/contract.json`
  (preamble/helpers/strip rules as data); `server/contract.py` self-checks against a golden sample at import,
  and `tests/contract.test.mjs` fails if contract.json is stale. Never hand-edit contract.json.
- `server/renderer.py` is a line-for-line port of renderer.js (`frames.py` ports buildFrame/sampleAnalysis).
  ModernGL can't attach one layer of a texture array, so history layers are written via a half-res readback.
  Images travel bottom-up: ffmpeg `vflip` on decode and encode.
- The browser sends: video, project, its analysis (+ iAudioFFT rows as binary) and finished mask tracks
  (gzip R8 + stats). So server == preview without re-running analysis or RVM/SAM in Python.
- Encode: NVENC (`p7`, cq 19/16) when it works, else libx264 crf 18/15 preset slow/slower; `h264_metadata`
  bitstream filter writes the BT.709 VUI (NVENC ignored -color_primaries/-color_trc otherwise).
  AAC-LC copied, other audio -> AAC-LC 192k. Decode matrix: tagged sources use their tag, untagged = BT.709.
- Jobs: single-lane queue on a worker thread, GL context per job, cancel via DELETE /api/jobs/{id},
  work dirs in `server/_work/` (cleaned after 6 h). `server/compile_all.py` = GLSL 330 compile-all.
- uvicorn runs without --reload: restart it after editing server/*.py (kill the process on :8790).

## Masking notes (read before touching src/mask/)

- Files: `src/mask/maskTrack.js` (R8 frames + stats, OPFS gzip persistence), `masks.js` (manager),
  `bake.worker.js` (all three providers), `ort.js` (ONNX Runtime loader + model list), `src/ui/maskPanel.js`.
- Storage changed from the plan's "H.264 mask video" to gzipped 8-bit frames in OPFS: lossless, simpler,
  and black/white masks compress hard. Mask size: long side 640, multiples of 32, shrunk to fit 600 MB RAM.
- Models live in `public/models/` (gitignored). `npm run fetch-models` downloads them (~170 MB).
  For a hosted build, self-host them under /models/ (GitHub release assets may not allow browser CORS).
- ONNX Runtime 1.24.1: use the JSEP WebGPU backend (`ort.all.bundle.min.mjs`). The newer native WebGPU EP
  (`ort.webgpu` bundle) fails on RVM's first run with "Buffer used in submit while destroyed".
  JSEP can't do AveragePool(ceil_mode=1), so `ort.js` patches RVM's 3 ceil_mode attributes to 0 in the
  model bytes; exact because mask sizes are multiples of 32 and downsample is 0.5 (all pools see even sizes).
- ORT runtime files are copied to `public/ort/` when vite.config.js loads. Vite only indexes public/ at
  startup: after changing that list, fully restart the dev server (kill the node process on :5180).
- Timings on the 1080 Ti, 143-frame 720p clip: key 2.4 s, RVM ~11 s incl. model load (~40 ms/frame),
  SAM 2 ~55 s (encode ~260 ms/frame, GPU prompt decode ~50 ms; the CPU decoder was ~350 ms).
- SAM 2 picking: its 3 readings' IoU scores differ a lot between GPU and CPU decoders and max-IoU picks
  just the face for a face click, so selection ranks by AREA (whole/part/detail buttons). Tracking re-prompts
  each frame with last mask's box + centroid point + background box corners, picks the reading with the best
  mask-IoU vs last frame, clips to a grown box, clears edge bars, and holds last frame if overlap < 0.45.
  Measured vs RVM (mean IoU over 143 frames): this = 0.83 (0.95-0.99 up to frame 70, weaker on the fastest
  arm swings at the frame edge). Worse variants tried: hold capped at 2 frames / no hold (collapse to 0
  ~frame 115), grid of background negatives + no box when box > 60% of frame (0.64). For people use RVM.
- Edge bars: letterbox/pillarbox strips get keyed/segmented as subject (SAM glues them to a dark jacket).
  `clearEdgeBars` drops near-full columns/rows at the frame edge for every provider.
- Key vs RVM agree at mean IoU 0.968 on the green-screen clip (the key is ground truth there).

## Demo video + help page (2026-10-30)

- In-app help: header "? help" -> `public/help.html` (chapters seek the video; `#t=SECONDS` deep links)
  with `public/help/sizzle_fx_walkthrough.mp4` (web copy, x264 crf 24, ~40 MB) + `poster.jpg`.
- Walkthrough pipeline in `demo/` (adapted from Downloads/Shaders/RouletteVideo): `scenes.json` narration
  (edge-tts en-US-AndrewNeural via `tools/narration.py`), `tools/shoot.py` drives a separate full-screen
  Chrome (`py tools/cdp.py launch`, port 9333, profile in demo/chrome-profile) per scene with ddagrab capture,
  `tools/build.py` assembles (sped-up bakes with "Nx" tag, clip audio re-synced from play marks, ducking,
  -14 LUFS). Master: `demo/out/sizzle_fx_walkthrough.mp4` (1080p30, 2:58). Demo clip:
  `demo/assets/fx_demo_clip.mp4` = Downloads\64ee381c5ac3_VIDEO2.mp4 from 1:58, 23 s.
- Re-shoot order matters (state carries over): s02..s09 in one run; `s09_export` saves the server render to
  test-media/_out/demo_result.mp4, which s01/s10/s11 use.
- Gotchas: click the file input only with `Page.setInterceptFileChooserDialog` on (else the native
  Windows dialog covers the app and shows the PC's folders); CDP drag interception drops our custom
  `text/x-effect` type, so drops are synthetic DragEvents with a real cursor glide; Vite must ignore
  demo/** (the recording profile's locked files crashed the watcher with EBUSY); scale+crop+setsar=1 for
  non-16:9 footage (SAR 45:44 made players stretch to 1964 px).

## demo2/ (git-ignored, Don's personal edits)

- `demo2/` holds Don's Halloween music video edit (never pushed). `plan.json` = the timeline (8 lanes,
  masks by name), `tools/audition.js` (in-page: loadPlan, render test-frame sheets to test-media/_out),
  `tools/compose.sh` (FX render + side-by-side "Just Sizzle | Sizzle FX" window, source AAC copied).
  Output: `demo2/out/halloween_sizzle_fx.mp4` (v1, 720p). v2 remake: `plan_1080.json` on `src/halloween_1080.mp4`
  (lanczos upscale 1964x1080, crop 1920), server x264 max -> `out/halloween_remake_1080.mp4`;
  `tools/compose_alt.sh` -> `out/halloween_remake_1080_compare.mp4` (side-by-side 3.0-6.04 s).
  Server export with forced x264: `serverExport({..., preset:'max', encoder:'x264'})` from src/media/serverRender.js.
- Chained chroma keys: the first key's despill shifts colours, so a second key must target the
  DESPILLED colour (teal #0c503c became #0c3c3c).
- Editing a module the page imported (demo2/tools/*.js) makes Vite full-reload the page: reopen the clip.
- `demo2/v1/` = the FULL music video (Downloads\sizzle_3c1bd67e3305 VIDEO1.mp4, 2:37.7, 3784 frames):
  `tools/make_plan.py` -> `plan.json` (43 segments, 8 lanes), master `demo2/src/video1_1080.mp4`,
  `tools/compose_compare.sh` (ballroom chorus 72.77-78.71 s side-by-side). Outputs in `demo2/v1/out/`.

## Verified (2026-10-29/30)

- Phase 5: server compile-all 129/129 (GLSL 330). Same masked/scoped/body-effect project exported both ways:
  server NVENC vs browser PSNR mean 45.3 dB (min 40.7), server x264 vs browser 44.5 dB: same picture.
  Server files: h264 High, bt709 primaries/transfer/matrix, tv range, 143/143 frames, AAC-LC copied
  (Opus source -> AAC-LC re-encoded), moov before mdat. Cancel mid-render stops the job.
  Speed, 143 frames: 720p server ~2.6-3.8 s incl. upload; 1440p server 5.4 s vs browser 1.4 s
  (browser path is faster on this GPU; the server is there for x264 quality, long jobs, weak browsers).
- `npm test`: 12/12 (adds contract drift test)

- compile-all: 129/129 effects compile and render (after Phase 3 finish); contact sheet of the 11 new
  effects on the Rave clip checked visually
- compile-all: 118/118 effects compile and render (after Phase 4)
- masks: key / RVM / SAM2 baked on Rave_starlight4, restored from OPFS after reload; export with Scope
  (RGB split on subject only, kaleidoscope on background only) + Rotational Clone + Silhouette Echo:
  143/143 frames, h264 High, bt709, AAC LC copied; frames checked visually
- compile-all: 109/109 effects compile and render non-black on the test pattern (Phase 2)
- e2e on Rave_starlight4 (720p24, AAC-LC): 4 stacked effects, export 143/143 frames, ffprobe = h264 High,
  yuv420p, bt709 x3, tv range, 24/1, AAC LC 48k stereo copied, moov before mdat, durations identical to source
- e2e on Opus-in-MKV variant: audio re-encoded to AAC LC, fps detected 24 (was 23.81 before PTS-span fix)
- preview vs export pixel check: PSNR ~43.5 dB at frames 48 and 100 (difference = H.264 compression only)
- `npm test`: 10/10 (registry, audio analysis, fps snap, mask size/stats)

## Known gaps / gotchas

- FIXED 2026-10-30: fps probe read the first 121 packets in DECODE order; x264 B-pyramid sources then spanned
  >120 frames and gave 23.607 fps (VIDEO1 master: 3722 of 3784 frames). Now reads 153, sorts, keeps 121.
- FIXED 2026-10-30: server render of songs > ~2 min got HTTP 400: Starlette caps plain form fields at 1 MB and
  the analysis JSON exceeded it. The analysis now travels as a FILE part (serverRender.js + app.py).
- FIXED 2026-10-30: downloading a very large server result (~840 MB) stalled at "downloading…"; now ranged
  (transfer.js). The finished file is also in server/_work/<job>/out.mp4. Always full-decode big masters (`ffmpeg -v error -i f -f null -`):
  one x264 render had a single corrupt frame (not reproducible; a re-render was clean).

- In the Claude desktop Browser pane the page can run as a background tab: rAF stalls, so `requestDraw`
  falls back to setTimeout when `document.hidden`. Headless `--dump-dom` fires before async work; use the pane + JS.
- Preview after a seek: history-based effects need a few frames to refill (export is always sequential, so exact).
- Feedback effects re-run when you tweak a slider while paused (state advances); harmless.
- Export holds the whole MP4 in memory (BufferTarget). Long 4K exports: switch to StreamTarget + showSaveFilePicker.
- st-vagas-dome needs a video channel (unsupported, bound to black).
- Rotated phone videos: export uses CanvasSink (applies rotation); not yet tested with a rotated file.
- Masks live in OPFS, which the browser may evict (the Claude Browser pane wiped them between sessions).
  saveTrack asks for `navigator.storage.persist()`; if a mask vanishes, re-bake. Exporting masks with the
  project file is a possible follow-up.
- Tooling gotcha: ffmpeg `xstack` on canvas JPEGs (yuvj) crashed with heap corruption (0xC0000374, bash
  shows exit 127). Put `format=yuv420p` before `scale` in contact-sheet filters.

## Driving the app from a session (learned 2026-11-06)

- The Claude-in-Chrome extension browser got ERR_CONNECTION_REFUSED on localhost:5180, [::1]:5180 and even
  127.0.0.1:8790 while curl worked: do not rely on it. Use `demo2/losing/d.py` (windowed Chrome on CDP port 9333,
  profile demo2/losing/chrome-profile; `launch URL`, `js "expr"`, `jsf file.js`, `shot out.png`; imports Page from
  demo/tools/cdp.py). Needs default `py` (3.13 has aiohttp, 3.11 does not). Vite listens on [::1] only.
- Open a big video without the file dialog: copy it to Documents\Sizzle FX\Media\<name>__<size>.<ext>, write a minimal
  Projects\<name>\project.sfx.json (version, video{name,size,lastModified(ms),duration,fps,width,height}, lanes,
  segments [], media key, masks []), open `?project=<name>`. Bake: `__sfx.masks.bake('rvm', {name:'people'})`
  (not awaited, poll `masks.job.progress`; ~17 fps, 3167 frames = 3 min). Save = click `#btn-save`.
- RVM alpha on dark stylised figures is often SMOKY (soft grey, bubbles glued on). neon-outline reads the raw alpha
  and its glow is a blurred copy, so smoke becomes coloured blobs. Check per-0.5 s area and solidity
  (share of alpha>=220 among alpha>=30; clean runs here were 0.5-0.8, smoky < 0.3) and dump alpha sheets; also
  area > 1% over a static scene can be a false positive (tree trunks). Only put body FX on clean runs. Cleanup that
  worked: soft-threshold the alpha (smoothstep 90..190) in place on the frames in use via `track.setFrame`, then
  `saveTrack` (OPFS) and save the project; the originals can be re-baked. Body effects ignore Scope choke/feather.
- Dark figure on a dark busy background: RVM fails, SAM 2 works. Test with `masks.select(frame, points, level)` first
  (dump alpha for levels 0/1/2; level 1 was right), then bake in a private Worker of `src/mask/bake.worker.js` with
  `{type:'bake', provider:'sam2', params:{from,to}, prompt:{frameIndex, points, level}}` and collect `frame` messages
  into memory instead of allocating a second 580 MB track; splice into the existing track with `track.setFrame`.
  Re-running RVM the same way works too (`params:{downsample:1}`, pass a smaller `frames` to stop early).
- `ProjectLibrary.save()` SKIPS mask files the project folder already has (`<id>.json` + `.bin.gz`). If you changed a
  mask's pixels after the first save, move the project's `masks/` files aside before clicking save, else the old mask stays.
- A glint/glow with a brightness threshold can be a silent no-op on dim shots (threshold .84 changed nothing on
  several). Measure mean abs diff vs the empty-timeline source at the hit; tune thresholds until ~2-5.
- `timeline.addLane()` ids are `L`+Date.now(): lanes created in one tight loop collide and MERGE into one lane
  (camera hits + glitch ended up in one lane). `demo2/tools/audition.js` setPlan now de-duplicates ids; check
  `new Set(lanes.map(l=>l.id)).size` after any scripted plan load.

## Open decisions

- GitHub repo: https://github.com/hughesdo/Sizzle_FX is PUBLIC since 2026-10-31 (Don cleared the VIDEO2
  footage in the walkthrough). Walkthrough also on YouTube: https://youtu.be/RPePpgD1chE.
  demo2/ (Don's music video work) stays git-ignored and is never pushed.
- Keyframed uniforms vs per-segment static values (static for now).

## Future TODO

MatAnyone2 as a server matte provider, keyframed uniforms, transitions, green-screen background layer,
optical-flow effects (datamosh, molten advection), per-effect presets, StreamTarget export for long videos.

## Session ritual

START: read this file. Check Status + Open decisions. `npm run dev` (or start.bat), open http://localhost:5180
WORK:  complete files; new effects go in their own folder; run tools/compile-all.html after shader work.
END:   update Status checkboxes, Verified, Open decisions; add a dated line to the Progress log.

## Progress log

- 2026-10-29 Planned with Don (decisions above). Built Phases 0-2 and bootstrapped Phase 3: vanilla Vite app,
  WebGL2 chain renderer, Timewarp audio analysis port with SuperTool-compatible FFT rows, Sizzle timeline port
  extended to lanes, generated segment panel, SuperTool importer (95 effects), 14 original effects, browser
  export verified with ffprobe + PSNR. Next: finish Phase 3 effects, then Phase 4 masking (RVM first).
- 2026-10-29 Phase 4 masking done: key + RVM + SAM 2.1 tiny bake in a worker on WebGPU (ORT JSEP, RVM
  ceil_mode patch), mask tracks in OPFS, Scope on every segment, multi-mask renderer, mask overlay, 9 Body
  effects. SAM tracking tuned over 5 measured variants (0.83 mean IoU vs RVM). Next: rest of Phase 3
  effects + library thumbnails, then Phase 5 server render.
- 2026-10-30 Phase 3 finished: 11 more originals (Timewarp split, slit-scan, thermal, bleach bypass,
  halation, chroma key), live library thumbnails from the user's video, storage.persist for masks.
  129 effects, all compile. Next: Phase 5 server render (FastAPI + ModernGL + ffmpeg).
- 2026-10-30 Phase 5 done: Python render server (ModernGL port of the renderer, shared contract generated
  from glslLoader.js, ffmpeg pipes, NVENC/x264, job queue), browser upload/poll/download, render toggle on.
  All phases complete. Next (Don's request): narrated demo video driving the app (hard features: masks,
  SAM 2 select, Scope, Body effects, lanes, both export paths) using test clips +
  Downloads\64ee381c5ac3_VIDEO2.mp4, then publish it + a written guide as an in-site help page.
- 2026-10-30 Narrated walkthrough recorded by driving the app (open, drag/tune, lanes, RVM mask, scope,
  body effects, SAM 2 select + track, browser + server export, result) and published as the in-app help
  page with a 14-section written guide. Nothing committed yet; GitHub repo still waiting on Don.
- 2026-10-30 git init + first commit (334 files, ~50 MB incl. the 40 MB help video). Ignored: regenerable
  demo clip + narration WAVs. Secret/personal-path scan clean. Pushed to private repo hughesdo/Sizzle_FX.
- 2026-10-30 Don's Halloween music video (demo2/, git-ignored): keyed green screen to a purple/orange
  gradient, aura / RGB split clone / rotational clone + silhouette echo on RVM mask, kick-zoom, glow, zoom blur,
  drop RGB split + lightning, neon outline on the TV portrait, halation throughout; 9.03-11.71 s side-by-side
  compare. Audio bit-identical to source (packet md5 match).
- 2026-10-30 Halloween v2: full 1080p remake (10 lanes: + pulse clone, light bars, god rays, kaleidoscope on
  the nebula, ghost trails on the drop, slice-glitch transitions, film grade). Server x264 max, 737/737 frames,
  audio md5 identical to source. Alt cut with the compare moved to the 3.0-6.04 s dance phrase.
- 2026-10-30 Halloween v3 = the FULL song (VIDEO1, 2:37.7): 43-segment timeline on a 1080p master, RVM over 3784
  frames, server x264 max master (803 MB) + X copies capped at 20 Mbps (~375 MB): clean and with the ballroom
  side-by-side. All full-decode clean, audio md5 = source. Fixed fps probe (B-pyramid) and the 1 MB form-field 400.
- 2026-10-30 Don's notes on v3 -> `docs/STYLES.md` (ROCKS style: camera shake only on sparse big hits, body
  glows all over in moderate stretches) + memory. 4 new effects (133 total, compile-all 133/133 browser + server):
  body/rim-light, body/subject-rays, core/star-glint, core/light-leak. v4 of VIDEO1 in ROCKS style
  (`demo2/v1/tools/make_plan_v4.py`, 51 segments, 7 camera punches): `demo2/v1/out/video1_v4_X.mp4` (+ compare).
- 2026-10-30 Project library: named projects in Documents\Sizzle FX (save / save as / open / delete, ctrl+s,
  `?project=<name>` deep link) with source video + masks, chunked transfers, verified cold-open round trip with
  OPFS wiped. v5 calmer config saved as project "Halloween VIDEO1 ROCKS" (lane "CAMERA HITS") for Don's
  hand edits. Don drives final renders himself from here.
- 2026-10-31 Repo made PUBLIC (Don cleared the VIDEO2 footage); README links the YouTube walkthrough.
  Web version on GitHub Pages: https://hughesdo.github.io/Sizzle_FX/ via `.github/workflows/pages.yml`
  (build with `SFX_BASE=/Sizzle_FX/ VITE_HOSTED=1`; `src/base.js` holds BASE/HOSTED). All asset URLs go
  through BASE. HOSTED: no /api probe, "save" = .json download, projects dialog = export/import only,
  `?project=` ignored. RVM is copied into the site by the workflow (its GitHub release has no CORS);
  SAM 2 loads from Hugging Face (CORS ok, local 404 falls through in `pickUrl`). Verified on a local
  subpath build: 133 effects, texture effects, RVM bake 143/143, SAM select from HF. Git Bash mangles
  `SFX_BASE=/...` into a Windows path: prefix `MSYS_NO_PATHCONV=1` when building locally.
- 2026-11-01 TRIP style (docs/STYLES.md) on Downloads\Adobe out.mp4: RVM "people" mask (4344 frames), 48-segment
  9-lane plan from `demo2/adobe/make_plan.py`, auditioned + fixed, saved as project "Adobe out TRIP" and left
  open for Don to edit. Not rendered.
- 2026-11-01 Don: v1 TRIP "way too trippy, washed out the original". Remade as SPICE (docs/STYLES.md, now the
  default rule for every style): 30 short additive accents on the big low hits, body FX on RVM, quiet parts
  untouched. New: SAM bake takes `params.from/to` (frame range, src/mask/bake.worker.js) so one shot bakes in
  ~1 min; "brain" mask baked that way (kept, unused: speckled). Project "Adobe out TRIP" saved, not rendered.
- 2026-11-05 SPICE on Downloads\sizzle_e256d45659ab_This_one_1_chf3_iris3.mp4 (41.7s, 2560x1408@30, ~137 BPM),
  Don's ask "go HARD on body rainbow outlines + a bit more audio reactive". RVM "people" (1258 frames). Plan
  `demo2/sazzy/make_plan.py`: L1 neon-outline rainbow on people across every performer shot (audioPush 2.4,
  audioBand kick), re-triggered on each big hit; skips the wide-stage planet shots (~18.5-22.8) where the RVM
  mask grabs a ringed planet and the outline fills it into a rainbow disc. L2 silhouette-echo rainbow on the
  two peaks (8.8, 33.2). L3 glow/star-glint on bright bulbs/sparkle. L4 3 kick-zooms, L5 2 slice tears. Saved
  project "sazzy FX"; server x264 max render verified (full-decode clean, h264 High bt709, audio md5 = source)
  and exported to Downloads\sazzy Fx.mp4 (141 MB).
- 2026-11-06 SPICE (light) on Downloads\Losing It Attempt2.mp4 (132 s, 1280x704@24, ~129 BPM, abstract visualizer with
  a dancer silhouette). Don's ask: "lightly ... mostly audio reactive and that first body outline with a glow pattern"
  (read as body/neon-outline, rainbow + glow). Plan `demo2/losing/make_plan.py` (22 segments, 5 lanes): neon-outline
  rainbow on the dancer ONLY where the RVM mask is a solid silhouette (42-44.2, 94.45-105.2), subject-aura on the 100.77
  hit, 13 kick-driven glow / star-glint accents on the big hits (thresholds tuned by measuring mean diff vs source at
  hit+0.1 s and +0.7 s, target ~2-5, purely additive), 3 kick-zooms (11.68, 55.91, 110.23), 2 slice tears. Project
  "Losing It FX" saved (Media copy + crisped "people" mask) and left open at localhost:5180. Not rendered.
  Lessons: see "Driving the app" gotchas below (smoky RVM alpha, duplicate lane ids, extension browser can't reach localhost).
- 2026-11-06 Don: "your missing the body a little after 24 seconds, add a rainbow body outline there". The dancer there is
  small and dark-on-dark, RVM (even downsample 1.0) loses her after ~25.2 s. Fix: SAM 2 baked over frames 576-664 (click
  torso + hips at 24.6 s, level 1 = "part"; 28 s), spliced into the "people" track (`demo2/losing/sambake.js`,
  `splice3.js`), smoothed (5-tap temporal + 3x3) and soft-thresholded. Outline there is `OUT_SMALL` (width 3, audioPush 1)
  because the kick pump ballooned a 5 px line into a fat band on the thin arm. Roughest ~25.3-25.7 s where the source
  is almost black. Plan now 24 segments; project re-saved.
- 2026-11-10 "pass it on" (Downloads\sizzle_c1893409b7f4 pass it on.mp4, 223.5 s, 1280x704@24, 80 bpm, singer on psychedelic
  mushroom scenes). Don's ask: ghost-glow body FX on the main guy + varied audio-reactive BACKGROUNDS, NOTHING shaking
  (no kick-zoom / glitch / vibrate effects; st-color-cycle-2 vibrates, avoid). Done in the HOSTED build
  (hughesdo.github.io/Sizzle_FX) in Don's real Chrome via Claude-in-Chrome, left open for him to export from the browser.
  57 segments / 6 lanes: L1 bg looks per section (hue-rotate, edge-neon, color-waves, duotone, plasma, starfield, thermal),
  L2 bg pattern overlays, L3 bg light accents, L4-6 body (subject-aura / rays, afterimage / silhouette-echo, rim-light), all bg
  segments scope=background on the RVM "people" track. Plan source was in the session scratchpad (not kept); project not saved.
  Lessons: (1) file_upload caps at 10 MB, so a big video went in via a throwaway localhost CORS server serving ONE hardlinked
  file; Chrome shows a local-network permission prompt the user must Allow, fetch -> File -> #video-input change event.
  (2) The HOSTED build is older than the working tree: SAM bake params.from/to are NOT in it (forward pass runs to the end of
  the video); masks.cancel() deletes the track. Use A.masks._worker(), add a message listener, post the bake yourself and
  terminate() after the frames you need, then people.setFrame() them in. (3) RVM missed the singer in the green keyboard shot
  (144-155 s) after a no-person space scene; SAM 2 level 0 with torso + hair clicks fixed it.
- 2026-11-10 "pass it on" v2 after Don's notes (too much, washed out, never ends): rebuilt as 31 segments in short MOMENTS
  (6-10 s) with 2-2.5 s fade in/out, 3-20 s gaps of clean video, every effect blended down with seg.mix 0.3-0.8, one bg look at
  a time. Lesson: never reassign `project.lanes` from the console (the page froze and reloaded, losing video + unsaved
  mask edits); a reload restores the RVM track from OPFS, but splices done with setFrame are lost.
- 2026-11-10 "pass it on" v2 SAVED as project "pass it on FX" after a PC crash lost the hosted-build session. Rebuilt in the LOCAL app:
  video copied to Documents\Sizzle FX\Media, RVM "people" re-baked (5365 frames, ~3.7 min), SAM 2 keyboard-shot fix
  (frames 3456-3714, level 0, clicks (.52,.64) + (.55,.20), `params:{from,to}` in a private worker) spliced in, then the 31-segment
  plan applied and saved. Plan + helpers are now kept in `demo2/passiton/` (plan.js, fxhelp.js). Lane names: Backgrounds / Light
  accents / Body glows / Body rays. Not rendered. Open: http://localhost:5180/?project=pass%20it%20on%20FX
- 2026-11-15 SPICE (light) on Desktop\Don Apps\Sprokets\Sprokets Fist Pass Adobe Out.mp4 (192.5 s, 2560x1408@24, ~136 BPM, gothic hall,
  blond + red-haired women). Don's ask: "a little rainbow ghost on bodies, mainly the blond girl ... touches, the whole video isn't
  Sizzle FX'ed ... really tone down the kick shakes, sparse, far and few between". Plan `demo2/sprokets/make_plan.py` (14 segments,
  3 lanes): L1 `silhouette-echo` rainbow ghost on RVM "people" (layers 5, spacing 3, opacity 0.42, mix 0.7, audioPush 0.3, kick) in 7
  short moments (~43 s total: blond solo shots 24-28, 63.9-69.8, 112-119, 166.6-175.5; blond+red 44-49, 148.6-155.8; one red moment
  52.5-57.5); L2 five glow / star-glint accents on big hits; L3 only TWO camera hits (29.21 and 131.82, zoom 0.03, shake 0.002, no
  glitch). Opacity 0.55 / 4 layers at 0.32 were tested: 0.55 painted flat green blobs over moving arms, 0.32 vanished on still poses.
  RVM people 4621 frames baked in ~4 min, solid on every shot used. Project "Sprokets FX PASS1" saved (media copy in Documents\Sizzle FX\Media),
  left open at localhost:5180. Server render (auto = NVENC here, 35 fps, ~2.3 min) -> `Sprokets Fist Pass Adobe Out_FX_PASS1.mp4`
  in the same folder: h264 High bt709, 4621/4621 frames, full-decode clean, AAC copy md5 = source, 614 MB.
  Lessons: start vite + render server in their own windows with `Start-Process cmd /k`; d.py needs the page opened with `?project=`;
  `masks.job` can't be JSON.stringified (use `masks.job.progress`); a finished render is also at server/_work/<job>/out.mp4, copy it
  from there instead of saving the downloaded blob.
- 2026-11-17 SPICE (dark hard-rock variant) on Downloads\sizzle_more_BOTS_THAN_AI_RTX_2x_HIGH_0.7_recavsr_1.5x_00001_.mp4.mp4 (231.9 s,
  3840x2112 HEVC @24, ~100 BPM, AI-art rock video: guy with tall blond hair + red-haired woman, crying woman last 18 s). Don: "more kicks, it's
  rock, just not all the time", body glow in GHOSTLY colours NOT rainbow (dark manly rock, last one was girly pop), ghostly trippy light chromatic
  aberration, body glow ONLY on the guy (skip shots he shares with her), wavy water drop at the very very start only, dial the glow in and off,
  NOTHING on the crying woman at the end. Plan `demo2/bots/make_plan.py` (34 segments, 6 lanes): L1 silhouette-echo palette "two colour"
  (#bfeaff ice -> #9a8cff violet, opacity .34) on RVM people in the guy-solo shots only (19.8-23.6, 64-71.5, 82.6-91.5, 94-103, 1-2 s fades);
  L2 rgb-split-clone (amount .011) inside them on hits; L3 8 short `rgb-split` accents (amount .0025, push .013); L4 st-ripple 0-3.4 s (amp .012;
  larger pulled black slivers in at the frame edges, so a 0.03 baseZoom kick-zoom on L5 crops them); L5 14 kick-zooms (zoom .04-.07, shake .006)
  on the big low hits at section changes; L6 two 0.4 s slice tears into the drops (134.4, 168.0). Last effect ends 209.8 s. RVM at 4K decode ran
  ~6.5 fps (14 min). Project "More Bots Than AI FX" saved, left open at localhost:5180. Server NVENC social render (14.5 fps, 6.4 min) ->
  `Downloads\sizzle_more_BOTS_THAN_AI_RTX_2x_HIGH_0.7_recavsr_1.5x_00001__Sizzle_FX.mp4` (1.58 GB, 54 Mbps: NVENC "social" at 4K is big;
  re-encode for X): h264 High bt709, 5565/5565 frames, full-decode clean, AAC copy md5 = source.
  Lessons: (1) `until ls server/_work/*/out.mp4` is true from OLD jobs, wait on GET /api/jobs/<id> state instead; the page's progress text
  freezes while Chrome is a background window. (2) fxhelp save endpoint = Vite `/__dev/save` (test-media/_out), no extra server needed.
  (3) Shot map from 1 fps contact sheets + 2-3 fps strips at the boundaries was enough to find solo vs shared shots.
- 2026-11-18 Shadertoy side task (not the app): Don's "Checker Dreamscape" (shadertoy.com/view/sclczX) Buffer B never finished compiling in Chrome/ANGLE-D3D11 (no error, canvas black); QUALITY 0, min(iFrame,0) loop bounds and stubbing single render stages did NOT fix it, and my compile tests wedged the Chrome tab (GPU process). Then Don asked for orbs that roll on the floor waves: physics added to Buffer A (rows 6/7, gravity from floorH slope, orb-orb collisions, camera dodge, hard elliptical wall) and Buffer B reads the orb table through a one-line getOrb macro. Files + headless ModernGL test: `demo2/checker/` (bufferA.glsl, bufferB_hook.glsl, common.glsl). Verified natively (500 s sim, rough dt, wiped buffer, 33x gravity with no rim): no NaN, never outside the arena. NOT run inside Shadertoy. Lesson: do not run big shader compiles in Don's real Chrome; test GLSL with server/.venv moderngl instead.
- 2026-11-18 Checker Dreamscape galaxies: old galaxy() only slid the arm phase (~250 s/turn, dust fixed) so nothing seemed to rotate. New `demo2/checker/galaxy_rotation.glsl` rotates the un-tilted disc (arms, dust, specks) with GALAXY_TURN 1.2 (~105 s/turn, trailing arms, measured 34.4 deg per 10 s in a headless render). Not yet pasted into Shadertoy.
- 2026-11-20 NUTTY audio-reactive pass on "Waking Up" (FilmsAI HLS, 177 s, 1080x1080@24, ~136 BPM, GRAYSCALE eye-in-mandala, no people).
  Don: "a little overboard esp audio reactive + glow on objects, colors, nutty, stack it high, wobble/shake allowed". Source is gray, so
  colour IS the add here (deliberate exception to the SPICE no-colour-filter rule). Plan `demo2/waking/make_plan.py` (315 segments, 11 lanes):
  colour looks (thermal / duotone / st-color-cycle / st-trippy) switched on the video's own shot cuts, glow + halation + edge-neon + star-glint
  tinted per look, kick-triggered overlays (rings, rays, pulsing waves, spiral, starfield, light-leak), wobble (wave-distort / ripple / heat),
  warp accents on 24 big hits (twist, barrel, kaleido, vortex, mirror, liquid), rgb-split, kick-zoom shake + heavy punches, slice / zoom-blur / flash.
  Project "Waking Up FX" saved; server NVENC render 68 s -> `Downloads\Waking Up_Sizzle FX.mp4` (354 MB): h264 High bt709, 4200/4200 frames,
  full-decode clean, AAC copy md5 = source. Lessons: (1) ffmpeg -i master.m3u8 -c copy stopped silently after 12 s of a 177 s HLS VOD (throttled
  segments); curl each segment_NNN.ts with the fa_pt token then `ffmpeg -f concat -c copy` worked. (2) Stacked additive glows on a bright look
  blow out to flat white: measure mean luma + % pixels >245 per audition frame (demo2/waking/metric.js) and keep clip < ~15%. duotone/thermal
  `audioPush` slides the split point and whitens the whole frame on every hit (use ~0.1); per-look glow scale (GS in make_plan.py) fixed the rest;
  st-vortex / st-liquid-splash / st-twist need low intensity. (3) The d.py Chrome must be launched with --disable-background-timer-throttling
  --disable-renderer-backgrounding --disable-backgrounding-occluded-windows (demo2/waking/d.py), else the page sits hidden at "probing ...".
  (4) server/start.bat's cmd window died silently once: start `server\.venv\Scripts\python -m uvicorn app:app --port 8790` directly with log
  redirects. (5) Media key for a hand-made project = `<name without ext>__<size>.<ext>`.
- 2026-12-05 SPLASH (new SPICE variant) on Digital Bone Head v3 (Desktop\Don Apps\Digital Bone Head, 236.88 s, 1920x1080@30, ~143.5 BPM,
  vaporwave rooms + already heavy shader layers). Don: "audio reactive color splashes. No body glows. Something a little different than
  normal but still sparsely hitting. Dial into the effect and then dial out ... additive, nothing detracting the quality". NEW effect
  `core/color-splash` (2 passes): State pass keeps 8 splat slots in row 0 (age, seed, strength) and spawns one on a rising trigger
  envelope (kick/snare/hat) above `threshold` after `cooldown`; Image pass draws a lumpy paint core + tapered tendrils with drops (smooth
  union), flung droplets, drips, a shock ring, then a noise break-up. Blend "paint" takes the surface's own light (vivid on bright walls,
  surface shows through) + glow; screen/add = pure light. Integer (uint) hash, no reversed smoothstep, no pow(0,..). Compiles 134/134 server.
  Plan `demo2/dbh/make_plan.py`: 10 moments (~6-7 s, 29 % of the song) starting on librosa big low hits, fadeIn/fadeOut 1.5 s, lane 1 kick
  splats (threshold .7, cooldown .5, size .2, life 2), lane 2 small snare splats (perHit 2) in the 5 loudest moments. Skipped: the room-shader
  blanks, the full-screen kaleidoscope burst, quiet parts, the end shader. RVM "people" used ONLY as a keep-out (scope background): soft/smoky
  alpha boosted (smoothstep 25..110), +-6 frame max, 2 px dilate, 2x box blur (stairs at the mask edge otherwise), 2 RVM gaps held from
  neighbours (`demo2/dbh/boostmask.js`, `blurmask.js`). Project "Digital Bone Head v4 FX" saved, left open. Server x264 max render.
  Lessons: (1) screen-blended splats on pastel walls looked like pale ghosts: a light-preserving paint blend fixed it. (2) Measure the hit
  rate before choosing thresholds (this song has ~5 kicks/s; .75/.6 s cooldown = ~1 splat/s). (3) FIXED server colour bug: the decoder's
  swscale `flags=bicubic` (no accurate_rnd/full_chroma_int) made EVERY server render ~1-1.5 levels darker than the source (v4 first render:
  -1.1/-1.3/-1.1 RGB everywhere vs v3). `server/media.py` now uses `bicubic+accurate_rnd+full_chroma_int` for decode and encode; restart
  uvicorn after the edit. Earlier server renders (sazzy, Sprokets, More Bots, Waking Up) carry that small darkening.
  (4) A keep-out mask that "looks fine" on a 1 fps sheet still let paint onto him: the first full check (frames every 1 s
  with |v4 - v3| outlined, `paintcheck.py` idea, then v3|v4 zooms) found paint on his hand+mic (123.5 s, 84.9 s), arm in a
  dissolve (202.9 s) and hair wisps. Causes: RVM dropout 84.6-85.9 s, holes at hands, mask edge running along hands/mics,
  missed raised arms. Fix = `demo2/dbh/holdmask84.js` (hold across the dropout), `robustmask.js` (fill holes, extend 20 px up
  for hair/arms, +-12 frame max, dilate 3, blur r3 x2 so paint fades out near him) and `boxmask.js` (soft boxes where RVM
  stays unreliable). Segment feather/choke barely help: the boosted mask edge is sharp, so 0.5/0.2/0.1 lines sit together.
  (5) frameAt(t, warm) only reproduces the export's splats when warm covers the time since the segment start (state +
  spawn counter); with warm 60 the page showed no splats where the render had one.
  (6) Project save (ui/projects.js) skips a mask the project folder already has ("ids never change once baked"), so a
  mask edited with setFrame + saveTrack only lands in the browser's storage. PUT the .bin.gz, .stats, then .json to
  /api/projects/<name>/masks/ yourself (done for "Digital Bone Head v4 FX").
- 2026-12-13 BASS (SPICE) on Downloads\V1_1080p48.mp4 + V2_1080p48.mp4 (169.6 s, 1920x1080@48, SAME song + audio, ~129 BPM, DJ D$).
  Don: a couple of trippy audio-reactive body glows (esp. the ending), sparse, dial in/out; some bass wobbles/shakes, not many;
  make the SPEAKERS scream audio reactive. NEW effect `core/speaker-quake` (needsMask): mask-shaped swell (gradient of a small
  mask blur pushes the speaker edges out on the drive), per-frame rattle, fbm cone turbulence, air shimmer + shockwave rings
  that travel outward along contours of a wide mask blur each beat (uBeat), cone-rim light from a luminance edge. 135/135 compile.
  Speaker masks: SAM 2 tracking is useless across the V2 rooftop's hard cuts (~0.5 s) and one prompt with both stacks gives
  noise; per-frame `masks.select(f, pts, 0)` with ONE stack per prompt (left / right points), max-combined, soft-thresholded,
  minus people, centre strip zeroed (`demo2/bass/spkbake.js`, `spkclean.js`), ~2 frames/s. Plans: `demo2/bass/make_plan.py V1|V2`
  (-> load_V1.js / load_V2.js, fxhelp + setPlan): 6 lanes, 6 kick-zooms + 2 st-bass-wobble-screen-shake + 3 tears per video,
  ~9 glow/glint accents tuned to 2-6 mean diff, body: V2 motorbike echo, stage rgb clone, rooftop outline -> rot clones + echo
  with speaker-quake over 133-151.6; V1 dance outline, bike pulse, ending decks rot -> echo -> rainbow outline, walking figure
  160-165 ice outline + pulse clones (lighter quake on the studio speakers 45.7-57.3). Projects "V1 Bass FX" / "V2 Bass FX".
  Server x264 max renders -> Downloads\V1_1080p48_FX.mp4, V2_1080p48_FX.mp4.
  Lessons: (1) RVM alpha on the V1 walk (160-161.3) swallowed a backdrop cell; the outline traced it. Per-frame SAM select
  prompted at the RVM centroid (+ a point 0.18 higher, negatives at x .15/.85) fixed it (`walksam.js`), then a 2 px closing.
  (2) silhouette-echo is invisible on someone walking straight away from camera; use outline + pulse-clone there.
  (3) Uniform named `floor` breaks the shader (shadows floor()); `pow(neg, 2.0)` is undefined, write z*z.
