# Sizzle FX

**Try it in your browser: https://hughesdo.github.io/Sizzle_FX/** (Chrome or Edge, desktop)

**Watch the 3-minute walkthrough: https://youtu.be/RPePpgD1chE** (also built in: the editor's **? help** button).

GPU shader-effects editor for video. Drop a video, drag effects onto a multi-lane
timeline, tune each segment, preview live, export an MP4 for X / YouTube.

- 135 effects (95 imported from SuperTool, 40 originals incl. 11 person-mask "Body" effects), audio-reactive to the video's own soundtrack
- Subject masks baked on your GPU: green-screen key, auto person (RVM), click-to-select (SAM 2). Any effect can be scoped to the subject or the background
- Real effect stacking: each lane feeds the next
- Export: H.264 High, constant-quality, BT.709, fast start; source AAC copied untouched
  (other audio re-encoded to AAC-LC)
- Everything runs in the browser on your GPU (Chrome/Edge). Optional Python render server
  (`server/`, ModernGL + ffmpeg/NVENC) renders the same effects for x264 quality or long jobs.

## What's new (December 2026)

- **Speaker Quake** (`core/speaker-quake`, Distort): bake a mask of the speakers, drop it on, and they move air on the
  beat. The stacks swell and rattle on the drive, the cones churn with turbulence, the cone rims flash, and shockwave
  rings that follow the speakers' shape ripple out through the air around them every beat.
- **Color Splash** (`core/color-splash`, Light): paint splats burst on the hits (kick, snare or hat): a lumpy core,
  tendrils ending in drops, flung droplets and drips, then a break-up into specks. A "paint" blend takes on the wall's
  own light and shading. Scope it to the background to keep it off people.
- **SAM 2 per shot**: a click-to-select bake can track one shot only (`params: {from, to}` in frames), so a single
  object bakes in about a minute instead of tracking the whole video.
- **Server colour fix**: server renders used to come out 1 to 1.5 levels darker than the source (swscale's fast
  yuv/rgb path). Decode and encode now use `accurate_rnd + full_chroma_int`; restart the server to pick it up.

## Dressing a music video: styles and notes

[docs/STYLES.md](docs/STYLES.md) collects the recipes worked out on real music videos, with the reasoning behind each:

- **SPICE** (the default): the video is good as is, effects are seasoning. Short additive accents that start on the
  big bass hits, body glows on people, at most a few camera hits, nothing on the quiet parts, never a whole-shot
  colour filter.
- **ROCKS**, **DARK ROCK**, **SPLASH** and **BASS** variants: how camera shake, body glow colour and density change
  with the genre (ghostly pale glows for hard rock, rainbow for pop, speaker effects for bass-heavy EDM).
- A workflow for every style: shot map, librosa bass-hit analysis, RVM/SAM masks, a timeline written as a
  generator script, auditioning each accent against the source frame, then measuring how much it changes the picture.

[CLAUDE.md](CLAUDE.md) is the project's working guide (written for Claude Code, which builds this project with its
owner): architecture, locked design decisions, masking and server-render notes, and the gotchas learned along the
way. Its "Driving the app" section, with `tools/fxhelp.js` and `tools/sam-perframe.js`, covers scripting the editor
from the browser console or over CDP.

## Run

```
npm install
npm run dev
```

Open http://localhost:5180 (or double-click `start.bat`). Mask models: `npm run fetch-models`.

Server rendering (optional): `server\start.bat` (first run builds a Python 3.11 venv), then pick
"server gpu (python)" in the header's render menu.

## Web version vs desktop install

The web version (GitHub Pages, rebuilt by `.github/workflows/pages.yml` on every push to main) has the
whole editor: all effects, audio reactivity, person masks and click-to-select, and browser MP4 export.
Everything runs on your own GPU; your video never leaves your computer.

The desktop install (`npm install` + `npm run dev`, plus `server\start.bat`) adds what needs the local
Python server: the named project library below and server rendering (x264 / NVENC). On the web,
**save .json** downloads the timeline instead. Mask baking is also faster locally: GitHub Pages can't
enable the browser's multithreading, so the wasm fallback runs single-threaded there.

Build the web version yourself: `SFX_BASE=/Sizzle_FX/ VITE_HOSTED=1 npm run build`.

## Projects

**projects** in the header saves, opens and deletes named projects (ctrl+s saves, ctrl+shift+s saves as).
Each one is a folder in `Documents\Sizzle FX\Projects\<name>\`: `project.sfx.json` (the timeline,
plain JSON you can edit and re-open; the previous save is kept as `.bak`) plus its baked masks. The
source video is copied once into `Documents\Sizzle FX\Media\`, so a project reopens with its video,
masks and effects. This uses the local server (`server\start.bat`); set `SIZZLEFX_HOME` to move the library.

## Help

The **? help** button in the editor opens `public/help.html`: a 3-minute narrated walkthrough
(chapters for every feature, same video as https://youtu.be/RPePpgD1chE) and a written guide. The walkthrough is rebuilt from `demo/`.

## Add effects

See [docs/EFFECTS.md](docs/EFFECTS.md). Drop a folder in `public/effects/` and it appears in the library.
Re-import SuperTool's effects with `npm run import-supertool`.

## Test

- `npm test` registry + audio analysis
- http://localhost:5180/tools/compile-all.html compiles and renders every effect
- `tools/e2e.js` in-page end-to-end export test (see the header comment)

## License (MIT + Beerware)

[MIT](LICENSE). Fork it, hack it, rip out fal, bolt on whatever you want. Just keep my name in the LICENSE file.

**The Beer Clause** (not legally binding, but morally sticky):

- Build something cool on Sizzle FX? Give me a shoutout ([@OneHungLow](https://x.com/OneHungLow)). I want to see where this thing ends up.
- If we ever meet and you think this stuff was worth it, you buy the beer. 🍺
- If you make your first million off it, I'm owed one (1) Christmas card from the mansion. A photo of the pool is acceptable. I'll drink a beer and think of you fondly. Second million and up, we're even.
