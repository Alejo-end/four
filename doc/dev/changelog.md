# four: development log

The change by change history of four and of mangler, its one-track predecessor. It is a
working record for development. For what changed in each release, see
[CHANGELOG.md](../../CHANGELOG.md). Oldest first. Each entry records what changed, why, how it was
verified, and what the device gate has to check. The current status and the
rules distilled from all of this live in CLAUDE.md.

## The status marker as it stood before the split (history; CLAUDE.md holds the live one)

**base is DEVICE-CONFIRMED at `count: 63` (2026-07-16: S21 + S22 Phase A engine + the NU-1..4 nine-station redesign + the 45th/46th/47th changes).** A LARGE UNTESTED BATCH now sits on top (**48th change**), still count 63, PENDING the next rsync + SYSTEM > RESTART + gate: the parked follow-ups now BUILT (per-pad **sound-locks** `pad_voice`/`pad_pitch`/`pad_level`/`seq_level`, async `load_wave`, S22 **Phase B** browsable stereo export, progressive FX mix curves, record-safety Limiter, per-note `amp`); a **Pi-4 perf pass** (allocation-free draw closures + reverb/shimmer moved into a **spawn/free `\mangler_reverb` synth** freed at rev_mix=0, InFeedback send/return); a **DFM1 diode-ladder filter** (guarded → stock biquad; the 3× always-on RLPF/RHPF/BPF is now ONE DFM1, BP = HPF of a resonant LP peak); the **pristine reverts** (cubic interp / tanh drive / transparent record Limiter / stereo shimmer all KEPT); an engine+Lua **comment cleanup**; and a **code-review fix batch**. ENGINE changed → confirm `count: 63` after RESTART (no new command). Grid code is sim-stubbed → any grid change is device-only. ON TOP OF THAT sits the **49th change (S23 Batch A, LUA-ONLY)** — play-test fixes from a voice memo: SPACE split into DELAY+REVERB (9→**10 pages**), delay-feedback range curve, tape record-source (dry/processed), motion loop-length, the blinking-window kill + read/write-head distinction, and the **sequencer REMOVED** (lib/mseq.lua deleted; `seq_slice` id KEPT as the PADS slice selector). No fingerprint change (still 63). **Batch B (true STOP + erase reliability) is ENGINE work, DEFERRED to a device session.** When you next deploy: the 48th batch still needs its RESTART; the 49th just needs a reload. ON TOP: the **50th change** (workflow-review batch — 11 Lua fixes + 8 small engine fixes, NO new command, count STILL 63, committed 0b4f045) the **51st change** (texture pass, ENGINE-only, count STILL 63), the **52nd change** (codebase cleanup — dead mparticles module REMOVED (7 libs now), dead scene state/bindings, list-drift fix, engine winRead consolidation), and the **53rd–58th changes** (footer pocket · send-style reverb · DFM1 headroom · quality-recheck batch incl. the 12x-too-weak grain_pitch_spread fix · PRINT + delay_sync + scene_next · doc staleness sweep + **doc/dev/engine-map.md**, the plain-words map of every engine decision) ALL ride the same deploy: ONE rsync + RESTART covers every pending engine change, the reload covers the Lua. The **59th change** (ORBIT page, Lua + EROSION page, ENGINE +2 commands) moves the expected count to **65**. Everything through the **77th change** (the layers' loop-pedal law + SNAP, the 24-bit sample path, the windowed-sinc resampler, and three no-new-command engine edits) rides that SAME pending RESTART.

Bigger arc in flight (approved plan `~/.claude/plans/bright-shimmying-pearl.md`): grow into
a **maximally-capable sampler** — full-API **JPverb** (S10) + **MiClouds** granular (S11),
every UGen attribute wrapped as a real param (no hardcoding), reworked FX/GRAIN/PADS pages,
all **fully guarded** (`.asClass` build-time detect → stock fallback, can't brick). Land it
in **on-device-gated stages** (S9 done here; S10 → S11 → S12 each after its gate). Never write
the next stage before the current one's count + ear-check pass on the device.

S1 PASSED, S2 PASSED (stretch modes), S3 PASSED with UX iterations (tape looper:
one-button take workflow, K1+K3 clear). S4 adds the FX chain to the io synth's wet
path: LP/HP/BP filter, feedback delay (soft-clipped loop), FreeVerb — each FX with
its own dry/wet. Bring-up diagnostics (milestone prints, missing-poll warnings)
stay in — they cost nothing and have saved the day repeatedly.

Lua-only addition (untested on device): chromatic note input — MIDI note-ons set
`pitch` = 2^((note−root)/12), and a USB typing keyboard plays ableton-style
musical typing (A-row/W-row, Z/X octave) via `keyboard.code`. PARAMS > keys group
(enable / channel / root / octave / pitch quantize). No engine change,
fingerprint count unaffected.

Second Lua-only addition (untested on device): an optional **grid layer** — native
monome grid, or launchpad-family / APC mini via the **midigrid** library
(`include "midigrid/lib/midigrid"`, guarded by `util.file_exists` + `pcall`,
used only when no real grid holds grid vport 1). 8×8 layout: engine + tape
transport/mode toggles (rows 1–2), window and tape-loop slice pads with a
two-pad span gesture (rows 3–4), two piano octaves plus octave/reset/quantize
gap pads (rows 5–8). Every pad drives params. The grid controller's MIDI device
is filtered out of chromatic note input (`is_grid_vport`, see the dual-dispatch
gotcha below). Grid LEDs refresh on the existing 15fps clock, also while the
menu is open. No engine change, fingerprint count unaffected. On-device check:
pads toggle/light correctly, slice spans work, note pads retune, and a pad
press must NOT jump `pitch` to 0.25/4 (that means the note-input filter failed).

Third Lua-only addition (verified in tools/uisim renders, untested on device):
a screen polish pass — grouped page dots, alt-aware LEVEL faders (MON/HP),
FILTER/GRAIN top-right readouts, "EMPTY - K2 REC" on REC, the audibility rule
(see Workflow), and per-mode STRETCH textures. All draw-code only.

Fourth Lua-only change (verified pixel-identical in tools/uisim, untested on
device): mangler.lua is split into script-internal modules — lib/mfont,
lib/mparticles, lib/mtape, lib/minput, lib/mgrid, lib/mpages — loaded with
`include("lib/<name>")` and sharing one `ctx` table built in mangler.lua;
params stay the single source of truth. These are plain Lua modules, NOT
engines (the one-engine-file invariant is untouched), and at lib/ depth they
don't appear in norns SELECT. The seeded render suite matches the pre-split
output byte-for-byte and the bench shows no cost (0.076 ms/tick, ~0 garbage).

Fifth Lua-only change (renders verified, untested on device): performance +
depth pass. The UI hot path is now allocation-free (byte-table font
rendering, a pooled 32-slot particle system, static layout tables — ~0 KB
garbage/tick, ~19% faster, proven pixel-identical at the time). The GRAIN
cloud became a stereo-field plot (y = per-grain pan mirroring the engine's
clip law, dot size = grain size, saturation = density). Navigation: K1+E1
jumps between the dot families. Truth additions: grid row 3 glows the engine
write head while recording, REC parks OVR% top-right when overdubbing,
warp_rand shakes the WARP ghost (still at 0). README carries a rendered page
gallery (doc/ui/, regenerate from tools/uisim after any screen change).

Sixth Lua-only change (renders verified, untested on device): UX polish from
first play-testing (feedback log: doc/dev/ux-feedback.md). Every top-right
readout knocks out its own pocket and the encoder flash draws in a framed
black box (legible over any page); page dots sit on one straight pixel row
(current page = wider dash, same row); footer hexagons became circular
dials; FILTER draws the engine's real RLPF/RHPF/BPF magnitude (log-f axis,
100/1k/10k + 0dB rails, filled passband, bright node dot at the cutoff);
WINDOW parks slice length in seconds and scatters jitter ghosts around the
playhead; REC badges RSMP when resample>0 and counts the take in seconds
(ctx.rec_arm_phase); MIX parks the E/T balance; LEVEL hints signal flow.
Every page now gives K2/K3 a job — MIX ENG/TAPE throws, LEVEL IN=0/OUT=0
unity resets, WINDOW FLIP (negate scan), GRAIN OCT−/OCT+ (alt), FILTER
OPEN, DELAY INF, REVERB WASH/KILL — all in the KEYS table, spec §10 updated.
The render suite seeds math.random (deterministic, diffable) and grew a
WINDOW_FLASH shot; dist rebuild byte-verified. Performance walkthroughs:
doc/dev/workflow-standalone.md (keys+encoders only) and doc/dev/workflow-grid.md.

Seventh Lua-only change (renders verified, untested on device): REVERB page
depth, loop 2 of the UX feedback (doc/dev/ux-feedback.md §11–12). REVERB gains
a listener ring, a third ray (rays lengthen with size), and hash-dither air
whose density rides the mix; dormant at mix 0. A DELAY echo-tap-plot rework
was tried and **reverted on user request** — the bouncing-ball delay page
is the keeper (see ux-feedback §11; don't re-attempt unasked). The suite
grew DELAY_INF / DELAY_DRY / REVERB_DRY truth shots; dist re-verified
byte-identical (22 shots). NOTE: the empty-state render invocation is
`render_pages.lua mangler.lua <dir> base empty` — "empty" is the 4th arg;
passing it 3rd just renders the base scenario under an "empty_" prefix.

Eighth Lua-only change (renders verified, untested on device): MIX page
truth pass (doc/dev/ux-feedback.md §14). The engine↔tape crossfade is a
plateau law (mtape.update_mix: `min(1, 2(1−mix))` per side, both decks at
unity around center); the page now scales lane energy by each deck's REAL
gain instead of the raw fader, draws the law itself between the lanes
(handle rides it), stills a fully-thrown-away lane flat-dim, and adds a
slim master VU (amp_out, sqrt law like LEVEL/REC) on the right edge with
a peak-hold tick (~1s decay, bright at clip — mix_peak module state).
Suite grew a MIX_TAPE full-throw shot; dist byte-identical (23 shots).
(The lanes+curve drawing was later replaced by TOWERS — see the tenth
change; the truth rules and the VU survive there.)

Ninth Lua-only change (renders verified, untested on device): REVERB page
redesigned as CATHEDRAL (doc/dev/ux-feedback.md §13) — user-picked from 16
rendered candidates across two gallery rounds. Cross-section vault (one
bright rib + two dotted echo ribs, unit half-arch precomputed at load: no
per-frame trig) grows with size; starry air (hash dither, 3Hz twinkle,
inside-ellipse test) thickens with mix; two ray pulses arc source →
listener on parabolic paths; RT badge top-left (0.4+size*2.6 s — an
estimate, FreeVerb size→RT is not calibrated); dormant at mix 0. Suite
gained REVERB_WASH; dist byte-identical (24 shots).

Tenth Lua-only change (superseded by the eleventh): MIX page as TOWERS
(doc/dev/ux-feedback.md §15). Replaced by VU PAIR below; the towers' master-VU
peak-hold state (mix_peak) was removed with it.

Eleventh Lua-only change (renders verified, untested on device): three
user-picked page redesigns from candidate galleries (doc/dev/ux-feedback.md
§16). MIX → VU PAIR (a needle VU per deck, ENG/TAPE, crossfader between;
each needle rests at the deck's real gain and lifts with output, a
silenced deck's needle falls; dial geometry precomputed in VU_SC/VU_TK,
two cos/sin per frame). REC → REEL COUNTER (tape-deck face: REC lamp,
seconds counter, stereo input meter, 60s reel-usage bar, write head
sweeping while armed; suite gained a REC_REC shot). WINDOW → LOUPE
(waveform-editor overview+detail: buffer boxed up top, slice zoomed
full-width below, jitter fuzzes the detail playhead). LEVEL left as-is
per request. Dist byte-identical (25 shots). PORT GOTCHA: the VU-pair
`on` test must be `(d==1) and eng_on or (d==2 and tape_g>0)` — the
unguarded `d==1 and eng_on or (tape_g>0)` lights the engine needle
whenever tape plays (and/or precedence).

Twelfth Lua-only change (renders verified, untested on device): the
**"Toy" UI** — a whole-instrument screen redesign the user prototyped and
approved in an HTML recreation, chosen over keeping the piecemeal picks
(doc/dev/ux-feedback.md §17). It supersedes the eighth–eleventh page bodies.
- CHROME (all pages): small 1x title top-left that never disappears; the
  status flags (REC/FZ/TR/TFZ) moved BESIDE the title as a blinking 3x3 dot
  + text (single glyphs R/F/T/Z if they'd cross x76); uniform page dots
  (first x=81, pitch 5, current = rounded 4x4). The **top-right readout
  pocket is gone** — E2/E3 values live in the footer row (fmt_value: cutoff
  kHz, pitch ST, rates x, times ms/s, 0..1 as %, else params:string; labels
  drop when the four strings would cross ~85px). Footer knobs are r8
  double-rings that flip to a FILLED disc (pointer knocked out) while their
  param is turning — the flash window is now ~1.2s (mangler.lua enc()).
- ALT MAP: FILTER+K1 → dry_wet / grain_level (D/W, GRN); REVERB+K1 →
  delay_mix / dry_wet (MIX, D/W) — filled into ENC_MAP alt slots (RLPF/RHPF/
  BPF expose only freq+rq, so the wet-path controls live here).
- BODIES reverted/rebuilt to the Toy spec: MIX = two lanes (ENG scatter +
  TAPE mirrored synthetic preview, TAPE_PREVIEW static buffer); LEVEL =
  two stereo meter bars (L/R segments, peak-hold pip decay 0.0045/frame,
  clip lamp >0.93, gain tab); GRAIN = pooled stereo grain field (GR_MAX 110,
  spawn p=0.06+densityN*0.62, life 12+sizeN*26, len 1+sizeN*9, pitch tilts
  vertical drift); TAPE = fixed reels (hub + 3 spokes r2.5→6.5, guides
  y16/y32); REVERB = top-down room + bouncing rays + a periodic source
  ping (period 56f); FILTER = response curve + shimmering spectrum ticks
  (reseeded every 4f); REC = strip + cloud + 14px write-head afterglow;
  WINDOW = strip + jitter ghosts; DELAY/STRETCH unchanged but de-topright.
  Removed the VU/ARCH precompute + DOT_X + topright/flash-pocket.
- Allocation-free hot path preserved (LEVEL uses static LVL_TICKS + the
  preallocated grain pool; no per-frame table literals in draw_body).
- SIM FIX: tools/uisim `screen.fill()` now fills circle paths too (norns
  fills a circle; the pixel sim previously dropped it, so filled knobs
  rendered blank). Suite gained FILTER_ALT / REVERB_ALT / GRAIN_PITCH shots;
  dist byte-identical (42 shots across base/empty/filter/grain).

Thirteenth change — **ENGINE CHANGE (S5 gain pass), deploy ritual required,
completely untested (no SC compiler here)**: first-play feedback was "audio
changes too subtle, volume too faint" (doc/dev/ux-feedback.md §18, spec §9b).
In Engine_Mangler.sc: grain overlap compensation (boost-only ≤2× below
overlap 1); new `drive` command — post-filter tanh with pre.sqrt makeup
(ioKeys + io arg, fingerprint 30 → **31**); delay/reverb mixes linear →
equal-power (linear cut the direct path −6dB at center); reverb return ×2,
damp 0.5 → 0.35; resonance rq = 1−res·0.92 floor 0.05 (was 0.85/0.1).
Lua: `drive` param in grp_filter (count 3 → 4), DELAY E3-alt = drive
(SHORT "DRV"), FILTER-curve constants mirrored in lib/mpages.lua. The Lua
side no-ops against an old engine (`if engine[id]` guard), but the page
curve then overstates resonance until the new .sc is live — deploy both
together. Same pass, a TONE half (no new commands, fingerprint still 31):
GrainBuf/Warp1 interp 2 → 4 (cubic); delay feedback LPF'd at 3.5k (repeats
darken); master Limiter(0.98) before RecordBuf/out. ALL core SC — no plugin
deps, cannot brick loading. Gate criteria in spec §9b. The bigger
"better sounding" swings (DFM1/MoogFF filter, MiClouds granular) need
sc3-plugins / mi-UGens confirmed-installed first (a missing UGen hangs every
script on LOADING) — parked as spec §11 options, a user decision.

Fourteenth change — **ENGINE (S6 reverb), same untested batch as S5,
fingerprint still 31**: user picked "reverb → JPverb" from the §11 menu.
FreeVerb → **JPverb** (sc3-plugins) for a lush hall/plate. THE SAFETY
PATTERN (reusable for any plugin UGen): detect at SynthDef-BUILD time with
`"JPverb".asSymbol.asClass` — the `.if` runs in sclang when the def is
`.add`ed, so only ONE branch's UGens compile into the graph; a missing
plugin picks the FreeVerb fallback instead of failing to compile (which
hangs every script on LOADING). `jpClass.ar(wet.sum*0.5, t60, damp, size)`
uses positional args (keyword args don't survive perform-dispatch on a
var-held Class). rev_size → t60 (0.4..6.4s); JPverb damp/size/mod fixed for
now (exposing them as params is the follow-up once confirmed live). No new
command, so the fingerprint stays 31. UNTESTED — if JPverb IS installed and
the arg order is wrong it errors in the SC tab; if it's absent you get
FreeVerb (louder, from S5).

Fifteenth change — **ENGINE (S7 granular character), user-supplied .sc
confirmed + wired, fingerprint 31 → 34, UNTESTED**: the user rebuilt
`SynthDef(\mangler_grain)` (+ two envelope buffers filled BEFORE s.sync in
alloc, + their frees). Reviewed against intent — matches, all stock UGens
(Dust/TRand/Select/Env), no plugin deps. Impulse.kr → **Dust.kr** (both
channels: kills the periodic buzz + decorrelates L/R). THREE new commands
in playParams (grain_jitter, grain_pitch_spread, grain_shape) → count
31→34. NB the Dust swap means defaults are NOT byte-identical to S6 (that's
change #1, intended); the "identical to before" regression guard is about
the three NEW params being true no-ops at 0 (durL=size, pchL=pitch,
envSel=-1=built-in Hann). WARP/PV only got the new args in their lists so
setMode's uniform pass doesn't warn. DO NOT move the pre-sync buffer fill.
Lua wiring: grp_grain 6→9 (grain_jitter/grain_pitch_spread add_eng_control,
grain_shape add_option HANN/WELCH/PERC with `-1` in set_action like `mode`);
grain_shape cycles on GRAIN **K1+K3** (k3_alt "SHP", the free key slot);
the two continuous params are PARAMS-only (like `pan`) + VISUALISED on the
grain field (GJIT = per-grain tick-length variance, DTUN = per-grain
vertical fan via a new gr_dj pool array) — both guarded `> 0 and … or 0` so
at default they make NO extra math.random call and the seeded GRAIN renders
stay position-identical. Shape reads top-left. Suite gained GRAIN_CHAR;
dist byte-identical (44 shots). I CANNOT run the device — command count 34
is a STATIC trace (ioKeys 17 ∪ playParams 18, −2 shared, + mode); the user
must restart and confirm.

Sixteenth change — **ENGINE + LUA (S8 polyphonic voices), user-supplied
.sc applied + a NEW Lua layer built, fingerprint 34 → 40, UNTESTED (no SC
compiler, no device here)**. Engine (source of truth, reviewed correct):
two voice defs (mangler_voice_grain / mangler_voice_slice), an allocator
(noteOn/noteOff/noteOneShot, oldest-steal at `voices` cap), voices spawn
into playGroup + Out.ar-add onto play_bus (mix with drone, through io FX).
+6 commands (note_on/note_off/note_one_shot/voices/voice_atk/voice_rel) →
count 40 (STATIC trace: 33 union + 7 explicit). io/drone defs untouched.
LUA (built here): **PADS page = page 11** (PAGES/ENC_MAP/KEYS all extended;
header dot pitch now fits >10 pages via `min(5, floor(45/(#PAGES-1)))`).
grp_voice params: `pad_input` (binary, default 0), `voices` (add_number
1..16), `voice_atk`/`voice_rel` (add_eng_control). 8-slice pad bank in
`ctx` (pad_type[0..7], pad_cursor, pad_held id→padidx). Dispatch in
mangler.lua: `ctx.route_note(id,pitch,pad_idx,z)` sends notes to the mono
drone `pitch` (default) OR polyphonic voices (`pad_input`=1); minput +
mgrid.grid_note_key both refactored to call it on BOTH edges (were
press-only) — DEFAULT-OFF so drone behavior is byte-preserved. Stable ids:
screen 0..8 (audition=8), MIDI 1000+note, grid 2000+(y*8+x). GOTCHA:
momentary K1+K2 audition (id 8) is closed in `key()` on any K2 release,
NOT via a def.release callback (release is alt-sensitive and would strand
the voice). `pad_input`→0 and cleanup both call `ctx.pads_all_off()`. PADS
body: 4×2 cells (GRN/SLC per pad, lit when a voice sounds, cursor border),
PAD/DRN routing + used/cap readout. Suite gained PADS + PADS_LIVE; dist
byte-identical (46 shots). RESERVED-ID watch: `voices`/`voice_*`/`pad_input`
aren't in the known system-param list, but confirm no "refusing to clobber"
on device. note_one_shot is available but unused (pad model is held).

Seventeenth change — **S9 headroom + HOME page (engine gain constants +
Lua/doc, fingerprint STAYS 40)**: first of the staged sampler rework. Engine:
per-voice amp 0.5→0.3 (voiceParams) + master Limiter 0.98→0.92 — fixes the
S8 chord-clipping (poly voices summing slammed the limiter into pumping); no
new command, so **still 40** (a restart is still required — gain lives in the
.sc). Lua: a **HOME page** added as **page 1** (seen on load) — signal-flow
chain IN→REC→SRC→FX→OUT (HOME_FLOW/HOME_BX statics), live output meter, cheat-
sheet; ENC_MAP.HOME = master out/in/dry_wet/mix, KEYS.HOME = PANIC
(pads_all_off) / PADS (toggle pad_input). PAGES now 12; PAGE_GROUPS
{1,2,5,8,9,12}; header dot pitch already adapts. GOTCHA handled: adding HOME
shifted every page index, so **the render suite is now name-based** — a
`goto_page(name)` + `pfx(name,suffix)` (index from PAGE_IDX) replaced all the
hardcoded `enc(1,N)` + `_NN_` offsets (robust to future page changes). README
rewritten toward a sampler manual (HOME hero + quickstart + guarded-plugin
note); gallery regenerated (16 pngs, shifted indices). dist byte-identical
(47 shots).

Eighteenth change — **S10 full-API JPverb (engine + Lua, fingerprint 40 →
50)**: the reverb block now wraps JPverb's ENTIRE attribute set as args (no
hardcoding) — +10 ioKeys commands (rev_decay/damp/early/moddepth/modfreq/
low/mid/high/lowcut/highcut). Still guarded (.asClass → FreeVerb fallback
whose roomsize = rev_decay.linlin, damp = rev_damp). `rev_size` REPURPOSED
from 0..1 to JPverb's 0.5..5 size — the REVERB page viz now reads
`param_norm("rev_size")`, keep that in mind. grp_reverb 2 → 12 params. UI:
REVERB is now a **banked editor** — E2/E3 edit one REVERB_BANKS pair; K2
"BANK" calls `ctx.rev_next_bank()` which rewrites `ENC_MAP.REVERB[1]/[3]` in
place (so the footer/enc resolver need no change); a "BK n" chip shows the
bank. SCOPE GOTCHA: the bank cycler lives in `ctx.rev_next_bank` (defined
after ENC_MAP/REVERB_BANKS) because KEYS is declared BEFORE them — a closure
in KEYS can't upvalue a later `local`. Suite: REVERB_ALT shot → REVERB_BANK.
dist byte-identical (47 shots).

Nineteenth change — **S11 MiClouds granular drone (engine + Lua, fingerprint
50 → 55)**: GRAIN mode now runs a **MiClouds** (mi-UGens Clouds port) granular
voice when the plugin is installed, else the S7 GrainBuf drone. GUARDED TWO
WAYS so it can NEVER brick LOADING: (1) the class is resolved via
`"MiClouds".asSymbol.asClass` (no literal reference — the .sc compiles without
mi-UGens), (2) the whole `\mangler_clouds` def is wrapped in `try {} {|e|
hasClouds=false …}` so a wrong graph/arg set degrades to GrainBuf instead of
failing alloc. Architecture: a BufRd scrubs the recorded window (the same
scan/pos Phasor the GrainBuf drone uses) → feeds Clouds; `pv_freeze` doubles
as the clouds freeze. `cc.ar` uses POSITIONAL args (keyword args don't survive
perform on a var-held class) — order: in, pit, pos, size, dens, tex, drywet,
in_gain, spread, rvb, fb, freeze, mode, lofi; our size/density/pitch remap to
Clouds' 0..1 / semitone ranges. +5 playParams commands (clouds_pos/tex/fb/mode/
lofi, auto-wired by the addCommand union loop; setMode re-applies them). NOTE:
the MiClouds arg order/semantics are my best-knowledge and UNVERIFIED — the
device gate must confirm (the guard means a wrong-but-present arg posts in the
SC tab / falls back, rather than bricking). UI: GRAIN became a **banked editor**
(GRAIN_BANKS, `ctx.grain_next_bank`, same in-place ENC_MAP rewrite as REVERB) —
E2/E3 page size/density · spread/tex · pos/fb · level/lofi; K2 BANK, K3 MODE
(cycles the 4 Clouds modes), octave throws moved to the key-alt layer;
grain_shape (SHP) retired to PARAMS. dist byte-identical (48 shots).

Twentieth change — **S12 PADS slice-sampler rework (Lua-only, fingerprint
STAYS 55)**: the PADS page read as abstract 4×2 cells ("not sure what it is").
Redrawn as **the recording chopped into 8 slices** — the buffer waveform under
8 slice boxes (GRN/SLC per pad, lit while sounding, bright cursor border), a
plain-words routing header (**NOTES>PADS** lit / **NOTES>DRONE** dim) and a
used/cap voice count, with the "EMPTY - K2 REC" invitation when there's no
take. So a "pad" is self-evidently an eighth of what you recorded, played
polyphonically over the drone. New key: PADS **K1+K3 = ROUTE** toggles
pad_input right on the page (was HOME-only). Keys otherwise unchanged (K2 SEL
cursor, K1+K2 PLAY audition, K3 TYPE grain/slice); encoders VOX/ATK/REL. Pads
still slice the whole buffer at i/8 (per-pad position + the optional guarded
DFM1 filter were deferred — JPverb/MiClouds were the named asks). dist
byte-identical (48 shots).

Twenty-first change — **HOME page REMOVED + README quick-guide + S13
dry-by-default drive (fingerprint STAYS 55)**: user feedback — the in-script
HOME page was a misread (they wanted the *README* to be the front-page guide,
not a norns-screen page eating a slot), and a fresh recording should sound
like the **exact dry sample**, FX added on top. (a) HOME page fully reverted:
PAGES back to 11 (MIX first again), PAGE_GROUPS {1,4,7,8}, ENC_MAP/KEYS/mpages
HOME removed, render suite PAGES + doc/ui/home.png gone (the name-based
`goto_page`/`pfx` render harness from the Seventeenth change STAYS — it's what
made adding+removing HOME a clean index shift). (b) README rewritten as a
fast, skimmable quick-guide ("play it in 60 seconds", dry-by-default called
out, tightened reference). (c) Engine S13: `drive` is now
`XFade2.ar(clean, tanh(driven), drive*2-1)` so **drive=0 is a TRUE bypass**
(was an always-on tanh that soft-clipped a fresh recording) — no new command,
still 55. Confirmed dry defaults: delay_mix=0, rev_mix=0 (delay+reverb OFF by
default — a fresh take plays clean). dist byte-identical (47 shots).

Twenty-second change — **S14 clean PLAY drone (default) + alt-paired banks
(engine + Lua, fingerprint STAYS 55)**: user wanted a fresh take to loop back
as the EXACT recorded sample (not granulated), and the banked editors to use
the alt layer so there are fewer banks. (a) Engine: new `\mangler_play` def —
a straight BufRd loop of the window (scan = speed, pitch = varispeed resample),
all core UGens (can't brick). setMode gets an `i==4` case; **mode option is
now {OFF,GRAIN,WARP,PV,PLAY}, default PLAY** (appended, so 1..4 keep meaning —
no renumber). No new command → still 55. STRETCH MODE key cycles `%5`; grid
mode radio widened to x=3..7; STRETCH page draws PLAY as a solid unbroken wave;
render suite STRETCH loop + MIX_OFF restore updated to mode 5. (b) REVERB_BANKS
6→**3** and GRAIN_BANKS 4→**2**: each bank entry is now `{E2,E3,E2alt,E3alt}`
(4 params) and the cyclers rewrite all four ENC_MAP slots, so K1 (alt) reaches
the second pair within a bank. Seeds + `ctx.*_next_bank` updated. dist
byte-identical (48 shots). NB the reverb "no audible difference" report is
almost certainly JPverb-absent → FreeVerb fallback (only decay/damp/mix respond,
the other 9 params are no-ops) — a plugin-install issue, not a bug.

Twenty-third change — **GRAIN page = mode-aware drawing (Lua-only, fingerprint
STAYS 55)**: the GRAIN visualization now branches on `clouds_mode` (K3) so the
chosen option BECOMES the picture — GRANULAR = the discrete grain cloud (kept
byte-identical, still the only path that spawns from the seeded pool), STRETCH
= overlapping elongated fade-ended windows (density=layers, size=length,
tex=core fill, pos=center, lofi=dash), LOOP = a loop bar with boundary caps +
a read head + echo ghosts (fb=ghost count & `fb^i` persistence, pos=position),
SPECTRAL = vertical FFT columns around a centroid (pos=centroid, size=width,
tex=roughness, lofi=quantize). The 3 non-granular modes are FULLY PROCEDURAL
(frame + the existing `hash()` helper — no math.random, no per-frame tables/
closures), so GRANULAR's RNG stream and its seeded render stay byte-identical.
Silence (drone OFF / empty buffer) collapses every mode to a flat dim
centerline. Suite gained GRAIN_CL_GRANULAR/STRETCH/LOOP/SPECTRAL shots (52
total). dist byte-identical. (Done via the grain-page-designer subagent.)

Twenty-fourth change — **REVERB + PADS page redesigns (Lua-only, fingerprint
STAYS 55)**: user feedback — the REVERB top-down "room box" didn't read, and
PADS still wasn't landing. (a) REVERB is now a **decay tail / impulse
response**: a bright onset spike at t=0, then reflections decaying left→right,
under a dim envelope-curve guide + a decay-end tick. tail length = rev_decay
(t60), rev_damp = decay exponent (steeper), rev_size = reflection spacing, mix
= density/height; dormant flat at mix 0. All procedural (hash+frame), no room/
rays/ping. (b) PADS split into **the recording on top** (thin wave + 8 slice
dividers + playhead) and **8 pad BUTTONS below, aligned under their slices**
(so pad n = slice n is visible), each GRN/SLC, lit while sounding, cursor
bordered; header now "PLAY>PADS" / "PLAY>DRONE". dist byte-identical (52
shots). Both were reruns of prior designs the user rejected (top-down room,
8-boxes-on-the-wave) — don't restore those unasked.

Twenty-fifth change — **S15 shimmer reverb (engine + Lua + UI, fingerprint
55 → 58) — landed earlier but never logged here; full detail in spec §S15**:
pitch-shifted reverb feedback (PitchShift(+shimmer_pitch) → HPF120 →
LPF(shimmer_tone) back into the verb, scaled by `shimmer`), +3 commands
(shimmer/shimmer_pitch/shimmer_tone). The delay + shimmer feedback loops
MERGE into one LocalIn.ar(4) (SC allows one LocalIn/LocalOut per SynthDef).
Lua: grp_reverb 12→15, a 4th REVERB bank SHIMMER, SHMR bloom key (K1+K3),
upward motes on the decay tail. Suite: REVERB_SHIMMER (53 shots). Gate:
count **58**. DEVICE NOTE (2026-07-11): mi-UGens are now properly installed
— the user's `dust/code/mi-UGens` clone had duplicated the classes paracosms
already keeps in `~/.local/share/SuperCollider/Extensions/supercollider-
plugins/`, hanging EVERY script (DUPLICATE ENGINES); deleting the clone fixed
it. NEVER install .sc class files under dust/code outside an `ignore/`
folder. Also: stock norns ships sc3-plugins, so JPverb is likely PRESENT —
recheck the old "reverb sounds the same" report before blaming the fallback.

Twenty-sixth change — **master STOP/START (Lua-only, fingerprint STAYS 58)**:
user asked for a start/stop key. New `stop_all` binary param (grp_mix 4→5,
MIDI-mappable — map a pedal): STOP chokes BOTH decks inside Mtape.update_mix
(the one place engine.level + the softcut voice levels are computed; levels
slew, so stop/start are click-free) and releases the pad voices
(pads_all_off); everything else keeps running silently — mode, tape head,
loops — so START restores the exact mix instantly. Surfaces: **MIX K1+K2**
(STOP pill, lit while stopped — from anywhere: hold K1, E1 hard left, tap
K2), **SPACE** on the typing keyboard (handled BEFORE the keys_enable gate —
it's transport, not note input — but AFTER the menu gate so typing spaces
into a PSET name can't stop sound), **grid (8,2)** (blinks while stopped),
and a blinking **STP header flag** on every page (STATUS_STR/ABBR grew to
5 bits / 32 combos). Suite: MIX_STOP + MIX_STOP_ALT (55 shots), all prior
shots byte-identical; dist rebuilt + byte-verified. Untested on device
(Lua-only: save + reload).

Twenty-seventh change — **dry-guarantee engine review + DRY throw + global
alt STOP/DRY (Lua-only, fingerprint STAYS 58)**: user reported "reverb mixed
into the dry recording". ENGINE REVIEW VERDICT (read, not run): the record
path CANNOT capture FX — \mangler_io records `in*(1-resample) +
sig*resample`, so at resample=0 the take is the raw ADC tapped before the
whole chain; every wet mix is a true zero at 0 (equal-power .sqrt laws,
shimmer output-gated, drive an XFade2 bypass); the MiClouds positional args
were VERIFIED against v7b1's MiClouds.sc (in, pit, pos, size, dens, tex,
drywet, in_gain, spread, rvb, fb, freeze, mode, lofi) — rvb (Clouds'
internal reverb) is hard 0. Reverb heard on "dry" playback is therefore:
(a) rev_mix/delay_mix left up in the session (JPverb going live makes old
barely-audible values lush, decay to 30s), (b) **clouds_fb** (GRAIN bank 2
E3 — washes like a reverb, the REVERB page can't kill it), (c) the norns
SYSTEM aux reverb (PARAMS > REVERB — init() now prints a maiden NOTE when
it's on), or (d) recording with resample>0 (bakes FX into the take, by
design). Fixes: **ctx.fx_dry()** zeroes delay_mix/rev_mix/shimmer/drive/
clouds_fb + throws the filter open (FILTER OPEN law), on **K1+K3** + grid
(7,2); and after "start/stop not working" feedback the alt transport pair
went GLOBAL — key_def's alt fallback is now ALT_STOP/ALT_DRY (was
fall-back-to-unalt), so **K1+K2 = STOP / K1+K3 = DRY on every page whose
alt slot is unclaimed** (all but GRAIN/TAPE/PADS for K2; plus REVERB for
K3) — hold K1 anywhere and the pills show which pair you have. Suite:
LEVEL_ALT/FILTER_ALT/DELAY_ALT intentionally re-rendered (STOP/DRY pills),
MIX_STOP + MIX_STOP_ALT added (55 shots); dist rebuilt + byte-verified.
REMEMBER: none of this exists on the device until the repo is rsync'd and
the script reloaded.

Twenty-eighth change — **S16 gesture looper / motion recording (Lua-only,
fingerprint STAYS 58, renders verified, untested on device)**: the "fourth
driver" from the innovation brainstorm — records the param stream and replays
it, a modulation loop pedal for a 3-knob box (full design: doc/dev/spec.md §S16).
NEW module **lib/mmotion.lua** (7th lib; amalgamate assert 6→7). It wraps
`params.set`/`params.delta` (restored in cleanup) so every key/encoder/MIDI/
typing move flows through `on_change`; captures only `MOTION_IDS` (the
performance/mangle params — NOT levels/keys/transport/motion_*). Data model:
ONE loop, per-param **lanes** (`lanes[id]={f,v,n,cur,last_fire}` flat arrays,
`loop_len` in FRAMES on the 15fps grid — no new clock), **punch-in replace**
(first touch of a param in a pass clears its lane). A **`replaying` guard**
around the playback fires stops the loop re-recording itself (no runaway).
`Mmotion.tick()` runs in the redraw clock: advances the playhead, fires each
lane's events at `f==playhead`, wraps, auto-disarms an overdub after one full
loop. `motion_depth` (E3) scales continuous lanes toward their baseline (living
loops); discrete params pass through. Transports are **binary params**
(`motion_rec`/`motion_play`, MIDI-mappable → footswitch overdubs); `motion_lane`
(E2) browses lanes. Lua wiring: **MOTION = page 12** (PAGES/PAGE_GROUPS
{1,4,7,8,**12**}/ENC_MAP/KEYS), grp_motion (4 params), `ctx.motion`,
`Mmotion.tick()` in the clock, `Mmotion.cleanup()` restores the wrapped methods.
KEYS.MOTION claims its alt slots (K2 REC / K3 PLAY / **K1+K2 CLR-L** /
**K1+K3 CLR**) so global STOP/DRY aren't on MOTION (like GRAIN/TAPE/PADS). UI:
body_MOTION = loop timeline + sweeping playhead + one lane-row per param (name +
events plotted low..high, selected/just-fired brighten); empty-state invitation;
FULLY PROCEDURAL (no math.random → other pages' seeded renders stay byte-
identical). Adding page 12 legitimately adds a 12th header dot to EVERY page, so
the whole doc/ui gallery was regenerated (+ motion.png). Suite: MOTION_EMPTY/
_REC/_PLAY + base_12_MOTION; dist rebuilt + byte-verified (source==dist across
all 172 shots ×4 variants). DEVICE GATE (doc/dev/spec.md §S16): save + reload, count
still 58; K2 arms, sweep a knob, K2 stops → it loops hands-free; overdub a 2nd
param; re-record replaces one lane; CLR-L/CLR; footswitch maps motion_rec; **check
MIDI-mapped CC moves get captured** (pmap CC should route through paramset:set —
if a firmware path bypasses it, notify from the add_eng_control action closures);
no runaway (loop 10×, lane count constant); watch xruns/GC.

Twenty-ninth change — **S17 self-resampling / regen (ENGINE + Lua, fingerprint
58 → 59, UNTESTED — no sclang here, gate pending)**: the self-resampling half of
the innovation brainstorm — the sampler eats itself. `resample` already blends
the post-FX output into the record buffer but ONLY during an armed `rec` pass;
S17 adds **`regen`** (new ioKeys command → **59**): the io record head runs
CONTINUOUSLY when manual `rec` is off + not frozen, crossfading the processed
OUTPUT back into the buffer so the granular/FX engine slowly re-mangles its own
sound (Basinski decay). THE SAFETY (three guards, full detail doc/dev/spec.md §S17):
(1) BOUNDED — a convex crossfade `preLvl+recLvl=1` (both ≤1) + output
Limiter(0.92) + `LeakDC` on the feedback source → the buffer can't run away;
(2) BIT-IDENTICAL at regen=0 — `regenRun = (regen>0)*(1-rec)*(1-freeze)`; at 0 →
`runW==recRun`, `src==recL/R`, levels unchanged → the exact old RecordBuf (the
`×0` term is exactly 0); (3) can't brick — all core UGens (RecordBuf/LeakDC), no
plugin deps. manual `rec` (the `(1-rec)` factor) and `freeze` both suspend regen.
Lua: `regen` in grp_rec (6→7); **REC page** E3/E3-alt are now `resample`/`regen`
(the two "output→buffer" controls; `dry_wet` left REC — still on FILTER+K1); a
**REGN badge** lights beside RSMP while regen>0 (SHORT `REGN`). Suite: REC_REGEN
shot, rec.png regenerated (footer now RSMP not D/W); dist rebuilt + byte-verified
(source==dist, 176 shots ×4 variants). KNOWN LIMITS (device follow-ups, don't
pre-build): the record head traverses the whole 60s buffer so the take is
re-touched ~once/minute (slow ambient decay by design; a window-synced BufWr
variant is faster); `wave[]` only repaints on `rec` so the morphing buffer isn't
drawn (badge signals it's live); a Lua-only alt route is `audio.level_eng_cut`
(tape loops the output). DEPLOY: this is an ENGINE change — **RESTART + confirm
count 59**, then run the §S17 gate (regen=0 identical; regen up on a take → it
evolves without runaway even at 1; rec/freeze suspend it).

Thirtieth change — **S16 capture bugfix: wrap → polling (Lua-only, fingerprint
STAYS 58/59)**: DEVICE REPORT — "motion doesn't work, it doesn't play the
recording." Root cause: the S16 gesture looper CAPTURED by wrapping
`params.set`/`params.delta`. That passed the offscreen sim (which only drives
`params:set`), but on the real norns an **encoder** turn goes through
`params:delta` → the individual param's `delta`, which never re-enters the
wrapped paramset `set` — so a knob gesture recorded NOTHING (no lanes → PLAY
never armed → silence). FIX: `lib/mmotion.lua` now captures by **POLLING** —
each frame while armed, `tick()` reads every `MOTION_IDS` param and appends an
event when its value changed vs `last_val` (baselined by `snapshot()` on arm).
Robust to ALL drivers (encoder/key/MIDI/typing) because it only reads resolved
values. No wrap, no `cleanup` restore, no `replaying` flag; runaway is prevented
by writing the fired value into `last_val` right after playback sets it (so the
poll skips the loop's own output). Data model / page / transport unchanged.
Renders still show the CUT/MIX lanes + sweeping playhead; dist rebuilt +
byte-verified (source==dist). LESSON for the render sim: its `params:set` stub
does NOT model that `paramset:delta` bypasses `paramset:set` on hardware — a
capture mechanism that intercepts calls can pass the sim yet miss the encoder
path on device. Save + reload (Lua-only).

Thirty-first change — **S18 step sequencer / SEQ page (Lua-only, fingerprint
STAYS 58/59, renders verified, untested on device)**: the "sequencer pillar"
toward a workstation (the Torso S-4 comparison) — a clock-synced **Euclidean**
step sequencer. NEW module **lib/mseq.lua** (8th lib; amalgamate assert 7→8),
built after the user shared their `snu` sequencer and asked to fold it in as a
page + add a Euclidean option. v1 SCOPE (deliberately small — untested surface):
ONE track, up to 16 steps, an on/off `pattern[]` from a Euclidean fill
(`seq_euclid` hits over `seq_len`, Bresenham `acc+=k; if acc>=n then acc-=n,hit`).
Each active step fires `engine.note_one_shot((seq_slice+0.5)/pad_n, 1.0,
pad_type[seq_slice])` — a fire-and-forget slice one-shot over the drone. NO engine
change (drives the existing S8 note_one_shot) → fingerprint untouched, can't
brick. CLOCK: ONE `clock.sync` coroutine, `M.start` on seq_play=1, always
`clock.cancel` on stop + in `cleanup` (the clock.lua resume-race gotcha);
`seq_div` = 1/2·1/4·1/8 beats (8th/16th/32nd); `M.pos` advances on the musical
clock, redraw only reads it. Params (grp_seq, 5, Lua-only): seq_play (binary,
MIDI-map a footswitch), seq_div (option), seq_euclid (0-16, action regens live —
turning E2 IS the generator), seq_len (1-16, regens), seq_slice (0-7). **SEQ =
page 13** (PAGES/PAGE_GROUPS{…,13}/ENC_MAP/KEYS): E2 hits · E2alt clock_tempo
(system param, referenced) · E3 len · E3alt div; K2 PLAY, K3 SLICE (cycle),
alts stay global STOP/DRY. body_SEQ = two rows of 8 cells (active filled, rests
outlined, playhead inverts), hits/len top-right, slice+run-state top-left, empty
invites "EUCLID: TURN E2 FOR HITS"; fully procedural (no math.random). Adding a
13th page dropped header-dot pitch 4→3, so the WHOLE doc/ui gallery was
regenerated (+ seq.png). SIM NOTE: the render leaves seq_play=0 so the offscreen
clock isn't engaged (the sim's clock.run reassigns the redraw coroutine) — the
page still shows the generated pattern. Suite: SEQ_EUCLID + base_13_SEQ; dist
rebuilt + byte-verified (source==dist, 8 modules inlined). FOLLOW-UPS (staged,
don't pre-build): per-step pitch (scale) + per-step slice, grid step-editing,
multiple tracks + CC/param-lock lanes, patterns + chaining, more generation
(probability/ratchets/rotation). Gate: doc/dev/spec.md §S18. Save + reload (Lua-only).

Thirty-second change — **S18 bugfix: sequencer was silent (note_one_shot →
note_on, Lua-only)**: DEVICE REPORT — "the sequencer doesn't work, it plays
nothing." Root cause: S18 fired `engine.note_one_shot`, which the S8 log itself
flags "available but unused" — the one-shot voice path was NEVER tested, and its
gate (`Trig.kr(Impulse.kr(0), sustain)`) produced no sound on device. Secondary:
it triggered WHOLE-buffer slices `(slice+0.5)/8`, silent for a short take (the
pads' known whole-buffer-slice limitation). FIX (lib/mseq.lua, no engine change):
fire a **MONO voice via the TESTED `note_on`/`note_off`** path (what PADS use) at
a **window-relative** position `pos = lo + (seq_slice+0.5)/pad_n · span` (via
`ctx.window_bounds`), so it always lands on the recorded take. note_off releases
the previous voice before note_on (no leak — the engine's noteOn doesn't self-
steal a reused id); rests release; `M.stop` + cleanup release the last voice.
Voice id 2500 (clear of screen 0-8 / MIDI 1000+ / grid 2000+). SEQ page/params/
clock unchanged; renders byte-identical, dist rebuilt + verified. LESSON: don't
build on an engine command that's never been ear-confirmed — note_one_shot
looked right but was dead. DIAGNOSTIC recorded in §S18 (playhead moving ⇒ clock
OK ⇒ audio-path bug; not moving ⇒ clock). Save + reload (Lua-only).

Thirty-third change — **S18 grid support: page-aware SEQ view (Lua-only)**:
DEVICE FEEDBACK — "no mini grid support, I can't see the sequence on the grid
like snu." Made mangler's grid **page-aware** (it was a fixed page-independent
surface): `is_seq_page()` in lib/mgrid.lua → while the SEQ screen page is
active the grid becomes the sequencer, otherwise it's the normal mangler
layout (like snu, whose grid follows the page). Layout: rows 1-2 = the 16
steps (tap toggles via new `Mseq.toggle_step`; playhead brightest, active mid,
rest dim, beyond-length dark), row 7 = slice select, row 8 = play/clear
(`Mseq.clear`). Euclid is the GENERATOR, grid taps edit steps on top; with
seq_euclid=0 you can hand-draw a pattern (body_SEQ now counts ACTIVE steps, not
just hits, so a grid-built pattern shows; empty invite → "TURN E2 - OR TAP
GRID"). Works with midigrid launchpads (the user's "mini grid") the same as the
rest of mangler's grid. NO engine change; renders byte-identical (grid is
stubbed in the uisim, so the grid code is UNTESTED here — device gate). dist
rebuilt + verified. Save + reload (Lua-only). AUDIO CLARITY (the other half of
the report — "don't know what it does to the audio"): v1 retriggers ONE slice
(seq_slice) of the take as a MONO note in the Euclidean rhythm, OVER the drone —
so to hear it distinctly, drop the drone (STRETCH mode OFF / mix) or shorten
voice_rel (PADS E3); per-step pitch/slice (melodic sequencing) is the follow-up.

Thirty-fourth change — **S19 scenes + scene morphing + safe snapshot (Lua-only,
fingerprint STAYS 58/59, renders verified, 177-assertion functional harness
passing, untested on device)**: the "remember this / go back to that" layer, in
NEW module **lib/mscenes.lua** (9th lib; amalgamate assert 8→9). Full design +
gate: doc/dev/spec.md §S19. Data model: `M.slots[1..8]` = flat `{id=value}` maps
captured from the live params (+ `M.safe`, one more). NO audio — control state
only, so 8 slots ≈ 350 numbers. `ctx.scene` = the module, `ctx.scenes` = the
slots table (mutated in place, NEVER reassigned — the ref would go stale);
`ctx.scene_capture/_recall/_clear/_morph` + `ctx.safe_snapshot_capture/_restore`
sit beside `fx_dry`. THREE CURATED LISTS (the design; heavily commented in the
module): SCENE_RECALL_IDS = three ORDERED blocks TIMBRE→SPACE→SWITCH, walked in
order so **`mode` lands LAST** (it respawns the SC voice — switching it last
means the voice is born with the scene's params, not jumped to them); out =
config/keys, SYSTEM levels, `out_level`, `rec`/`tape_rec`, `stop_all`,
motion/seq transports. SCENE_MORPH_IDS = recall MINUS 7, DERIVED at load (a
filter, not a second literal — can't drift): a morph **never flips a hold
(freeze/pv_freeze/tape_freeze), never re-routes notes (pad_input/tape_reverse),
never writes the buffer (resample/regen)** — so morph(1) ≠ recall(B) BY DESIGN.
SAFE_SNAPSHOT_IDS = recall + `out_level`. **NEVER put a scene_* param in any
list** — `scene_morph_amt`'s action re-fires the morph and would fight the
restore. MORPH: interpolates in the controlspec's OWN warped space (unmap→lerp→
map), so cutoff 200→20000 at 0.5 = 2000 (geometric mean), not 10100 — a raw lerp
sounds wrong on every exp param (`opts.linear` forces raw); numbers lerp+round,
options/binaries flip at ≥0.5; the normalized target doubles as the "already
sent" key so a param identical in A and B NEVER fires; ends force-assert.
**Changing A/B never writes** — only the amt knob does (else touching B at amt=0
jumps the instrument to A). CPU: `scene_morph_amt`'s action only marks dirty;
`Mscenes.tick()` in the EXISTING 15fps clock (right after `Mmotion.tick()` — no
new process) applies ≤1 sweep/frame, capping what a fast CC would otherwise
fire (~40 params × 128 steps) at the engine. MOTION SEAM (one function, no
entanglement): every mscenes write goes through a local `pset()` → `params:set`
+ new `Mmotion.account(id)` (re-baselines from the RESOLVED value), because
mmotion captures by POLLING — without it a recall/sweep looks like forty hands
on forty knobs and punches a lane each. `scene_morph_amt` IS in MOTION_IDS
(appended), so recording a sweep = ONE lane that re-derives the other forty.
SAFE/CHAOS: safe_restore also cancels a queued recall (it would undo the rescue
a beat later); `chaos_throw` is a MOMENTARY param (footswitch/grid) — press =
bounded random throw of 14 params in NORMALIZED space (scan thrown to one SIDE,
never the standstill at norm 0.5), release = safe_restore, auto-marks a safe
state if none, and the release is guarded by `chaos_live` so a stray 0
(params:bang, a pset read) can't restore out of nowhere. math.random lives ONLY
here (never in draw) → seeded renders untouched. PARAMS (grp_scene, **11**): 3
selectors + `scene_morph_amt` + `scene_recall_mode` (NOW/BEAT/BAR — non-NOW
queues ONE clock.sync coroutine, always cancelled on replace/restore/cleanup)
+ **six MOMENTARY binaries** (capture/recall/clear/safe_capture/safe_restore/
chaos_throw). Momentary NOT add_trigger: **triggers can't be MIDI-learned** (the
point is a footswitch) and every action fires on the PRESS edge (v==1) only.
UI: **SCENE = page 14**; E2 slot · **E3 = the morph** · K1+E2/K1+E3 = A/B; K2
RCL, K3 CAP, and the page claims BOTH alt slots for the SAFETY pair (K1+K2 UNDO
/ K1+K3 SAFE) instead of global STOP/DRY — that's the page's job. Keys drive the
momentary params + `held_gesture` (the TAPE REV pattern), so key == footswitch.
Grid is page-aware like SEQ (`is_scene_page()`): row 1 slots (CAP/CLR modifiers
on row 8), rows 3/4 = A/B, row 6 = an 8-step morph bar, row 8 = CAP·CLR·CHAOS·
SAFE·UNDO. PSET hooks are SHARED not replaced (mtape audio + mscenes state via
tab.save → `scenes-<n>.lua`); a pset with no scene file leaves the bank alone
(mtape's precedent). SIM FIX: the uisim's controlspec stub had `unmap` but no
`map` — added (norns has both; the morph needs the round trip). VERIFIED: a
throwaway harness loaded the REAL script under the sim's stubs (sliced from
render_pages.lua) and asserted 177 properties — all pass, incl. the BEAT/BAR
clock path driven by hand. Adding page 14 adds ONE header dot to every page:
re-render proved all 62 prior shots differ at EXACTLY (y4-5, x122-123) and
nowhere else (the wider diffs on `extra` shots are pure animation phase — the
walk is 25 ticks longer). Gallery regenerated (+scene.png, 19); suite 67 shots ×
4 variants; dist rebuilt + byte-verified (source==dist, 9 modules). Save + reload.

S19 REVIEW PASS (same change, pre-gate — 6 refinements, harness now **212**
assertions, 68 shots, dist re-verified; every new regression test was checked to
FAIL when its fix is reverted). Two were real bugs:
(1) **A PSET LOAD silently re-derived the morph over the values it had just
restored** (proven by probe: load → cutoff 5000 → one frame later → 5270).
`params:read()` re-sets `scene_morph_amt` → `touch()` → dirty, and `action_read`
runs AFTER the values, so the next tick morphed on top of the pset — discarding
anything hand-tweaked after the last morph move. INVISIBLE without drift, which
is why it would have shipped. FIX: `dirty = false` FIRST in `M.pset_read` (before
the file-exists early return). The pset is authoritative; the morph re-engages on
the next knob move.
(2) **The page-aware grid loses release edges — PRE-EXISTING since S18, live on
`tape_reverse`.** `grid_key` dispatched on the CURRENT page, so changing page
mid-hold handed the release to a layout that ignores it and LATCHED the param:
hold grid (3,2) → E1 to SEQ → let go → **the tape plays backwards forever**; a
held note pad → SEQ/SCENE → **stuck voice**; and S19 would have added a latched
CHAOS with no way back. FIX (generic, fixes all three): `key_surface[k]` records
the surface on the PRESS edge and routes the release back to it — a pad's release
belongs to the surface that took its press. Made the SCENE-modifier page-change
hack dead code (removed).
The other four: `tape_reverse` OUT of every list (momentary — its resting value is
0, so a captured 1 is a transient that recall would latch; `tape_rate` is bipolar,
so "backwards" stores as a negative rate — nothing lost); `voices` INTO
MORPH_EXCLUDE (lerping the poly cap crosses integers and each crossing re-caps the
allocator → STEALS held pad notes mid-sweep; structure, not texture); `EDGE_PAIRS`
in `apply()` — `pos_start`/`pos_end` + `loop_start`/`loop_end` now move the
WIDENING edge FIRST so softcut can never render a region that is neither the old
nor the new one (the `hi-lo<0.1` floor would turn a crossed pair into a 100ms loop
→ head jump); and the **"RCL B TO LAND"** cue (`M.engaged` + `M.unlanded(slot)` +
`MORPH_SKIPPED_IDS`) so `morph(1) ≠ recall(B)` is visible, in the STATUS row —
NOT beside the bar, where the amt=1 handle (x110) would collide with it.
DELIBERATELY NOT CHANGED (predictability over cleverness): the morph stays
fixed-rate 15fps (adaptive would make the feel vary with load; and the engine has
no Lag on these args, so a sweep zippers exactly as much as a hand on E2 does —
if that ever becomes the complaint, `Lag.kr` engine-side is the real lever), and
UNDO still does NOT stop the modulators (a running MOTION lane keeps driving its
param straight after a restore — documented in the §S19 gate, not "fixed" by
silently stopping someone's loop).

Thirty-fifth change — **S20 pad slices follow the take (Lua-only, fingerprint
STAYS 58/59, renders verified, untested on device)**: asked "what is PADS doing
anymore?" — answer: playing SILENCE, mostly. Full detail + gate: doc/dev/spec.md §S20.
THE BUG: `pad_pos(i)` was `(i+0.5)/8` = an eighth of the **60s BUFFER**, but the
normal workflow (REC K2, phrase, K2) snaps the window to the take, so a 4s phrase
is ~7% of the buffer → the 8 pads fired at 3.75s/11.25s/…/56.25s → **pad 1 caught
the take's last 6%, pads 2-8 played silence**. S18 hit EXACTLY this on device and
fixed it **only inside mseq** ("the pads' known whole-buffer-slice limitation" —
the log named the bug and left it), so post-S18 the sequencer played your take
while the pads, same slice number, played empty buffer: TWO meanings of "slice n".
FIX: ONE law in `ctx.pad_pos(i)` = `lo + (i+0.5)/pad_n * span` over the window;
the PADS audition, route_note/pad_trigger AND mseq.fire() all resolve through it,
so pad 3 == seq slice 3 **by construction** (mseq's local copy deleted — the
divergence can't return). A full-buffer window reduces to the old even-eighths
split, so nothing is lost. PAGE: body_PADS drew the whole buffer with 8 even
dividers — honest about the old pads, but it made S12's "a pad is an eighth of
what you recorded" a LIE and drew a short take as an 8px blip with 7 dividers over
silence. The strip is now **the window zoomed to full width** (wave[] is binned
over the buffer → index it through the window), playhead in window space, drawn
only while inside the take. CONSEQUENCE: slices are now RELATIVE to the window —
re-record, nudge WINDOW, or recall a scene (pos_start/pos_end are in
SCENE_RECALL_IDS) and every pad moves with the take. Intended; per-pad absolute
positions stay deferred (S12). NB the zoom is bounded by the display model (a 4s
take = ~8 of the 128 wave bins → blocky, same as the WINDOW loupe). VERIFIED: the
harness (220 assertions) drives the REAL key path (PADS K2 x3 → cursor 3, K1+K2 →
audition) and the REAL Mseq.step(), capturing what each asks the ENGINE for —
pad fires inside the take at its eighth's centre; pad 3 and seq slice 3 fire the
IDENTICAL position + type; slices track a moving window; a full-buffer window
reproduces the classic split. Reverting pad_pos fails 3 of them (pad 3 → 0.4375 =
26s, take ends 4s). Renders: exactly base_11_PADS + _LIVE changed (all 8 pads now
sit on material); pads.png regenerated; dist rebuilt + byte-verified (68 shots).
LESSON: when a device bugfix names a limitation in ANOTHER module ("the pads'
known whole-buffer-slice limitation"), that's not a note — it's an unfixed bug
with a witness.

Thirty-sixth change — **S19 fix: the SCENE page could not prove it worked
(Lua-only, fingerprint STAYS 58/59)**: DEVICE REPORT — "SCENE page is completely
broken, keys do nothing, no sound". **The keys were firing the whole time.**
Checked against the REAL norns source (`lua/core/params/binary.lua`, fetched):
`Binary:set` equality-guards (`if self.value ~= v`), but every SCENE key hands
its release to `held_gesture`, which returns the param to 0 — so each press is a
fresh 0→1 edge and `bang()` runs. The bug was that the page said NOTHING: capture
moved ONE 13px box (I set `captured_at` and never drew it); recall of the slot you
just captured re-applies the sound you are ALREADY making, so it is **inaudible by
definition**; recall of an EMPTY slot was a silent no-op. That combination is
indistinguishable from dead keys. **A performance page that can't prove it worked
is broken, whatever the code does** — the report was right and the diagnosis
("works, user error") would have been wrong.
FIX, one mechanism for two audiences: `say(msg, detail, slot)` in mscenes sets a
~1.2s on-screen chip AND prints the full story to maiden (the codebase already
leans on bring-up prints; now you can always tell whether a key fired by looking).
Every action reports: SAVED n / RECALL n / **RECALL n - SAME** / SLOT n EMPTY /
QUEUED n / CLEARED n / SAFE MARKED / NO SAFE STATE / UNDO / **UNDO - SAME** /
CHAOS. The **`- SAME` variants are the whole point**: `apply()` now returns
(set, MOVED) by comparing each param before/after (`set_moved`), so the page can
say the recall LANDED and nothing moved — which is exactly why no sound changed.
The touched slot flashes with the message (`msg_slot`), so the news has a place as
well as words. The message line outranks the morph cue (a fresh action is the more
urgent news). Empty-bank invitation now TEACHES the workflow instead of stalling
at one scene: 0 filled → "EMPTY - K3 CAP"; **1 filled → "CHANGE SOUND - CAP SLOT
n"** (names the next EMPTY slot — one scene can't prove itself, you need a second
sound to come back from, and this is the step everybody stalls on); 2+ but no
endpoints → "MORPH: K1+E2 = A - K1+E3 = B" (says HOW, not just "pick"). SCREEN
GOTCHA hit here: the first cut of the hint was 136px on a 128px screen and clipped
at BOTH ends — **measure with `text_w` before adding words; 124px is the centered
limit** (`lua -e` + dofile lib/mfont.lua measures it in seconds). Suite: +SCENE_ONE
(the teaching state), +SCENE_SAVED (the chip + flashed slot), +SCENE_SAME (the
recall that explains silence) = 71 shots; only SCENE shots moved (the added
run_ticks shift their message/blink phase); scene.png unchanged; dist rebuilt +
byte-verified; harness still 220. Save + reload.

Thirty-seventh change — **S21: delete a take + load a sample, and MIX stops
lying (ENGINE + Lua, fingerprint 59 → 61, UNTESTED — no sclang here)**: DEVICE
REPORT — "sometimes some different tempo version of the sample sounds then cut,
I think is the tape" + "there is no real way to delete a recording or use some
other sample source". Both real; full detail doc/dev/spec.md §S21.
(a) **THE MYSTERY SOUND WAS THE TAPE, AND MIX WAS HIDING IT.** init_tape sets
`sc.play(v,1)` + `sc.loop(v,1)` ONCE and never clears them, so the softcut deck
is ALWAYS looping — and at the default `mix` 0.5 the plateau law puts it at FULL
level. Anything that ever landed in that buffer (grid (1,2) is `tape_rec`, easy
to hit while exploring; a PSET load also restores tape-N.wav) loops the take back
once every 60s and then falls silent for the rest of the loop = "sometimes ...
sounds then cut". It records the RAW INPUT on its own 60s cycle, not aligned to
the drone's tight window — and at any tape_rate ≠ 1 it is literally a different
tempo. **The MIX page could not show them this**: the TAPE lane drew a STATIC
SYNTHETIC waveform (`TAPE_PREVIEW`, "so the lane always reads as material")
whose height rode the FADER — it claimed the tape had audio whether it did or
not, and ignored stop_all entirely. That breaks this file's own headline rule
(brightness encodes audibility) on the one page whose job is telling you which
deck you hear; the 8th change's MIX truth pass had it right and the Toy redesign
(12th) replaced it with decoration. FIX: both lanes now scale by their deck's
REAL gain (the same law Mtape.update_mix sends: trim x plateau x master x STOP),
the TAPE lane draws the REAL `twave`, and the tape HEAD is drawn whenever the
deck holds audio — bright when audible, dim when thrown away, so a deck you
forgot you armed can never hide again. TAPE_PREVIEW deleted (if a lane can't
tell the truth it shouldn't draw).
(b) **ENGINE +2 commands → 61**: `clear` ("" format — verified against norns
engine.lua: `#fmt`=0 means a genuine no-arg command) zeroes bufL/bufR; `read_file`
("s") loads any wav/aiff. BOTH act on the SAME bufL/bufR the synths already hold
— `Buffer:zero` and the INSTANCE `Buffer:readChannel` (verified in SC's
Buffer.sc: reads into an EXISTING buffer, does not allocate) — so no bufnum ever
changes, nothing respawns, nothing desyncs. Mono files feed both sides from ch 0
via `(nch-1).min(1)`. All core SC, no plugin deps, cannot brick. CAVEAT:
/b_readChannel does NOT sample-rate convert and norns runs at 48k, so a 44.1k
file plays ~9% fast (a varispeed, not a bug).
(c) **Lua**: `ctx.clear_recording` (REC **K1+K3 = CLR**, mirroring TAPE's CLR —
REC gives up the global DRY for it, like TAPE does) + `ctx.load_sample`
(`params:add_file` → norns fileselect; the path rides the PSET so a session
reloads its sample). grp_rec 7 → 9. A loaded sample lands in the SAME buffer a
take does — there is no "loaded sample" mode, window/drone/pads/seq just work on
it — and the window SNAPS to the file's length.
(d) **THE WAVEFORM PROBLEM**: lua cannot read an SC buffer, so a loaded sample
would be INVISIBLE — REC/WINDOW/PADS sitting on "EMPTY - K2 REC" over audible
audio. `Mpages.load_wave(path, secs)` reads the peaks out of the FILE itself: a
RIFF chunk walk (handles LIST/metadata chunks before `data`), 16-bit PCM only
(else nil → the caller leaves the display alone rather than draw a lie), 128 bins
peaked with a STRIDE so the work is bounded whatever the length. TESTED here with
generated wavs: 4s stereo / 2s mono / a LIST-chunk file / a missing file / an
11MB 60s file — exact amplitudes (0.90, 0.50), correct bin counts, zeros past the
sample, 17-30ms scans. **A first cut sampled 8x64 frames per bin and lost a 40ms
drum hit ENTIRELY** — sparse sampling looks fine on continuous material and eats
transients, the exact wrong failure for a sampler; striding the whole bin catches
it (bin 6 = 0.92) and is FASTER on big files.
Renders: only the 5 MIX shots moved (mix.png regenerated); 71 shots; harness 220;
dist byte-verified. **DEPLOY: this is an ENGINE change — rsync, SYSTEM > RESTART,
confirm `count: 61`**, then run the §S21 gate.

Thirty-eighth change — **S19c scenes: one selector, not three (Lua-only,
fingerprint STAYS 61)**: "the scenes are hard to use" — the THIRD report. Twice I
answered it as feedback (§S19b); the third time it was the MODEL. Full detail
doc/dev/spec.md §S19c. THE DIAGNOSIS: capturing a scene ALREADY names the slots you
care about, and the morph made you say it twice more — as `morph A`/`morph B`, on
the ALT LAYER where they're invisible until you hold K1. Six steps before you
heard anything, two hidden, and a bank that did NOTHING until two slots were
filled. THE FIX IS A DELETION: `scene_slot` is the ONE selector with three jobs —
K2 recalls it, K3 captures into it, **E3 morphs TOWARD it from wherever you are**.
The near end (`morph_from`) is snapshotted implicitly on the rising edge out of 0;
sweeping home to 0 lands EXACTLY where you started and drops it, as does
`invalidate` (any recall/capture/restore/throw), so the next sweep departs from
wherever you are by then. scene_morph_a/b DELETED (grp_scene 11 → 9); the freed
alt encoder took `scene_recall_mode` (PARAMS-only before). WHAT IT BUYS: still
does the old A→B (recall A, sweep toward B — FEWER steps), plus the thing the old
model couldn't — **ONE captured scene is immediately musical** (capture, mangle,
slide back, stop anywhere between), which is why the "CAP A 2ND SLOT" teaching
hint is gone: the situation it taught around no longer exists. THE TRADE (stated,
not hidden): the morph is now RELATIVE, so a motion-recorded sweep replays from
wherever the instrument IS at replay time, not from a fixed A. Inherent to "from
here", musically reasonable (a sweep is a move, not a coordinate), and the price
of deleting two selectors. UI: the bar reads `LIVE ——●—— n`; at amt=1 an unlanded
scene says `K2 TO LAND THE REST`. GRID: row 1 taps RECALL (the scene-launcher
gesture), so row 1 CAN'T double as the morph target — you'd already be there and
the sweep would have nowhere to go — hence **row 3 = AIM** (point without
jumping) and row 5 = the 8-step morph bar. Harness 229 (new: aiming doesn't jump ·
amt 1 lands · amt 0 returns home exactly · warped midpoint measured from the live
sound · re-aiming mid-sweep re-targets · ONE scene is musical · the endpoint
params are provably gone). Only SCENE renders moved; scene.png + README manual
entry regenerated; dist byte-verified. Save + reload (Lua-only — but the S21
engine still needs its RESTART for count 61).

Thirty-ninth change — **NU-1: the redesign lands its spine (Lua-only,
fingerprint STAYS 61, renders verified, untested on device)**: first stage of
**doc/dev/redesign.md** (the S-4-inspired redesign; decisions locked with the user
across the proto shot-gallery rounds — belt tape, SPACE name kept, measurement
rails, dynamic motion lanes). PAGES 14 → **9 stations** (TAKE VOICE TAPE
FILTER SPACE MIX PADS MOTION SCENE; merged REC+WINDOW→TAKE, STRETCH+GRAIN→
VOICE, DELAY+REVERB→SPACE, MIX+LEVEL→MIX, PADS+SEQ→PADS). **THE PUNCH LAW**
replaces the act-only KEYS table: press = engage NOW, release <5 frames =
latch, ≥5 = punch (release disengages), press-when-latched = off. Defs:
`{label,act}` tap-cycles (fire on press) or `{label,pon,poff,lit}` punchables
— pk() wraps binary params, throw() wraps store/restore gestures (OPEN / INF
/ BLOOM / ENG / TAPE all round-trip: tap latches, tap again restores the
prior values). **K1+K2 = STOP and K1+K3 = DRY(tap) / ERASE(hold) are GLOBAL,
zero page claims**; the erase fires AT the 15-frame arc threshold from the
redraw clock (tick_keys), release in frames 5–14 = the abort zone; per-page
`erase` entries wipe that page's material (take / tape loop / pattern / lane
/ slot). key_state[] resolves the def at PRESS and routes the release back to
it — the S19 grid lesson applied to the keys. **Banking DELETED**
(REVERB_BANKS/GRAIN_BANKS/cyclers gone; macros + PARAMS menu is the deep
layer). ENC_MAP = 4 macros/page, with "@win_move"/"@loop_move" compound
targets (move_pair: width-preserving, fine_delta-scaled). **VOICE face
encoders are mode-contextual** (VOICE_FACE: GRAIN→size/density,
WARP→win/rand, else speed/pitch; alt = speed/pitch always). **K1+E1 = scene
morph from anywhere** (the family jump retired). held_gesture/gesture_release
retired (SCENE keys pulse their momentary params). CHROME (mpages): header =
title (chip inverts on STOP) + **◇ purity mark** (purity() — lit only when
output==take verbatim; conservative, never lies pure) + write flags R/T/M
(the ONLY fast blink) + ▸ seq-run + FZ/TF + **path dots grouped 3·2·1·3**;
footer = four quiet words `K2 K3 | E2· E3·` — latched = inverted chip, values
only while turning (1.2s swell) EXCEPT selectors (seq_slice/motion_lane/
scene_slot read at rest), shift bar while K1 held, DRY→ERASE word + arc.
seq_slice's action mirrors ctx.pad_cursor (ONE selection, until the NU-3
`slice` merge). Old bodies draw temporarily under the new chrome (TAKE→
body_REC, VOICE→body_STRETCH, SPACE→body_REVERB; LEVEL/WINDOW/GRAIN/DELAY/
SEQ bodies orphaned until NU-2 harvests them). Suite re-pointed at the nine
names (+TAKE_PURE, TAKE_ERASE_ARC, FILTER_OPEN/_SHIFT shots; 58 shots × 4
variants); dist rebuilt + byte-verified. GOTCHA: mgrid's is_seq_page()
matches "SEQ", which no longer exists — the grid's sequencer view is dormant
until NU-4 re-homes it (all other grid behavior untouched). Lua-only: save +
reload. (The S21 engine RESTART + count-61 device gate is still pending,
unchanged by this.)

Fortieth change — **NU-2: the nine dominant objects (Lua-only, fingerprint
STAYS 61, renders verified, untested on device)**: every page body replaced
with its doc/dev/redesign.md §6 object, bound to REAL state; mpages shrank 1640 →
~1440 lines (draw_strip, the reels, the bouncing ball, the GR_* grain pool,
LEVEL faders and all five orphaned bodies deleted). **TAKE** = the material
strip (bright in-window / dim out / dotted unwritten; write head + hot
afterglow + armed frame blink + BIG elapsed seconds + IN meter with the
−12..−3dB ready bracket while rec; window brackets with feet; danger hatch
over the material while the K1+K3 erase arc runs; RSMP/REGN chips). **VOICE**
= mode rail (active word inverted, OFF dims all) over the S2 textures
(unbroken wave / grains / warp ghost / spectral columns) + window bar +
playhead. **TAPE** = the BELT: real twave riding the top run indexed through
the LOOP, turnaround arcs, circulation arrow (flips with direction), comet
trail + head (position within loop from tape_phase), punch-in glow behind
the head while tape_rec, rate INSIDE the loop, loop seconds top-right.
**FILTER** = the real biquad curve kept, + labeled 100/1K/10K dotted rails,
0dB dots, drive grit flecking the curve. **SPACE** = the impulse scape:
onset spike, echo taps at delay_time spacing decaying by fb (height rides
delay_mix), the reverb tail as a filled slope (tau from rev_decay t60 /6.9,
49px/s), 1S/2S time rails + labels, hatched wash margin when the tail
reaches the edge, shimmer motes; dormant baseline + stub when both mixes ~0.
**MIX** = the console: IN meter + peak pip → ENG lane (real wave × the real
gain law) + playhead → crossfade rail/tick (tick stays put in STOP) → TAPE
lane (real twave × real gain) + always-running head → OUT VU + pip.
**PADS** = cause above rhythm below: the window-zoomed take + 8 dividers +
playhead, 8 numbered slice cells (cursor bracket / sounding fill / seq-fire
pulse), the 16-step euclid row (playhead inverts, beyond-len dark) —
SLICE·n reads at rest. **MOTION** = dynamic lanes as STEP CURVES (hold value
between events), full footer-word names, quarter rails, ONE playhead
crossing every lane with a live-value dot per lane, armed frame blink +
grow-right write head. **SCENE** = the ◄ safe cell (filled when a safe state
exists, dotted when not) + 8 slots (dotted empties, pending blink, msg
flash, cursor brackets) + the morph rail (origin dot, traveled segment,
handle; LIVE/target brightness by side) — say() chips + K2-TO-LAND cue kept.
SCENARIO fix in the suite: the TAKE_REC 1-frame re-arm snaps the window to
its blip (the rec-stop law) — the choreography now restores the take window
after, so downstream shots don't show a sliver. GOTCHA hit: mpages had no
`exp` local (body_SPACE) — add math locals when porting. 58 shots × 4
variants; dist rebuilt + byte-verified. Save + reload.

Forty-first change — **NU-3: behavior (Lua-only, fingerprint STAYS 61,
renders verified, untested on device)**: the redesign's trust mechanics.
**PEEK**: SCENE K2 under the punch law — press starts a ~3-frame ramp of
`scene_morph_amt` toward 1 (driven through the PARAM from tick_keys, so the
morph engine, motion capture and MIDI all stay true), release-as-punch ramps
it home (landing exactly, S19c), release-as-tap = COMMIT (pulse scene_recall,
then amt→0 which is a no-op because recall invalidated morph_from — verified
against mscenes' rising-edge law). The key engine grew an optional `def.tap`
hook (tap-release runs it INSTEAD of latching; also fires when pon declined
to engage — how RCL on an empty slot still reports EMPTY). **THE ◄ CELL =
slot 0**: scene_slot is now 0..8; mscenes branches on `is_back` BEFORE
slot_idx clamps (capture→safe_capture · recall→safe_restore · clear→forget ·
morph→refused) — so grid/MIDI recall of ◄ works through the same params.
**AUTO-SAFE**: every commit recall (immediate AND the queued fire) and every
chaos press parks the pre-state in ◄ via the new quiet `M.auto_safe()` — an
undo that never needs arming; manual SAFE (capture into ◄) still exists.
fmt_value: scene_slot 0 reads `<` (footer `SLOT·<`); body_SCENE brackets the
◄ cell and swaps the rail for "K2 = THE WAY BACK" when it's selected.
**SLICE**: single-source confirmed — ctx.pad_cursor's only writer is the
seq_slice action (param id deliberately KEPT as `seq_slice`: ids are never
renamed, the merge is behavioral). **PARAMS menu mirrors the stations**:
group labels renamed (take - record/window · voice - grain/clouds/stretch ·
space - delay/reverb · pads - voices/sequencer; mix/tape/filter/keys/motion/
scenes as-is) — ids untouched, PSETs/PMAPs unaffected. Suite: +SCENE_BACK +
SCENE_PEEK (60 shots × 4 variants); dist byte-verified. GOTCHA for later:
mscenes' old say() texts referenced K1+K2 UNDO / K1+K3 SAFE — the two safety
strings were reworded to the ◄ vocabulary; if any other user-facing string
still names the OLD key map, fix it on sight. Save + reload.

Forty-second change — **NU-4: the grid spine + polish + docs (Lua-only,
fingerprint STAYS 61, renders + dist verified; GRID CODE IS UNTESTED — the
sim stubs the grid, so NU-4's device gate is the real test)**: lib/mgrid.lua
rewritten to the spine (doc/dev/redesign.md §7): **rows 1-2 and 7-8 never change
meaning** — row 1 = the SCENE BANK from any page (tap = recall · **hold =
PEEK**, the same punch law as the key, via per-slot press frames +
ctx.peek_on/peek_back; CAP/CLR modifiers still capture/clear), row 2 = the
STATE STRIP (rec · tape rec · tape rev(hold) · pv frz · tape frz · seq run ·
DRY · STOP — writes blink fast like the header flags, STOP steady), rows 7-8
= ONE piano octave (was two; octave −/+ at the row-7 corners; ids 2000+
unchanged). **Rows 3-6 = the workspace**, following the page: main = window
span (row 3, with rec-head glow) + tape-loop span (row 4) + mode radio x1-5
/ pitch-reset x7 / pitch-quant x8 (row 5); PADS = 16 steps (3-4) + slice
select (5) + run/clear (6); SCENE = AIM (3) + morph bar (5) + CAP·CLR·
CHAOS(hold)·◄ (6). key_surface press-routing kept for the workspace rows
(rows 1-2/7-8 are page-independent, so they don't need it). POLISH:
body_SCENE gained the **refusal shake** (an EMPTY-slot action shakes its
cell ±1px for 4 frames — the no-op that explains itself) and the **queued
wedge** (an emptying pie beside the slot row counting to the sync point,
driven by clock.get_beats guarded with pcall — absent in the sim, so renders
stay deterministic). DOCS: README rewritten to the nine-station instrument
(punch law, ◇, ◄, the spine; gallery images renamed take/voice-*/tape/
filter/space/mix/pads/motion/scene + state shots, doc/ui regenerated at 4x);
mangler.lua's header comment updated to the new grammar; doc/dev/redesign.md
status flipped to IMPLEMENTED-pending-device-gate. 60 shots × 4 variants;
dist rebuilt + byte-verified. DEVICE GATE (the one thing left, needs
hardware): rsync, SYSTEM > RESTART (the S21 engine is STILL ungated —
confirm `count: 61`), then walk all nine pages · tap-vs-hold feel at the
5-frame threshold · K1+K3 DRY tap / erase arc + abort zone · SCENE peek,
commit, ◄ undo, chaos release · MOTION capture from real encoders · the
whole grid spine, especially scene-row peek and held-pad page-changes ·
◇ lights on a fresh take and dies on the first mangle.

Forty-third change — **typing keyboard drives PADS (Lua-only, fingerprint
STAYS 61, renders byte-identical, untested on device)**: the USB typing
keyboard was the ONE note driver still wired only to the mono drone — MIDI
(minput) and grid (mgrid.grid_note_key) both route through `ctx.route_note`
on BOTH edges into the polyphonic voices when `pad_input=1`, but the keyboard
did a bare `params:set("pitch", …)` on key-down only. Now it routes through
`route_note` like the other two: A-row/W-row notes play pad `(semi mod 8)` as
held polyphonic voices in pad mode, or retune the drone otherwise (byte-
preserved — route_note's drone branch ignores the release). Voice ids **3000+
st** keep it clear of MIDI (1000+), grid (2000+), seq (2500), screen bank
(0..8). TWO TRAPS, both guarded + mutation-tested (each fix proven to FAIL a
regression when reverted):
(1) **THE OCTAVE TRAP** — the id MUST key on the physical KEY code
(`3000 + st`, octave-independent), NOT the sounding semitone. A prior sketch
used `3000 + semi`; then holding a key, tapping X (octave up) mid-hold, and
releasing computes a DIFFERENT id at release → note_off misses → the voice
sounds forever. This is exactly why the grid keys its voice on the pad
coordinate, not the note (S8/S19 lesson). `kb_held[code]=st` records the
semitone AT PRESS so the release fires the same id.
(2) **THE STRAND TRAP** — the old handler gated everything behind
`norns.menu.status()` + `keys_enable`; harmless when it only set `pitch`, but
once it opens voices, opening the norns menu (or keys_enable going off)
mid-hold would SWALLOW the release → stuck voice. Releases are now honored
UNCONDITIONALLY, and ONLY for keys we actually opened (the `kb_held` guard —
a release can't fire for a note that never started). SPACE (stop_all) and Z/X
(octave) stay strictly key-down. No `pitch` footer-flash in pad mode (`pitch`
doesn't move there — the lit pad cell is the feedback; drone mode still
flashes). `M.cleanup` clears `kb_held` (the voices themselves are released by
the existing `ctx.pads_all_off()` in script `cleanup()` and the `pad_input`→0
action — this table is display/id bookkeeping only). INHERITED, stated not
hidden: 18 keys wrap onto 8 pads (`mod 8`), same as MIDI/grid; per-key
absolute pad mapping is not a goal. VERIFIED: a 23-assertion harness drives
the REAL lib/minput.lua against a faithful slice of the pad path
(route_note/pad_trigger) and asserts what reaches the ENGINE — polyphony,
autorepeat-not-retriggering, both traps, drone path unchanged; and two
mutants (`3000+semi`; release re-gated behind the menu) each fail exactly
their 2 guard assertions. All 44 base render shots byte-identical to HEAD
(input-only, no draw code); dist rebuilt + byte-verified (source==dist, 9
modules). DEVICE GATE: plug a USB keyboard, `pad_input=1`, confirm keys play
polyphonic slices + release cleanly, and specifically hold a key → tap X →
release → NO stuck voice. Save + reload (Lua-only — the S21 engine RESTART
for count 61 is still separately pending).

Forty-fourth change — **S22 Phase A: the LIVE take rides the PSET (ENGINE +2 →
fingerprint 61 → 63, Lua PSET wiring, UNTESTED on device — no sclang here)**:
answered *"is there a way to save/load the live take?"* — before this, a PSET
restored everything EXCEPT the engine's record buffer (`bufL`/`bufR`, what REC
captures), so a recorded phrase died on reload; only the tape deck's audio, the
scenes, the params, and a loaded sample's PATH survived. Full design +
staging: doc/dev/spec.md §S22 (Phase B = a browsable stereo export, still PLANNED).
ENGINE, **+2 commands** — the direct inverse of S21's `read_file`/`clear`:
`write_take` ("s", a path STEM) → `bufL.write(stem++"_L.wav","wav","int16")` +
`bufR.write(…_R.wav…)`; `read_take` ("s", same stem) → `readChannel` each mono
file back into the SAME `bufL`/`bufR` (existing-buffer read, no bufnum change,
nothing respawns). `Buffer:write` is an async `/b_write` (a direct buffer dump,
NOT realtime playback), bounded, all core UGens — cannot brick. **16-bit PCM wav
specifically** so `Mpages.load_wave` can repaint the restored take. WHY A PAIR,
not one stereo file: `bufL`/`bufR` are two MONO buffers and scsynth has no cheap
non-realtime interleave — so the snapshot sidesteps it entirely (that's Phase
B's problem, kept decoupled so the simple half ships alone). LUA: three helpers
beside the S21 `clear_recording`/`load_sample` (`ctx.take_pset_write/read/
delete`), folded into the SHARED `action_write/read/delete` hook alongside
mtape + mscenes (never replaced). **Write is GATED on `ctx.wave_any`** (the
existing has-a-take signal that also draws "EMPTY - K2 REC") so an empty pset
never leaves a multi-MB silence file and a fresh pset never resurrects one;
**read is gated on `file_exists(stem_L)`** (a pre-S22 pset → leave the buffer
alone, like mtape with no wav) and repaints via `Mpages.load_wave` — WITHOUT
snapping the window (params:read already restored the saved pos_start/pos_end;
this is a session snapshot, not a fresh file like load_sample). Both guard
`if engine.write_take`/`read_take` → clean no-op against an old engine. VERIFIED:
a 12-assertion harness drives the REAL `params.action_*` closures under the sim
stubs with a real generated 16-bit wav (wave_any set through the REAL
load_sample path) — asserts the write-gate (empty→nothing, take→write_take with
the right stem), old-engine no-op, the CLR round-trip, read-absent leaves the
buffer alone, read-present fires read_take + repaint, delete removes BOTH halves.
Two mutants (drop the wave_any gate; delete only `_L`) each fail exactly their
guard assertions. Renders byte-identical to HEAD (no params/draw touched); dist
rebuilt + byte-verified (source==dist). **DEPLOY: ENGINE change — rsync, SYSTEM >
RESTART, confirm `count: 63`** (this SUBSUMES the pending S21 restart — 63 covers
S21's 61 too). §S22 Phase A gate: record a take → PSET SAVE → CLR (buffer empty,
page says EMPTY) → PSET LOAD → the take is back, audible, drawn; confirm
`take-N_L/_R.wav` exist non-truncated (async `/b_write` — a save-then-quit is the
risk); an empty take writes NO file; a pre-S22 pset doesn't resurrect a buffer.

Forty-fifth change — **UI refinements from play-testing (Lua-only, DEVICE-
CONFIRMED running 2026-07-16; committed as d87738a)**: six fixes on the NU
redesign, all lib/mpages.lua + lib/mgrid.lua. (a) **TAPE reels restored** — the
NU-2 "belt" (a moving line + return run) reverted to the physical **spinning
reels** from 94db129 (two reels, hub + 3 spokes, `reel_angle` accumulator driven
by `tape_rate × tape_reverse` — reverse spins backward, stopped stands still),
keeping the loop track + head + loop-seconds. (b) **Selected PADS slice cell →
square**: the cursor cell was the same 12×10 rectangle as the rest (just
brighter); now a 14×14 square standing 1px proud on every side. (c) **Uniform
page dots restored** — NU-1's grouped 3·2·1·3 dots reverted to the pre-redesign
uniform ones (first x=81, pitch `min(5, floor(45/(#PAGES-1)))`, current page a
rounded 4×4 block with corners punched to 0). (d) **Full-word footer labels** — a
new `FULL` table; the footer shows the WHOLE word at rest (START/END/CUTOFF/
REVERB/MONITOR…) and drops to the SHORT abbreviation + value only while
`is_turning`; a `keys_right` collision guard falls back to SHORT if a full word
would cross the key words. (e) **MOTION scroll** — VIS 3→4 with a scroll window
following `motion_lane` + a right-edge scrollbar, so all recorded lanes are
reachable (was a dead "+N" hint). (f) **Grid sequencer brightness** — SEQ step
levels pushed apart (rest 3, on 9, playhead 15) at values unique on the grid.
Only pads.png changed in the gallery; dist byte-verified.

Forty-sixth change — **Launchpad Mini MK3 native colour driver + semantic colour
language (Lua-only, lib/mgrid.lua + lib/minput.lua, DEVICE-CONFIRMED running;
driver committed 6ec63f1, colour language in the working tree)**: midigrid
emulates a MONOCHROME grid (brightness → one hue), so a launchpad showed every
state as shades of yellow. This drives a **Mini MK3 DIRECTLY in Programmer mode
with real RGB**, bypassing midigrid, while pad presses still flow through
`grid_key`. Architecture: a `gg`-shaped shim (led/all/refresh/key) so ALL
existing grid draw code works unchanged; **device-level** MIDI binding
(`midi.devices[id].event`, like midigrid — separate from minput's vport-level, so
`is_grid_vport` (extended to `have_launchpad`) filters pad-notes out of chromatic
input); detection prefers the MIDI/surface port over DAW; **RGB LED SysEx**
(`F0 00 20 29 02 0D 03` + `03 note R G B`, verified against Novation's
Programmer's Reference); enters Programmer mode on connect, returns to Live on
cleanup; every device call `pcall`-guarded → falls back to midigrid/native, can't
brick. **Colour language** (chosen with the user): `gg:led(x,y,z,hue)` takes an
optional semantic hue name — red=recording (**STOP pulses red**), green=playing,
blue=available/empty, white=playhead/selection, yellow=mode/queued, orange=slice,
cyan=frozen, purple=destructive(clear/chaos)/reverse, teal=active region;
brightness scales the hue (so blinks/pulses read) and the monome/midigrid path
ignores the 4th arg. Verified with a 27-assertion offscreen harness (detection,
Programmer mode, note↔xy orientation, RGB framing, brightness scaling, the real
draw code on all 3 workspaces, input parse, Live restore). LP facts: note =
10·row+col (bottom-left 11, top-right 88); two USB ports — use the **MIDI/2nd**,
not DAW. Tunable palette: `LP_HUE` in lib/mgrid.lua. GOTCHA: the sim stubs the
grid, so ALL grid code (this driver, the colour language, and the review batch's
grid fixes) is device-only — the offscreen harness is the only pre-device check.

Forty-seventh change — **xhigh code-review batch: 14 Lua fixes + #14 ENGINE
bounded write_take (DEVICE-CONFIRMED running 2026-07-16)**: a workflow-backed
review (Torso-S4 · Elektron audio-engineer lens) surfaced 15 verified defects;
all addressed. **Destructive safety** (the cardinal rule): (#1) releasing K1
ABORTS a pending K1+K3 erase — can't misfire after an abort or retarget another
station (you can't navigate while K1 is held; K1+E1 is the morph); (#2) scene
CAP/CLR modifiers clear on page-change AND only fire on the SCENE page — no silent
bank-tap overwrites; (#3) an empty-buffer PSET save DELETES the stale take-N pair
so a cleared session can't resurrect old audio. **Regressions:** (#4) the slice
voice is back as a real MIDI-mappable **`pad_voice`** option (GRAIN/SLICE) feeding
every `note_on` — the NU redesign deleted the only writer of the per-pad type
table, so `mangler_voice_slice` was unreachable and every slice played granular;
surfaced on PADS grid row 6 + screen header + PARAMS (grp_voice 4→5); (#5)
`load_wave` now parses **16/24/32-bit int + 32-bit float** WAV (+ extensible-as-
int), so a 24-bit drop-in draws + windows correctly, and `load_sample` sets
`wave_any` unconditionally so audible audio never shows EMPTY. **Scene/morph
fidelity:** (#6) `mode` out of the morph set (no voice-respawn click mid-sweep);
(#7) `M.safe` cleared on pset load (no cross-session ◄ bleed); (#9) a queued
BEAT/BAR recall cancelled BEFORE the pset early-return; (#10) `tape_reverse` back
in scenes (recall-only, morph-excluded) — the punch law LATCHES it now, so the old
"stored as a negative rate" comment was wrong (direction lives only in
`tape_reverse`); (#11) per-pad grid scene-peek ownership (a two-finger peek can't
recall the wrong slot). **Control surface:** (#8) `enc_param` explicit alt no-op —
`alt and m[2] or m[1]` fell through to the base param when the alt slot was nil
(MOTION/SCENE), so K1+E2/E3 could wipe the wrong MOTION lane; (#12) MIX ENG/TAPE
are MUTUALLY-EXCLUSIVE throws of `mix` (engaging one restores + un-latches the
other first, so the crossfader restores true center and both pills can't light).
**Robustness:** (#13) `load_wave` clamps to the 60s buffer (>60s no longer drawn
stretched); (#15) the whole-file read is bounded by that clamp (async load is the
noted follow-up, not degrading transients). **#14 — ENGINE bounded write_take:**
was dumping the full 60s buffer (~11.5MB) on every save; now writes only the take.
`write_take` format `"s"`→`"si"` (numFrames arg; `n≤0` = full — an **ARITY change,
NOT a new command, so fingerprint STAYS 63**). Lua tracks `ctx.take_len` (0..1
high-water mark: rec-stop window end / loaded length / forced 1 when `regen` fills
the buffer / 0 on clear) and passes `ceil(take_len·bufFrames)+50ms` margin —
**never bounds below the current take** (fails safe toward extra silence, never
audio loss). Verified: S22 harness now 16 (incl. a 0.2s take saving 12000 frames
not 2.88M + the empty-delete), LP 27, a new wave-format harness 11; dist byte-
verified. **DEPLOY: the write_take change is ENGINE — rides SYSTEM > RESTART,
count STILL 63** (arity, not a new command). Everything else Lua-only. #14 device-
check: short take → small wav pair; CLR+save → deleted; `regen` up → full write.

Forty-eighth change — **BATCH: Pi-4 perf + DFM1 filter + parked follow-ups +
code-review fixes (ENGINE + Lua, fingerprint STAYS 63, UNTESTED — no sclang/device
here, pending the next gate)**. A large multi-part session; every part guarded, all
count-63.
PARKED FOLLOW-UPS now BUILT (were listed parked in the 47th marker):
* **Per-pad sound-locks** — `pad_voice` (GRAIN/SLICE) + `pad_pitch` (semitones) per
  slice, real MIDI-mappable params, PSET-persisted (`padlock-N.lua`); `pad_level`/
  `seq_level` set note amplitude. This makes `mangler_voice_slice` reachable again —
  the NU redesign had orphaned the per-pad type table, so every slice played grain.
  Surfaced on PADS grid row 6 + header + PARAMS (grp_voice grew).
* **Async `load_wave`** (#15) — the per-bin peak read is deferred to
  `Mpages.load_tick` (BINS_PER_TICK/frame on the redraw clock); load_wave returns dur
  immediately so the window snaps at once and the waveform draws IN over ~0.9s (no
  load hitch). GOTCHA fixed in review: it clears `wave[]` FIRST so an unsupported-
  format early return leaves a flat strip, not the previous take's waveform.
* **S22 Phase B** — `ctx.export_take` dumps the take via `write_take` to a temp L/R
  pair, waits in a clock coroutine for the async `/b_write`, then `Mpages.
  interleave_wav` zips them into one browsable stereo wav in the audio dir (Lua-only,
  no engine interleave). Review-hardened: waits for the files to REACH their expected
  size (not just plateau), the interleave YIELDS between chunks (no UI freeze), and
  backpatches the header on a short read.
* **Progressive FX curves** — delay_mix/rev_mix pass `v*v` (`square`) so the engine's
  equal-power `.sqrt` law nets a LINEAR knob (3% is subtle, not a cliff).
* **Record-safety Limiter** (0.99, 0.002) on the io record path (transparent < 0.99,
  stops a hot take hard-clipping) + per-note `amp` on note_on/note_one_shot (ARITY
  change, count unmoved).
PI-4 PERF PASS (realtime-optimizer analysis, biggest always-on load was the io synth):
* **#8** — hoisted the last per-frame draw closures (`wflag`, `flabel_r`'s labfor/
  total) to module scope; the redraw path now allocates ZERO closures/frame. Byte-
  identical renders.
* **#1** — reverb+shimmer moved OUT of the always-on io synth into a spawn/free
  `\mangler_reverb` synth (`updateReverb`, spawned only while rev_mix > 0, freed at 0)
  so JPverb+PitchShift stop costing CPU in the default state. io SENDS the post-delay
  wet via `Out.ar(rev_send)` and READS the tail via **`InFeedback.ar(rev_ret, 2)`** —
  a backward edge across the node boundary, so plain `In.ar` would read 0. NOT a
  feedback loop (rv is mixed into io OUTPUT, never back into the send); at rev_mix=0
  the return reads 0 → bit-identical to the old rev_mix=0 path. The delay's LocalIn
  un-merges S15's shared `LocalIn.ar(4)` back to `LocalIn.ar(2)` (shimmer's loop now
  lives in the reverb synth). `revParams` route like `playParams`; (ioKeys ∪ revParams)
  = the old ioKeys → count unchanged. ACCEPTED TRADE: freeing at rev_mix=0 discards the
  JPverb tail, so automating rev_mix THROUGH 0 hard-cuts it (inaudible at 0 anyway;
  keeping it alive would undo the CPU win).
DFM1 DIODE-LADDER FILTER (the "better-sounding sc lib" for the filter):
* The 3× always-on RLPF+RHPF+BPF (6 filter instances, one mixed) → ONE guarded
  **DFM1** (sc3-plugins): `type = (filt_type>0.5)*(filt_type<1.5)` → LP for LP+BP
  modes, HP for HP. **BP** = `HPF(resonant DFM1 low-pass, cutoff*0.5)` — DFM1 has no
  bandpass mode, so a resonant LP peak high-passed below the peak = a band with diode
  character (the `0.5` band-width is the device tunable). GUARDED (`.asClass` + `try`)
  → stock RLPF/RHPF/BPF fallback if DFM1 absent/mismatched, never bricks. `res` clip
  **0.9** (below DFM1's self-oscillation onset; raise toward 0.95 to let it self-osc).
  A short-lived SVF-vs-DFM1 runtime toggle (`filt_model`) was built then removed once
  DFM1 was chosen (count went 63→64→63). FILTER page curve redrawn to approximate the
  DFM1 build (BP = resonant LP peak high-passed below cutoff/2), not the old biquad.
PRISTINE (user chose max fidelity): the perf pass's cheaper-but-lossy swaps were
REVERTED — cubic interp (4), tanh drive, transparent record Limiter, STEREO shimmer
all KEPT. Only #1 (transparent) + #8 (screen-only) + DFM1 stayed. #1's reclaimed CPU
is what funds the pristine choices without xruns.
COMMENT CLEANUP: engine header 87→17 lines (kept the one-engine-file rule, the in_b
array gotcha, SC-tab/RESTART); PERF labels + verbose blocks condensed; the Lua files
trimmed of historical stage-tags — every device-lesson note kept, proven byte-
identical renders.
CODE-REVIEW FIX BATCH (xhigh workflow; stopped mid-run but all 21 findings verdicted
from the journal): fixed — DFM1 res floor (0.9); K1+K3 erase-abort no longer leaks a
DRY throw (releasing K1 marks `k13_fired` so the held K3's release can't fire
`fx_dry`); FILTER page BP curve; export robustness (above); load_wave strip clear;
grid seq brightness back to 15/9/3 (monochrome readability, hues intact on the LP);
dead `rev_bank`/`grain_bank` removed. ACCEPTED (not bugs): the reverb through-0 hard-
cut (above); `seq_div` PARAMS-only (all PADS encoder slots claimed). REFUTED (designs
held): InFeedback "NaN forever" (reads stale ≤1 block then zeros), record-limiter
"comb smear" (constant offset), rev_mix "square²" (nets linear).
VERIFIED here: luac clean, engine paren-balanced, renders byte-identical to HEAD,
source==dist, harnesses pass (s22 16, export 12, wave-fmt 11, padlock, LP 27).
DEPLOY: ENGINE change (DFM1 filter, reverb spawn/free, res clip, record Limiter, note
amp) → rsync, SYSTEM > RESTART, **confirm count STILL 63** (no new command). Then gate:
DFM1 LP/HP/BP character; reverb %CPU drops at rev_mix=0; DFM1 res at max is resonant
but stable; no LOADING hang / SC-tab error.

Forty-ninth change — **S23 Batch A: play-test fixes (Lua-only, fingerprint STAYS 63,
renders verified, untested on device)** — from a transcribed voice memo (doc/dev/ux-feedback.md
§19–30; full staging doc/dev/spec.md §S23). User directive: **NO new features** ("make this
thing we have good, it's hard enough") — every item is a fix/rework/removal. Three forks were
resolved WITH the user: remove the sequencer · STOP truly halts (Batch B, engine) · motion
loop-length now. Save + reload (NO restart — the 48th batch's engine RESTART for count 63 is
still separately pending).
* **A1 — SPACE split → DELAY + REVERB.** PAGES 9→**10** (re-spaces every page's header dots,
  so the whole gallery + suite regenerate). body_SPACE split into body_DELAY (echo taps) +
  body_REVERB (tail); shared spc_frame/spc_onset helpers. grp labels de-"space -".
* **A2 — delay feedback range.** `delay_fb` 0..0.95-linear → a 0..1 knob curved through
  `fb_curve(v)=0.98·v^0.6` (shared via ctx.delay_fb_curve so the page taps stay honest): a
  smooth few→many(10+)→near-infinite sweep, no top-end cliff. INF throw sets the knob to 1.
* **A3 — deeper DELAY/REVERB.** The split doubled each effect's encoder complement (DELAY =
  mix/time/fb, REVERB = mix/size/decay/damp — fb/size/damp NEWLY on-encoder; the other 11
  JPverb params stay in PARAMS + WASH/BLOOM). Made rev_size/rev_damp READ on the page (the
  reflection dots space by size, darken by damp). No new params — the user's own "separate
  pages = more keys" resolution.
* **A4 — tape captures FX output.** `cut_source` (grp_tape 8→9, 0=DRY..1=WET, TAPE K1+E3
  replacing @loop_move). `Mtape.set_source` drives level_adc_cut(1-v)+level_eng_cut(v) (they
  SUM at softcut in) so the tape prints dry input / processed output / a blend — the §25
  resample stage. init_tape reads the param (was hardcoded adc1/eng0); cleanup zeroes eng_cut
  (no leak). No runaway (engine reads only the ADC bus). "SRC WET" body flag = never a hidden
  mode. Routing-math harness (DRY/WET/blend/cleanup) + TAPE_WET shot.
* **A5 — motion loop length.** `motion_len` (grp_motion 4→5, seconds, 0=AUTO, MOTION K1+E2).
  Splits timing into rec_len (natural = event timebase) + loop_len (playback length); playback
  reads events through `src_of(ph)=ph·rec_len/loop_len` — IDENTITY when not retimed (AUTO is
  bit-for-bit pre-A5, MOTION renders byte-identical). >0 retimes SPEED losslessly; overdub +
  the page step-curve also key off rec_len. Floored 0.5s; pre-set honored at finalize.
  17-assertion harness (AUTO round-trip lossless, retime up/down, floor).
* **A7 — killed the blinking TAKE window** (§29): removed the armed full-width blink box; the
  sweeping write head + big seconds + IN meter + header R still say REC.
* **A8 — read vs write head** (§30): the READ head is now drawn LAST (never hidden) and a
  distinct SHAPE — dashed column + caret ▽ above the strip — vs the WRITE head's solid line +
  comet-tail. Distinguishable even when they cross.
* **A6 — sequencer REMOVED** (§28). Deleted lib/mseq.lua (amalgamate 9→8); dropped seq_play/
  seq_div/seq_euclid/seq_len/seq_level (grp_seq gone) + all wiring (include/ctx.seq/init/
  cleanup/body step-row/header ▸/grid step rows). KEPT the slice selector: **`seq_slice` id
  UNCHANGED** (ids are never renamed — PMAP/PSET survive; display name→"slice", moved into
  grp_voice 7→8; still the sole writer of ctx.pad_cursor). PADS is now a pure slice surface:
  ENC_MAP = seq_slice/pad_voice/pad_pitch/voice_rel (freed slots → per-slice sound-lock
  encoders); K3 RUN→ROUTE (pad_input); no page erase (K1+K3 stays global DRY). Grid PADS:
  row 3 = 8 slice play-pads (finger-drum, ids 2600+), row 5 select, row 6 voice/route;
  state-strip x6 seq-run→pad_input. mscenes: 3 seq params dropped; seq_slice EXCLUDED from
  scenes (a UI cursor, like scene_slot/motion_lane).
* **docs:** whole doc/ui gallery regenerated at 4x (delay/reverb replace space*; take/pads/
  every-page dots); README → ten stations, DELAY+REVERB, PADS play-surface, de-sequenced;
  redesign.md flagged "superseded in part by S23".
VERIFIED: luac clean, source==dist (47 shots), A5 + A4 harnesses pass, SCENE capture/recall/
morph still exercised byte-clean, no mseq refs remain. **BATCH B (deferred, engine-gated):**
B1 true STOP (gate the play-voice + tape transport + record head, intended arity-only → still
63), B2 erase reliability + clear kills FX tails/regen. Needs a device session: rsync, SYSTEM
> RESTART, confirm count 63, then walk the §S23 gate.

Fiftieth change — **review batch: 11 Lua + 8 engine fixes (fingerprint STAYS 63,
renders byte-identical, dist verified; engine half UNTESTED — rides the pending
RESTART gate)**: a workflow-backed line-by-line review (4 of 9 finders completed
before an early stop; findings judged + verified by hand against every core file).
LUA (save + reload): MIDI note-OFFS now bypass the keys_enable/channel gates
(presses still gated) — toggling note input or channel mid-hold stranded a pad
voice, the same trap the 43rd change fixed for typing keys; **SLICE pads fire from
the slice START** (the attack — centre-anchor skipped the transient; GRAIN keeps
the centre; `pad_pos(i, at_start)`); mscenes morph — a sweep re-aimed at ◄/an
empty slot can now come HOME (restores last_sent ids from morph_from; it was
stranded), **the OT no-stomp rule** (a param IDENTICAL in A and B is never fired,
even at the forced ends — a hand riding it stays live; displaced ids still land
exactly), pset_read invalidates even on the no-scene-file early return; SCENE K2
tap-commit under BEAT/BAR no longer zeroes the amt while the recall is only
QUEUED (screen + grid — it bounced scene→LIVE→scene), peek punch-release only
ramps home if the peek actually engaged; tape pset_write gates on twave_any +
deletes stale (mirrors the take), cleanup restores level_adc_cut(1); take
pset_read requires BOTH _L and _R (async /b_write can orphan one); tape meter
blends amp_in/amp_out by cut_source (a WET print painted nothing). ENGINE (all
core-UGen, no arity/command change): regen gated on `level > 0.001` (STOP with
regen>0 crossfaded SILENCE over the take); rec_phase Phasor driven by runW (regen
walked the real head while the poll stayed parked → stale window snaps);
voice-steal is a `while` (lowering `voices` below the held count never re-capped);
voiceArgs passes `\pan`; \mangler_pv BufRd interp 2→4; JPverb gets the STEREO
send (`revIn * 0.5`, was mono .sum); drive XFade2→**LinXFade2** (equal-power
summed correlated arms to a +3dB mid-knob hump; ends still exact bypass);
\mangler_play gets a ~5ms **loop-seam edge fade** (the default mode clicked every
pass — takes never end on a zero crossing). DOCUMENTED, NOT BUILT (candidates for
a device session, from the review): resample-blend comb (limiter lookahead delay
vs undelayed dry — needs on-device delay measurement), grain overlap comp
attenuation above unity (loudness rebalance — ear call), 44.1k SRC on read_file
(temp-buffer varispeed copy), write_take int16→int24 (touches the whole export
chain), one-gesture FULL-mix resample via the system TAPE, OT-style partial-scene
capture (capture only SPACE_IDS → an FX-only scene — the data model already
supports it), tape-wav repaint after pset restore (twave stays blank over audible
audio), PV's dead `pitch` face knob. README: added "First session, five minutes"
+ a Troubleshooting section. Gate: reload + RESTART, count 63, then ear-check the
8 engine fixes (seam fade, drive law, stereo verb, PV interp, regen pause under
STOP, voice re-cap, voice pan, regen-head window snap).

Fifty-first change — **texture pass (ENGINE-only, fingerprint STAYS 63, all core
UGens, UNTESTED — rides the same pending RESTART)**: the safe subset of the
"sound even better" list. (a) **grain equal-loudness** — overlap comp clip
`(0.25, 1)` → `(0.25, 16)`: above unity overlap it now ATTENUATES (to −12dB)
instead of riding the master limiter into pumping; the ≤2× low-overlap boost (S5)
is unchanged. NB this retunes dense-cloud loudness — ear-check on the gate. (b)
**lagged performance controls** — `pos_start`/`pos_end` (as lo/hi) + `scan` get
`Lag.kr(…, 0.02)` in ALL FIVE play defs (grain/warp/pv/play/clouds): window-edge
rides no longer click the read head. (c) **sample-accurate grains** — Dust.kr →
**Dust.ar** and EVERY per-grain TRand.kr → **TRand.ar** in \mangler_grain and
\mangler_voice_grain (kr quantized onsets to the control block; and a kr TRand
would MISS ar impulses — the two must move together, never swap one without the
other). (d) **punch-in declick** — `recLvl`/`preLvl` wrapped in Lag.kr(0.01):
arming fades in, mid-take level moves stop printing steps; run stays binary so
punch position is sample-exact (punch-OUT still just pauses the head). (e)
**LeakDC on the take's dry arm** (`recL/recR` input side) — DC from a line input
no longer prints into the buffer. NO Lua touched → renders trivially identical;
paren-balanced; TRand.kr/Dust.kr count now 0. STILL DEFERRED (device/measurement):
44.1k SRC, resample-comb DelayN, int24 takes, dual-head seam crossfade,
window-synced regen, full-mix resample, partial scenes. Gate: RESTART, count 63,
then ear the density sweep (equal-loudness), a TAKE E2 ride mid-play (no clicks),
a dense cloud A/B for smoothness, and a rec punch-in on hot material.

Fifty-second change — **codebase cleanup pass (4-agent /simplify sweep; Lua +
ENGINE source-refactor, fingerprint STAYS 63, ALL 61 renders byte-identical,
dist verified — 7 modules now)**: quality only, no behavior change.
* **lib/mparticles.lua DELETED** — the particle system was fully dead (M.draw
  bound but never called since the NU-2 rewrite) yet `Mparticles.update()`
  still burned ~9 param reads + a 32-slot scan EVERY frame. Include/init/tick
  call/bindings removed; amalgamate assert 8→7. Render-proven inert (0 shots
  changed — the sim never drove it either).
* **mscenes dead state removed** — morph_at/safe_at/restored_at/captured_at
  (write-only since the 36th change's say() superseded them) + the 4 unused
  ctx bindings (scene_recall/scene_morph/safe_snapshot_*); ctx keeps only
  scene_capture/scene_clear (the grid's CAP/CLR).
* **LIST DRIFT FIXED** — `cut_source` (S23) and `pad_level` (48th) had missed
  BOTH curated lists: now in SCENE_RECALL_IDS (TIMBRE, morph-safe) and
  MOTION_IDS (appended). The three-hand-lists-over-one-registry pattern
  remains the structural risk (a tagged param registry is the deeper fix —
  deferred).
* **Reuse**: `filter_open_cutoff(ft)` shared by FILTER OPEN + fx_dry (the
  comment claimed parity, now the code enforces it); `ctx.pulse` exported and
  used by mgrid's 3 hand-rolled momentary pairs; mtape got the `path_for`
  helper its three pset siblings already had; dead SHORT/FULL/fmt_value
  entries (clock_tempo/output_level/headphone_gain, SEQ leftovers) removed.
* **ENGINE `winRead`** — the five play defs' identical 7-line window preamble
  (which had already drifted once: play's pitch term) is now ONE build-time
  function `winRead.(pos_start, pos_end, scan, buf, phase_out, pitchMul)`
  emitting the same UGens inline; graphs unchanged, `#winPos, phase, span =`
  destructure per def. SOURCE refactor only — but it IS engine text: rides
  the pending RESTART, confirm count 63 + all modes still play.
* SKIPPED (noted, deliberate): delay→spawn/free synth like the reverb (real
  CPU win, needs a device session); purity()/FILT_Y per-frame micro-costs
  (within the measured 0.076ms budget); footer tostring churn (Lua 5.3
  interns short strings); LP refresh header table (device-only code, micro);
  FILTER-curve Lua/SC duplication (cross-language, needs codegen); pset
  choreography + press-token unification (working, recently hardened);
  param_norm/value_norm + draw-law/VU/dotted-box helper merges in mpages
  (cosmetic maintenance, cut for another pass); `note_one_shot` is dead but
  removing it moves the fingerprint — leave until a deliberate engine gate.

Fifty-third change — **footer pocket while turning (Lua-only, lib/mpages.lua,
renders byte-identical — no suite shot captures mid-swell)**: user report — a
long value swelling in the footer (e.g. a kHz cutoff) collided with the key
words. `flabel_r`'s full-word→SHORT fallback only guarded the AT-REST case;
with a value up there was NO collision guard. Fix: while a param is TURNING,
its label+value knock out a black pocket (x−3..rx+2, rows 56–63) BEFORE
drawing — anything underneath (key words, chips) vanishes for the ~1.2s swell
and returns after (the old top-right readout's pocket rule, applied to the
footer). Selector values at rest (SLICE·n etc.) are unchanged — they were
laid out to fit and must not permanently hide the key words. Save + reload.

Fifty-fourth change — **reverb mix is now SEND-style (ENGINE one-liner,
fingerprint STAYS 63, UNTESTED — rides the next RESTART; user-decided)**:
device report "with reverb I can't listen to the sound recorded" — the old
equal-power crossfade traded the direct sound away as mix rose (gone entirely
at knob max, by design). Now `wet = wet + (rvRet * rev_mix.sqrt)` — the
recorded sound stays at FULL level across the whole knob, rev_mix only adds
tail (linear in the knob thanks to the Lua square map). TRADE (stated): no
100%-wet wash on this knob any more — that's rev_decay/WASH or choking the
source. delay_mix deliberately KEPT as a crossfade (a dub delay throw wants
the direct to duck). The reverb spawn/free gate (rev_mix>0) is unchanged.
SAME SESSION, device diagnosis notes: "very faint on headphones, fine on the
mixer" = the SYSTEM headphone gain (PARAMS > LEVELS), not the engine — the
DFM1-attenuation theory is likely RETRACTED; engine-side noise still being
localized (ladder: STOP kills it? → path vs monitor/HP-amp; only while the
take plays? → noise printed at record time + the wet path's fixed 1.5x
makeup; swells with reverb/shimmer? → FreeVerb x2 fallback / shimmer loop /
DFM1 res near the 0.9 clip).

Fifty-fifth change — **DFM1 headroom (ENGINE one-liner, fingerprint STAYS 63,
UNTESTED — rides the next RESTART)**: device report "why is the sound so
noisy?" — leading theory: the wet path's fixed 1.5x makeup (S5) used to feed
LINEAR biquads; since the 48th batch it drives the NONLINEAR DFM1 diode
ladder at ~1.35 full scale = constant saturation grit, new to the player's
ears with this deploy. Fix: DFM1 inputgain 1 → **0.5 with a x2 post-makeup**
(same loudness, clean until `drive` asks; the 0.5/2 pair is the device
tunable). CONFIRM on device with the 10-second test: grain_level down →
noise cleans = confirmed. Other open noise candidates from the same session:
REGN badge lit (regen re-recording mush), noise PRINTED into the take
(record 2s of silence and play it — hissy = input-chain gain staging, then
boosted by the same 1.5x), FreeVerb x2 fallback with rev_mix up, DFM1 res
near the 0.9 clip. Headphone faintness resolved as SYSTEM headphone gain.

Fifty-sixth change — **audio-quality recheck: 2-agent audit of the CURRENT
engine (ENGINE-only, fingerprint STAYS 63 — re-verified programmatically —
UNTESTED, rides the next RESTART)**. Adversarial verifier: ALL TEN stacked
50th/51st/54th/55th items SAFE — JPverb's array-in confirmed against the real
sc3-plugins source (*ar unpacks [L,R] into ONE true-stereo JPverbRaw, no MCE
double-instantiation), DFM1 arg order confirmed against TJUGens source,
LinXFade2 confirmed core, winRead/destructure legal, regen=0 bit-identical,
while-steal safe. ONE WATCH ITEM for the gate: ar-rate Dust/TRand costs real
CPU across drone + up to 8 poly voices — watch %CPU/xruns with a held PADS
chord in GRAIN mode. APPLIED from the quality lens (docs-verified):
* **grain_pitch_spread was 12x too weak SINCE S7** — `(x/12).midiratio`
  double-divides (midiratio IS 2^(st/12)); a 12 st spread delivered ~1 st.
  `/12` removed in \mangler_grain + \mangler_voice_grain. The knob finally
  does what it says — expect it to feel MUCH stronger.
* **five zipper lags**: resonance (.05 — the likeliest pop source: stepped CC
  on a near-self-osc filter; arg-reassign so the fallback rq law shares it),
  drive/dry_wet/delay_mix/rev_mix (.03 — equal-power .sqrt laws step audibly);
  **resample .02** (a step in that blend PRINTS into the take permanently).
* **wet makeup 1.5 → 2.sqrt** — the exact inverse of Balance2's −3dB centre:
  PLAY/pan-0/no-FX now lands at EXACT unity vs the raw take (was +0.5dB into
  the limiter — the S14 "exact recorded sample" claim, now numerically true).
* **shimmer PitchShift pitchDispersion 0 → 0.02** (SC docs: uniform grain
  placement combs at a fixed ratio — softens the robotic octave-up edge).
RULED OUT by real-source verification (do not re-attempt): PlayBuf is cubic
(no BufRd swap needed in voice_slice); \mangler_pv's FFT 2048/sine/hop-0.5 is
the documented-correct PV config; Warp1 and the 2048-sample grain envelopes
are fine as-is. Footnote (accepted): recLvl/preLvl lag independently, so
their sum wobbles bounded for ~10ms across a rec/regen transition.

Fifty-seventh change — **PRINT + tempo-synced delay + next-scene (Lua-only,
fingerprint STAYS 63, renders byte-identical, dist verified; save + reload)**:
the three user-picked workflow features, no engine change.
* **PRINT** (`print_take` momentary + `print_len` 0=AUTO(window)..16s, grp_rec
  10→12): `ctx.print_take` records the MASTER out via the system TAPE
  (audio.tape_record_open/start/stop) for the length, then `ctx.load_sample`s
  the bounce back AS the take (window snap + progressive waveform; the
  32-bit-float/24-bit load_wave support from the 47th change is what makes the
  system-tape wav drawable). Bounces accumulate as mangler-print-NNN.wav in
  dust/audio — the buffer is replaced but material is never lost. cleanup
  cancels a mid-flight print + pcall-stops the tape. GATE: confirm the system
  tape wav format loads+draws; confirm no conflict if the user's own TAPE
  record is running (no query API — documented, not guarded).
* **delay_sync** (grp_delay 3→4, DELAY K1+E3 — the empty alt slot): FREE or
  1/16..1/2 (+dotted); `sync_delay_time` computes delay_time from
  clock.get_tempo (guarded for the sim), called each redraw frame but WRITES
  only when tempo/division changed; times past the 1s delay line clamp; the
  engine's 0.2s lag glides tempo changes. Added to SWITCH_IDS + MOTION_IDS
  (the list-drift lesson applied at birth). SHORT/FULL "SYNC".
* **scene_next** (grp_scene 9→10, momentary — footswitch): Mscenes.next()
  advances the ONE selector to the next FILLED slot (cycling, skips empties,
  says NO SCENES when bank empty) and recalls through the normal path
  (BEAT/BAR quantize + auto-safe apply). print_take/print_len/scene_next
  correctly OUT of the curated lists (transports/config).
GATE (device): print a 2-bar mix and hear it come back as the take; delay
locks to tempo and glides on tempo change; a footswitch stomps through
filled scenes in order.

Fifty-ninth change — **ORBIT + EROSION pages (PAGES 10 → 12; ORBIT Lua-only,
EROSION is ENGINE: +2 commands erode/wear, fingerprint 63 → **65**, UNTESTED)**.
* **ORBIT** (page 11): the instrument wanders the scene bank by itself — one
  partial morph leg at a time (pick a filled slot ≠ current, ramp
  scene_morph_amt to orbit_reach over orbit_rate seconds, PARK by
  invalidate+silent amt reset so the next leg departs from the in-between,
  repeat). Lives in mscenes (orbit_tick at the top of M.tick); drives the
  REAL scene_slot/scene_morph_amt params through pset() so the SCENE page
  shows it, motion doesn't record it, and CAP bottles any moment. One filled
  slot = asymptotic drift toward it; zero = idle. K2 RUN (punch law: hold =
  temporary wander), K3 CAP. grp_orbit 3 params (orbit_on/rate/reach),
  excluded from scene/motion lists (a transport). math.random only in the
  tick, never in draw.
* **EROSION** (page 12): window-synced decay in PLAY mode. Engine: in
  \mangler_play only, a NON-interpolating BufRd fetches the exact sample at
  the head and BufWr writes back `raw*(1-eff) + LPF(raw,wearF)*0.996*eff` —
  each loop pass ages the take (darker by `wear` 9k→1.2k linexp, 0.996
  amplitude/pass). eff = erode*(1-rec)*(1-freeze) lag 0.05: at erode 0 the
  EXACT read sample is written back (bit-identical content — the non-interp
  read is what makes that true; an interpolated read would smear even at
  zero). erode/wear in ALL FIVE def arg lists (uniform-args convention;
  only play uses them) + playParams → auto-union → count 65. Lua: grp_erode
  (add_eng_control ×2); K2 HEAL / K3 SCAR (throws to 0/1, round-trip);
  GEN counter = play_phase wrap count while eroding (Mpages.erosion_tick on
  the redraw clock, reset by clear); erode+wear in SCENE TIMBRE list with
  erode MORPH-EXCLUDED (a buffer writer, like regen).
* Suite: render_pages PAGES list now MIRRORS the script's (a prepend
  mis-navigated every shot — the suite indexes drive goto_page; comment
  added); ORBIT/EROSION shot at 11/12; 63 shots total, eyeballed both.
* GATE: RESTART, confirm **count: 65** (NOT 63 any more), then: erode=0
  overnight leaves a take bit-identical; erode~0.3 audibly darkens over
  passes without runaway; HEAL freezes the age; rec suspends erosion;
  ORBIT wanders audibly between 2+ scenes and CAP catches an in-between.

Sixtieth change — **erosion hardened to product grade (ENGINE + Lua,
fingerprint STAYS 65, UNTESTED)**: (a) **regen/erode INTERLOCK** — the two
free-running write heads can no longer coexist: each param's action zeroes
the other on its own rising edge (no recursion — interlocks act only on
v>0). The "don't run both" gate note is obsolete; the conflict is now
impossible at the param layer, so every driver (keys, MIDI, scenes, chaos)
inherits it. Scene recall order (regen before erode in TIMBRE) makes a
both-hot legacy capture resolve deterministically to erode. (b) **erosion
runs on its OWN constant-rate head** (`eroPhase` Phasor, one pass per
window length; `eroPos = winPos - phase*span + eroPhase*span` derives lo
at audio rate): aging is uniform and predictable, independent of playback
speed AND direction, no skipped samples at rates >1, no wear-character
shift with varispeed — the two documented quirks are deleted, not
documented. (c) GEN counter is now TIME-based (span*60 s per generation,
matching the head exactly), paused under the same conditions the engine
pauses (rec/freeze/not-PLAY). Gate additions: erode at speed 2 and speed
−1 ages at the same rate; raising regen drops erode to 0 and vice versa.

Sixty-first change — **two code-review fix batches (ENGINE + Lua, fingerprint STAYS
65, all 47 renders byte-identical, UNTESTED on device — rides the SAME pending
RESTART as the 59th/60th)**. Two workflow-backed reviews: one over branch `foundry`
whose shared-core findings apply here, and one over this branch, which found 38 more.
Every fix below is applied; the ones with a named test are mutation-proven.
FROM THE FOUNDRY REVIEW (the shared core — the forge-only findings do not apply here):
* **The erosion head ignored STOP.** `eff` was gated on rec+freeze but not level, so a
  stopped instrument with `erode` up kept aging the take (~600 generations in five
  minutes at a 0.5s window, no undo). The regen head two lines below had carried
  `(level > 0.001)` for exactly this reason; erosion, added later as the SECOND
  free-running writer on the same buffer, never picked it up. `level` is now a key in
  BOTH `ioKeys` and `playParams` — the fan-out `rec`/`freeze` already use — so one
  command reaches both synths and the count is unmoved. LESSON: a guard added to one
  of two siblings makes the other a bug with a witness.
* **Motion overdub wiped the lane it was extending.** Playback stored the value it
  ASKED for; `params:set` on a Control stores `map(unmap(v))`, which differs in the
  last bit for a large share of values on an exp spec. The poll then read the loop's
  own output as a live hand and punch-in-replaced. It now reads the value BACK, the
  way `mscenes.account` already did.
* `throw_mem` invalidated by scene recall/morph/chaos/DRY; `regen` in the HEAL/SCAR
  snapshots (raising `erode` zeroes it through the interlock); the tap fallback no
  longer fires after a press that CANCELLED a latched def; `dry_wet`/`erode`/`wear`
  into MOTION_IDS; `sample_file` cleared on CLR; `erosion_reset` on all three
  buffer-replacing paths; one `ctx.next_free` replacing two scanners that silently
  overwrote the oldest recording at 999; one `ctx.tempo`; `ctx.BUF_SECS`/`SERVER_SR`
  replacing bare `60`/`48000` across the modules and the engine (`var bufSecs`).
* **44.1k samples were playing a semitone sharp.** scsynth's buffer read does no SRC.
  `Mpages.convert_sr` (cubic, yields, beside the RIFF walker and the shared decoder it
  uses) converts to the server rate before the engine reads it; falls back to a raw
  load and SAYS so if it cannot decode. No new SC command.
  DECIDED (user, 2026-08-11): the two resamplers stay SEPARATE. `foundry` converts
  through `Mchain.render_wav` (which also does segments, fades, normalize and the grid
  stride for chain export); `main` has the plain whole-file `Mpages.convert_sr`. They
  share the RIFF walker and the sample decoder already, so what is actually duplicated
  is the 4-line cubic kernel. Do NOT collapse them unasked. The one place this bites is
  a future merge: `ctx.load_sample` calls a different function on each branch, so that
  hunk will conflict and someone has to choose which entry point main keeps.
FROM THIS BRANCH'S REVIEW — three that destroy audio:
* **PRINT was not aborted by STOP.** Refusing to START while stopped was only half the
  guard: a STOP mid-bounce silences the master, and the rest of the pass recorded
  digital silence which was then loaded AS the take. The pass now watches for STOP,
  removes the part-silent file, and leaves the take alone.
* **`take_len` shrank on a short punch-in.** It is documented as a HIGH-WATER mark, but
  the rec-off edge overwrote it with the current `pos_end` — so a 200ms overdub over a
  narrowed window set the PSET write bound to a few seconds and the save silently
  truncated a 30s take. A rec pass overwrites only the region it recorded, so the mark
  is now GROW-ONLY; fresh material still resets it.
* **SLICE pads had no end.** `\mangler_voice_slice`'s PlayBuf got a start and no length,
  so a pad played its slice and then everything after it, while the PADS page drew
  eight bounded cells. `note_len` (an ARITY change on note_on/note_one_shot — NOT a new
  command, count stays 65) carries the slice length; a ~3ms fade closes the boundary.
STRANDED STATE AND SIBLING GAPS (the pattern that produced most of both reviews):
* the GRID gated note RELEASES on `keys_enable`, stranding a voice forever — the exact
  trap already fixed for MIDI and the typing keyboard. Presses only, now.
* **the throw engine now owns its params.** `throw(label, ids, apply)` builds the
  restore snapshot FROM `ids` (so what is put back cannot drift from what is set) and
  un-latches any other throw holding one of the same params first. MIX's ENG/TAPE had a
  hand-written pair for this and EROSION's HEAL/SCAR did not; keying the conflict on
  the PARAM makes it automatic. The MIX special case is deleted.
* Lua mirrors the engine's voice STEAL (`pad_order`), so the PADS page stops drawing
  voices that already stopped; the morph honours EDGE_PAIRS like `apply()` does (it
  meets the crossed-pair hazard 15x a second, far more often than a recall);
  `move_pair` writes the widening edge first; motion capture disarms instead of
  stacking every event at a frozen playhead; `src_of` maps the LAST playback frame onto
  the LAST event frame, so a retimed loop stops dropping the tail of every gesture;
  an empty tape in a pset now CLEARS the softcut buffer (it resurrected from the live
  buffer instead of the file); export refuses a second run rather than cancelling into
  a truncated wav, and clears stale temps first.
* **◇ was lying.** `purity()` never tested `dry_wet`, so the "you hear the recording,
  verbatim" mark lit at the 0.5 default (half live input) and even at 0, where the take
  is inaudible; `erode` was missing from the writers test too. It is the conservative
  mark, so it now requires full wet. Expect it to light far less often — that is the
  point.
* `\mangler_voice_grain` gained the drone's equal-loudness overlap compensation (a held
  chord with density up had nothing holding it back); BLOOM surges instead of reading a
  `ctx.shimmer_mem` nothing ever wrote (it REDUCED shimmer above 0.6); SNAP does
  something on a fresh load instead of nothing silently, and its memory is dropped when
  the material it points at is destroyed; dead `@loop_move` removed (`loop_start` is
  reachable by PARAMS/MIDI/grid, just not an encoder — an honest limit beats dead code
  claiming a feature); `pad_level` got its missing SHORT label; orbit uses `ctx.FPS`;
  the padlock pset write is pcall-guarded like its siblings; the header's control map
  says twelve stations again.
TOOLING: **norns is Lua 5.3 and a dev box may have a newer `luac`** (5.5 here) which
ACCEPTS syntax 5.3 rejects — a clean local parse is necessary, not sufficient. Every
file was scanned for 5.4+-only constructs (none), the stale `luac5.3` invocations were
fixed, and the hazard is written into the Workflow section. The render harness now READS
`PAGES` out of the script instead of mirroring it by hand (a drifted copy would render
the wrong page while the byte-diff kept passing), and its `params:delta` moves in the
controlspec's WARPED space like the real one — a cutoff detent at 200 Hz was moving
200 Hz offscreen and 14 Hz in the hand. The dead 876-line `proto_redesign.lua` is gone,
and the Launchpad refresh no longer allocates a table and a closure every frame.
TESTS: NEW `tools/test_wav.lua` (19 assertions) — main had no harness at all. It lifts
the real functions out of mpages rather than copying them, and asserts the 44.1k→48k
conversion by VALUE at a wall-clock position, because a rate error is a pitch error.
Mutation-proven: disabling the conversion fails 8 assertions. It also asserts every
MOTION_IDS entry has a SHORT label — the hand-maintained-list drift, made checkable.
VERIFIED: `luac -p` clean, engine paren-balanced, **command count still 65**, all 47
renders byte-identical, source == dist. DEPLOY: the engine changed (erosion level gate,
`level` in playParams, `note_len`, voice overlap comp, `bufSecs`) → rsync, SYSTEM >
RESTART, **confirm `count: 65`**, then: STOP with erode up leaves the take intact
overnight · a 44.1k sample loads in tune · a SLICE pad plays ONLY its slice · overdub a
second MOTION lane and the first survives · STOP during a PRINT leaves the take alone ·
a short punch-in then PSET save/load keeps the whole take.

Sixty-second change — **two pieces brought over from `foundry` to make the INSTRUMENT
better (Lua-only, fingerprint STAYS 65, all 47 renders byte-identical, UNTESTED on
device)**. The branches now have distinct jobs: `main` is the instrument, `foundry` is
the Octatrack utility. These are the parts of foundry that are not Octatrack plumbing.
* **`ctx.record_pass` — a port, not a feature.** `print_take` was a bespoke
  reimplementation of the same machinery (open the system tape, count frames, stop,
  flush, hand back), and it had grown its own STOP-abort by hand. The shared version
  replaces it: `record_pass(path, secs, on_tick, done)` + `record_stop` /
  `record_limit` / `record_cancel`. The `on_tick` hook is what it buys — a param
  automated ACROSS the pass — so `ctx.print_take(sweep)` can now print a MOVE rather
  than a moment (a scene morph, an erosion decay) with no chain involved. `cleanup`
  goes through `record_cancel` instead of poking a clock it half-owned.
* **`ctx.take_to_wav` split out of `export_take`**, so the dump-the-take-to-a-file path
  has ONE implementation. Lua cannot read an SC buffer, so that file IS the API — the
  export and the chopper are both built on it.
* **CHOP: the pads land on the material's own attacks.** `pad_pos` was
  `lo + (i+0.5)/8 * span` — eight EVEN eighths regardless of what you recorded, so a
  drum loop chopped arbitrarily. `Mpages.transient_cuts` (a 10ms energy envelope,
  strided so it is affordable on a Pi) finds the onsets in the dumped take and
  `ctx.pad_cuts` stores them as absolute buffer fractions. NO engine change was needed:
  the slice-end fix in the previous change already threads a per-note position AND
  length, so variable-length slices were already supported.
  - the pads WRAP onto however many slices were found (five slices -> pads 6-8 replay
    1-3), the same "more keys than pads" idiom the MIDI and grid note paths use. Falling
    back to even eighths for the remainder would have overlapped the chopped ones.
  - chopped boundaries point at PARTICULAR audio, so anything that replaces the buffer
    drops them (`ctx.pads_uncut` from clear / load / print / take-pset-read) — the same
    rule the window's SNAP memory follows. They ride the padlock PSET beside the other
    per-pad state, and `padlock_pset_read` runs after `take_pset_read`, so the cuts come
    back with the audio they were cut from.
  - `pad_chop` and `pad_even` are MOMENTARY params (grp_voice 8 -> 10) rather than keys:
    both PADS key slots are claimed, and momentary means MIDI-learnable — the point is a
    footswitch. PARAMS-only is the honest limit, like `seq_div`.
  - the PADS page draws the REAL boundaries once a chop exists (even dividers otherwise)
    and labels each cell with the SLICE it plays, not the pad number, so the wrap is
    self-evident. The teaching hint row becomes "CHOP - n SLICES ON THE HITS" while a
    chop is in force — measured at 117px worst case, under the 124px centered limit;
    drawing both overran the line, which is why the hint yields.
* mpages now has ONE file reader (`open_src`/`read_frames`/`close_src`) that both the
  resampler and the transient detector use, instead of the resampler carrying its own.
* TESTS: `tools/test_wav.lua` 19 -> **47 assertions**. Transient detection is asserted
  against a generated file with impulses at KNOWN times (all four found, within a 10ms
  envelope window either side); the slice model is LIFTED out of mangler.lua (not
  copied) and asserted for boundaries, the wrap, positive lengths on all eight pads, and
  a degenerate one-entry cut list.
* GALLERY: regenerated at 4x, byte-identical — no page's drawing changed, because the
  chop only alters what is drawn when a chop EXISTS and the suite's walk has none.
  There is deliberately NO `pads-chop.png`: the suite cannot reach `ctx.pad_cuts` (a
  local in mangler.lua) and a test-only backdoor in production code is not worth one
  image. That state was verified by a one-off patched render and by the model tests.
* DEFERRED, in this order and for this reason: normalize/trim the take (`peak_of` /
  `trim_tail`) and window-snap-to-first-onset (`first_onset`) both operate on the
  dumped take file, which the chopper now stands up — doing them after it means reusing
  that path instead of building it twice. Nothing depends on them.
* NOT brought over, and should not be: `lib/mot.lua` (pure .ot bytes), the 64-cell rack,
  export/import, the 44.1k target, and the autosampler — its output is a rack of cells,
  and the instrument has nowhere to put those.

Sixty-third change — **TIGHTEN + the consolidated device gate (Lua-only, fingerprint
STAYS 65, all 47 renders byte-identical)**.
* **`ctx.take_tighten`** (the safe half of the deferred pair): pressing REC and then
  playing leaves your reaction time at the head of every take, and letting go late
  leaves room tone at the tail — the rec-stop window snaps to where the record HEADS
  were, which is not where the sound is. `Mpages.onset_bounds` finds the first and last
  positions above a floor in the dumped take and the window pulls in onto them, with
  5ms of room either side so a soft attack is never clipped. NON-DESTRUCTIVE by design:
  it only moves pos_start/pos_end, so it is undoable by hand and TAKE K3 SNAP still
  remembers where you were. Silence REFUSES rather than windowing nothing. Momentary
  param in grp_rec (12 -> 13) so a footswitch reaches it.
  The NORMALIZE half stays deferred on purpose: it would rewrite the buffer, making a
  fourth writer alongside rec/regen/erode — and those three needed an interlock and a
  level gate to stop fighting each other, neither of which has been heard on hardware.
  Adding a writer before validating the existing ones is the pattern that produced the
  erosion bug in the first place.
* **`doc/dev/device-gate.md`** — the fifteen pending per-change gates, folded into ONE
  ordered pass. Ordered so the checks that would invalidate everything else come first
  (count 65 is fail-stop; the three audio-destroying fixes come before anything that
  costs you a good take), grouped so a setup is not repeated, and every row names the
  change to SUSPECT when it fails. With a month of batched work "something sounds
  wrong" is not a useful report, and that column is the difference.
* VERIFIED: group counts re-checked against the params that follow each add_group (the
  desync gotcha); test_wav.lua 47 -> **52 assertions** (onset bounds asserted against a
  file that is silent except for a known span, both edges, a sub-range search, and the
  silence refusal).

Sixty-fourth change — **S25 LAYERS: multitrack on the core that has room for it
(Lua-only, ENGINE UNTOUCHED, fingerprint STAYS 65, branch `layers`)**. Full design +
gate: doc/dev/layers.md. Two more independent loop decks on softcut, beside the tape.
* **The shape, and why.** Not more scsynth drones — that was a deliberate CPU decision
  (one core on a Pi 4) and four granular voices would break it. softcut is a separate
  core and near-free, which is this project's own stated rationale for what goes where.
  So: ONE deep track (the engine take: granular, warp, spectral, window, pads, erosion)
  plus THREE shallow ones (tape + 2 layers: loop, varispeed, reverse, overdub). Stated
  plainly in the doc: a softcut deck CANNOT be granulated. It is a loop, not a mangle
  target.
* **NEW `lib/mdeck.lua`** (8th lib; amalgamate assert 7 -> 8) — a deck is a voice pair,
  a buffer region and a param prefix. Instantiated twice: `lay1` (voices 3/4, 120-180s)
  and `lay2` (voices 5/6, 180-240s). The gap at 60-120 is deliberate: `foundry`
  auditions chain cells at 70s, so picking around it means the branches merge without a
  silent buffer collision.
* **The tape deck is NOT refactored onto mdeck, on purpose.** It is the same shape and
  the honest move is one abstraction used three times — but it is one of the few paths
  confirmed on hardware, and nothing since 2026-07-16 has been. Rewriting a proven path
  before the gate is the wrong order. The duplication is real, named, and gated on the
  device pass rather than hidden.
* **THREE collisions**, which is what made this not purely additive:
  (1) `sc.buffer_clear()` takes the WHOLE buffer — a TAPE erase would have silently
  wiped both layers. Every clear is now region-scoped. (2) There is ONE
  `sc.event_phase` handler; mtape owned it and filtered on `v == 1`, and now forwards
  anything else to `ctx.deck_phase` so each deck drives its own playhead and paints its
  own picture. (3) The record SOURCE is global to softcut's two input channels, not
  per-voice, so `cut_source` stays ONE shared control — all decks record the same thing.
  Documented so nobody later expects per-deck dry/wet.
* **`pre` defaults to 1 (OVERDUB)**, unlike the tape's 0 (REPLACE): these are LAYERS,
  stacking is the job, and it is the loop-pedal gesture people already have. The page
  names the mode (DUB / REP) so it is never hidden, and K1+K3 erases one to start over.
* **LAYERS = page 13.** Two strips: the deck's real material, the loop bracket over it,
  the head, a level bar. Selected bright / other dim, and a deck that is stopped or
  turned down dims further — the audibility rule, so you can always see which of them
  you are hearing. E2 selects, E3 its level; K1+E2 rate, K1+E3 moves the loop (the
  existing `move_pair`, which already writes the widening edge first). K2 REC under the
  punch law, K3 PLAY, K1+K3 erases THIS deck only.
* Layer params join the curated lists (levels/rates/loops/overdub in TIMBRE, reverse in
  SWITCH, transports OUT like `tape_rec`, `layer_sel` out as a UI cursor), the loop
  edges join `EDGE_PAIRS`, and every id got a SHORT label — the drift check in
  test_wav.lua enforces that last one.
* VERIFIED: **all 47 prior shots differ in the header dot row and NOWHERE else** —
  proven by re-rendering `main` with a 25-tick pad standing in for the 13th page's walk,
  which collapses every wider diff (they were pure animation phase). NEW
  `tools/test_deck.lua`, **35 assertions**, driving the real module against a softcut
  stub that records what it was told: region isolation, loop bounds as fractions of the
  REGION, crossed and zero-length bounds, per-voice phase routing, the master/STOP fold,
  and per-deck pset files. Mutation-proven: making `clear` whole-buffer fails 4
  assertions. source == dist across 48 shots.

S25 REVIEW PASS (same change, pre-gate — four fixes, none of which the render
suite would have caught, because three of them are only visible while an encoder is
TURNING or a master is moving):
(1) **The layer encoders read `--` and drew no dial.** `fmt_value` mapped `@win_move`
to an anchor param by hand and knew nothing about the new compound targets, and
`param_norm` (the footer dial) had no idea about ANY of them. Fixed by making ONE
resolver, `ctx.enc_target`, that enc(), the footer value and the footer dial all ask —
they each needed the same answer and two of them didn't have it. GOTCHA inside the
fix: `enc()` must keep `id` as the COMPOUND target, not the resolved one, because the
footer matches its flash against the slot's id — reassigning it silently stopped the
value swelling at all. `@win_move` works for exactly this reason.
(2) **The master output didn't master the layers.** `out_level`'s action was
`Mtape.update_mix`, which touches the engine and the tape only. STOP had been wired to
the decks; the master had not.
(3) `body_LAYERS` indexed `decks[1]`/`decks[2]` directly — a latent crash if the deck
list is ever shortened. It loops now.
(4) **`play` is MUTE, and now says so.** It silences by LEVEL rather than stopping the
head — deliberately, because two decks at different rates only hold their drifting
relationship while both heads keep moving; stopping one would snap it back to its loop
start and lose the phase. The strip said "STOP", which is the one thing it does not do.
The key is labelled MUTE and lit means muted.
Suite gained LAYERS_TURN (the footer mid-swell — the shot that proves fix 1); 50 shots,
source == dist.

Sixty-fifth change — **tools/test_control.lua: the control surface, offscreen (tooling
only, no script change)**. The S25 review found four defects and noted that THREE of
them could not have been caught by the render suite, because it proves the instrument
DRAWS correctly and never turns an encoder or presses a key. That is a gap in the
tooling, not just in that change, so it is now closed.
* **123 assertions**, driving the REAL script through `enc()`, `key()` and `params`
  with a no-op screen. Five things it asserts: every ENC_MAP target is a real param or
  a compound one that `ctx.enc_target` resolves AND `SHORT` names (the "reads --"
  bug); every page's E2 and E3 move something, tried in BOTH directions because a knob
  already at its maximum is not a broken target; `out_level` reaches all six softcut
  voices (the master-doesn't-master bug); STOP silences every deck and START brings
  them back; and every page survives its own keys.
* MUTATION-PROVEN against the actual defects: removing the layers from `out_level`
  fails 3 assertions, deleting one line of `ctx.enc_target` fails 2, and dropping the
  `st.unlatched` guard fails 1.
* **That last one is asserted at the SOURCE level, deliberately.** The guard protects
  defs that have both `lit` and `tap`, and on this branch neither reachable def
  qualifies — SCENE's RCL only lights BETWEEN press and release, PADS' pad is a gate.
  The only def that can hit it is CHAIN's PRINT, which lives on `foundry`. Rather than
  fake a runtime test, the harness asserts the guard exists where it lives, so it
  outlives the branch that needed it. Worth knowing: that guard is currently
  unexercised at runtime on main/layers.
* **The shared-stub extraction: CAUSE FOUND, and it now works.** (This paragraph
  replaces the "backed out, unexplained" note that stood here first.) Pulling
  render_pages.lua's offscreen norns into `tools/uisim/env.lua` changed 31 of 50 shots.
  The reason: the per-frame hook was a file-level **`local SCENARIO`** declared INSIDE
  the stub block, which the caller assigned to directly. Moving that code into a module
  made it a local of `install()`, so the caller's `SCENARIO = function(t) ... end`
  created a **global that nothing ever read** — the scenario silently never ran, every
  poll (amp_in, rec_amp, play_phase, the softcut phase) froze at its initial value, and
  the shots that depend on animated data changed while SCENE/MOTION/ORBIT did not.
  No error anywhere. A nil-global TRAP missed it because nothing READ an undefined
  global; the caller WROTE one.
  Found by bisection: wrapping the stub in a function changed nothing (0/50), moving it
  to a separate file changed everything — which pointed straight at a name that stopped
  being shared. THE GENERAL LESSON, worth more than the fix: **moving code into a module
  silently converts an assignment to a former upvalue into an assignment to a global**,
  and Lua does not warn. Any `local` in extracted code that the CALLER writes to is this
  bug waiting to happen.
  The scenario now arrives as a getter (`opts.scenario`) so the caller's own local stays
  the single source of truth. Renders byte-identical across all four variants;
  test_control.lua now shares that one environment instead of stubbing a second norns
  (355 -> 250 lines).
* (superseded) The original note read: Pulling render_pages.lua's
  offscreen norns into a `tools/uisim/env.lua` that both harnesses could use is the
  obvious way to avoid two fake nornses. It changed 31 of 50 rendered shots. The
  extracted code was verified byte-identical to the original, no global was lost (a
  nil-global trap found nothing), and the random state at script load matched exactly —
  and I could not account for the difference. Shipping tooling whose behaviour I cannot
  explain is worse than a second stub, so it was reverted and the renderer is untouched.
  The control harness stubs the screen as no-ops instead: it never draws, so it does
  not want the pixel model, which is the only subtle part of the renderer's environment.
  **If anyone picks this up again: the difference is real, deterministic and
  reproducible — it is worth understanding before trusting the render suite's
  byte-identity as strongly as this project does.**

Sixty-sixth change — **the grid is testable now, and LAYERS has a grid workspace**.
* **THE GRID WAS NEVER ACTUALLY DEVICE-ONLY.** Every grid change in this project has
  shipped unverified on the strength of "the sim stubs the grid". It stubbed
  `grid.connect()` to return a FRESH table each call, so the `gg.key` handler the
  script attached was thrown away. Returning ONE object and exposing it (and giving
  `gg.device` a value, which is what mgrid's redraw guard tests) makes the real key
  handler drivable and every `gg:led` call observable. Three lines. The LED stubs also
  had to be METHODS — `gg:led(...)` through a plain function silently shifts every
  argument by one, which is the same class of mistake as the SCENARIO one above.
* **LAYERS grid workspace** (rows 3-6, page-aware like PADS and SCENE): a row per deck
  — row 3 is deck 1, row 4 is deck 2, rather than a shared selector, because on a grid
  you want to reach the other deck without changing the screen. Each row is the same
  two-pad span gesture the window and tape loop use; row 5 arms, row 6 mutes. Recording
  blinks (the write-flag convention), a muted deck's row dims.
* test_control 123 -> **136 assertions**, now covering the grid: the spine reaches the
  same params from the LAYERS page, a span sets the RIGHT deck's loop and leaves the
  other alone, the transports toggle, the same pad means something else on PADS, and
  the workspace actually lights both deck rows. MUTATION-PROVEN: making both rows
  address deck 1 fails 3, dropping the workspace dispatch fails 5.
* Renders byte-identical across all four variants; source == dist.

Sixty-seventh change — **the sample library, five demo presets, and a dead MIDI
mapping (NO script change at all — `presets/` is new data, fingerprint STAYS 65,
device-applied 2026-08-11)**. Nothing here touches mangler.lua, lib/, or the .sc.
* **THE LIBRARY WAS PLAYING A SEMITONE SHARP AND NOBODY SAW IT.** 4724 wavs (the
  Octatrack MKII factory set — Elektron · Loopmasters · Origin Sound · Sample Magic ·
  Samples From Mars) were 44.1k/24-bit, and **scsynth's buffer read does no SRC**, so
  every one of them played ~8.8% fast and sharp on a 48k norns; a 120 BPM loop read as
  130.6. Converted to 48k/16-bit on the Mac (ffmpeg swresample — no soxr in that build)
  and pushed to `dust/audio/` as five top-level folders. VERIFY A RATE CONVERSION BY
  DURATION, not by the header: a botched one that only relabels comes out 8.8% short,
  and loops landing on exact bar lengths (1.92s @125, 4.0s @120) is the signal it
  worked. Side effect worth knowing: `ctx.load_sample` now takes its fast path, because
  `convert_sr` no-ops when the rates already agree — the 61st change's resampler is
  dead code for this library.
* Two Mac-sourced-library traps, both live here: **AppleDouble `._*.wav`** doubled the
  apparent file count (5116 of them; Finder-over-SMB filters them, `rsync` does not),
  and these are REAPER renders carrying a **`bext` chunk before `fmt `** — any header
  parser assuming `fmt ` at offset 12 reads 0 Hz. `Mpages.load_wave` walks chunks
  properly and is fine; the naive audit script I wrote was not, which is how it
  surfaced.
* **PRESETS ARE GENERATED AGAINST THE DEPLOYED PARAMSET, NEVER THE REPO.** The device
  was running a build without `grp_layers`/`layer_sel`; authoring from the working tree
  would have written ids the device does not have. The method is reusable and cheap:
  take the first ~343 lines of `tools/uisim/render_pages.lua` (the stub env, up to
  `dofile(MANGLER)` + `init()`), point it at the DEPLOYED single-file build, and
  enumerate `params.list` — you get every id, type, default and range exactly as the
  device builds them.
* **SIMULATE THE LOAD, not just the write.** A pset load fires every param's ACTION,
  and an action that throws there is a black screen, not an error (the redraw gotcha
  above). Replaying norns' own reader loop over each generated file — match
  `"id": value`, tonumber, set, then call `params.action_read` — proved 108/108 apply,
  no unknown ids, nothing thrown. Three values every preset must set deliberately:
  **`dry_wet` = 1** (the engine is `dry*(1-dw).sqrt + wet*dw.sqrt`, so the 0.5 default
  is half LIVE INPUT — a sample-only preset at 0.5 is quiet for no reason), `mix` = 0
  (no tape audio ships), and **every momentary param pinned to 0** — a `1` on
  `print_take` or `chaos_throw` fires its action the instant the preset opens.
* Scene sidecars were written with norns' OWN `tab.save` (fetched off the device) so
  the reference-linking format cannot drift; `tab.load` on the device confirmed all
  five parse. Slot 1 of each bank is the preset as it loaded, so RCL 1 is a way home.
  Partial slots are fine and intended — `apply()` skips ids a slot does not carry.
* **A REMOVED PARAM LEAVES A DEAD MIDI MAPPING, SILENTLY.** `mangler.pmap` still mapped
  CC 100 to `seq_play`, deleted with the sequencer in the 49th change; norns drops an
  unknown id on read, so the pedal simply did nothing and said nothing. Repointed to
  `stop_all`. RULE: when a param is deleted, grep `presets/` and the pmap for its id —
  psets and pmaps name params by id and neither validates.
* STATED, NOT HIDDEN: **the presets have never been heard.** Values are validated and
  in range, sample paths confirmed present, actions proven not to throw — the balances
  are reasoned, not eared.
* DEVICE STATE at the time: sclang restarted 04:45 with the current .sc (30s after the
  file changed), so all the batched engine work IS live — but the last script loaded
  was `buoys`, so **`count: 65` is still unconfirmed and `doc/dev/device-gate.md` is still
  unrun**. Loading preset 1 is a reasonable first step into that gate: if ◇ lights on
  a clean loop, a good part of the signal path has proved itself.

Sixty-seventh change — **the grid's device lessons, and the Launchpad driver, under
test at last (tooling only)**.
* **test_control 136 -> 143**: every grid fix CLAUDE.md records as a device lesson now
  has a test, and all of them HOLD. A release belongs to the surface that took the
  press (hold a pad, change page, release — this is what latched `tape_reverse` forever
  and stranded held note voices); note-offs are not gated on `keys_enable`; two fingers
  on the scene bank; the spine reaches the same param from every page; grid STOP
  silences the layer decks. MUTATION-PROVEN on the one that matters most: routing a
  release by the CURRENT page instead of the press's surface leaves a stale span anchor,
  and the test reads 0.125 where 0.5 was expected — exactly the documented symptom.
* **NEW tools/test_launchpad.lua, 41 assertions.** The Mini MK3 driver is
  device-confirmed but its harness was throwaway. The parts asserted are the ones that
  fail SILENTLY: pad geometry (Programmer mode numbers from the BOTTOM row while the
  grid's y=1 is the TOP — get it backwards and the surface is flipped with no error),
  the full round trip, the semantic palette and its 7-bit ceiling, a monotone brightness
  ramp, the SysEx header checked against Novation's documented frame, and the port
  choice.
* **TWO OF MY OWN TESTS WERE WRONG BEFORE THE CODE WAS**, which is worth recording:
  `LP_HUE` is the RGB table and the NAMES live in `LP_HUE_ID`; and a DAW-only port is
  correctly REFUSED (it lights but never reports a press, so falling back to midigrid
  gives a working grid rather than one that looks alive and does nothing).
* And the DAW-exclusion test only bit once the device names were REAL: tidy names like
  "LPMiniMK3 DAW In" do not exercise it, but a true ALSA name carries a `28:0` suffix
  whose digits match the same "second interface?" heuristic the port choice uses. A test
  written with clean fixtures passed against a mutant that a real device would have
  caught.
* 271 assertions across four harnesses; renders byte-identical; source == dist.

Sixty-eighth change: **design-review fix batch (Lua + tooling, ENGINE UNTOUCHED,
fingerprint STAYS 65; renders: only the 3 LAYERS shots moved, by design)**. A
full-codebase review; every finding verified before fixing, the two sharpest
mutation-proven.
* **◇ was lying again, this time about the layers.** purity() never looked at
  the layer decks, so the mark stayed lit while a deck audibly played over the
  take (proven offscreen: the header was pixel-identical with a playing layer,
  and drive killed exactly the 8 diamond pixels). It now goes dark when any
  deck holds material, is playing, and has level up. Same class as the 61st
  change's dry_wet fix; every NEW audio source must join the mark's checks.
* **The 100ms loop floor could cross a region boundary.** mdeck floored
  `hi = lo + 0.1` PAST the region end, so a loop parked at the far right of
  lay1 would read and record the first 100ms of lay2's material. Clamped
  inside the region by moving the start back; mtape got the same clamp (its
  overflow landed in the 60-120s gap reserved for foundry's cells).
  test_deck 35 -> 37, mutation-proven.
* **take_pset_read now forgets the SNAP memory**, like the other two buffer
  replacers (its own stated rule: whoever replaces the buffer forgets the
  remembered bounds; this was the one path that did not).
* **The layer loops joined the conventions their siblings had**: FINE_IDS
  span scaling covers @lay_move (test_control 143 -> 145, mutation-proven),
  lay rates joined RATE_IDS, layer_sel joined SELECTOR_IDS (the selector
  reads at rest like SLICE/LANE/SLOT; the only render diff, layers.png
  regenerated). TAPE's erase now disarms tape_rec first, like the LAYERS
  erase. The morph's stranded-restore path honours EDGE_PAIRS (widening
  edge first), the rule apply() and the sweep already followed.
* **Dead code removed**: BAND_T/B, the @loop_move SHORT/FULL labels,
  ctx.deck, the unread ctx.pad_cut/pad_pos/pad_len bindings, ctx.pad_count,
  ctx.pass_progress (write-only), SHORT.kb_octave plus the kb_octave flash
  writes no surface ever displayed, mtape's redundant twave_any clear,
  mgrid's unreachable st==nil guard. KEPT deliberately: ctx.record_stop and
  ctx.record_limit (unused on this branch, foundry merge parity) and
  note_one_shot (removing it moves the fingerprint).
* **One law instead of mirrors**: Mtape.gains() is THE deck gain law
  (update_mix sends it, body_MIX draws it); ctx.cut_rec_amp() is the one
  record-meter blend (mpages + mdeck); param_norm resolves and calls
  value_norm. Stale text fixed: mangler.lua's two station counts (now
  thirteen), test_control's header (it DOES share tools/uisim/env.lua).
VERIFIED: luac clean, 275 assertions across the four harnesses, 47 of 50
base shots byte-identical (the 3 LAYERS diffs are the selector-at-rest
footer), source == dist (66 shots total across the 4 variants). Lua-only:
save + reload. The engine RESTART + count-65 device gate is unchanged and
pending.

Sixty-ninth change: **the registry check + the ◇ harness (tooling + list
exports, NO behavior change, fingerprint STAYS 65, all renders byte-identical,
334 assertions total)**. The 52nd change named the structural risk ("three
hand-lists over one registry") and deferred the fix; this retires the defect
class without moving the lists.
* **Membership is now TOTAL.** mscenes gained `SCENE_EXCLUDE` and mmotion
  `MOTION_EXCLUDE`: explicit, reasoned lists of what each machine deliberately
  leaves out (exported beside the includes; EDGE_PAIRS and CHAOS exported
  too). test_control's new section 9 walks the REAL paramset and asserts every
  param is in the list or its exclude, never neither and never both, and that
  no entry names a deleted param. A NEW param now FAILS the harness until
  someone decides — the exact failure mode of the 64th change (LAYERS missed
  purity, FINE_IDS, RATE_IDS and SELECTOR_IDS in one change) can no longer
  ship silently. Mechanical siblings enforced the same way: every
  `*_start`/`*_end` pair must be in EDGE_PAIRS and FINE_IDS; every
  x-unit rate param in RATE_IDS (pitch excepted, its own formatter); every
  ENC_MAP + VOICE_FACE target has a SHORT footer word.
* **Section 10: the shipped presets/pmaps are validated** against the live
  paramset — a pset or pmap line naming a deleted param is silently dropped
  by norns (the dead seq_play CC 100 pedal), so now it fails offscreen.
* **NEW tools/test_purity.lua (41 assertions): the ◇ mark, end to end.** It
  has lied twice (dry_wet default; the layer decks). The harness records
  material into the take, the tape AND a layer, renders the REAL header, then
  flips all 20 reasons the mark must die — every audible source, every hold,
  every buffer writer — asserting the diamond (detected by its exact
  8-lit/5-dark pixel shape) dies and revives each time. Mutation-proven:
  re-introducing either historical lie fails exactly its assertion.
* Seven mutation checks on the classification (a removed exclude, a removed
  FINE entry, a removed RATE entry, a removed SHORT entry, a stale exclude,
  a dead CHAOS target, a corrupted preset id) each fail exactly their
  assertion.
VERIFIED: luac clean, 334 assertions across FIVE harnesses (163/37/52/41/41),
renders byte-identical, source == dist. Save + reload only if deploying; the
engine RESTART + count-65 device gate is unchanged and still pending — it is
the one remaining item no harness can substitute for.

Seventieth change: **deeper review — ◇ misses pan, the engine contract check,
the erase arc under test, doc staleness (Lua + tooling + docs, fingerprint
STAYS 65, all 66 render shots byte-identical, 344 assertions)**.
* **◇ missed `pan`, the third source-shaped miss.** The PLAY voice runs
  Balance2 on `pan`; it is MIDI-mappable and rides scenes, so a recalled
  scene with pan hard left kept the mark lit over an output that is plainly
  not the recording. purity() now tests it; test_purity gained the move
  (41 -> 43) and reverting the check fails exactly its assertion.
* **The engine command CONTRACT is now checkable offscreen** (test_control
  section 11): every add_eng_* id and every `engine.X` call is guarded with
  `if engine[id]`, so a typo'd id was a knob that silently did nothing,
  forever, on the device only. The harness parses the .sc's command union
  (ioKeys + playParams + revParams + explicit addCommands) and diffs the Lua
  side against it. Clean today; a typo'd `rev_locut` mutation fails SIX
  assertions (the classification net catches it too — defense in depth).
* **The K1+K3 erase arc finally has a test** (section 6b): the one
  destructive key path fired from the redraw clock had zero offscreen
  coverage. It now asserts the landing (TAPE erase disarms tape_rec first,
  opens the loop), that no DRY leaks on either release, and the abort zone.
  Writing it caught an interference worth knowing: section 6's key mash
  latches ORBIT (by design) and it captures scenes, so the wander was
  morphing the loop edges under the assertions — background movers must be
  silenced in tests that read params over ticks.
* **The sim's Control:set now range-clamps** like the real one (env.lua):
  an out-of-range params:set was stored verbatim offscreen and refused on
  device, a fidelity gap a harness could hide behind. All 66 render shots
  proven byte-identical after the change.
* **Doc staleness fixed**: engine-map.md's erosion paragraph now describes
  the constant-rate own head and the STOP/level gate (60th/61st changes) and
  the slice voice's note_len bound (61st); device-gate row 6.12's purity
  criterion now includes the tape/layer/pan conditions; stage 9's rows
  renumbered in order. Checked clean: both workflow docs already carry
  HISTORICAL banners, README's page table needs no count.
VERIFIED: luac clean, 344 assertions (171/37/52/41/43), all 66 shots
byte-identical across the 4 variants and source == dist. The device gate
remains the one open item.

Seventy-first change: **robustness pass — malformed audio files (Lua +
tests + docs, fingerprint STAYS 65, renders byte-identical, 350 assertions)**.
A fuzz probe fed ten malformed WAVs to every parser entry point and found two
real defects; both fixed at the boundary, both regression-tested.
* **A data chunk that lies about its size crashed the instrument.** A file
  whose header claims more audio than the file holds (a truncated copy, an
  interrupted download, write_take cut off mid-save) made `read_frames`
  return without honouring its own zero-pad contract; `onset_bounds` and
  `transient_cuts` then indexed nil and THREW — inside the TIGHTEN and CHOP
  param actions, where a Lua error is a black screen mid-set. read_frames now
  zero-fills whatever a short read leaves uncovered. Mutation-proven (3
  assertions), but only after sharpening the test file: a PARTLY truncated
  file passed the unfixed code by reading STALE values from the reused L/R
  tables — the crash needs the very first read to come back empty. That
  subtlety is written into the test.
* **A corrupt rate header was a disk bomb.** `convert_sr` sized its output
  from `frames / (in_sr/sr)`: a wav claiming 1 Hz would expand 4800 frames
  into 230M output frames (~921 MB, minutes of work). The unfixed behaviour
  ran until killed when probed. Two fences now: convert_sr REFUSES an
  implausible declared rate (outside 4 kHz..384 kHz) at its own boundary —
  an opt-in cap is protection a future caller forgets — and it takes an
  optional `max_secs` output cap, which `load_sample` passes as BUF_SECS + 1:
  converting past what the buffer can hold was pure waste even for honest
  files (a 30-minute DJ mix used to convert in full for 60 seconds kept).
* All ten fuzz shapes (empty, non-RIFF, header-only, truncated fmt, zero
  channels, zero bits, zero/1 Hz rates, a 4 GB chunk-size claim, a lying data
  chunk) now degrade to nil returns, never a throw.
* **Measured today, offscreen (Mac, sim, draw+grid stubbed to no-ops):** the
  allocation-free hot path HOLDS at all 13 pages under a loaded state —
  0.000–0.003 KB garbage/tick (worst PADS), 61–160 µs/tick. The 5th change's
  claim, re-verified at 2.6x the page count.
* **doc/dev/layers.md now records the merge's real conflict**: the regions merge
  cleanly but `foundry`'s audition claims softcut voices 3/4 — layer 1's here,
  with all six voices taken — so the audition must borrow a pair on merge.
  The buffer planning never solved that half, and the doc now says so.
VERIFIED: luac clean, 350 assertions (171/37/58/41/43), renders byte-identical,
source == dist. The device gate remains the one open item.

Seventy-second change: **the pset restore repaints every strip + the delay
line reaches 2s (Lua + ONE engine constant, NO new command, fingerprint STAYS
65, all 66 render shots byte-identical, 365 assertions)**.
* **A restored loop no longer plays under a blank picture.** Lua cannot read
  the softcut buffer, but the wav a pset restore reads FROM is right there —
  the tape and both layer decks now hand it to a repaint. mpages' async fill
  became ONE queue serving every strip (the take, the tape, the deck bins):
  fills for different targets coexist, a fill for the same bins table
  supersedes its queued one, and each clear cancels only its OWN strip's fill
  (a CLR must stop the very repaint that would redraw what it erased, and
  nothing else). load_wave keeps its exact take semantics on top of the
  shared queue_fill. Wiring mutation-proven in test_deck for BOTH decks —
  mtape's restore is asserted there too, so the sibling this module has
  deliberately not absorbed cannot drift.
* **DelayC 1s -> 2s** (the one ceiling worth raising): a half-note sync now
  fits down to 60 BPM instead of silently clamping below 120. The spec, the
  sync clamp and the footer format follow the line; ~0.75 MB of server
  memory; an ARG CONSTANT, not a new command — count STAYS 65, and the
  change rides the SAME pending RESTART as everything since the 48th batch.
  Gate addition: sync 1/2 at 60 BPM and hear a true 2s repeat.
VERIFIED: luac clean, engine parens balanced, 365 assertions
(173/46/62/41/43), all four mutations fail exactly their assertions
(each deck's missing repaint, the sync clamp left at 1s, the supersede
removed), renders byte-identical across the 4 variants, source == dist.

Seventy-third change: **the design-review batch from the play-test voice memo
(Lua + presets + tooling, ENGINE UNTOUCHED, fingerprint STAYS 65, branch
`layers`)**. The report was "running scenes resets the take window and it takes
a long time to hear the buffer again", plus asks for easier resampling, layer
loading, deeper presets, dead-code cleanup. Everything below is Lua or data:
save + reload. The engine RESTART for count 65 is unchanged and still pending.
* **THE WINDOW RESET, root-caused and fixed at BOTH ends.** pos_start/pos_end
  ride scenes by design, so any scene captured while the window was the full
  60s buffer reopened ~56s of silence over a short take on recall. Worse, the
  SHIPPED presets baked it in twice: every pset carried pos_start 0 / pos_end 1
  AFTER the sample_file line, so the menu load (params:read fires actions in
  FILE order, no bang after; verified against norns source) snapped the window
  to the sample and then overwrote the snap back to the full buffer, and every
  scene sidecar's slot 1 did the same on RCL 1. Fix one, the runtime clamp:
  mscenes' clamp_stored() caps a STORED window edge (recall, safe restore,
  morph target) at C.take_len, the content high-water mark. Beyond it is
  silence by definition, so the clamp can only remove silence. Live values and
  the morph's exact-home restore stay verbatim (morph_from bypasses it), and
  the clamp stands down with no material or full material. Fix two, the data:
  every shipped pset and scene slot dropped the window pair entirely (the
  sample snap is now the only writer), and section 10 of the control harness
  FAILS if the pair ever returns. Both mutation-proven; the pset fix proven by
  replaying norns' reader loop (pos_end stays 0.0333, was 1.0).
* **Presets canonicalized and deepened.** presets/mangler-0N.pset now carries
  the FULL current paramset (the old set stopped at 108 ids, so the set the
  normal `mangler` deploy can actually load never staged the layer decks), a
  sixth preset (LAYERS BED) joins it, and slot 1 of every scene bank is a FULL
  capture over SCENE_RECALL_IDS (78 ids) instead of a 15-id partial, so RCL 1
  is a real way home. The layN_file params are pinned to the audio dir (empty)
  in every pset. Scene sidecars regenerated in the exact tab.save reference
  format (verified against norns tabutil). The harness now also validates the
  scene SIDECAR ids (they were never checked; apply() drops unknown ids
  silently).
* **Layers load files now.** lay1_file/lay2_file (params:add_file, grp_layers
  17 to 19) drive ctx.layer_load: off-rate files go through convert_sr first
  (per-deck temp so it cannot race the take's), Mdeck.load_file clears the
  region, reads stereo in one call or a MONO file into both sides, snaps the
  loop to the file length (Mpages.wav_info, the new header-only channel and
  duration probe) and repaints the strip. Mdeck.pset_read's no-wav branch now
  reloads a named file instead of clearing (the file action may not re-fire
  when the value is unchanged); an EMPTY file param still clears, the tape
  rule. The LAYERS erase forgets the file param like clear_recording forgets
  sample_file. Classified in SCENE_EXCLUDE and MOTION_EXCLUDE.
* **Stations reordered by FAMILY + the page-name pop.** PAGES is now TAKE
  VOICE EROSION · TAPE LAYERS · FILTER DELAY REVERB · MIX · PADS MOTION SCENE
  ORBIT (the last three used to sit appended at the tail in build order,
  history not a map). All dispatch is name-based so nothing else moved. E1
  arms ctx.page_flash (~0.7s) and mpages draws the destination's name BIG and
  centered in the footer-swell framed-box idiom; the render suite's goto_page
  runs the pop out so shots depict the settled page. LAYERS also grew the
  "SRC WET" flag (cut_source is ONE global softcut send, so the tape's source
  knob governs what the layers record; that must not be a hidden mode).
* **Grid fixes from review, both mutation-proven paths.** draw_layers_ws used
  a CONTAINMENT LED law while draw_main_ws uses OVERLAP, so a layer loop
  narrower than one eighth was entirely dark on its own row (@lay_move and
  MIDI park loops at arbitrary fractions; grid-set spans land on eighths,
  which is why it never showed). Now one law. And slice_key wrote start-then-
  end unconditionally, violating the widening-edge-first rule every other
  edge writer follows; a span right of the old one crossed the pair for one
  write and the 100ms floor turns a crossed pair into a head jump.
* **Dead code out** (all call-site-verified by the review agents, harness
  green): mmotion's clear_all export (0 callers since the NU redesign) and
  the write-only last_fire field; mpages' 8 stale SHORT keys, 18 stale FULL
  keys and 7 fmt_value arms stranded by the NU-1 banking deletion (none
  reachable: SHORT's live key set is ENC_MAP + VOICE_FACE + MOTION_IDS); the
  vacuous nb >= 1; erosion_tick/body_EROSION re-deriving the window law by
  hand (now window_bounds, the bound upvalue); layer_strip reaching text_w
  through C.font.
* TESTS: control 173 to 184 (section 12, the window clamp, driven through a
  real simulated take; the sidecar and no-window-pair checks; the narrow-loop
  LED), deck 46 to 55 (load_file stereo/mono/region, the pset file fallback).
  Mutations: neutering clamp_stored fails exactly its 2 assertions; the old
  containment LED law fails exactly its 1.
* VERIFIED: luac clean, 385 assertions across the five harnesses
  (184/55/62/41/43), all 66 shots source == dist across the 4 variants
  (base/empty/grain/filter), gallery regenerated (18 pngs, new page indices),
  the page pop and the SRC flag eyeballed via probe renders. READMEs updated
  (family table, resample workflow, layer loading, the stale "44.1k plays
  sharp" line, presets story). DEFERRED as user decisions, not built: page
  MERGES (fewer stations), E1 wrap-around, a one-key layer BOUNCE gesture,
  auto-WET while a layer records.

Seventy-fourth change: **eleven stations, the layer bounce, FX scenes, and the
tape on the deck mechanics (Lua + tooling, ENGINE UNTOUCHED, fingerprint STAYS
65, branch `layers`)**. The "do all these improvements" batch; everything
offline-provable was built, and the two engine wishes (spawn/free delay, true
STOP) stay parked — more untested SC on the ungated pile breaks invariant 3.
Save + reload; the RESTART for count 65 is unchanged and still pending.
* **PAGES 13 to 11 — two pages became surfaces on the pages they always
  belonged to, losing NO reach.** EROSION only ever worked in PLAY mode (the
  engine erodes in \mangler_play alone; its page said so in words). Its
  controls are now VOICE's PLAY-mode alt pair — which was a REDUNDANT copy of
  scan/pitch there, since the PLAY face already is scan/pitch — and VOICE K2
  is mode-contextual: HEAL (the erode+regen throw) in PLAY, FRZ elsewhere
  (pv_freeze is inert in PLAY). GRAIN/WARP/PV keep alt scan/pitch, so pitch
  stays encoder-reachable under every face. SCAR retired to the erode knob.
  The GEN counter, pass-progress line and fuzz now draw INSIDE the PLAY
  texture (two-pass fill so every pixel gets its own level; the erosion state
  moved ABOVE body_VOICE — a later local would silently read as a global, the
  65th change's lesson). ORBIT's knobs are SCENE's alt pair (drift + reach);
  scene_recall_mode moved to PARAMS-only (set-and-forget config lost its
  encoder to a performance knob, its readout stays on the page); orbit RUN =
  the param (footswitch), a new grid pad on the scene workspace row 6 x6, and
  a blinking ORBIT chip on the page; CAP during a wander already redirected
  to the first empty slot, so no key was needed. All page dispatch was
  name-based, so nothing else moved. Body-section header numbers renumbered.
* **The layer BOUNCE — resampling is one key.** New `layer_wet` toggle
  (default ON, grp_layers 19 to 20): while ON, arming ANY layer throws the
  softcut record source WET (the processed engine output) and disarming
  restores the knob. ONE writer (`ctx.update_cut_source`) resolves the
  effective source from `ctx.eff_cut_source()`; the cut_source action, the
  layN_rec actions (source settles BEFORE the head opens on arm; head closes
  before restore on disarm) and layer_wet all funnel through it. The TAPE and
  LAYERS "SRC WET" flags and the record-meter law (`cut_rec_amp`) all read
  the EFFECTIVE source, so the override is never hidden — including that the
  tape records wet too while a bounce runs (one global send, stated). OFF =
  the decks follow cut_source exactly as before.
* **FX-only scenes (Octatrack-style).** `scene_scope` option ALL/FX
  (grp_scene 10 to 11): CAP with FX stores only SPACE_IDS (filter, drive,
  delay, reverb, shimmer), so a slot becomes an effects preset that recalls
  and morphs OVER whatever material is playing. apply() always skipped
  missing ids, so partial slots were legal — this makes them a gesture. say()
  reports "SAVED n FX". Both new params classified (SCENE_EXCLUDE +
  MOTION_EXCLUDE).
* **The tape now runs on the DECK MECHANICS — proven, not hoped.** mdeck's
  p() honors a per-deck `keymap` (the tape's ids predate the layN_ scheme and
  ids are never renamed), update_rec grew the freeze hold (inert for decks
  without a freeze key) and a `pre_default` (tape 0 = REPLACE; `0 or 1` is 0,
  Lua truthiness). mtape's update_tape_rate/rec/loop and clear_buffer are now
  one-line delegations through a TAPE descriptor that is deliberately NOT
  registered in Mdeck.decks — its level law (the MIX crossfade), pset files,
  phase events and lifecycle stay mtape's own, and mtape receives the module
  via `Mtape.init(ctx, Mdeck)` because norns `include` has NO cache and a
  second instance would split the deck walks. EQUIVALENCE PROOF: the softcut
  call stream over a 146-line state matrix (4 rates x 2 directions, rec x
  freeze x pre, six loop shapes incl. crossed/degenerate/far-right, clear)
  captured before and after the fold, byte-diffed EMPTY. What remains
  deliberately un-folded: level/pset/phase/display — gated on the device
  pass, as the 64th change ruled.
* TESTS: control 185 to 192 (section 13 — the merges: alt reach in both
  modes, the contextual K2 punch, GRAIN keeps pitch, the grid orbit pad;
  section 14 — the bounce observed at the audio sends incl. the layer_wet=OFF
  opt-out, and FX scope proven behaviorally: recall restores the filter and
  does NOT touch scan). deck 55 to 66 (the tape's delegated mechanics:
  REPLACE default, freeze hold, the floor inside 0-60s, crossed sort,
  region-scoped clear). 404 assertions total (192/66/62/41/43).
* VERIFIED: luac clean, all five harnesses, 66 shots source == dist across
  the 4 variants, suite gained VOICE_ERODE + SCENE_ORBIT (rendered LAST in
  the scenario — the orbit rewrites params, nothing may render after it),
  gallery regenerated for 11 pages (erosion.png/orbit.png replaced by
  voice-erode.png/scene-orbit.png), both new surfaces eyeballed. README:
  11-station table, the bounce as the default resample story, orbit/erosion
  notes rewritten as surfaces, capture scope documented.

Seventy-fifth change: **the parked ENGINE work — spawn/free delay + S23 Batch B
true STOP + clear-is-silence (ENGINE + Lua, fingerprint STAYS 65 — verified by
parser: (ioKeys 15 U playParams 26 U revParams 14 U delayParams 3) = 54, + 11
explicit = 65; parens/braces/brackets balance 0 — UNTESTED, no sclang here,
rides the SAME pending RESTART; gate = doc/dev/device-gate.md stage 10, added)**.
User-directed ("do the engine work"); written with the same static discipline
as the 48th-63rd engine batches.
* **The delay is now a spawn/free synth** (`\mangler_delay`, `updateDelay`),
  the split the 52nd change priced and parked. Mirrors the reverb exactly:
  io sends the post-drive wet on dlySendBus, reads the echo back via
  InFeedback on dlyRetBus (one block late; the REGENERATION loop lives inside
  the delay synth, so repeat spacing stays exact), and keeps the equal-power
  crossfade + lag in its own graph (the dub duck is the point; the reverb
  stays a send). io lost its LocalIn/LocalOut and DelayC entirely. delayParams
  = {delay_time, delay_fb, delay_mix} route like revParams; delay_mix stays in
  ioKeys TOO (the crossfade) and the union is unchanged → count 65. THE GATE
  IS NOT PLAIN mix>0: the synth also stays alive while `delay_fb > 0.9`
  (curved; ~0.87 on the knob) so the dub gesture — INF, then KILL, then
  un-KILL — gets its spinning loop back instead of losing it to the free. In
  the DEFAULT state (mix 0, fb ~0.48) the synth is gone: the CPU the delay
  cost at rest is reclaimed, same as the reverb split. `\mangler_delay`
  accepts an unused delay_mix arg so the generic per-key .set never names an
  unknown control. ACCEPTED TRADES, stated: raising mix from rest starts an
  EMPTY line (echoes of what plays from then on, not before); automating fb
  high->low at mix 0 frees the line mid-hold.
* **S23 B1, true STOP.** The engine half is ONE multiply in winRead: the read
  head's Phasor increment gains `(run > 0.001)` where run = the deck `level`
  (all five defs pass it — level was already fanned to playParams by the 61st
  change for the erosion/regen heads; this extends the SAME "silent deck =
  stopped deck" law to the READ head). Under STOP the drone head freezes and
  the play_phase poll stops sweeping; START resumes from the exact spot.
  STATED CONFLATION, same as the write heads: a MIX thrown fully to tape also
  lands level at exact 0, so a fully-thrown-away deck pauses rather than
  spinning unheard (gate row 10.7 asks for an ear verdict; the alternative is
  a new command). The Lua half: the stop_all action now re-sends the tape and
  layer rate/rec laws, which fold `(1 - stop_all)` in Mdeck.update_rate/
  update_rec (shared with the tape through the 74th change's fold — ONE edit
  covered all three decks); every head glides to 0 on the existing slew and
  they stop AS ONE, so the decks' relative drift survives a stop/start (MUTE
  alone still keeps heads moving). The engine record head pauses too:
  `engine.rec` is gated on stop in BOTH the rec action and the stop action
  (param stays armed; arming while stopped waits for START; the window
  bookkeeping still runs against the frozen head, so the arm position is
  exactly where START resumes).
* **S23 B2, clear is silence.** The engine `\clear` now frees + respawns both
  FX synths — their internal state IS the delay line and the reverb/shimmer
  recirculation, so the restart is the flush and nothing rings on with the
  erased material. `ctx.clear_recording` zeroes `regen` first (it would
  re-record the output — monitor + tails — straight into the freshly erased
  buffer). And a truth fix the STOP work exposed: `erosion_tick`'s GEN
  counter now pauses when the deck is silenced (`(C.mix_gains()) > 0.001`) —
  the engine's write head has gated on level since the 61st change, but the
  Lua counter kept counting through a STOP.
* TESTS: control 192 → 204 (section 15: STOP halts all six softcut voices,
  pauses the armed engine head, an arm-during-stop waits, START restores
  tape + layer rates and the head; the section-11 contract parser gained
  delayParams so delay_time/delay_fb still resolve as real commands). deck
  66 → 72 (the stop gate on a layer and, through the delegation, the tape).
  422 assertions total (204/72/62/41/43).
* VERIFIED: luac clean, .sc delimiters balanced, count 65 by parse, all five
  harnesses green, all 66 shots byte-identical to the pre-engine-work run AND
  source == dist across the 4 variants. engine-map.md rewritten for the delay
  split + the stopped-head law; spec §S23 Batch B marked BUILT (count note
  63 → 65); device-gate.md gained stage 10 (delay character, %CPU at rest,
  the dub hold, true STOP incl. the 10.7 ear verdict, clear kills tails).
  DEPLOY: ENGINE change — rsync, SYSTEM > RESTART, confirm `count: 65`, then
  stage 10 rides the same walkthrough as everything since the 48th batch.

Seventy-sixth change: **four performance psets (7-10) + the loop-restore fix
they exposed (Lua one-liner + preset DATA, ENGINE UNTOUCHED, fingerprint STAYS
65)**. Asked for "a pset that uses the two layers to the max" plus "3 psets
that ezbot would add" — the live dub-techno / resample-looping workflow.
* **THE FIX FIRST — designing the preset exposed it.** Mdeck.load_file always
  re-snapped the loop to the file, and the PSET restore path calls it — so a
  pset (or the performer's own saved session) with a CUSTOM layer loop lost it
  to a full-file re-snap on every load. load_file gained `keep_loop`;
  pset_read passes true (params:read already restored the authoritative loop
  points), the interactive path still snaps. test_deck 72 to 74, asserted on
  the reload path.
* **Preset 7 LAYER DRIFT** — the layers-to-the-max one, possible only since
  layN_file rides the pset: the 115 drums as the take, the music box loaded
  INTO L1, the 128 drone into L2 at 0.9x, three loop lengths drifting;
  scenes: layers alone (sc_level 0) · half drift · the box chopped to a
  ~1.2s stab. **8 DUB THROW**: the delay as the instrument (dotted-eighth at
  the material's 128, fb 0.55, dark DFM1 at 5.5k), empty decks staged as the
  looper bed for the wet bounce; scene 2 IS the throw (fb 0.85, mix 0.5,
  cutoff 2.5k) — recall it and morph home. **9 RESAMPLE RIG**: GRAIN mangle
  on the 97 break, print_len ~2 bars, decks waiting; scene 3 recalls CLEAN
  PLAY (mode is SWITCH, lands last) so the loop is mangle → arm a layer →
  clean → play over the bounce. **10 SLOW ORBIT**: the Am atmos at scan 0.5,
  erode 0.12, its own copy an octave lower in L2 (same file, rate 0.5 — the
  other atmos is Bbm and would clash), shimmer + 12s tail, orbit staged at
  rate 22 / reach 0.35 with mood poles in slots 2-4 (tap RUN to wander).
* GENERATION RULES, all enforced by the generator (scratchpad gen_presets):
  values driven through the LIVE paramset and read back (spec-valid by
  construction); momentaries asserted 0; mix pinned 0, dry_wet 1; NO window
  pair; loaded decks' loop pairs OMITTED (the snap owns them; the keep_loop
  fix is what lets a user's own saved loops survive instead); slot 1 = a full
  74-id capture DROPPING the window AND layer-loop pairs (a stored 0/1 would
  re-open a loop onto the silent rest of a region — the window trap's
  sibling); sample paths ONLY from the six device-proven library files, never
  guessed. Presets 1-6 regenerated too: they gained the layer_wet and
  scene_scope lines born after their last generation, and their slot 1s
  dropped the layer-loop pairs (78 to 74 ids).
* VERIFIED: preset 7 replayed through norns' reader loop end to end with a
  local wav standing in for the three library files — 123 lines apply, no
  action throws, the take window AND both layer loops end snapped (the
  pset_read reload keeps them). Harness section 10 now loops presets 1-10 in
  both sets (24 files incl. pmaps and 20 sidecars, ids + no-window-pair).
  424 assertions (204/74/62/41/43), renders byte-identical, source == dist.
  STATED: like every shipped preset, these have never been heard — balances
  are reasoned (tempo-matched delay times, the plateau law, the bounce
  default), not eared. Lua half: save + reload; the engine RESTART for count
  65 (75th change) is unchanged and still pending.

Seventy-seventh change: **the layers become a looper, and the sample path stops
throwing bits away (Lua + three ENGINE edits, fingerprint STAYS 65 by parse, 3 of
the 66 prior render shots changed on purpose, 473 assertions)**. Asked for "a snap
function for the layers" and "higher quality sound"; the engine was reported
running well but `count: 65` is still unconfirmed, so the .sc edits are small,
targeted and add no command.
* **A FRESH LAYER RECORDED INTO A 60-SECOND LOOP.** `lay*_start`/`end` default
  to 0/1, so the first thing you played on a layer came back once a minute. The
  tape has had the loop-pedal law since S3 (arm opens the loop, disarm snaps it
  around the pass and jumps the head to its start) and the layers, added later
  in the same shape, never picked it up. `Mdeck.arm_loop`/`close_loop` land it,
  gated on `d.any` so a deck that already holds audio overdubs into the loop it
  has instead. That distinction IS the looper: the first pass defines the length,
  every pass after it stacks. The erase calls `abort_loop` first so wiping a deck
  cannot snap a loop around material it is about to destroy.
* **SNAP puts the length on a grid.** A hand-played loop is never the length you
  meant, and two decks at 3.97s and 4.02s walk apart inside a minute. The
  reference is the OTHER deck if it holds audio, else the take's window, else a
  bar of the clock; the ratio is chosen in LOG space (a linear nearest pulls
  everything upward); only the loop END moves, so it stays undoable by hand like
  TIGHTEN. Closing a record pass offers the loop to the same code with a **6%
  tolerance**, so a near miss rounds hands-free and a length you clearly chose is
  left exactly as played. `lay*_snap` are MOMENTARY params (footswitch, grid row
  6 pads 4/5, PARAMS) because both LAYERS key slots are taken and **K1+K2/K1+K3
  are global with zero page claims** (NU-1's law) - the `pad_chop` precedent.
* The page prints the selected deck's **loop length in seconds** beside its rate,
  and a snap says what it did over that row for ~1.2s. Needed because a snap that
  finds the loop already on the grid moves NOTHING on screen, which is the 36th
  change's lesson exactly. Chip measured at 111px worst case against the 124px
  limit (`L2 00.00>00.00S 2/3 x TAKE`, brute-forced over every ratio label,
  reference and two-digit second); the pocket takes the WHOLE row (a pocket cut only behind the words left
  the seconds and the rate peeking out either side, which read as garbage). NB
  `ptext`'s y is the TOP row, not a baseline: the 1x font occupies y..y+4, so a
  pocket for text at y=12 is rows 11..17.
* **`lay*_fade`** (the loop seam, was hardcoded 20ms) and **`lay*_width`** (0
  collapses a deck to the centre) are now per-deck controls, moved out of
  `M.start` into `update_all`. grp_layers 20 -> 26.
* **THE SAMPLE PATH WAS 16-BIT END TO END, and one link actually lost data**:
  `convert_sr` wrote 16-bit, so an off-rate 24-bit sample was truncated before it
  ever reached the buffer. Now `convert_sr` writes 24, `write_take` is `int24`
  (the buffer is 32-bit float; every pset round trip re-quantised the take), and
  `interleave_wav` reads the depth from the header and splices whatever it finds
  instead of demanding 16. An on-rate file was always fine (readChannel takes any
  depth) - this is specifically the import/persist/export chain.
* **The resampler is a windowed sinc, not Catmull-Rom cubic.** Cubic has no
  stopband, so a 96k or 88.2k file folded everything above 24 kHz straight into
  the audible band. 16 taps at unity cutoff (widening as 1/cutoff when
  downsampling), 512 phases, Blackman, each phase normalised to unity DC gain (an
  unnormalised kernel gains differently per phase, which is a whine at the phase
  rate, not a rounding error). Asserted by VALUE: a 30 kHz tone at 96k converts
  down to rms 0.0052; real cubic on the same file leaves it at 0.4834. MEASURED
  attenuation across the band, as the level an alias returns at: 26k -13 dB,
  30k -40 dB, 36k -75 dB, 40k -85 dB, against cubic's -0.2 dB everywhere. So the
  deep stopband starts around 1.5x the cutoff and the transition above it is
  wide; what leaks lands at 22 kHz and up. Cost MEASURED per SOURCE RATE, because
  the kernel widens as 1/cutoff and so DOWNsampling is the expensive direction:
  10s of stereo on a dev Mac is 44.1k 0.68s (1.9x cubic), 88.2k 1.17s (2.3x),
  96k 1.25s (2.5x), 192k 2.34s (3.2x). A Pi will take tens of seconds for a long
  file, and longer coming down than going up. Imports already yield, and the device library is
  pre-converted, so this is the off-rate path only.
* **ENGINE, three edits, no new command:** (a) the record and regen arms now tap
  the mix **before the master Limiter**. A limiter that looks ahead delays its
  output by the lookahead, so blending it with the undelayed input at any middle
  `resample` summed a signal with a 10ms copy of itself and printed that comb
  into the take permanently. This is the "resample-blend comb" the 50th change
  parked as needing an on-device delay measurement: the delay is the Limiter's
  own constant, so there was nothing to measure. The record-safety Limiter at
  0.99 still bounds the buffer, so regen stays as convex as it was. (b) + (c)
  `softclip` -> `tanh` in the delay feedback and the shimmer loop: softclip has a
  derivative kink at its knee and a loop applies it every pass, so breakup builds
  up harsh. Stated trade: tanh leans in earlier, so a slammed repeat warms rather
  than fraying, and a hold may sit lower than it used to.
* **NOT done, and why:** anti-aliasing the `drive` stage. It needs oversampling,
  which stock SC cannot do inside a graph, and the band-split alternative
  (saturate below a crossover, pass the top clean) sums an LR4 allpass against
  the clean arm in the middle of the drive knob - a near-total cancellation at
  the crossover. Making the clean arm allpassed too fixes the comb but ends the
  bit-true bypass at drive 0 and runs four filters always. Not worth it for a
  knob that defaults to 0.
* TESTS: control 204 -> 220, deck 74 -> 93, wav 62 -> 76 (473 total). Nine
  mutations, each failing exactly its assertions: the kernel cutoff pinned to 1;
  `arm_loop` without the `d.any` test; `close_loop` without the head jump; the
  take outranking the other deck as reference; the ratio compared in linear
  space; the automatic pass without its tolerance; SNAP moving the start instead
  of the end; a degenerate deck offered as a reference; a fabricated loop
  instead of a refusal. The decline case needed an EMPTY deck twice, so the
  harness drives the real K1+K3 erase between them.

DESIGN-REVIEW PASS on the same change (five fixes, two of them real defects,
both PROVEN reachable by probe before being fixed and mutation-proven after):
* **SNAP was a silent no-op when the other deck's loop was collapsed.**
  `loop_secs` floors at softcut's 100ms, so a deck with its edges together
  returned exactly 0.1 and satisfied the `ref <= 0.1` guard, which returned
  without moving anything and without printing. The 36th change's whole lesson.
  Fixed at the SOURCE, not the symptom: `snap_reference` now skips a degenerate
  deck, so the invalid reference is never offered rather than coped with.
* **SNAP fabricated a result and named a grid it was not on.** With the loop
  parked at the region end, the halve-until-it-fits loop plus a `max(len, 0.1)`
  floor produced a 100ms loop, and the message reported `already 1/8 x BAR
  (0.100s)` when 1/8 x BAR is 0.25s. It now REFUSES out loud (`NO ROOM TO
  SNAP`, with the maiden line naming the room left and what to do), and every
  other report reads the landed length back out of the params rather than
  reporting what it asked for.
* **"snap" meant two things one screen apart.** This codebase has used it for
  "fit the bounds to the material" for fifteen occurrences (`snap_window`,
  `snap_mem`, "loop snapped"), so the loop-pedal trio was the one to move:
  `arm_snap`/`close_snap`/`abort_snap` -> `arm_loop`/`close_loop`/`abort_loop`.
  Pure rename, docs repointed. That fixed the CODE collision only; the
  user-facing one is still live and is now stated rather than hidden (see the
  second review pass).
* **The message mechanism was a second implementation of mscenes' `say`.**
  Different state shape (deadline vs timestamp), different liveness expression,
  different picture. The state shape and liveness now MATCH mscenes so a shared
  `ctx.say` is a mechanical extraction later; the PICTURE stays separate on
  purpose, with the reason written where the next reviewer will ask (`chip()` is
  right for "SAVED 2" and a 111px glare for a sentence). The extraction itself
  is recorded, not applied: it touches mscenes and body_SCENE, outside this
  feature.
* `snap_reference` and `layer_say` were on `ctx` with one caller each, defined
  in the same file twenty lines away. Now file-locals; `layer_snap` and
  `layer_quantize` stay on ctx because mdeck and the param actions reach them.
* Three claims I wrote were untrue and are corrected against measurements
  (above): the "-74 dB stopband, under the 24-bit floor" comment (-74 dB is
  nowhere near a -144 dB floor, and 16 taps only reach it at 1.5x the cutoff),
  the gate's "a minute of audio takes a few seconds", and a test comment citing
  a cubic number that had never been run with cubic. `doc/dev/layers.md` still
  called LAYERS "page 13"; it is page 4 since the family regrouping.
* NOT fixed, recorded as decisions: `lay*_width` has no on-screen tell (a
  collapsed deck looks identical to a wide one) - `pan` has the same gap, so
  this matches the sibling rather than breaking the audibility rule; and
  mpages.lua holds the drawing AND the whole wav layer, a real "and" in one
  file, but moving it costs a new module plus the harness lift machinery that
  three tools point at.
* RENDERS: the SNAP block adds 22 ticks to the scenario, which shifts every
  downstream shot's animation phase. Padding HEAD's scenario with the same 22
  ticks collapses all of it: exactly the **3 LAYERS shots** differ (the loop-
  seconds readout replacing the decorative deck count) plus the new LAYERS_SNAP.
  67 shots, source == dist, layers.png regenerated.
* STYLE: the global no-dash rule was applied to every line this change adds,
  including the code comments. The surrounding files are full of em dashes from
  earlier sessions; new text does not add more.
* DEPLOY: **ENGINE change - rsync, SYSTEM > RESTART, confirm `count: 65`**, then
  `doc/dev/device-gate.md` **stage 11** (added) rides the same walkthrough as
  everything since the 48th batch.

SECOND DESIGN-REVIEW PASS on the same change (no behaviour changed; three
measured claims were wrong and are corrected against re-runs, two duplicates
retired, one duplicate named instead of retired).
* **The tape's loop-pedal law is a SECOND implementation and is now named as
  one.** mdeck grew `arm_loop`/`close_loop` for the layers; the tape has run
  the same law inline in the `tape_rec` action since S3, on a deck that already
  delegates rate, rec, loop, clear and jump to that module. They have already
  drifted: the tape gates on `tape_pre == 0` where mdeck gates on `d.any`, its
  minimum pass is 0.005 normalized (300ms of 60s) where mdeck's is 100ms, and
  it has no quantize hook. NOT folded, on the 74th change's own rule: this is
  one of the few paths confirmed on hardware, folding it also means making
  `TAPE.phase` live (a display stub today), and rewriting a proven path before
  the device gate is the wrong order. The reason and the three differences are
  written in lib/mtape.lua beside the delegation list, and mangler.lua's copy
  points back at it. Change one, change both.
* **The import budget quoted the path this change is NOT for.** "1.9x cubic"
  is 44.1k -> 48k, where the kernel is 16 taps at unity cutoff. `half` widens
  as 1/cutoff, so DOWNsampling costs more, and downsampling is the entire
  reason the sinc replaced the cubic. Re-measured (10s stereo, dev Mac): 44.1k
  1.91x / 0.68s, 88.2k 2.28x / 1.17s, 96k 2.49x / 1.25s, 192k 3.19x / 2.34s.
  Gate row 11.12 and the mpages comment now carry the table, and 11.12 asks for
  a 96k file specifically, because 11.11 already does.
* **Two more numbers re-run rather than trusted.** The chip is 111px worst
  case, not 105 (`L2 00.00>00.00S 2/3 x TAKE`, brute-forced over every ratio
  label, reference and two-digit second; still inside the 124px limit, so
  nothing clipped). And the headline said "all 66 prior render shots
  byte-identical" while this entry's own review-pass bullet said 3 differ: the
  bullet was right, 3 changed on purpose.
* **`doc/dev/engine-map.md` still described the softclip this change removed** from
  the delay feedback loop, two paragraphs from the lines this change edited.
  It is the plain-words map of every engine decision, so it has to follow the
  engine. (`doc/dev/spec.md` names softclip twice more, at S15's gate criterion and
  in the S23 planning text; both are per-stage HISTORY superseded by
  doc/dev/device-gate.md, so they are left as the record of what was decided then.)
* **SNAP names two gestures and both are user-facing.** The first review pass
  renamed the internals and recorded that "the user-facing SNAP key is the
  quantize". That is backwards: TAKE K3's on-screen word is SNAP and it is
  `snap_window`, fit the window to the material; the loop quantize has no key
  at all, by design. The code collision is gone and the product one is not, so
  README and doc/dev/layers.md now say so where each gesture is introduced. A
  rename of the new one is a product call, not a review fix.
* **`body_LAYERS` hand-rolled `ptext_c`** four lines below its own call to it,
  and dropped the helper's `+ 0.5` rounding on the way. One line now.
* **Two dead `SHORT` keys**, `lay1_fade`/`lay2_fade`. SHORT is read only for
  the current page's encoder ids and MOTION lane names; these are neither, and
  their three siblings on the same MOTION_EXCLUDE line (`tape_fade`,
  `warp_overlaps`, `grain_shape`) carry no SHORT entry either. The 73rd change
  deleted 8 stale SHORT keys for exactly this; two grew back in one change.
* `layer_snap`'s `if ref <= 0.1 or cur <= 0 then return end` was unreachable
  once the first review pass moved the check into `snap_reference` (which now
  skips a degenerate deck), and it was a SILENT return, the one shape that
  bullet had just eliminated. Deleted; `snap_reference`'s header carries the
  guarantee instead. `d.arm_phase` is now named in `M.new`'s shape comment (a
  `= nil` field would create no key). A draft comment left standing above its
  own rewrite in test_control.lua is gone.
* NOT changed, deliberately: `layer_snap` and `close_loop` both jump the head
  after a quantized close. It reads as redundant but neither is: SNAP fired
  from a footswitch must move the head itself, and `close_loop` must move it
  when the tolerance DECLINES the quantize and `layer_snap` returns early.
* VERIFIED after the pass: 473 assertions across the five harnesses, `luac -p`
  clean on every file, engine delimiters balanced, **command count still 65 by
  parse**, 67 shots source == dist across the 4 variants, dist a faithful
  `amalgamate.lua` rebuild, gallery current.

WORKFLOW CODE REVIEW on the same change (22 agents, 24 verified findings, 14
distinct). Eight defects fixed, all eight mutation-proven, all eight invisible
to the harnesses as they stood. The cluster is the new loop-pedal law meeting
states no forward-pass test reaches.
* **THE EXPORT GUARD WAS STILL SIZED FOR THE OLD 16-BIT TAKE.** `write_take`
  moved to `int24` in this change; `ctx.take_to_wav` kept computing
  `exp = take_frames() * 2 + 44` and waiting for both temp files to REACH that
  size. The guard therefore passed at ~two thirds of the file, and its own
  comment says why it exists ("a slow SD card could stall mid-write and read as
  stable at a partial size, which would hand back a truncated take"): the
  change defeated the exact protection it was written for. Export, CHOP and
  TIGHTEN all share that path, so all three could act on a part-written take,
  and the `cap` backstop was a third too short as well. The width is now
  **`ctx.TAKE_BYTES`**, named beside `ctx.BUF_SECS`, the .sc says to change
  them together, and test_control section 18 parses the format out of the .sc
  and asserts the two agree. LESSON: a format change is a change to everyone
  who computes a SIZE from it, not only to the readers.
* **`arm_loop` destroyed a loop it could not put back.** It opens an empty
  deck's loop to the whole region, and `close_loop` declined a short pass by
  returning, leaving the deck on 60 seconds. A mis-tapped REC is a few frames
  under the punch law, so a hand-set loop on an empty deck was one fumble from
  gone. The arm now remembers the loop it opens and the decline restores it.
* **The law only ever understood a FORWARD pass.** `lay*_reverse` is reachable
  from PARAMS, MIDI and a scene recall (it is in the SWITCH list), and a
  reversed deck records DOWNWARDS: `b - a` is negative, so a reverse pass was
  declined and left on the region, and a reverse pass that WRAPPED produced a
  tidy-looking span the deck had never recorded. `close_loop` now reads the
  deck's own direction and orders the pass by it.
* **A PSET saved with a deck armed opened a phantom pass.** `lay*_rec` rides
  the pset like everything else and `params:read` fires it before it reaches
  the loop points, so `arm_loop` ran on a deck that still read as empty and
  left a mark over the session's own restored loop; the next disarm re-cut it.
  `Mdeck.pset_read` (which runs in `action_read`, after every value is in)
  now drops any open pass.
* **SNAP anchored on the raw `start` param.** Every other consumer of the pair
  sorts it, so a CROSSED loop (reachable by MIDI, PARAMS or a scene) was
  RELOCATED to a different span of the region while the message said it had
  not moved. It takes the low edge now.
* **SNAP re-cued the head even when it moved nothing**, which restarts the
  phrase mid-performance under a message saying nothing changed, and throws
  away the phase alignment two decks only hold while both heads keep running.
  The jump is now on the branch that moved something. Pinned in BOTH
  directions, because "never jump" passes a one-sided test.
* **A deck mid-record was offered to SNAP as a reference.** `arm_loop` holds an
  open deck's loop at the full region and `any` goes true on the first sound,
  so arming both layers and disarming one quantized it to an eighth of a
  region boundary, hands-free. Skipped by the open pass now.
* **The loop pair could be written crossed.** `Mdeck.set_loop` picks whichever
  order keeps the intermediate state ordered (with both pairs ordered there is
  always one), and `arm_loop`, `close_loop` and SNAP all go through it. The
  100ms floor in `update_loop` turns a crossed pair into a head jump.
* **The seam could be longer than the loop.** `lay*_fade` reaches 0.5s, the
  loop floor is 0.1s, and it is in the scene TIMBRE list, so a recall could
  park a voice permanently inside its own crossfade: silent, while the page
  drew it bright. `update_fade` caps at a quarter of the loop, and
  `update_loop` re-caps because the loop moved.
* **The tanh swap costs the INF hold more than the comment claimed.** softclip
  is EXACTLY unity below 0.5; tanh is not. Measured: at a repeat level of 0.5
  the loop gain at `delay_fb` 0.98 goes from -0.18 dB per pass to -0.86 dB, so
  a hold that used to sit still falls about 10 dB over a dozen repeats (quiet
  repeats are unaffected, unity to within 0.03 dB at 0.1). NOT reverted: the
  user asked for this and gate row 11.14 already asks the device to judge it.
  The engine comment now carries the numbers and names the line to put back.
* **The TAPE's copy of the law shrank its loop on every overdub** (user call:
  fixed rather than deferred). Its ARM branch always knew overdub must not
  re-open the loop; its DISARM branch snapped regardless, so each stacked pass
  re-cut the loop to whatever slice elapsed and a pass that wrapped blew it out
  to the whole 60s tape, with the stacked audio still in the buffer. Proven by
  reverting: `[0.10, 0.30]` becomes `[0.15, 0.22]` on the first overdub, then
  `[0, 1]`. Pre-existing, NOT introduced here. `tape_arm_phase` is now nil
  unless the arm actually opened a pass, and the disarm branches are guarded on
  it, which is the same line `Mdeck.arm_loop` draws with `d.any`. The tape also
  writes its edges through the shared `D.set_loop` now. STILL divergent, and
  the mtape note says so: the tape's minimum pass is 0.005 of the tape where
  mdeck uses 100ms of the region, mdeck reads the deck's DIRECTION and the tape
  does not, and only mdeck offers the closed loop to the quantizer.
* COMMENT PASS afterwards, on request: every comment this change adds was
  rewritten in plain words. Out went the house shorthand a newcomer cannot
  decode ("the punch law", "a crossed pair", "convex", "degenerate", "the alt
  pair is global", a device-gate row number) and the DSP vocabulary the
  resampler leaned on ("stopband", "images", "unity DC gain", "aliasing"),
  each replaced by what actually happens: a tap lasts a few frames, the start
  ends up past the end, the two record levels add up to one, a tone comes back
  mirrored into the audible range. Substance kept, including every measured
  number. Comments only, so nothing was re-verified beyond the parse, the
  harnesses and the renders.
* VERIFIED after the pass: **510 assertions** (241/109/76/41/43), `luac -p`
  clean, delimiters balanced, **count still 65 by parse**, all 67 shots
  byte-identical to before the fixes AND source == dist, gallery current. Every
  fix above is mutation-proven, including the tape one against a faithful
  reconstruction of the pre-fix action rather than a hand-broken line.

Seventy-eighth change: **the full review (Lua + tooling + docs, ENGINE UNTOUCHED,
fingerprint STAYS 65, 571 assertions, one render shot moved on purpose)**. A
five-agent, line-by-line review of the whole codebase found 76 issues; every
one was checked against the code before anything changed. Every Lua bug is
fixed and mutation-proven (25 mutants, each fails its own assertion), and so
are most cleanup findings; three cleanups stay open in doc/dev/plan.md Phase 4. The engine findings are written up in doc/dev/plan.md for the
device session, not applied: invariant 3.
* **A background conversion could eat a live take.** `load_sample` and
  `layer_load` started an async sample-rate conversion that landed on the
  buffer whenever it finished: over a phrase recorded meanwhile, a CLR, a
  PSET restore, or a newer load. Both now go through ONE `load_at_rate`
  helper with a generation counter (`take_gen` for the take, `d.gen` per
  deck); a conversion that finishes after its target moved is dropped and
  says so. The busy path also loaded the file twice; it loads once now.
* **The first take of every session counted as 60 seconds.** `params:bang()`
  fires the rec action with 0, and the rec-stop bookkeeping raised
  `take_len` to the whole buffer before anything was recorded, which turned
  off the scene window clamp, TAKE SNAP and the bounded PSET write. The
  bookkeeping now runs only for a pass that was really opened (`rec_open`).
* **Sibling gaps closed**: LAYERS K2/K3 resolve their deck at the press
  (`LAYER_KEYS`), so turning E2 mid-punch no longer strands a recording; the
  tape forgets an open pass on PSET load and gives back the loop a declined
  pass widened (both already true of the layers); `tape_fade` goes through
  the capped deck seam; the TAKE erase disarms REC first like TAPE and
  LAYERS; the pad steal mirror re-queues a re-struck note as the engine does.
* **Scenes**: ONE `land()` for every landing (a queued recall, ◄, chaos
  release and footswitch recalls all zero the morph amount and end a chaos
  hold); CAP and CLR reset only the morph, so a latched throw survives a
  capture; a re-aimed sweep brings displaced params home; the SCENE erase and
  the RCL tap act on the slot under the finger, and an unaddressed clear
  refuses while the orbit runs; an idle orbit no longer pins the morph knob;
  stored LAYER and TAPE loops clamp to the deck's material extent when they
  are more than twice it; ◄ edge cases in `next()` and `unlanded()`. The
  morph no longer allocates per call (0.506 KB/tick to 0.102 with the orbit
  running; the rest is the per-leg snapshot).
* **Motion**: replay writes region pairs through the shared pair writer (a
  slide right crossed the pair every pass); depth blends in warped space;
  clearing the last lane empties all its timing; the lane selector reaches
  every lane.
* **The screen tells the truth under STOP**: the painters stop with the
  heads, so an arm under STOP no longer marks an empty buffer as a take; the
  TAPE reels and the VOICE texture still; the grid's playheads dim when their
  deck is not audible. `paint_bins` paints only the landing bin on a jump
  (a loop wrap painted the whole loop). The grid, MIDI CCs and SPACE count as
  presence for the idle dim.
* **The wav layer**: an extensible header now resolves to its real format (a
  float render from ffmpeg decoded as int32 noise); the preview stride is odd
  over stereo (a right-only file drew empty); `convert_sr` yields every block;
  CHOP decodes only the frames it reads; the export interleaves as integers.
* **Organization**: the wav layer moved out of mpages into **lib/mwav.lua**
  (9 modules; amalgamate asserts 9); `Mdeck.set_pair` is THE start/end
  writer (move_pair, the grid spans, the loop law and motion replay);
  `buffer_replaced()` is the one "new material" rule; `scan_take()` serves
  TIGHTEN and CHOP; `add_momentary`, `add_eng_option`, `unit`, `fine_unit`
  collapse the param boilerplate (the built paramset is proven identical by
  dump); the PSET hooks walk one `PSET_PARTS` list with each part pcalled;
  `wave_lane`, `vu`, `framed2x`, `src_flag`, `dotted_box`, `cell_brackets`
  replace copied draw code (the ◄ cell bracket had drifted onto its own edge;
  that is the one render that moved). Removed: `param_norm`, `M.wav_rate`,
  20 FULL labels identical to SHORT, `Mdeck.cleanup` (norns resets softcut
  after cleanup), `Mmotion.cleanup`, the morph/recall `opts`, three ctx
  aliases, unread exports.
* **Tooling**: `tools/harness.lua` holds ok/near/report/pages for all five
  harnesses; test_wav loads the real modules instead of regex-lifting them;
  env.lua records `add_group` so test_control checks every group count;
  test_control also asserts the command count is 65, `bufSecs` matches
  `BUF_SECS`, every shipped preset value is in range with momentaries at 0,
  and dist is a fresh build. The grid note-off test asserts the voice closes.
* **Docs**: this file split from CLAUDE.md; the device gate fixed for eleven
  pages with a stage 12 for this batch; stale counts and page lists fixed in
  README, engine-map, layers, redesign and spec; doc/dev/plan.md is the plan.
* VERIFIED: `luac -p` clean (5.5 locally; no 5.4-only syntax added), 571
  assertions (296/109/82/41/43), all 67 shots byte-identical to before except
  base_11_SCENE_BACK (the bracket, 10 pixels), source == dist. Lua-only:
  save and reload. The engine RESTART for count 65 is unchanged and pending.

DESIGN-REVIEW PASS on the same change (no behaviour changed except one timing
fix; 573 assertions).
* **The material extent was computed in two places.** `ctx.material` read
  only deck fields, and the TAPE's extent was tracked in mpages' tape painter
  from the 15 fps redraw clock. The 50ms pad covered the decks' 25ms phase
  events but not the tape's up-to-92ms staleness (computed from the two update
  rates, not measured), so a recall could trim the end of tape material. Now
  `Mdeck.track_extent` and `Mdeck.extent` serve both, and the tape grows its
  extent from its own phase events in mtape (`Mtape.deck` exposes the
  descriptor for reads). A tape test joins section 20.
* **One definition each** for things written twice: `ctx.warped_lerp` (the
  morph and the motion depth both interpolate in warped space; they had
  already drifted on clamping), `mscenes.PARTNER` (motion replay rebuilt the
  same both-way pair map), `ctx.deck_p` in the ten places mpages and
  `eff_cut_source` still built deck ids by hand, `T.goto_page` and
  `T.write_wav` in tools/harness.lua (three page helpers and nine hand-written
  wav headers removed).
* `mwav.init(ctx)` like every sibling module (it had its own signature and a
  second `clamp`); `buffer_cleared()` instead of a boolean flag; renames
  `pad_order_remove`, `slot_brackets`; a dead `C.set_pair` guard removed; the
  typing keyboard's octave keys count as presence; CLAUDE.md invariant 4 now
  describes `key_state` instead of the retired `held[]` gestures.
* The overclaim corrected: the plan and this entry said every Lua and tooling
  finding was fixed. Three cleanups are open (mscenes' own pair loops, the
  VOICE encoder table, the seam re-send).
* VERIFIED: luac clean, 573 assertions (298/109/82/41/43), all renders
  byte-identical to the previous pass, source == dist.


Seventy-ninth change: **the additions after the review (Lua + tooling + docs,
ENGINE UNTOUCHED, fingerprint STAYS 65, on branch `full-review`)**. The Lua
items from the plan's Phase 5, each with a test.
* **Live safety**: the per-frame jobs run under `pcall` (an error is printed
  at most every 5 seconds and the frames go on); while `delay_sync` is on the
  clock owns `delay_time` (any other write is put back next frame, with a
  0.5% tolerance for MIDI clock jitter); background jobs QUEUE instead of
  refusing, so a PSET with an off-rate take and an off-rate layer converts
  both.
* **Scenes and motion**: GLIDE is a fourth `scene_recall_mode` (the morph
  sweeps to the scene over `scene_glide` beats, then the scene lands; a hand
  on the morph or the selector stops it); a running orbit stands still while
  anything else moves the morph and resumes two seconds later; the motion
  loop saves beside the PSET (motion-N.lua) and comes back playing, while a
  saved arm does not start a recording; a first motion pass within 6% of a
  musical length loops on it (`ctx.clock_length`, sharing `nearest_ratio`
  with the layers' SNAP).
* **Material**: deck and tape PSET saves stop at the end of their material
  (`Mdeck.save_secs`) and a restore clears the region before reading;
  stopping regen or erosion dumps the take and repaints its strip, dropped if
  the take changed meanwhile; 8-bit WAV decodes, and a frame wider than its
  stated depth reads the container.
* **Grid**: in pad mode the piano lights the keys whose pad sounds; a Mini MK3
  plugged in after load takes over (`midi.add`/`midi.remove`, restored in
  cleanup), its arrows step the page (`ctx.step_page`, shared with E1) and
  the scene slot, and unplugging brings the fallback grid back.
* **Tooling**: a per-page screen-call budget (2500 a frame under a loaded
  state; MOTION draws about 2100 at the lane cap); `tools/controls.lua`
  generates doc/controls.md from the script's own tables and test_control
  fails on a stale one; `tools/check.lua` runs every offline check with one
  verdict, on Lua 5.3 when `LUA53` points at one. Built lua-5.3.6 from
  lua.org: the code parses and all five harnesses pass on 5.3. Renders match
  across 5.3 and 5.5 except SCENE_ORBIT, because `math.random` differs.
* RENDERS: only base_10_MOTION_PLAY changed (its 1.40s pass now loops at
  1.33s, two thirds of a bar at 120). Device rows: doc/dev/device-gate.md stage 13.
* VERIFIED: 611 assertions (330/112/85/41/43), every new behaviour
  mutation-checked, `tools/check.lua` green on Lua 5.3.


Eightieth change: **erosion in its own synth (ENGINE, no new command,
fingerprint STAYS 65, on branch `full-review`)**. Built ahead of the device
gate because the user asked for it. It is the only engine change since the
review.
* **Engine**: the erosion head left `\mangler_play` for a new
  `\mangler_erode` synth. `updateErode` spawns it while `erode` is above 0 in
  PLAY mode and releases it otherwise. The erode command and every `setMode`
  call it. At rest nothing writes the take. Before, the PLAY voice wrote every
  sample back onto itself even at `erode` 0.
* The write fades in and out over 50 ms through an `asr` gate that frees the
  synth. The head holds its place while rec, freeze or a silenced deck pause
  it, so every part of the window ages at the same rate. Before, it kept
  moving and skipped what passed under it.
* `eroKeys` routes seven playParams to the live synth. `winBounds` (the
  window's sorted, smoothed edges) is shared by `winRead` and the new synth,
  so the window law still exists once. The drone defs keep their unused
  `erode` and `wear` args, so the command set and the count do not move.
* **Lua**: the VOICE pass counter starts a new pass when erosion engages,
  because the respawned head starts at the start of the window.
* **Tests**: test_control section 23. Only `\mangler_erode` holds a `BufWr`.
  `setMode` and the erode command call `updateErode`. The head is released,
  not cut. The pass counter advances, holds under freeze, and restarts on a
  new engagement. Three mutations (the old engine, no `updateErode` call in
  `setMode`, no pass restart) each make it fail.
* **SC syntax**: there is no compiler here. The new file passed a bracket
  count and was parsed with the tree-sitter SuperCollider grammar against the
  old file. Every new line the grammar rejects uses a construct it also
  rejects in the old, device-proven file (`and:`, `#a, b =`, indexing). A
  broken copy was caught: the parse found a missing semicolon and the bracket
  count found an unclosed bracket.
* RENDERS: all 67 byte-identical. Device rows: doc/dev/device-gate.md stage 14.
  Rows 4.15 and 4.17 now point at the new synth.
* VERIFIED: 619 assertions (338/112/85/41/43), `tools/check.lua` green on
  Lua 5.3.


Eighty-first change: **the fixes from the code review of `full-review` (Lua +
tooling, ENGINE UNTOUCHED, fingerprint STAYS 65, on branch `full-review`)**. A
multi-agent review of the branch against `main` confirmed ten bugs. Each fix
has a test that failed before it.
* **The take dump**: `take_to_wav` holds its guard until `done` returns, under
  `pcall`. TIGHTEN, CHOP and REPAINT share one temp file, and a dump started
  during a scan truncated the file under it. CHOP then cut from silence,
  and its `os.remove` deleted the other job's output.
* **The strip repaint**: polled each frame (`tick_take_strip`) instead of run
  from the knobs. It waits for a second of quiet. It follows erosion only in
  PLAY, the only mode where the head runs, so a switch out of PLAY also
  counts as a stop. The repaint is a background dump. A performer's CHOP,
  TIGHTEN or EXPORT that arrives during it waits in one slot. Before, it was
  refused. A repaint that falls due during a performer's dump waits for that
  dump. Before, every HEAL tap dumped up to 17 MB and refused CHOP, TIGHTEN
  and EXPORT for seconds.
* **Conversions**: a queued conversion whose target moved on stops before it
  starts, and a running one stops at the next block. If its yield returns
  false, `Mwav.convert_sr` cancels and removes the part-written file.
* **Decks**: a PSET that reloads a deck's file through `layer_load` clears the
  deck first. The deck no longer plays the previous session's audio while the
  file converts, and an arm in that window opens a fresh loop.
* **Grid**: norns calls `midi.remove` before it deletes the device (read in
  the norns source), so the hot-plug search skips the removed device
  (`lp_find_device(gone)`). Every connect sets `have_midigrid` from
  `M.midigrid_loaded`, so a Mini MK3 that leaves gives midigrid back its note
  filter.
* **Scenes**: at its start, a GLIDE recall ends a held chaos throw, as every
  other landing does. Under GLIDE the RCL and scene-pad peek ramp waits until
  the press is a hold, so a tap glides instead of jumping. The orbit counts a
  held peek and its sweep home as a hand on the morph. It no longer drops the
  origin that the peek returns to.
* **Tooling**: `tools/check.lua` builds the single file to a temp file and
  compares it with dist. It used to rebuild dist in place, so a stale dist
  always passed.
* RENDERS: all 67 byte-identical. Device rows: doc/dev/device-gate.md stage 15.
* VERIFIED: 652 assertions (365/116/87/41/43). Fourteen mutations, each
  removing one part of a fix, each fail a test. `tools/check.lua` green on
  Lua 5.3.

Eighty-second change: **the fixes from the second code review of `full-review`
(Lua + tooling, ENGINE UNTOUCHED, fingerprint STAYS 65, on branch
`full-review`)**. A second multi-agent review found two bugs and eight
cleanups. Nine are done. Each behaviour fix has a test that failed before it.
* **Grid**: on a Launchpad unplug, the connect now waits for the next grid
  frame (`Mgrid.reconnect_due`). norns deletes the device only after
  `midi.remove` returns, and midigrid's own search found the leaving
  Launchpad and bound to it. The leaving Launchpad is dropped at once, so
  nothing draws to it meanwhile. `have_midigrid` is gone: the note filter
  reads `midigrid_loaded`, which said the same thing.
* **The strip repaint**: the `regen` and `erode` actions mark the strip as
  written (`strip_wrote`). A burst that started and ended between two frames
  (a CC flick, a motion lane) wrote the buffer, but the frame poll never saw
  it. `Mpages.eroding()` is now the one rule for "the erosion head runs".
* **Scenes**: the peek ramp waits out the tap window in every recall mode,
  not only under GLIDE. A BEAT or BAR tap raised the morph before the recall
  was due. `Mscenes.recall_glides` is gone.
* **Decks**: `ctx.layer_load` clears the deck when a conversion starts, so a
  file picked by hand behaves like a PSET restore. The clear in
  `Mdeck.pset_read` moved there.
* **Tooling**: `tools/check.lua` no longer rebuilds and compares dist a second
  time. test_control does it, and now runs the generators on its own
  interpreter (`arg[-1]`), so under LUA53 they run on 5.3 too. `T.pulse` and
  `T.finish` replace three copies each in test_control. The PEEK render holds
  K2 for 8 frames, because the ramp now starts after the tap window.
* **Not done**: a CHOP or TIGHTEN queued behind the strip repaint still dumps
  the take again. Reusing the repaint's dump needs a sign that the buffer did
  not change in between, and an overdub does not bump `take_gen`.
* RENDERS: identical except SCENE_PEEK (now a full peek) and two frame-timed
  shots that follow it (VOICE_ERODE, SCENE_ORBIT). Device rows:
  doc/dev/device-gate.md stage 15, rows 15.9 to 15.11.
* VERIFIED: 657 assertions (372/114/87/41/43). Each behaviour fix was
  removed once, and its test failed. `tools/check.lua` green on Lua 5.3.6
  and on 5.5.

Eighty-third change: **start on sound (Lua + tooling, ENGINE UNTOUCHED,
fingerprint STAYS 65, on branch `full-review`)**. The first of the additions.
* **What it does**: with `rec_wait` on, an armed take starts where the sound
  first crosses `rec_thresh`. The head records from the arm, as always, and
  `tick_rec_wait` moves the arm phase to the crossing less a two-frame
  pre-roll. Starting the head at the crossing would cut the attack, because
  the level arrives once a frame.
* **The level** is the engine's `rec_amp`, what is being written, so a
  resample counts too. A STOP holds the wait. A pass with no sound keeps the
  whole pass. A wait that wrapped the buffer starts at the sound.
* **The screen**: TAKE shows WAIT in place of the elapsed seconds.
* **Classified**: both params in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`. The
  record group is 15.
* RENDERS: identical, plus TAKE_WAIT (68 shots). Device rows: stage 16.
* VERIFIED: 669 assertions (384/114/87/41/43). `tools/check.lua` green on
  Lua 5.3.6.

Eighty-fourth change: **start on sound, the review fixes (Lua + tooling,
ENGINE UNTOUCHED, fingerprint STAYS 65)**. A reviewer agent read the 83rd.
* **The pre-roll** is now taken from the head on the last quiet frame, less
  one frame, so a late frame widens it. The fixed two frames could cut a soft
  attack.
* **A hit stopped a moment after the crossing** set no window, so the loop
  stayed on the previous take over the silence this pass wrote. A take that
  started on sound now gets at least the 0.3 s floor.
* **An overdub never waits**: `rec_amp` does not hear the old material that
  `pre_level` keeps, and trimming it out of the loop was wrong.
* **`rec_wait` is read every frame**, not latched at the arm.
* **The rec stop's window writes go through `Mdeck.set_pair`.** A take laid
  past the old window's end crossed the pair for a moment. This bug is older
  than start on sound.

Eighty-fifth change: **the pad sequencer (Lua + tooling, ENGINE UNTOUCHED,
fingerprint STAYS 65)**. New module lib/mseq.lua (amalgamate 9 to 10).
* **Why a sequencer again**: the 49th change removed a percussive one. The
  feedback then was "not a percussive idea but a way to sequence the
  different kinds of pad sounds / drones" (doc/dev/ux-feedback.md §28). This one
  starts there: by default four pads a bar each, legato.
* **The pattern is generated**: `step_fill` hits spread evenly over
  `step_len` (a euclidean rhythm), and `step_order` picks the pad per hit
  (UP, DOWN, BOUNCE, RANDOM). `step_chance` and `step_gate` shape it. Every
  knob rebuilds the pattern in its action. No grid is needed.
* **One voice id (3000)**, released at every step boundary before anything
  else, so nothing can strand a voice. The step is read off the clock's beat
  count. One clock coroutine, cancelled on stop and in cleanup.
* **PADS** draws the steps under the pads while it runs.
* **Purity**: a held pad voice and a running sequencer now kill the ◇ mark.
  Pad voices never did, which is older than the sequencer.
* **Classified**: all seven params in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`,
  as the orbit's are.
* RENDERS: identical, plus PADS_SEQ (69 shots). Device rows 16.3 to 16.6.
* VERIFIED: 697 assertions (408/114/87/41/47). Each fix and guard of the
  84th was removed once, and its test failed. `tools/check.lua` green on Lua
  5.3.6.

Eighty-sixth change: **the modulators (Lua + tooling, ENGINE UNTOUCHED,
fingerprint STAYS 65)**. New module lib/mlfo.lua (amalgamate 10 to 11).
* **Two LFOs**, each on one knob from an append-only target list (the
  option stores an index). Shapes SINE, TRI, SQUARE, RAMP, RANDOM and ENV
  (the input envelope, fast up and slower down). The period is FREE in Hz or
  locked to the clock's beat count. Depth is -1..1, in the knob's unmapped
  space, so ENV with a negative depth ducks.
* **The base is polled**, like the motion looper: a value that is not the
  one the modulator last wrote is a new base. A hand, MIDI, a scene, the
  morph and a motion lane all move the centre. Each write is accounted to
  the looper in the same frame, so no lane records a modulator.
* **A PSET save** stores the base: norns fires `action_write` after the file
  is written, so `Mlfo.pset_patch` rewrites the modulated lines. Cleanup puts
  every knob back.
* **Not targets**: the window and loop pairs (they go through set_pair), the
  buffer writers, the holds and `delay_time` (the clock owns it when synced).
* **Purity**: an active modulator kills the ◇ mark. **Header**: steady SQ
  (the sequencer) and LF (a modulator) flags, drawn only where they fit
  before the page dots.
* RENDERS: identical except PADS_SEQ, which now shows SQ. Device rows 16.7
  to 16.9.
* VERIFIED: 719 assertions (428/114/87/41/49), with the 87th. `tools/check.lua`
  green on Lua 5.3.6.

Eighty-seventh change: **the pad sequencer, the review fixes (Lua + tooling,
ENGINE UNTOUCHED, fingerprint STAYS 65)**. A reviewer agent read the 85th.
* **The voice id** was 3000, which is the typing keyboard's A. A held A had
  its note cut at every step, and its release cut the sequencer's. It is now
  4000, clear of every range.
* **A gate close to legato** slept past the next boundary, and that step was
  lost. A gated hit now releases at least 30 ms before the boundary.
* **A new step length** waited for the old division's sync (up to two bars)
  and could fire once off the grid. The clock restarts on the change, and a
  beat off the grid is not a step.
* **The idle dim**: `pad_trigger` takes an `auto` flag, so the sequencer no
  longer counts as a hand.
* **Left as it is**: under an external clock that stops, a legato hit holds
  until the clock moves (said in lib/mseq.lua).

Eighty-eighth change: **the window on the clock (Lua + tooling, ENGINE
UNTOUCHED, fingerprint STAYS 65)**.
* **`win_beats`** (FREE, 1 BEAT to 8 BAR) sets the window's end to the start
  plus that many beats at the current tempo. `sync_window_len` runs each
  frame beside `sync_delay_time` and follows the same law: the clock owns
  the end, it writes only when the end is off by more than 0.5% of the
  length, and each write is accounted to the motion looper. The write goes
  through `Mdeck.set_pair`.
* **Classified**: a scene remembers it (`SWITCH_IDS`, beside `delay_sync`);
  a motion loop does not replay it.
* **TAKE** shows the locked length top right.
* RENDERS: identical, plus TAKE_LOCK (70 shots). Device rows 16.10, 16.11.
* VERIFIED: 727 assertions (436/114/87/41/49). `tools/check.lua` green on
  Lua 5.3.6.

Eighty-ninth change: **the modulators, rebuilt after review (Lua + tooling,
ENGINE UNTOUCHED, fingerprint STAYS 65)**. A reviewer agent read the 86th
and reproduced five faults, all from one design choice: the modulator wrote
its target param and tracked a "base" by polling. An encoder nudge moved the
centre by the whole swing. A hand on a modulated knob could not be recorded.
Two modulators on one knob ran away. Every snapshot (scenes, the safe
snapshot and UNDO, the throws) stored where the wave happened to be. A
reverb or delay mix swung through 0 respawned its synth every cycle.
* **A modulator now never writes a param.** It sends the engine the knob's
  value plus the swing, through the param's own send map (`ctx.eng_map`,
  filled by `add_eng_control`). The knob stays the single source of truth,
  so everything that reads or stores it sees the knob.
* **Targets** are engine controls only (pitch, tape rate, the mix and the
  deck levels are not). Two modulators on one knob add their swings. Delay
  and reverb mix are held at 0.001 while modulated.
* `pset_patch` is gone: a PSET stores the knob anyway.
* **The sequencer's off-grid guard** is a quarter of a step, not a hundredth:
  a coroutine woken late (matron busy, MIDI clock) still plays its step.

Ninetieth change: **the window on the clock, the review fixes (Lua + tooling,
ENGINE UNTOUCHED, fingerprint STAYS 65)**. A reviewer agent read the 88th
and reproduced three faults: TAKE SNAP could not go back, a morph or GLIDE
on the end fought the lock every frame (the read head wobbled at 7 Hz), and
the morph flipped `win_beats` at its midpoint.
* **The lock no longer owns the end.** It puts the end at start + length
  when it is set, when a record pass stops, on a tempo move past 0.5%, and
  when the start moves while the end does not. A write that moves the end
  (SNAP, TIGHTEN, a scene, the morph, E3, any pair write) is left as it is.
* **A start that jumps past the end** takes the end with it in its own
  action, so the engine never reads a crossed pair.
* `win_beats` joins `MORPH_EXCLUDE`.

Ninety-first change: **the take undo (Lua + tooling, ENGINE UNTOUCHED,
fingerprint STAYS 65)**.
* **One step back and forward.** After every finished change (a record pass
  stops, a load or print lands, a PSET restores the take, regen or erosion
  goes quiet, a clear) the take is dumped as the `undo-cur` L/R pair through
  the engine's own `write_take`, and the pair before becomes `undo-prev`.
  `take_undo` loads `undo-prev` with `read_take` and swaps the two, so a
  second UNDO is a redo. The window and the take length come back with it.
  A clear is a state (`empty`), so UNDO after a clear brings the take back.
* **Before it loads**, UNDO stops rec, regen and erosion, as a clear does.
  The pairs from the last session are removed at init. `undo_keep` off
  writes nothing.
* **Classified**: both params in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`. The
  record group is 17.
* RENDERS: all 70 identical to the 88th. Device rows 16.7, 16.9, 16.12 to
  16.14 (16.7 and 16.9 rewritten for the rebuilt modulators).
* VERIFIED: 753 assertions (462/114/87/41/49). The window fixes and the
  morph exclusion were each removed once, and their tests failed.
  `tools/check.lua` green on Lua 5.3.6.

Ninety-second change: **the modulation out (Lua + tooling, ENGINE UNTOUCHED,
fingerprint STAYS 65)**. New module lib/mout.lua (amalgamate 11 to 12).
* **One source out**: the scene morph, the input envelope, or LFO 1 or 2
  (their waves now run whether or not they move a knob, as `mods[i].out`).
  It goes out as a MIDI CC (`out_midi` port, `out_ch`, `out_cc`) only when
  the 7-bit value changes, and to crow output 1 as 0..5 V when `out_crow` is
  on and a crow is connected.
* It writes nothing in the instrument. It runs after the morph and the
  LFOs in the frame. An LFO draws a RANDOM level only for a RANDOM wave, so the always
  running waves do not move the orbit's own random sequence.
* **Classified**: all five params in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`.
* RENDERS: identical (70 shots). Device rows 16.15, 16.16.
* VERIFIED: 759 assertions (468/114/87/41/49). `tools/check.lua` green on
  Lua 5.3.6.

Ninety-third change: **the review fixes for the undo, the modulators and
the modulation out (Lua + tooling, ENGINE UNTOUCHED, fingerprint STAYS 65)**.
Two reviewer agents read the 91st and 92nd.
* **The undo renamed files the engine had not opened yet.** `write_take` is
  async, and the Lua renames ran first, so two marks in one turn (a clear
  while armed, UNDO during a pass, a PSET load while armed) left one state's
  audio under another state's window. The dumps now go into three fixed
  slots, never renamed: a new one takes the slot no kept state uses, and the
  engine's command order puts every read after its write. The test models
  the queued write; the old design fails it.
* **UNDO during regen or erosion** went two changes back. It now marks the
  take as they left it first, so it goes back one, and a redo returns it.
  It zeroes `erode` only when erosion is writing (PLAY).
* **UNDO to empty** forgets `sample_file`, as a clear does. **`undo_keep`
  off** forgets the kept states, so UNDO never offers a take older than the
  last one.
* **A modulated knob moved by a hand, a scene or a motion lane** sent its
  plain value between the modulator's frames: a spike, and a zipper on every
  move. Each engine control's action now adds the current swing
  (`Mlfo.swung`).
* **The delay's feedback hold** (the engine keeps the delay alive at mix 0
  while the curved feedback is above 0.9) is kept on the knob's side of the
  line, so a swing never drops a held loop.
* **The modulation out** resends a still value on a new port, CC number,
  channel or device, and when crow comes back or is switched on. Nothing is
  sent to a port with no device. The default CC is 20, not the mod wheel. A
  switch to RANDOM draws its level at once.
* RENDERS: all 70 identical. Device row 16.17.
* VERIFIED: 770 assertions (479/114/87/41/49). `tools/check.lua` green on
  Lua 5.3.6.

Ninety-fourth change: **the beat repeat (ENGINE + Lua + tooling, fingerprint
MOVES 65 -> 66, on branch `full-review`)**. Built by request ahead of the
device session, as the 80th was. Stage 17 of doc/dev/device-gate.md must pass
before more engine work lands.
* **The engine**: a new spawn/release synth, `\mangler_repeat`, and one new
  command, `beat_repeat` (the slice length in seconds, 0 releases). Not
  `repeat`: that is a Lua keyword, and `engine.repeat` would not parse.
  Placed after io, it reads the finished output off the engine's out bus and
  replaces it. On spawn it passes the output through while `RecordBuf`
  captures `len` seconds, then `BufRd` loops the slice. The first pass sends
  the live signal itself, so it does not depend on the server's order of the
  write and the read. A 3 ms fade sits at every loop point; `gate` fades in
  over 5 ms and out over 10 ms, then frees the synth. Two 2 s stereo capture
  buffers are allocated once and used in turn: a re-capture fades the old
  synth into the new one, which is placed before it.
* **`\clear`** releases a held repeat. `free` frees the synth and buffers.
* **Lua**: `beat_repeat` (a momentary binary, so a footswitch holds it) and
  `repeat_div` (1/2 to 1/32 of a note). A press waits for the next division
  of the clock (`clock.sync`); a new division while it holds re-captures at
  once (a roll). A STOP releases it and a press under STOP does nothing.
  The slice is capped at the engine's 2 s. Purity: a held repeat kills the
  mark. Header: a steady RP.
* **Accepted trade**: it sits after the record tap, so resample, regen and
  PRINT never record a repeat.
* **Checked without hardware**: the new code adds no parse error under the
  tree-sitter SuperCollider grammar (29 problem nodes, the same 29 the old,
  device-proven file has, at the same constructs). Brackets balance. The
  `Select.ar` over two stereo arrays is the idiom the DFM1 band pass already
  uses on the device.
* **Classified**: both params in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`. The
  test's command count is 66.
* RENDERS: all 70 identical. Device rows: stage 17.
* VERIFIED: 780 assertions (487/114/87/41/51). `tools/check.lua` green on
  Lua 5.3.6. The SuperCollider is unverified until stage 17.

Ninety-fifth change: **the beat repeat, the review fixes (ENGINE + Lua,
fingerprint STAYS 66)**. A reviewer agent read the 94th against SC 3.11/3.12
semantics: nothing in alloc can throw, the argument orders, the Select
expansion, the fade's division and the node order (the fading synth reads the
new one's output, a true crossfade) all hold. It found:
* **The capture stopped up to a block short** of the loop: a kr `Sweep` reads
  a block ahead, so the last frames of the slice held an older capture and
  ticked inside every fade. The capture now runs two blocks past the slice.
* **A fast spin of the division** re-used a capture buffer a fading synth
  still read. Three buffers now (2.3 MB), used in turn.
* **A PSET saved while the repeat was held** loaded it held, with no release
  to come. `action_read` lets it go.
* **RP and the ◇ mark** read the held key, not the engine. They now read
  `ctx.repeat_live()`: the mark dies only while a slice loops, and RP is dim
  while a press waits for its beat. A clear releases the Lua side too.
* **A press let go before its beat cancelled the waiting clock**, which is
  the norns clock race in CLAUDE.md and crossed often. Each press takes a
  generation instead, and a wait that wakes stale does nothing; only cleanup
  cancels. Two presses before one beat repeat once.
* Left as designed: a re-strike captures at once, off the grid (a roll), and
  every capture starts late by the matron-to-scsynth latency.
* Still 29 problem nodes under the tree-sitter grammar, the old file's 29.
* RENDERS: all 70 identical.
* VERIFIED: 785 assertions (491/114/87/41/52). `tools/check.lua` green on
  Lua 5.3.6.

Ninety-sixth change: **the screen fixes, UI-a in doc/dev/tracks-plan.md (Lua
only, the count stays 66)**. The screen audit found two bugs that I checked
in the renders, two tight footers, and header flags that could drop off.
* **The GRAIN picture ignored the grain knobs.** It drew every third column
  of the wave as dots, so the ten grain shots differed only in the play
  head. VOICE in GRAIN now draws the cloud (`grain_cloud`): DENSITY sets how
  many grains (3 to 40), SIZE their length and life, grain jitter how much
  the lengths differ. The cloud sits on the play head, and position jitter
  widens it over the window. The y axis is the stereo field, left at the
  top: pan moves the cloud and spread scatters it. The randoms come from
  `hash` on the frame, never `math.random`.
* **The erase arc sat on the E2 word** ("MOVE" on TAKE): the footer
  reserved the key words' width but not the ring's. While the arc draws, the
  encoder words now clear it, and E2 drops to its short word (MOV).
* **The header could drop a lit flag.** RP, SQ and LF were drawn only where
  they fit, so a long title with R, T and FZ lit hid RP. The flags are now
  one list in priority order: the writers R T M and a new **L** (a layer
  deck recording, which no page but LAYERS showed), the holds FZ TF RP, the
  machines SQ LF. A flag that does not fit whole shrinks to its blinking
  letter (a writer) or a short bar, with room kept for the flags after it.
* **Two tight footers.** DELAY and REVERB name their mix **WET** (ux-feedback
  #24 asked what "echo 100%" meant), which also opens REVERB's 4 px gap. The
  VOICE rail spacing went from 10 to 8 px, so the PV chip no longer touches
  HELD. HELD is dim in PLAY and WARP, where a PV freeze is not heard, and
  bright in PV and GRAIN (Clouds takes `pv_freeze` as its freeze). The PLAY
  and WARP textures keep moving under a PV freeze they cannot hear.
* **A sixth harness**, `tools/test_screen.lua`, reads the offscreen pixels
  (`env.pixel`): every lit flag draws and ends before the page dots, the E2
  word starts right of the arc, and the cloud follows each knob. Each check
  failed against a mutation that undid its fix. `tools/check.lua` runs it.
* RENDERS: 26 shots changed, all on VOICE, DELAY, REVERB, the arc and
  LAYERS_LIVE (its L flag). One new shot, LAYERS_FLAGS: the header with every
  flag lit. The other 44 are identical. Device rows: stage 18.
* VERIFIED: 828 assertions (491/114/87/41/52/43). `tools/check.lua` green on
  Lua 5.3.6.

Ninety-seventh change: **the screen's consistency, the first part of UI-b in
doc/dev/tracks-plan.md (Lua only, the count stays 66)**.
* **One blink.** The header's write flags are now the only thing that
  blinks (ux-feedback #29). TAPE's REC chip, the LAYERS write dot, MOTION's
  REC chip and armed frame, SCENE's ORBIT chip and a queued scene slot, and
  TAKE's WAIT are steady. The grid's layer REC pads blink on the state
  strip's phase.
* **Readable text.** Text that carries information has a floor of level 5:
  PADS' PLAY>DRONE and voice count, SCENE's recall mode, TAPE's seconds,
  MOTION's LOOP, the CHOP note, the second line of an invitation. An empty
  page's invitation is level 10 on every page, as TAKE's was, and VOICE with
  no take now says EMPTY - REC ON TAKE.
* **The page dots in families** (ux-feedback #9): 3 px apart inside a
  family and 5 px between the take, the decks, the tone, the console and the
  performance pages. The row is 2 px narrower than before.
* `test_screen` gains two sections: each page chip draws the same on every
  phase of the old blinks while the header still blinks, and a family gap is
  wider than a gap inside a family. Both failed against a mutation.
* RENDERS: all 71 changed (the dots are in every header). Device rows
  18.7 to 18.9.
* VERIFIED: `tools/check.lua` green on Lua 5.3.6.

Ninety-eighth change: **the sequencer has a home on PADS (Lua only)**.
* **The step row is always there.** It replaced a hint ("E2 SLICE - E3
  PITCH") that only repeated the footer. Stopped, the pattern waits dim, so
  you see it before you start it; running, it is bright with the current
  step lit. A CHOP note moves to the line below it.
* **The grid's PADS row 6** runs the sequencer (pad 3, green while it runs)
  and takes a hit away or adds one (pads 5 and 6).
* RENDERS: the three PADS shots changed. Device row 18.10.
* VERIFIED: `tools/check.lua` green on Lua 5.3.6.

Ninety-ninth change: **UNDO and start on sound have a home on TAKE (Lua
only)**.
* **K3 is two gestures.** A tap is SNAP, as before, but it now fires on the
  release, so a hold never snaps first. A hold to the arc (the eraser's
  second, without K1) is UNDO, and it lands AT the arc. Released between the
  tap and the arc, nothing happens; leaving the page with E1 mid-hold aborts
  it. A def with a `hold` and a `tap` is a new key shape in `key()`, and
  `tick_keys` fires it. The footer draws the same arc and word ("UNDO") for
  it as for the eraser, with the same room. `key_state` moved above
  `tick_keys`, which now reads it.
* **TAKE says what K3 did** on its top row for a moment (`take_say`, the
  LAYERS rule): SNAP whole buffer, on the take, back, already whole; UNDO
  the take before, empty again, nothing to go back to, nothing kept.
* **TAKE's top row** shows "<" while an UNDO is kept (`ctx.undo_ready`),
  and ON SND beside the clock lock while a record would wait for sound.
* **The START and END swell reads seconds** of the buffer, not a percentage.
* RENDERS: TAKE_LOCK shows ON SND; two new shots, TAKE_UNDO_ARC and
  TAKE_SNAP_SAID. Device rows 18.11 to 18.13.
* VERIFIED: `tools/check.lua` green on Lua 5.3.6.

Hundredth change: **the beat repeat on the grid, and its division in the
header (Lua only)**.
* **The main workspace's row 6** was dark. Pads 1 to 5 now hold a repeat at
  a half note to a 32nd. A second pad while one is held changes the
  division (a re-capture, so sliding a finger across them rolls), letting
  it go returns to the pad still held, and the last pad up ends the repeat.
  A repeat a footswitch holds is not the grid's to end: a pad then only
  rolls the division. The held division lights cyan.
* **RP names its division** (RP2 to RP32), with the header's shrink rule.
* RENDERS: none changed. Device row 18.14.
* VERIFIED: `tools/check.lua` green on Lua 5.3.6.

Hundred-and-first change: **MOTION hosts the modulators (Lua only)**.
* **Two rows under the lanes.** Each draws two cycles of its wave, as tall as
  its depth (inverted for a negative depth), with a dot where it is now; ENV
  draws the input's envelope as a bar. The name column says which one and
  what it moves ("1>CUT", "2 OFF"), and a modulator that also goes out to
  other gear says so on the right (>CC, >CV, >OUT). With no lanes the rows
  sit under the invitation. The rails, the playhead and the armed frame span
  the lanes only. `Mlfo.wave` is exported for the drawing.
* **One walk.** E2 is a compound target, `@mo_sel`: no lane, the lanes,
  then LFO 1 and LFO 2. A new param, `mod_focus` (LANES, LFO 1, LFO 2),
  holds which rows the encoders address, so MIDI and a PSET reach it too
  (classified as excluded from scenes and motion; the motion group is 6).
  With a modulator selected, E3 is its depth, K1+E2 its period and K1+E3
  its target (`MOTION_LFO`); the footer reads LANE·LFO1, a signed depth
  and the target's short word. K1+K3 held on a modulator row lets it go
  (target OFF, depth 0) and clears no lane.
* `doc/controls.md` lists MOTION per focus.
* RENDERS: the MOTION shots changed (the two rows); one new shot,
  MOTION_LFO. Device rows 18.15 and 18.16.
* VERIFIED: `tools/check.lua` green on Lua 5.3.6.

Hundred-and-second change: **the screen work's review fixes (Lua only)**. A
reviewer agent read the 96th to the 101st changes and reproduced each of
these in the sim. Each fix has a test that failed against a mutation.
* **An aborted UNDO hold drew a full arc.** Hold TAKE K3, turn E1 away and
  back, keep holding: the footer showed the arc and UNDO, though nothing
  fired. An abort is now recorded (`st.aborted`), and `ctx.hold_frame`
  returns nothing for it.
* **K1 during the hold** changed the arc's word to HOLD (a fresh lookup
  read the DRY def), and UNDO still fired under it. `ctx.hold_frame` now
  returns the press-time def for the word, and a K1 press aborts the hold:
  K1+K3 is the eraser's gesture.
* **Before this range: a global `floor`** in the step gate's PARAMS text
  threw below 100%. It is `math.floor`.
* **A grid unplugged with a repeat pad down** left the repeat looping and
  the pad held forever. `Mgrid.repeat_drop` (run when the Launchpad leaves)
  forgets the held pads and ends a repeat the grid started.
* VERIFIED: 534 + 60 assertions in test_control and test_screen;
  `tools/check.lua` green on Lua 5.3.6. RENDERS: unchanged.

Hundred-and-third change: **the screenshots in doc/ui (docs only)**. The 18
gallery images were made before the screen work and showed the old GRAIN
dots, header and page dots. Each is regenerated from its render
(`render_pages.lua`, then `pgm2png.py` at 4x), matched to the shot it was
made from. Three new ones show the new screens: `motion-lfo.png` (the
modulators on MOTION), `pads-seq.png` (the sequencer running) and
`take-undo.png` (K3 held toward UNDO).

Hundred-and-fourth change: **the device session, measured (tools and docs
only)**. `tools/device/` now drives a connected norns: the REPLs, keys, JACK
capture, a test signal, and audio measurements. The walkthrough ran on 2026-11-06
at `count: 66`, and doc/dev/measurements/2026-11-06/ holds the results. doc/dev/norns-platform.md
explains the platform and the costs. doc/dev/tracks-plan.md no longer says that the
decks cannot reach the engine, because `jack_connect` can patch them in.

A correction: a first test reported that two servers carried 125% with no xruns.
That result was false. Under JACK, a server's `avgCPU` is `jack_cpu_load`, the load
of the whole cycle, so the second server never received its load. The new trial
reads each thread with `top -H`, and it does not show a dependable gain.

The code does not change. The session found these bugs and did not fix them: the
GRAIN density dead zone (4.10), the first pass on an empty layer (11.1), the click
when E2 moves the window (4.14), and CHOP stopping after eight hits (5.4).

Hundred-and-fifth change: **the page dots on one straight line (Lua only)**.
The user reported that the dots were not aligned. Three things moved them: every
dot after the current page moved 2 px to the right, the current page was a
taller block, and the family gaps made the spacing uneven. Each page now has a
fixed slot on rows 4 and 5 at a 4 px pitch. The current page is a brighter, wider
bar on the same rows. The family gaps are gone, so check 18.9 changes with them.
tools/test_screen.lua now fails if a dot moves, leaves the row, or spaces
unevenly on any page. The images in doc/ui still show the old dots.

Hundred-and-sixth change: **the bugs that the device session found (ENGINE and
Lua, no new command, the count stays 66)**. Each was reproduced on the device and
then retested there.

- **The first pass on an empty layer played silence.** Softcut moves a voice's write
  index only while its rec flag is on. A head that played with the flag off wrote at
  its last set position, so the pass landed outside its own loop. A punch in the
  middle of a loop landed in the wrong place for the same reason. `Mdeck.update_rec`
  now leaves the flag on, and rec 0 with pre 1 is the gate.
- **An idle deck must not drift.** With the flag on, softcut's rec and pre ramp never
  lands exactly: 30 s changed samples by up to 23 steps of 24 bits. A punch now ramps
  over 5 ms, so that it prints no step (this was the break at each seam), and the
  next phase event ends the ramp in `Mdeck.settle_rec`. A deck's region is then
  identical, sample for sample, after minutes at rest.
- **GRAIN's density crossed the dead zone of Clouds.** Density 13 to 16 was silent and
  the default was about 20 dB down. It now stays on Clouds' random side, with a lift
  at the sparse end. The spread across 1 to 200 went from 79 dB to about 4 dB.
- **GRAIN's pitch spread did nothing with Clouds.** A noise on Clouds' pitch input now
  gives a spread per grain.
- **E2 clicked.** The window edges moved at control rate, one step per block. They now
  move at audio rate through `Lag2` over 80 ms, so the window answers a little later.
- **CHOP stopped after eight hits.** It now takes its slices evenly across the take.
- **The erase left an echo.** `\clear` spawned the effects before the buffer's zero
  landed, so they took in the last of the take. It now waits with `s.sync`.

Hundred-and-seventh change: **the album set, twelve new presets (presets and
tools only, the engine and the script do not change)**. The ten shipped presets are
replaced by a set made for one album. `tools/make_set.lua` builds them as a
chain (each preset is the one before it plus a short list of changes) and checks every value
against the real paramset. `tools/set_audio.py` cuts the loops and `tools/deploy_set.sh` puts
the set on a norns. The audio is not in the repo.

- Nothing is chopped out of the middle of a song. A source holds 60 s, so a long stretch is cut
  into consecutive parts of at most 60 s, kept whole and in order. Presets 1 to 10 are one half of
  one song each, in album order: part 1 in the take, parts 2 and 3 in the layer decks, quiet. The
  scene build brings the next part forward (a 2-part half at slot 4, a 3-part half at slots 3 and
  5), at normal speed and forward, so the half plays through.
- Presets 11 and 12 (ALBUM 1, ALBUM 2) walk songs 1 to 3 and songs 4 and 5: each source holds one
  unbroken 60 s stretch, the stretch that follows is in the next source, and the tape stretch is
  read from `tape-11.wav` and `tape-12.wav` beside the pset. A scene is a set of the four level
  knobs (`sc_level`, `cut_level`, `lay1_level`, `lay2_level`), so a glide is a plain fade and no
  window moves. `mix` stays at 0.5. For a manual crossfader, map `scene_morph_amt`.
- Every scene names the same params, so it sounds the same whatever came before it, and the bank
  builds in small steps (the orbit is off). Slot 8 is the next preset's sound.
- The scene and pad files must be in norns' own table format (`tab.save`). A plain nested
  `return {...}` makes `tab.load` return nil and the bank empty. The generator writes the right
  format and tools/test_set.lua loads files with a copy of `tab.load`.
- A preset sets `clock_tempo` (60). tools/test_control.lua allows that one system id.
- `tools/test_set.lua` is a new harness: it loads every pset like norns, recalls all slots and
  checks the files, the bridges, the steps between scenes, the part walk and the album levels.
- MEASURED on the device (2026-11-10, `count: 66`): every preset loads, scenes load (8 of 8), the
  tape wavs load for 11 and 12, the album levels land. No clipping. scsynth 17 to 26% of a core
  (the budget is about 60%), 57 to 60 C, never throttled, 0 to 2 xruns per preset. Glide runs on
  11 and 12 recorded from JACK: no clicks found, 0 xruns. On 11 the level stayed within 5 dB; on 12
  it dipped 10 dB once, while deck 1 (the start of song 5, a quiet intro) faded in.
- NOT heard by a person. Balances are measured, not judged by ear.

Hundred-and-eighth change: **songs kept whole (presets and tools only)**. The user found the
album presets chopped into too many small pieces. The 12 s medley (preset 11) and the 20 to 30 s
take/tape crossfader (preset 12) were replaced. Presets 1 to 10 now play each half in whole,
consecutive parts and bring the next part forward in the scene build, and presets 11 and 12 walk
the album in unbroken 60 s stretches with one level knob per source. See the 107th change for the
design and the measurements. A source holds 60 s and a preset holds 240 s, so the whole album
(about 980 s) is covered by presets 1 to 10, and 11 and 12 are walks through it.

Hundred-and-ninth change: **the visuals link (Lua only, the count stays 66)**. New
`lib/mosc.lua` sends the instrument's state as OSC to a computer: one message per field,
`/mangler/<key>`, only on a change, with a full resend on a new address and every two seconds.
Param fields go out 0..1 through their own controlspec. Three new params (`osc_on`, `osc_host`,
`osc_port`, group `grp_osc`) are in both exclude lists. It runs at the frame rate of 15 Hz, not
the 10 to 60 Hz first planned, because the frame clock is the only clock and the browser
smooths between messages. New folder `visuals/`: `bridge.js` (UDP OSC in, WebSocket on
127.0.0.1 out, no packages), `hydra.js` (three looks chosen by the page), `index.html` (the bridge serves it with hydra.js
at http://127.0.0.1:8080, so Chrome asks no local network permission), `fields.json` (the
field list, checked against `lib/mosc.lua` by test_control), `test_bridge.js` (a fake norns and
a fake page, 10 checks) and a README with the audio routing. `tools/uisim/env.lua` gained an
`osc` recorder and `params:add_text`; `tools/amalgamate.lua` now expects 13 modules.
The looks sit on slow voronoi blobs (their black is see-through), and the page plays a live news video (DW, HLS through hls.js) as worn tape (low resolution, faded warm colour, wobble, scanlines, grain, smear) under them. `?video=<url>` picks another stream, `?video=none` turns it off. A click on the page unmutes it. index.html asks Hydra for 6 outputs. Tested in Chrome with a fake norns: the link connects, the three looks draw and switch with the
page. That test found that `solid(1,1,1,a)` adds white, so the looks use `solid(x,x,x,1)`, and
that hydra.ojack.xyz waits on a Chrome permission to reach ws://127.0.0.1. Unverified: the
audio input.

Hundred-and-tenth change: **a look per scene (Lua, the presets and the visuals; the count stays 66)**.
The bars were one look of seven. New param `vis_look` (AUTO, BARS, FILTER, SHAPES, RINGS, MOSAIC,
TUNNEL, WAVES) sits in `SWITCH_IDS` and `MORPH_EXCLUDE` of lib/mscenes.lua (a scene or preset
brings its own look, a morph never changes it) and in the motion exclude list. It goes out as
the field `look`. `visuals/hydra.js` was rebuilt around a table of looks and two buffers, so a
change of look is a dissolve. `tools/make_set.lua` gives each scene slot a look
(`VIS_BY_SCENE`), so all twelve scene files changed by one line per slot. Checked on the device:
a recall of scene 3 of preset 11 landed look 7. Open question: after hand-setting `vis_look` while scenes were recalling, three slots of the loaded bank held other looks than the file (slots 2 to 4); a clean reload and recall gave the file values, and I could not repeat it.


Hundred-and-eleventh change: **concert ready, the plug and play pass (Lua, visuals, tools; the count stays 66)**.
`lib/mosc.lua`: the connection params (`osc_on`, `osc_host`, `osc_port`) are remembered in
`dust/data/mangler/osc.cfg`, written on a change and read at load, kept out of every pset (the
generator skips them, the `params.read` wrapper stops a pset from writing the file, and
`action_read` puts the file's values back). `osc_host` takes a name: it is resolved with
`getent` once a minute and the number is sent to, because `osc.send` looks a name up on every
message. Two new fields: `beat` (the clock's beat phase) and `tempo`. Ninth look FACETS (a low-poly
shard version of the news). `visuals/`: `index.html` plays DW with a France 24 fallback, a
watchdog for a frozen picture, hls.js error recovery, and a screen wake lock. `hydra.js` has a VHS
layer (colour slip, a rolling tracking band, vignette, beat pulse) and a canvas on-screen display
(PLAY, counter, date, source, look, scene, REC, link status). `start.command` (bridge restart
loop, `caffeinate`, Chrome kiosk with autoplay and the audio input granted), `stop.command`,
`doctor.command`. Fixed while testing: a Hydra chain changes when it is added to, so a reused
chain made the shader grow without end; `news` clashed with the page's own constant.
Looks reworked after a look at each: FILTER is a scanning beam at the playhead (a feedback that adds too much reaches white, so the add is 0.09 against a decay of 0.88), WAVES are thin rippling lines. Page reports (`/status`, `doctor.command`) carry one entry per page.
`start.command` now starts the browser with a new profile each time: the browser restored the tabs of the last session, so after four starts four pages were drawing at once.
The display shows FF or REW on a scene change, the page name on a page change, PAUSE with a shake on a freeze, and the mode; a page that grows past 700 MB reloads itself after an hour.
Cold start tested twice on the device: after `sudo reboot` with the clean-shutdown flag false (a pulled plug) the norns shows NO SCRIPT and sends nothing (norns does not auto-load after an unclean shutdown); with the flag true (a normal SLEEP) it loaded mangler, read `osc.cfg` and the bridge saw OSC again within about 90 seconds, with no setting touched.
Mistake: a test wrote `params:write(12)` on the device and replaced the files of preset 12
(pset, scenes, padlock, tape, take, decks). They were restored from the repo and from the audio
folder (tape-12.wav from the set's tape loop, no take or deck files, as the deploy script does).
Use a slot above 12 for a test write.

Hundred-and-twelfth change: **the grid drives the visuals, and the strip colours (Lua only,
the count stays 66)**. Main workspace, row 6: x6 and x7 step the visuals look back and forward
(wrapping, violet, brighter further down the list), x8 is a held FLASH. FLASH is the new
momentary param `vis_flash` (scene and motion excluded, not in a pset), sent as OSC field
`flash`; `hydra.js` keeps its scene flash alive while it is held. Row 2 colours: rec red is
softer and leans rose ({118,28,30}), and the two freeze pads are a new hue ICE ({52,92,127}, a
periwinkle blue) instead of cyan, so they read apart from rec and from the slate blue of
"available". Tests: 4 assertions in section 30a.

Hundred-and-thirteenth change: **MIDI to the picture, and a LAN mode (Lua and visuals, the
count stays 66)**. `lib/minput.lua` hands every MIDI message of every port to `Mosc.midi_in`,
which sends notes, changed CCs, program changes and start/stop at once as `/mangler/ev/<name>`
with integer arguments (at most 24 per frame; the clock is never sent). New param `vis_midi`
(on by default; scene, motion and pset excluded; group count 6). The bridge forwards an event as
`{ev, a}` without keeping it as state. `hydra.js` has a doodle layer (shapes that draw
themselves, words that type themselves: PTN A01, TRK 3 C4, CC74 20, PLAY, STOP, from an idea
the user pasted) over the looks and under the display; a few ambient ones appear when nothing
plays. `MANGLER_LAN=1` (`LAN=1 sh visuals/start.command`) opens the bridge to the local network;
the page now connects to the host that served it and asks no microphone over the network. Tests: 8 assertions
in section 30b, one in `test_bridge.js`. Not tried with an Octatrack.

Hundred-and-fourteenth change: **the sound review's clicks and timing (ENGINE and Lua, the
count stays 66, needs a RESTART)**. A review asked how to make mangler sound better; ten
findings were confirmed, and this fixes all ten. Engine: a mode change RELEASES the drone
(10ms in, 20ms out, `gate` and `handover` args, no new command) instead of freeing it. The
record write has two 10ms linear gates (`recG`, `regG`), and the head runs until they are
down, so punch-in, punch-out and a regen start fade instead of printing a step into the take.
PV and the Clouds source get PLAY's seam fade (`seam`). The drone head stops on the same 50ms
lag as io's level, so STOP fades instead of thumping. A filter type change is a 20ms crossfade: LP
and HP each have a DFM1, always running (one more DFM1 of CPU; the device sits near 30%). `grain_level`, the drone `pan` and PLAY's `pitch` are lagged.
The delay line is one control block short, so every echo lands on time (it drifted 1.33ms a
repeat). The master limiter's lookahead is 3ms, not 10ms, so the output is 6ms late, not
20ms. Lua: `Mdeck.pset_read` snaps a deck's loop when the pset stores no loop points (the
album set), so reloading the same file no longer keeps the player's last slice.
Tests: 2 assertions in test_deck. All checks pass on Lua 5.3. On the device 2026-11-11 it
compiles at `count: 66`, every def builds, modes cycle with no leftover synths, and CPU sits
near 19%. Nobody has listened: each fix still needs an ear.

mangler2, first change: **a second engine track (ENGINE and Lua, the count is 92, a new
script)**. mangler2 is mangler forked into its own script (`mangler2.lua`, class
`Engine_Mangler2`, SynthDefs `\mangler2_*`) so the S-4 tracks idea can be tested beside
mangler without touching it. Engine: a second drone slot (`setMode2`, the same release law)
on the same take, writing its own bus; a strip synth (`\mangler2_strip`) gives it io's
filter (two DFM1s, the 20ms type crossfade) and a level; io adds it after its own filter, so
drive, delay and reverb are shared. Track 2 shares level, rec and freeze with the take, so
STOP halts it too, and it has no erosion head. Commands: `t2_` plus 21 drone args, the
strip's four and `t2_mode`: 26 new, count 92. Lua: the "track 2" group of 26 params
(PARAMS and MIDI only, no page yet), classified like track 1 in scenes, morph and motion,
with SHORT words, the fine step, RATE_IDS and purity. Default OFF, so it costs nothing
until switched on. Tests: the count and the id checks know track 2; one purity row.

mangler2, second change: **fewer scripts in SELECT (folders only, no code change)**. norns lists every
`.lua` under dust/code except in folders named lib, data, crow, test or docs. `tools/` is
now `test/` and `presets/` is now `data/`, so the harnesses, the uisim and the scene and pad
files no longer show as scripts. Every path in the scripts, tests and docs moved with them;
the change log and the 2026-11-06 measurements keep their old paths as history. The
rebuilt presets are byte-identical. All checks pass on Lua 5.3.

mangler2, third change: **the track switch (Lua, and one engine poll; the count stays 92,
needs a RESTART)**. VOICE and FILTER address one engine track at a time. K3 held to the arc
on either page flips the track (the tap keeps MODE and TYPE, as TAKE's K3 keeps SNAP under
UNDO); `track_sel` is the param, a UI cursor kept out of scenes and motion. On track 2 the
title reads VOICE 2 or FILTER 2, every knob and key reaches the `t2_` twin (`ctx.tid`), and
the page draws track 2's mode, texture, window and head (new poll `play_phase2`). Track 2 has
no erosion, so VOICE in PLAY keeps scan and pitch on K1 and FRZ on K2; drive and dry/wet are
shared. OPEN on track 2 is its own throw (`throw` takes a snapshot key). A header flag T2
lights while track 2 sounds. The footer words and values of a `t2_` id read as track 1's.
Tests: 26 assertions in test_control's last section, the T2 flag in test_screen, and a
`track2` render variant in the check (81 shots).

mangler2, fourth change: **the TRACK 2 page, and track 2 in the visuals (Lua and visuals;
the count stays 92)**. A new page after VOICE, TRACK2 (title "TRACK 2"): track 2's mode rail,
the take with track 1's window dim and its head dashed, track 2's window bright with brackets
and a solid head, and a level bar marked at unity. E2/E3 move track 2's window (the fine step),
K1+E2/E3 its level and pitch, K2 is ON (a tap latches, a hold plays while held, and on brings
back the last mode, PLAY the first time), K3 cycles its mode. OFF, STOP or level 0 lay it flat
and dim. The VOICE rail is now one helper (`mode_rail`). The short header bars are 3px (was
4): the twelfth page dot and the T2 flag left the worst case 2px short of the dots. The test
page list and the renderer now read a page name with a digit (they silently dropped TRACK2,
which shifted every later page's index). mosc sends track 2's state (`t2_on`, `t2_mode`,
`t2_level`, `t2_play`, its window, size, density, pitch, cutoff); the visuals draw it as a cold
blue column over the look (o7), name it in the display, and pick BARS for the page in AUTO.
Visuals also fixed for mangler: a page opened over the network halted at once (Hydra makes no
`a` without audio), and such a page now reacts to the sound the listening page relays through
the bridge. Tests: 13 assertions for the page, two renders in the track2 variant (84 shots).

mangler2, fifth change: **four tracks and the routing (ENGINE and Lua, the count is 156,
needs a RESTART)**. The engine's track 2 became tracks 2 to 4 (`extra`, one Event each: drone,
strip, buses; `setModeN`), with commands `t<n>_*` (26 a track). ROUTING, from the S-4's sends:
`send_<from>_<to>` feeds one track's filtered output into another track's filter (12 sends);
each track writes its post-filter output to its own bus, a send arrives a block late through
InFeedback and a LeakDC'd tanh, so a ring can feed back but not run away. A strip runs only
while its track plays or a send feeds it (`updateStrip`, the pause 100ms late so a release is
heard). Lua: `track_sel` is 1 to 4 (K3 held on VOICE/FILTER steps 1>2>3>4>1); the TRACK2 page is
TRACK (tracks 2 to 4, K3 held steps 2>3>4); a new ROUTE page draws the sends as a 4x4 grid (rows
FROM, columns TO, cells filled by level, the cursor framed, row labels bright while the track
sounds): E2 walks the cells (`route_sel`), E3 sets the send (`@route_amt`), K2 PATCH toggles it
(off, or back to its level, half the first time), K3 jumps a row and held clears every send.
Groups: "tracks" (2), "track 2/3/4" (26 each), "routing" (12). Classification, SHORT words,
RATE_IDS, FINE_IDS, EDGE_PAIRS and purity cover tracks 3, 4 and the sends; the header flag
reads T2 to T234. Fixed: `enc_param` had turned an empty K1 slot (MOTION, SCENE) into the base
param (`alt and m[2] or m[1]`), the trap its comment warns about. The writer pips in the header
are 1px gap now (thirteen page dots). On the device: count 156, every def builds; four GRAIN
tracks with FX, all sends and resonant filters at 48% of the thread, 0 xruns over 60 s
(doc/dev/measurements/2026-11-12/four-tracks.md). Nobody has listened.

mangler2, sixth change: **one focus and the TRACKS hub (Lua only, the count stays 156)**. The
user found four tracks hard to reach with three knobs: only TRACK reached tracks 2 to 4, and
routing was a page of its own. Now `track_sel` is THE focus and TAKE, VOICE and FILTER all
follow it (titles TAKE 2, VOICE 2 ...; `TRACK_PAGES` gained TAKE). TAKE on track n edits its
window (E2/E3, K1+E2 slides it, K1+E3 its jitter), draws the other tracks' windows as dim marks
along the top and their heads as ticks, and SNAP puts the track's window on track 1's and back.
TRACK and ROUTE became one page, TRACKS: the four tracks as rows (mode, window with head,
level); E2 the focus, E3 its level (track 1's is grain_level), K2 ON, K3 MODE; with K1 held,
the send grid, and K1+E2/E3 pick and set the focused track's sends (`@route_to`, `@route_amt`;
the cursor stays in the focus's row). 12 pages. A track turned on with its window still at
the default (the whole 60s buffer) starts on track 1's window: on the device track 2 played
the empty buffer past a 32s take for half of every loop. The test page walks now put the focus back on
track 1, since TRACKS's E2 moves it.

mangler2, seventh change: **own material per track, the S-4 way (ENGINE and Lua, the count
is 158, needs a RESTART)**. Each track records and plays its own 60s: the engine has four
buffer pairs (`bufLs`, `bufRs`; bufL/bufR are track 1's), each extra track's drone reads its
own, and two commands point the rest: `rec_track` (the pair io records, regens and prints
into) and `buf_track` (the pair clear, read_file, write_take, read_take and the pad voices
use). Lua: `track_sel` is the FOCUS, and `ctx.focus_take` keeps each track's take state
(TAKES: wave_any, take_len, undo, SNAP memory), swaps the focused one in, rewrites the window
ids (`WIN`, so window_bounds and every take gesture are the focused track's), swaps the
waveform strip (`Mpages.focus_wave`) and moves the engine. A pass recording when the focus
moves ends on the old track and opens on the new one. Recording into an OFF track switches it
to PLAY. REC END (`rec_end`, take - record): LOOP records over the start as before; ONE-SHOT
ends a full 60s take and records on into the next track (on track 4 it stops). PSETs save and
restore every track's take: track 1 as `take-NN` (mangler's name, so a mangler pset still
loads), tracks 2 to 4 as `take2-NN` ..., undo as `undo2-` ... NAVIGATION: K1+E1 picks the
track from any page (the scene morph stays on SCENE's E3); the track pages (TAKE, VOICE,
FILTER, TRACKS) carry an inverted badge with the track number before the device name, and the
page pop reads "2 VOICE". TRACKS shows EMPTY for a track with no material.

mangler2, eighth change: **the presets carry four tracks (Lua and presets; the count stays
158)**. Each track 2 to 4 gets a `t<n>_file` param (its own material from a file, scene and
motion excluded; group counts 27): `ctx.track_load` loads the focused track exactly as the
take, and another track into its own buffer through buf_track, with its own strip, take state
and a window snapped to the file. `test/make_set.lua` now gives every preset four tracks of
material: track 2 deck 1's part, track 3 deck 2's, track 4 the take again (1 to 10) or the
tape's stretch (11, 12). They load OFF, so each preset sounds as it did; TRACKS (K2) brings one
in as an engine track. The tracks' windows stay out of the pset: the file snaps them.

mangler2, ninth change: **COLOR, SPACE and modulators per track, the rest of the S-4 chain
(ENGINE and Lua, the count is 173, needs a RESTART)**. COLOR: every track has its own drive
and a new crush (sample rate down 32 times and 16 to 4 bits at the top, a true bypass at 0).
Track 1's are io's `drive` and `crush`; tracks 2 to 4 get `t<n>_drive` and `t<n>_crush` in
their strips. The drive used to sit after the join and colour all four tracks; it now colours
track 1 only, so `test/make_set.lua` copies a preset's or scene's drive to every track
(test_set counts that copy as one move). SPACE: each track's own send into the shared delay
and reverb (`fx_dly`, `fx_rev`, `t<n>_fx_dly`, `t<n>_fx_rev`), 1 by default, which is the
sound from before. They sit at the end of each row of the TRACKS routing grid (columns D and
R), so K1+E2 walks a track's three sends and then its two FX sends. The FILTER page's K1
layer is now the focused track's drive and crush (the curve draws as stairs while crushed);
dry/wet moved to MIX K1+E3, where the norns monitor level was (it stays in the system LEVELS
menu). DRY clears every track's drive and crush. MODULATORS: four instead of two, each with a
track (`lfo<n>_track`). A target names track 1's knob and moves track n's own on track n; a
knob all tracks share (delay, reverb, dry/wet) stays shared; a knob the track lacks (wear)
moves nothing. Picking a target on MOTION puts the modulator on the focused track. MOTION
shows four modulator rows ("3>T3 CUT"), TRACKS draws a small wave on a modulated track, and
the targets list gained crush, the two FX sends and the level (append only). Engine: 3 new
io commands and 4 more strip keys per track (66 + 3 + 3 x 30 + 12 + 2 = 173). On the device
2026-11-12: compiles, `count: 173`. The worst case takes 45% of the scsynth thread with 0
xruns over 60 s: four GRAIN tracks, all coloured, FX and four modulators
(doc/dev/measurements/2026-11-12/color-space-mods.md). Nobody has listened yet.

mangler2, tenth change: **GRAIN is a granulator that reads the take; Clouds moves to CLOUD
(ENGINE and Lua, the count stays 173, needs a RESTART)**. On a norns with mi-UGens, GRAIN
was MiClouds on the playing window. Its grains came from about the last second of playback,
so the window, spray and position knobs barely shaped it. Now:
- GRAIN (`\mangler2_grain`) grains the track's window directly, with one stream of stereo
  grain pairs. Each trigger starts a left and a right grain at the same time, place, length
  and pitch, so the take keeps its stereo image.
- `spread` 0 is the image as recorded, and 1 throws each pair to one random place.
- `pos_jitter` (SPRAY) scatters the grains over the window. Every grain is also scattered
  by a quarter of its length, so grains no longer comb into a buzz.
- A grain is centred on its place and stays inside the window, so it never reads the
  empty buffer past the take.
- `grain_jitter` now sets the timing too. At 0 the grains form a regular stream that keeps
  a steady level. At 1 the timing is Poisson, the old law: on the device 18% of the default
  cloud fell below -50 dB between clumps.
- The loudness law follows the overlap up to 64. The cloud is trimmed 2 dB, so the default
  is 0.8 dB under PLAY with the limiter idle.
- `pv_freeze` holds the head while the grains go on: FRZ and HELD now work in GRAIN.

CLOUD is the sixth mode option (append-only, engine mode 5): MiClouds as before, trimmed by
6 dB, because it measured 6 dB above PLAY. It falls back to the granulator without
mi-UGens. The K3 cycle is PLAY > GRAIN > WARP > PV > CLOUD > PLAY, and grid row 5 x6 is
CLOUD. VOICE in GRAIN: E2/E3 size and density, K1+E2/E3 SPRAY and the pitch spread. CLOUD
keeps scan and pitch on K1. The mode rail fits five words, and OFF/HELD moved under it. In
GRAIN the cloud draws its pairs (half left, half right, 1 - SPREAD from the middle).

Pad voices: the same stereo pairs and timing law. Each grain starts up to half a grain
after the pad's point, inside the slice, so a held pad no longer buzzes on one sample. The
presets' GRAIN scenes are now CLOUD, so the set keeps the voice it was tuned on. On the
device: doc/dev/measurements/2026-11-12/grain.md. Nobody has listened yet. A script loaded
between `compile done` and the `engines:` line hung on the engine (CLAUDE.md).

---

## Build order (procedural, each ends in an on-device gate)

Full per-stage design — param lists, SynthDef args, command tables, acceptance tests — lives
in `doc/dev/spec.md`. Summary:

- **S0** loadable skeleton (this ship): no-op pass-through engine + Lua router/params shell.
- **S1** RECORD + GRANULAR + WINDOW — `RecordBuf` live capture, `GrainBuf` cloud, slice window.
- **S2** TIME-STRETCH MODES — `mode = GRAIN | WARP | PV` on one voice (Warp1 + phase vocoder).
- **S3** TAPE — softcut parallel path (loop window, varispeed/reverse, stutter, freeze).
- **S4** FILTER + FX — LP/HP/BP filter, delay (time/fb/mix), reverb (FreeVerb, size/mix).

Rationale: softcut (separate audio core, near-free) does everything it can; scsynth does
only what softcut cannot (granular, time-stretch, custom filter/delay/reverb). GRAIN/WARP/PV
are a **mode switch** on a single SC voice, never run together (Pi4 = one scsynth core,
xruns past ~60%).

Hundred-and-fifteenth change: **the doodles come only from played events, and six richer
shapes (visuals only)**. The ambient words and drawings that appeared when nothing played
(they showed the Octatrack's screen words, CROSSFADER among them) are gone: with no MIDI event
nothing is drawn. A note draws one of six shapes by track and pitch (rings with tick marks, a
low-poly shard with spokes and corner dots, a spiral, a burst, a lattice, a scribble), each track in its
own warm tape colour. A CC types its word at most four times a second; the display line shows
every value. The Octatrack link was seen working by the user (CC 39, 40 and 41 appeared); the
CC 70 to 97 mapping and the toggle buttons are still not confirmed.

four, first change: **mangler2 becomes the instrument, named four (names only, the count
stays 173, needs a RESTART)**. The one-track mangler retires; it stays in git as the tag
`mangler-1`. main's 115th and 116th changes (the folder rename and the visuals over the
network) were already here as mangler2's second and fourth, so the merge kept this tree.
The new names: script `four.lua`, class `Engine_Four` in `lib/Engine_Four.sc`,
`engine.name = 'Four'`, SynthDefs `\four_*`, `dist/four_single.lua`, and the presets
`data/four-NN.pset` with `four.pmap.example`. On the norns it lives in `dust/code/four` and
`dust/data/four`; the data folder starts as a copy of `dust/data/mangler2`, with
`mangler2-NN.pset` renamed `four-NN.pset` and `mangler2.pmap` renamed `four.pmap`. The PARAMS
separator and exported takes say `four`. The OSC addresses stay `/mangler/...` (the visuals
read them), and the log lines still start with `mangler:`.

four, second change: **you can see what is recorded and what plays (Lua only, the count
stays 173)**. Play-tested as "hard to understand: what is being recorded, and what is T234".
The header now starts with the four TRACKS, one cell each, on every page:
- A white box is the track the page edits (TAKE, VOICE, FILTER, TRACKS).
- On a shared page (DELAY, REVERB ...) the focus is only underlined, because those pages
  edit no track.
- A bright number sounds and a dim one is silent.
- The track being recorded blinks as a box.

The cells replace the inverted badge, the T2 / T23 / T234 flag and the R flag. TAKE says
what it records in words: REC TRACK 2, and with REC END on ONE-SHOT, THEN 3 (THEN STOP on
track 4). TAKE no longer draws the other tracks' windows and heads: each track has its own
take, so those marks were on other material and read as part of this one. A writer flag
keeps its letter and blinks only its dot, so it never vanishes for half the blink. The page
dots moved to a 3px pitch, with the current page the one bright dot, to make room for the
cells.

four, third change: **one effect slot for each track (engine and params, the count is now
185, needs a RESTART)**. Asked for as "some effects extra more than delay and reverb", for
each track. Every track has one slot after its drive and crush:
- `effect` picks OFF, CHORUS, FLANGE, WOBBLE, RESON or RING. OFF is a true bypass.
- `effect_amt` is the depth, the feedback, the ring time or the mix, as the type needs.
- `effect_rate` is the speed, the note (C2 to C6) or the frequency.

Tracks 2 to 4 have the same three with the `t<n>_` prefix. One slot and two knobs keep the
controls small: four separate effects on each track would be about forty params. In the
engine it is one build-time function (`fxSlot`), used by io and by the strip. CHORUS, FLANGE
and WOBBLE share one comb pair. The count: 3 more for track 1 and 3 for each of tracks 2 to
4, so 173 becomes 185. DRY sets every slot to OFF, the purity mark goes dark for an effect
on track 1, scenes and motion lanes hold all three, and a modulator can move the amount and
the rate. There is NO page yet: the slot is in PARAMS (filter, and track n) and can be
MIDI-mapped. On the device: `count: 185`, no SC errors, each type changes the output, and
four GRAIN tracks take 42.7% of the scsynth thread with the slots off and 43.3% with them
on (doc/dev/measurements/2026-11-12/effect-slot.md). RESON reads about 8 dB quieter than the
others. A preset saved before this change does not reset the effect. Nobody has listened yet.

four, fourth change: **the EFFECT page (Lua only, the count stays 185)**. The effect slot
gets its own page, after FILTER, so there are thirteen pages. It edits the focused track,
like TAKE, VOICE and FILTER.
- E2 is AMOUNT and E3 is RATE. K1 held has no knob there.
- K3 is TYPE: a tap steps CHORUS, FLANGE, WOBBLE, RESON, RING and round again. It skips
  OFF. Held, it steps the focus to the next track.
- K2 is ON, under the punch law: a tap latches, a hold sounds the effect only while held.
  Off remembers the type. The first on is CHORUS.
- While E3 turns, RATE reads in the unit of the effect: a speed in Hz for CHORUS and
  FLANGE, a note (C#4) for RESON, a frequency for RING. The font has a `#` now.
- The body draws one trace the way the effect moves the sound: copies that drift
  (CHORUS), a train of close echoes (FLANGE), a wave whose time bends (WOBBLE), a
  string that rings (RESON), a wave cut into beats (RING). OFF is a dim word and a flat
  dim line. The effect of a silent track is drawn dim.

The header had no room for a thirteenth dot in its worst case (every flag lit on a six
letter title): the dot row moved 1px towards the edge and the flags start 1px closer to
the title. The visuals show the FILTER look on EFFECT. Tests: the keys, the knobs and DRY
in test_control, the three brightness cases in test_screen, nine new shots in the render
suite. On the device (a script reload, no restart): `count: 185`, thirteen pages, K3 walks the five
effects, K2 switches off and back to the last one, E3 moves the rate, the screenshot matches
the render, no Lua errors, CPU unchanged at 27.5%. Nobody has listened yet.

four, fifth change: **RESON is as loud as the other effects (engine, the count stays 185,
needs a RESTART)**. RESON's peak was about 8 dB under the others on the device. Its gain
law was the exact one for noise (the square root of 1 minus the feedback squared), and
music has less energy at the comb's pitch than noise has. The power is now 0.25. On the
device after a restart: `count: 185`, no SC errors, and RESON sits within about 4 dB of
the dry signal at three amounts and three notes
(doc/dev/measurements/2026-11-12/effect-slot.md). Nobody has listened yet.

four, sixth change: **an exact read head, and effect depth as pitch (engine, the count
stays 185, needs a RESTART)**. SuperCollider is on the Mac now, and test/dsp/ compiles the
real engine there (with a stand-in for CroneEngine) and renders its SynthDefs offline.
The first run found two defects, and both are repaired.
- The read head of PLAY, PV and CLOUD was one float from 0 to 1 across the 60 s buffer.
  A float has 24 bits and the buffer has 2.88 million frames, so the head landed up to a
  quarter frame off on every sample. A 5 kHz tone 54 s into the buffer read with noise at
  -38 dB at pitch 1 and -25 dB a semitone up. The head now counts in frames, in two parts
  (whole frames and the place between two frames), and `exactRd` does the cubic from four
  plain reads. At pitch 1 the output is the buffer, bit for bit (-154 dB), anywhere in the
  buffer, forward and reverse, and after a window move and a scan change. Away from pitch
  1 the noise is -49 dB anywhere, which is the limit of the cubic curve itself.
- CHORUS and WOBBLE set their depth in time, so the pitch bend grew with the rate: CHORUS
  reached -456 to +361 cents at the top of both knobs, and WOBBLE 140. The depth is now
  set in cents: CHORUS 5 to 30, WOBBLE's wow up to 50 and its flutter 15. Measured after:
  CHORUS 27 cents at the top, 18 at the defaults; WOBBLE 50.
Two repairs from doc/dev/dsp-plan.md were dropped after the math: the antialiased drive (it
costs 3 dB at 12 kHz for 5 to 12 dB less aliasing) and the lowpass before RING (it only
acts above 20 kHz). NOT on the device yet: the cost of `exactRd` (eight plain reads for
each track in place of two cubic reads) is not measured, and nobody has listened.

four, seventh change: **FourStretch, our own UGens for PV, WARP and PLAY (engine and a
new C++ plugin, the count stays 185, needs a RESTART and a build on the norns)**. Stock
UGens cannot stretch correctly, and the bench proved it: the old PV changed pitch with
scan and ignored its pitch knob, and `Warp1` did not return its input at speed 1.
- `ugen/four_core.h` holds the algorithms in plain C++, and `ugen/test_core.cpp` proves
  them with no SuperCollider (41 checks). `ugen/FourStretch.cpp` wraps them as three
  UGens, and `lib/FourStretch.sc` is their one class file.
- PV is a phase vocoder with locked phases. It reads two frames one hop apart at the
  head, so the head can crawl, stand still or run backward. Left and right share one
  rotation, so the stereo image holds. A rise in level resets the phases, so an attack
  stays the take's own. FRZ now holds the head, as in GRAIN, and pitch is its own knob.
- WARP is WSOLA. A grain starts where it continues the last one, or at the best match
  near the head. Its level now equals PLAY's (the stock voice was 3.4 dB louder).
- PLAY reads through a windowed sinc. Pitched reads went from -49 dB to -70 dB of
  noise, and nothing folds above pitch 1.
- Both stretches run at pitch 1 and one resampler makes the pitch. A first version
  resampled every frame and took 9.5% of a Mac core at pitch 2; this one takes 1.5%
  (with a real-input transform, which gives the same spectrum for half the work).
- Every position and count is 64 bits. The norns is a 32-bit system, and a `long`
  there wraps after a few hours of samples.
- The engine looks for the binary in the Extensions folder. Absent, it builds the stock
  voices and says so in the log.
Measured on the Mac through the real engine (test/dsp): at speed 1 PV and WARP read a
5 kHz tone 54 s in with -109 dB off the tone; at speed 0.5 the tone stays at 5 kHz with no
level swing (the stock WARP swung 2 dB, the stock PV dropped to 2.5 kHz); pitch 2 at
speed 0.5 lands on 10 kHz. NOT on the norns: the plugin is not built there, its CPU on a
Pi is unknown, and nobody has listened.

four, eighth change: **FourStretch on the norns: the build, FFTW, and the measured cost
(plugin only, the count stays 185)**. The sixth and seventh changes went onto the device.
- The engine alone (no binary): `count: 185`, the log says `FourStretch absent`, and four
  PLAY tracks through `exactRd` take 41.8% of the thread.
- The proof (`ugen/test_core.cpp`) passes on the norns, and the plugin loads there.
- The first build was too heavy: four PV tracks took 58.7% at pitch 1 and 85% at pitch 2.
  A timing of each part on the norns found three causes, and two are repaired.
  - Our own transform took 70 us for a frame. `-DFOUR_FFTW` now takes the transforms from
    FFTW (21 us). The plan mode is `FFTW_ESTIMATE`, so every start gives the same output.
    The spectrum is the same to the rounding of a float: the proof passes with it.
  - The resampler kept its place as one `double` and converted it to 64 bits for each
    sample, which is a library call on a 32-bit system. It now keeps whole samples and a
    fraction apart. The output is bit for bit the same.
  - NOT repaired: the 32 kernel weights of a pitched read take 2.1% of a core for each
    track. They come from two table reads for each tap.
- With FFTW: four PV tracks take 53.4% at pitch 1 and 72.3% at pitch 2 (3 xruns). Four
  WARP tracks take 45.8% and 60.0%. Four PLAY tracks take 41.5% and, at pitch 1.5, 50.5%.
- `-O3` and `-ffast-math` made the code slower on the Pi. The build keeps `-O2`.
The record: doc/dev/measurements/2026-11-13/fourstretch.md. Nobody has listened yet.

four, ninth change: **less CPU with the same sound: an exact kernel, buffer reads with no
division, and our own tanh (engine and plugin, the count stays 185, needs a RESTART)**.
The user's set ran at 67 to 69% on the screen, which is over the budget.
- The kernel of every pitched read is now computed, not read from two tables. The sinc
  comes from one sine and one cosine for each sample, so it is exact to a float. The
  window comes from a table of 257 rows, read between two rows. The four taps nearest
  the read place get their own division. NEON does the rest four taps at a time. The
  resampler at pitch 2 fell from 3.2% of a core to 1.0%, and a pitched PLAY read went
  from -72 dB of noise to under -96 dB.
- `Buf::at` took a 64-bit division for every sample it read, which is a library call on
  the norns. The usual case now needs none. WARP's search for a grain start fell from
  500 us to under 200 us, and one WARP track from 1.6% to 1.0%.
- PV finds the rise in level with NEON, four bins at a time.
- `tanh` from the C library costs 0.4% of the thread for each channel, and the engine
  has 28 channels of it (drive, the send input, RESON, the delay loop, the shimmer).
  `FourTanh` is the same curve to 2e-7 (-136 dB against the value) for a tenth of the
  cost. The engine uses it when the plugin is there, and `.tanh` when it is not.
- A first NEON kernel with a Newton division for each tap was no faster than the tables.
  The division-free table for the far taps is what gave the gain.
On the device: `count: 185`, no xruns. Four PLAY tracks fell from 41.5% to 36.0%, four
WARP at pitch 2 from 60.0% to 47.1%, four PV at pitch 1 from 53.4% to 48.6%. Four PV at
pitch 2 take 64.1%, still over the budget. The proof has 44 checks now.

four, tenth change: **a track leaves its filter at the level of its take (engine only, the
count stays 185, needs a RESTART)**. The user heard mud with four tracks. One track
measured flat to 19 kHz, so no filter dulls it. But one PLAY track left the engine 7 dB
louder than its take, and with three or four tracks the master limiter held the peaks
down all the time (crest factor 7 dB, against 11.6 for one track).
- The cause: DFM1 at input gain 0.5 already passes a tone 1.0 dB louder, and the engine
  doubled its output as "makeup". `dfmTrim` (0.891) replaces the x2 in both filters.
- Now the engine output equals its input for one PLAY track (-24.7 dBFS both), and four
  tracks of preset 1 peak at -2.7 dBFS with a crest factor of 12.1 dB.
- EVERYTHING is 7 dB quieter at the output. The balance between tracks and presets is
  the same. Drive, RESON, the sends and the delay loop see 7 dB less, so their `tanh`
  bites later on the knob. Regen and resample now write the take back at its own level.
The record: doc/dev/measurements/2026-11-13/mud.md. Nobody has listened to this change yet.

four, eleventh change: **the tape and the layers show what is on them (Lua only)**. The
user never saw a deck's wave fill up and could not tell if a recording was there.
- The cause: a deck strip drew all 60 s of the deck, and the picture had 128 bins. A 4 s
  loop was a sliver 8 pixels wide. The TAPE page drew no wave at all, only a rail.
- A deck strip now shows the loop: the loop's two ends are the strip's two ends. While
  a first pass is open, it shows the pass, 8 s at least, so the pass fills the strip
  from the left. A rail under the strip shows where that stretch sits in the 60 s.
- The decks keep 1024 bins (59 ms each). `paint_bins`, `clear_bins`, `fill_wave_bins`,
  `wave_lane` and the wav fill read the size from the strip. The take keeps 128.
- TAPE draws the wave and the head under the reels. A loop that plays unheard says
  `SILENT / SEE MIX`: the MIX crossfade is where its sound went.
- LAYERS and the tape lane of MIX use the same view.
On the device with a drum loop: a 4.6 s tape loop and a 3.5 s layer fill their strips
and each hit shows. No test of the new view exists yet in test_screen.

four, twelfth change: **lanes: a track runs only what is heard, and it has a second
effect slot (engine and Lua, the count goes from 185 to 197, needs a RESTART)**.
- Each track's path from its voice to the mix is a LANE: a group of small synths. The
  in synth, one filter family (LO for LP and BP, HI for HP), the colour synth while
  drive or crush is above 0, one effect synth for each slot that is on, and for tracks
  2 to 4 the out synth. `\four_strip` is gone, and io reads track 1's lane from a bus.
  Before, every track ran both filter ladders, the crusher and all five effects.
- A change of filter family and a change of effect are crossfades between two synths,
  released and started in one bundle (20 ms and 50 ms, as before).
- The second slot: `effect2`, `effect2_amt`, `effect2_rate` for each track, after the
  first in series. They are in the scenes, the motion lanes (appended at the end) and
  the modulator targets. On EFFECT, K1+E2 and K1+E3 turn its knobs, and its name shows
  top right. Its TYPE has no key yet: it is in PARAMS.
- A cloud holds 32 grain pairs at most (`maxGrains`), and the level law stops there
  too. The user's set reached 100% with two dense GRAIN tracks and two pitched PV
  tracks. That set now takes 59.8% with no xruns.
- An argument named `s_bus` beside `p_bus` broke the def's event function (both read
  as `bus`). They are `sbus` and `pbus`.
On the device: `count: 197`, four PLAY tracks 25.2% of the thread (36.0% before), four
PV at pitch 2 53.0% (64.1%). doc/dev/measurements/2026-11-13/lanes.md. Nobody has listened.

four, thirteenth change: **the two layer decks are gone (Lua only, the count stays 197)**.
The four engine tracks replaced them. The tape stays, on the deck law in lib/mdeck.lua.
- Removed from four.lua: the decks `lay1` and `lay2`, the LAYERS page with its keys and
  its encoder targets (`@lay_level`, `@lay_rate`, `@lay_move`), the group `grp_layers`
  with its 26 params (`layer_sel`, `layer_wet`, and for each deck file, rec, play, level,
  rate, reverse, start, end, pre, fade, width, snap), the layer file load, the layer
  SNAP, the bounce that threw the record source WET while a layer was armed, and the
  layer audio in a PSET. There are twelve pages. `cut_source` alone decides what the
  tape records.
- Removed from the modules: `body_LAYERS`, `layer_strip` and the header's L flag
  (mpages), the LAYERS workspace of the grid (mgrid), the layer ids in the scene lists,
  the edge pairs and the extent clamp (mscenes), and the forward of softcut phase
  events to other decks (mtape). mdeck lost `load_file`, the three `pset_` functions and
  the `layer_quantize` hook. It keeps `new`, the level, the width, `on_phase` and the
  loop-pedal law: the tape waits to fold onto that law, and test_deck drives it.
- `MOTION_IDS` is append-only, so the fourteen layer ids stay in their places as
  tombstones, named in `MOTION_TOMBSTONES`. `motion_lane` keeps its range. A lane is
  saved by id, and a saved lane that names a deleted param is skipped on load, as before.
  test_control lets only a tombstone name a missing param, fails if a tombstone becomes
  a param again, and pins the places (lay1_level 60, scene_morph_amt 74). The modulator
  `TARGETS` held no layer id.
- The album presets (test/make_set.lua, rebuilt): track 2 does what deck 1
  did and track 3 what deck 2 did. Deck playing is mode PLAY. The deck's level is the
  track's level, the same linear gain. The deck's rate r is the track's pitch r at scan
  1, and a reversed deck is scan -1. Width and seam have no equivalent and are dropped.
  A deck was outside the engine, so the two tracks send nothing into the delay and the
  reverb and take no drive (only track 4 mirrors the drive now). `sc_level` scales the
  whole engine, the two tracks included, so every scene that lowered the take with
  `sc_level` now uses `grain_level`. Only the three OUT scenes still close `sc_level`.
- What is not the same: a track passes its own filter (open here) and the master
  limiter, the delay's crossfade ducks it a little (0.4 dB at a delay mix of 0.3), and
  three PLAY voices now run on scsynth where softcut ran two decks at no cost.
- Tests: the layer tests are deleted. Tests that used a layer to prove a general law
  now use the tape or the window (the fine step, the punch law, the grid span, the
  release after a page change, STOP, the scene clamp, the motion pair). test_deck builds
  its own decks `dk1` and `dk2`. The presets in `data/layers/` belong to the old
  `layers` build: test_control lets them name the removed layer ids and nothing else.
- test/device: stage 9, checks 11.1 to 11.8 (not 11.2d), 12.3 and 13.5 are removed from
  gate.py, and 10.5 reads the take and the tape. measure.py records the tape where it
  recorded a layer. doc/dev/device-gate.md still lists the old rows.
`check.lua` passes on Lua 5.3. Nothing ran on the device, and nobody has heard the
presets. doc/dev/layers.md and `data/layers/` are old and still there.

four, fourteenth change: **our own grain cloud, a new flanger and an ECHO type (engine,
plugin and Lua, the count stays 197, needs a RESTART and the new binary first)**.
- `FourGrain` is the pair of `GrainBuf` of GRAIN as one UGen, with the same laws: the
  start at the trigger's sample, the 4-point cubic, the Hann from a sine recurrence, a
  window buffer read between its points, the equal-power pan. It keeps a grain's start
  place exact where `GrainBuf` rounds it to a float (a quarter of a sample late in a
  60 s buffer). It costs 0.17% of the thread for a pair, against 0.27%. A cloud holds
  48 pairs with the plugin and 32 without it, and four full clouds take 57%.
- A first version filled small arrays and read them back as vectors. A prefetch of the
  next block's memory changed nothing, and was removed.
- FLANGE was harsh. It has its own synth now: the sweep moves evenly in pitch (0.25 ms
  to 8 ms), the feedback passes a 5 kHz low-pass and a soft clip, and the dry signal
  is 1.41 ms late so the wet one sweeps through zero. Without the plugin the old
  flanger stays.
- `FourDelay` is the delay behind it: a 4-point read, and a low-pass and a soft clip
  in its feedback path. ECHO (effect type 7, appended) uses it for a delay of the
  track's own, 30 ms to 1.2 s. RATE is the time and reads in ms, AMOUNT is the
  feedback and the echo level.
- The plugin's UGens no longer share a buffer between an input and an output: the
  cloud cleared its outputs first and wiped an input that way.
- The level law of the note voices went back to 64 (the twelfth change lowered it by
  mistake, with the drone's).
On the device: `count: 197`, the user's 100% set takes 57.3% with no xruns. Nobody has
listened to the flanger or the echo yet.

four, fifteenth change: **the name everywhere, the opening text, and an opening picture
(engine and Lua, the count stays 197, needs a RESTART)**.
- The log lines start with `four:` (they said `mangler:`), in the engine and the Lua.
- The OSC addresses are `/four/...`, in `lib/mosc.lua` and `visuals/bridge.js` together.
- Printed and converted files are `four-print*` and `four-srconv.wav`.
- The device tools looked for `mangler_*` synth names, which no longer exist: the
  reverb, delay, erode and repeat checks of `gate.py` read `four_*` now.
- The comment at the top of `four.lua` is what norns shows when you select the script.
  It is new: what the script is, how to start, every key and knob, each page in a line.
  Its lines are short enough for the norns screen. The notes for a developer are a
  second comment block under it.
- The script opens with a picture of a second and a half: four bars rise and the name
  lands on them. Any key or knob ends it. (A line "ALL MANKIND" under it was removed
  the same day, at the user's word.)
- `main` is pushed, and the GitHub repository is `four`.
On the device: `count: 197`, the log says `four: FourStretch on`, the opening draws.

four, sixteenth change: **THE ROOM: a reverb of our own in place of JPverb (engine and
plugin, the count stays 197, needs a RESTART and the new binary first)**. Step 3 of
doc/dev/space-plan.md, done before the delay because the reverb was the heaviest part.
- JPverb took 13.5% of the audio thread, more than six tracks. Nobody measured it alone
  before: preset 1 points a modulator at the reverb mix, so it never stopped, and every
  "at rest" figure of this week held it.
- `Room` (ugen/four_core.h) and the UGen `FourRoom`: four unitary diffusion steps
  (delays, sign flips, a Hadamard mix: one click is 4096 echoes) into eight late lines
  through a Householder matrix. The decay comes only from a first-order shelf in each
  line, whose loss in dB is in proportion to the line's length.
- The proof (17 checks): with no loss set the energy holds to 0.00 dB over 10 s, all
  eight lines decay at one rate, the late slope is within 2% of the design from 500 Hz
  to 10 kHz, the echo density is full after 80 ms, left and right are uncorrelated.
- Buffers of a power of two, one after the other, wanted the same places in the cache:
  the first build took 22.8% of a norns core. A gap of its own size after each buffer
  brought it to 4.2%.
- `\four_reverb` uses it when the plugin is there. `rev_decay` is its T60, `rev_damp`
  makes it dark, `rev_size` is read when the synth starts. The other reverb params do
  nothing to it yet. Its level follows JPverb's within 0.7 dB at decays of 0.8, 2 and
  7 s, measured on the device with the same noise.
On the device, preset 1 with its reverb and delay on: four PLAY tracks 17.2% of the
thread (25.2% before), four PV 28.6%, four GRAIN 19.1%. Nobody has listened yet. Not
done: the early field, SIZE while it plays, moving lines, the SPACE page, the sends.

four, seventeenth change: **THE BUCKET BRIGADE: a delay of our own (engine and plugin,
the count stays 197). NOT on the device: the norns was off the network.** Step 2 of
doc/dev/space-plan.md.
- `BBD` (ugen/four_core.h): a chain of cells and a clock, with an anti-alias filter
  before it and a reconstruction filter after it. Both are solved in continuous time
  (Holters and Parker), because the clock's ticks do not sit on the host's samples.
- The proof: a tone comes out within 0.00 dB of `H sinc H sinc` at four frequencies,
  the device's own image is within 0.5 dB of its formula, and nothing else is in the
  spectrum. The delay equals chain + hold + filters to a tenth of a clock period.
- `BBDDelay`: the clock is set so an echo lands on its time. AGE adds the compander
  pair (the compressor's implicit equation has an exact form), the chain's noise and
  the rails. At rest the pair is an identity (0.00 dB). The noise is -110 dBFS in
  silence and -72 dBFS behind a loud note: that rise is the "breathing".
- `\four_delay` uses `FourBBD` when the plugin is there, with 8192 cells. Rendered
  offline through the real synth: echoes at 0.3, 1 and 2 s land within 1.3 ms, and
  95% of an echo's energy is under 8.0 kHz, 2.8 kHz and 1.2 kHz. The least time is
  43 ms. AGE is fixed at 0.25 and TONE at 0.35 until SPACE has knobs for them.
- In silence the filters' states fell into the denormal range, and the first run of
  the proof on the norns did not end in 400 s. A term of 1e-15 keeps them out. The
  comb of FLANGE and ECHO (`DelayFb`) had the same fault and has the same repair.
To do on the device: build the plugin, install it BEFORE the engine, restart, read
`count: 197`, measure the delay's cost, and confirm that silence costs nothing.

four, eighteenth change: **REVERB draws four squares (Lua only). NOT on the device.**
The page is the room's own mechanism (doc/dev/space-plan.md, 12.2): four squares around
one point, each denser than the one inside it, as each of the room's four steps turns
an echo into eight.
- SIZE is the size of the squares (4, 8, 12, 16 pixels up to 5, 10, 15, 20).
- DECAY is how long a square glows after a pulse reached it. DAMP above the middle
  draws the lines double: a dark room.
- The four tracks stand at the four corners. A line from a corner to the squares is
  that track's reverb send, bright while the track sounds.
- A pulse leaves the centre only while a track that sends is sounding. At a mix of 0
  the page rests, dim.
- Shimmer's motes climb off the outer square.
The time axis and the slope of the old page are gone from REVERB. DELAY is unchanged.

four, nineteenth change: **SPACE is sends (engine and Lua, the count goes from 197 to
198, needs a RESTART). NOT on the device.** Section 3 of doc/dev/space-plan.md.
- Each track's send to the delay (`fx_dly`, `t<n>_fx_dly`) and to the reverb (`fx_rev`,
  `t<n>_fx_rev`) starts at 0. It started at 1: every track sent everything.
- The two returns are added to the dry sum, and the dry sum never ducks. `delay_mix`
  was a crossfade that lowered the dry sound. It is now the level of the echoes, as
  `rev_mix` is the level of the tail.
- `dly_rev` (new, 0 by default) sends the echoes into the reverb. Before, they always
  went in.
- DELAY and REVERB write `NO SEND - TRACKS K1` when the effect is up and no track
  sends into it. The sends are on TRACKS with K1 held, as before.
- The twelve presets are built again. They say `fx_dly = 1`, `fx_rev = 1` and
  `dly_rev = 1` for track 1 and track 4, so they sound as they were made.
A PSET saved before this change names its sends, so it loads as it was. A fresh
script is different: the delay and the reverb are silent until a track sends.

four, twentieth change: **the README as a norns script page, new pictures and a new
signal flow drawing (documents and a test tool only)**.
- README.md is rewritten for four: what it is, the requirements, the install line for
  maiden, a first session, each page with its pictures, and what is left of
  doc/dev/space-plan.md as "what comes next". The old text named one track, two modulators,
  the LAYERS page and `count: 66`.
- `test/uisim/gallery.py` rebuilds `doc/ui/` from the offscreen renders: 37 pictures and
  `four.png`, the twelve pages in one picture. The old pictures were from October and
  showed LAYERS. No render has CLOUD or ECHO yet, so neither has a picture.
- The gallery sets `FOUR_SENDS`, and `render_pages.lua` then opens track 1's two sends.
  Without it DELAY and REVERB say `NO SEND`. The render suite does not set it.
- `doc/signal-flow.svg` is redrawn by hand for four tracks, the sends and the tape.

four, twenty-first change: **the documents agree with the code, and the device state is
in one place (documents only)**. An outside review found documents that described
removed features and old device states.
- CLAUDE.md: STATUS is one dated section. It holds the names, the fingerprint, the
  instrument and the plugin. A table shows, for each change of four, if it is on the
  device and if anyone heard it. It also lists the steps still to do on the device, the
  walkthrough, the presets and the visuals. The "read 198" notes and mangler's old status
  lines are gone, and the change log holds them. A new section says which documents are
  current, which are design references and which are historical. The header rule names
  the track cells and T and M. "What four is" and the workflow (seven harnesses, five
  render variants) match the code.
- doc/dev/plan.md: its device and git state point to STATUS. A Phase 0 brings the device to
  `count: 198`, with the plugin's FourBBD installed before the engine. The listening list
  has the sends, ECHO, the new FLANGE, the second slot, FourStretch, the level, the room
  and the bucket brigade. There are twelve pages, and LAYERS is gone from the plan. A new
  decision for the user: one SPACE page, or DELAY and REVERB apart.
- doc/dev/device-gate.md: stage 0 reads `count: 198` and `Engine_Four.sc`, and stage 1 the
  twelve pages. The layer rows say REMOVED and keep their numbers. Row 11.2d, which
  gate.py runs, is in the table now. The synth names are `\four_*`. Delay and reverb rows
  open track 1's sends first. The header rows test the track cells, not R and L.
- README.md: the header section describes the track cells. The visuals link ran with
  mangler on the device. The SPACE page is a decision for the user, not a step. The
  developer list names the plan, the gate and the map of documents. The PADS sequencer
  stays: lib/mseq.lua runs it.
- Notes at the top of CLAUDE_PLAN.md, doc/dev/spec.md, doc/dev/redesign.md, doc/dev/tracks-plan.md
  and doc/dev/layers.md say that they are historical. doc/dev/ux-feedback.md and
  doc/dev/norns-platform.md say what they are now. `data/layers/README.md` says that those
  presets are not supported. doc/octatrack-midi.md says four.
Not changed: the code, the tests, dist/ and the DSP documents. `test/check.lua` passes on
Lua 5.3.

four, twenty-second change: **the first grain on time, the erosion head in frames, a
lighter bucket brigade, and a DSP review (engine and plugin, not on the device)**. A
review of the DSP code rendered the real engine offline on the Mac.
doc/dev/measurements/2026-11-15/README.md holds the method and every number.
- GRAIN and the grain pads lost their first grain. `CoinGate` never passed `Impulse`'s
  first impulse, so a pad sounded 51 ms after the press at density 20 and 251 ms after
  it at density 4. A mode change into GRAIN was silent from 20 to 52 ms. `Impulse.ar(0)`
  now starts the stream: the first sound comes 1 to 1.6 ms after the press.
- The erosion head counts whole frames, like winRead. Its float place jittered past the
  middle of the buffer and printed noise 18 to 22 dB under a tone into the take. It now
  prints none (-141 dB at every place).
- FourBBD computes the step of a whole tick once, when its clock changes. Its output is
  the same, bit for bit (a new test_core check and an engine render). At 43 ms it takes
  44% less time on the Mac. test_core: 77 checks.
- Engine comments match the code: count 198, sends from 0, two slots, three reverbs, the
  room's dead knobs, the open filter.
- doc/dev/dsp-plan.md, doc/dev/space-plan.md and doc/dev/engine-map.md have dated status notes.
  doc/dev/dsp-plan.md ends with a current acceptance checklist. test/dsp/review/ holds the
  probes.
- Found and not changed (proposals in the measurement notes): the 15 Hz staircase of the
  modulators, holes at mode changes into WARP and PV, nine reverb knobs that do nothing
  with the plugin, a 38 Hz high-pass on every take, uncapped pad clouds, an open filter
  that is not a bypass, folds at pitch 3 and 4 and in GRAIN, the room's DC gain, the
  delay's 42.8 ms floor, unlinked limiters and drive aliasing.
Count: 198, unchanged. The engine changed, so the device needs the deploy ritual:
replace the file, SYSTEM > RESTART, read `count: 198`. `ugen/four_core.h` changed
(FourBBD only), so rebuild the plugin on the norns and install it before the engine,
together with the seventeenth change's pending install. Nobody has listened.

four, twenty-third change: **the screen review: a held key says what its release does,
the recording cell, two edges, FZ and the control map (Lua only, the count stays
198)**. An outside review of the screen named five concerns. Each was checked against
the code and fresh renders. The small defects that a render proves are fixed:
- A held K3 (TAKE's UNDO, the track step on VOICE, FILTER and EFFECT) and K1+K3 showed
  the hold's word, its arc and TAKE's hatch from the second frame. A release is a tap
  until `TAP_FRAMES` (the fifth frame), so for 200 ms the screen said UNDO or ERASE while
  a release did SNAP, MODE, TYPE or DRY. All three now start at `TAP_FRAMES`
  (`past_tap`).
- The recording cell's lit phase was the white box of the focus. On TAKE, VOICE, FILTER,
  EFFECT and TRACKS half the blink looked like no recording. The lit phase is now a
  solid block with no number, so each phase reads REC in a still frame.
- TAKE's elapsed count started at x 88, and from 20 s on its S lost two columns off the
  screen. The count and WAIT now start at x 84.
- MOTION's >OUT tag ran two columns off the screen. It now ends at x 125, and the wave
  stops before it.
- FZ lit only for track 1's freeze. It lights for any track's freeze now.
- doc/controls.md said "mangler controls", had no CLOUD row and two modulators, and
  called drive shared. test/controls.lua now writes each knob's footer word beside its
  id, CLOUD and OFF, the four modulators, the punch-law mark and the rows that differ on
  tracks 2 to 4. `Mpages.footer_word` gives it the words, and RCL's def names its hold
  (PEEK) for the map.
Tests: test_screen sections 8 to 11. Each fails with its fix reverted. Renders: only
TAKE_REC and TAKE_WAIT change, and doc/ui take-rec.png and take-wait.png are rebuilt.
Not built, for the user to decide after the observed walkthrough (doc/dev/plan.md, Phase 4):
one meaning for K3 on VOICE, FILTER and EFFECT, the value box over the knob that turns,
plain words at rest, a page pop that names its neighbours and the K1 pair, a hold mark,
and a rule between MOTION's lanes and modulators. `test/check.lua` passes on Lua 5.3.
Nothing ran on the device.

four, twenty-fourth change: **gate.py follows four, and stale comments (test tools,
comments and documents, the count stays 198)**. test/device/gate.py was mangler's
walkthrough.
- 0.3 and 17.1 read `count: 198`.
- The results folder is the day of the run (`GATE_DATE` overrides it), and recordings go
  to `../four-device-recordings/`.
- The test PSET is slot 90, and the script stops if the slot is 12 or below.
- 1.3 reports the FourStretch line.
- 3.2 also checks that DRY zeroes `crush` and turns `effect` OFF. doc/dev/device-gate.md row
  3.2 says so too.
- The delay and reverb checks (4.5 to 4.7, 8.3, 10.1 to 10.4, 10.8, 16.9) open track 1's
  sends and close them after. 4.5 also proves that a tail returns: before, it passed on
  silence.
- The REMOVED rows 12.12, 15.7, 15.11 and 18.1 are no longer reported.
- The log filters read `four:`, and the test files live in `~/dust/audio/four_test`,
  uploaded on demand. `~/dust/audio/mangler_test` on the norns is unused now.
- measure.py opens the sends for its reverb, delay and full-load states.
- four.lua: the header points to doc/dev/plan.md and doc/dev/changelog.md, not doc/dev/spec.md. The
  `delay_mix` comment describes the echoes added to a dry sum that never ducks. The
  reverb comment says that FourRoom reads only mix, decay, damp and size.
- test/check.lua's header says seven harnesses and five render variants.
Nothing ran on the device. `test/check.lua` passes on Lua 5.3.

four, twenty-fifth change: **the device gate has a stage for four (documents and test
tools only, the count stays 198)**. doc/dev/device-gate.md said that four's own work had no
rows.
- Stage 19 has 27 rows. They cover the four tracks (K1+E1, TRACKS E2, a take for each
  track, a voice for each track, the pages on the focus), the lanes (filter family,
  colour, effect synths) and the effect slots (every type, the type change, the second
  slot). They also cover the FourStretch voices (pitch 1, the first grain, CLOUD, their
  cost), the sends (from 0, no echo at 0, no duck, `dly_rev`, NO SEND), the room and the
  brigade (they run, silence, their cost), and the CPU budget.
- Row 19.26 lists the offline review's findings as KNOWN. The device session records
  them and does not count them as new failures.
- test/device/gate.py runs stage 19. 16 rows are pass or fail, 9 give numbers for a
  person to judge, and 2 need a person. `sends()` takes a track. Each track's buffers
  are hashed. A track's first grain is timed against a PLAY track panned hard left. The
  thread is read from `top -H`.
- measure.py swept WARP at 16 overlaps, but the param stops at 8, so that reading was 8
  under the name 16. It sweeps 2, 4 and 8.
Nothing ran on the device. `test/check.lua` passes on Lua 5.3.

four, twenty-sixth change: **one offline check for the DSP (test tools, the count stays
198)**. `test/dsp/check_dsp.sh <work folder>` compiles the real engine on the Mac with
the stand-in CroneEngine. It renders the review probes and engine.scd, runs
`core_probe2.cpp`, and prints one line for each assertion and one verdict. It runs the
stock voices, and the FourStretch build too when `FOUR_PLUGIN_DIR` is set. Both builds
take about 30 s.
- It checks COMMANDS 198 with no ERROR in every run, and the FourStretch line.
- It checks the two fixes of the twenty-second change. The first grain of a pad and of
  the drone comes within 5 ms (measured 0.8 to 1.7 ms). A mode change into GRAIN leaves
  no hole below -60 dBFS. Erosion stays at -140.8 dB in windows at 3, 18, 30 and 54 s.
- It checks the checklist rows of doc/dev/dsp-plan.md that a Mac can render. The rows that
  fail today are KNOWN, each with its value and a margin. The check fails if one gets
  worse by more than its margin.
- probe4 has a new job r: a 5 kHz sine at -6 dBFS at full drive. It reproduces the drive
  row, -27.3 dB.
- Proof: with `+ Impulse.ar(0)` removed from `\four_voice_grain`, the check fails on the
  pad rows (51 and 251 ms) in both builds.
- The probes use unseeded noise, so GRAIN's flatness moves between -1.6 and -2.3 dB, and
  the FreeVerb runaway rows move by several dB. Their margins allow it.
CLAUDE.md's workflow names the check. Nothing ran on the device.

four, twenty-seventh change: **the frame clock keeps time, the modulators stop at 6 Hz,
and an honest staircase probe (Lua and test tools, the count stays 198)**. A DSP
assessment on 2026-11-16 found both Lua faults and showed that the old staircase probe
passed by construction.
- The frame loop slept 1/FPS after each frame's work, so the frames came at about 14 a
  second, and a FREE modulator, which stepped by `rate / FPS`, ran slow by the same
  ratio. The loop now sleeps to a deadline every 1/FPS of real time (`util.time`). A late
  frame or a jump of the system clock restarts the deadline from now, so the loop never
  bursts and never stalls. `ctx.frame_dt` holds the real time since the last frame, and
  a FREE modulator steps by `rate * frame_dt`. The simulator has no `util.time`, so its
  frames stay 1/FPS and the tests are unchanged.
- The modulators' rate stopped at 10 Hz, but the frames sample the wave 15 times a
  second, so anything above 7.5 Hz aliased: 10 Hz played as 5 Hz. The rate now stops at
  6 Hz, at least 2.5 frames a cycle. No shipped preset uses more than 0.5 Hz. A MIDI map
  of an LFO rate now spans 0.01 to 6 Hz.
- test_control: three assertions (739 in all). A late frame moves a FREE wave by the time
  it took, the sim's frame by 1/FPS, and the rate stops below half the frame rate.
- test/dsp/review/probe4.scd job s and `an_stair.py` drive track 2's level and a lane
  filter's cutoff from a modulator frame clock, at 14.9 Hz with 0 to 8 ms of jitter, and
  at the old 13.8 Hz. They measure how much of the sweep the output stands still, the
  longest stand and the ripple above 5 Hz. Today's lags stand still 61 to 74% of the
  time, with stands of 47 to 60 ms: twelve KNOWN rows in check_dsp.py. A glide built in
  a scratch copy of the engine scored 0% and 0 ms, and Ramp.kr (proposal B) showed stands
  of a whole frame, 65 ms. So the probe can tell a fix from a fake one.
The engine did not change. The Lua changed: save and reload the script. Nothing ran on
the device. On the device, measure the real frame period (doc/dev/plan.md, Phase 0, step 7).
doc/dev/plan.md, Phase 0 also gains the gate's stage 19 and what to measure before
proposal A merges.

four, twenty-eighth change: **the pre-merge review's small fixes (test tools and
documents, the count stays 198)**. A full review of the twenty-first to twenty-seventh
changes found nothing blocking and these small faults:
- The DSP scripts (`check_dsp.sh`, `run_engine.sh`, `review/run_probe.sh`) refuse a work
  folder inside the repo. The folder receives stand-in CroneEngine .sc files, and the
  deploy rsync would copy them to the norns, where a second class hangs every script on
  LOADING. CLAUDE.md's workflow says so.
- `run_engine.sh` and `run_probe.sh` end only their own sclang (matched on the work
  folder's conf.yaml). Before, two checks running at once ended each other's render.
- gate.py 19.20 ("the dry does not move") and 19.8 ("no click") passed on silence after a
  failed take. Both now need track 2 above -40 dB.
- measure.py's `patch` state measured the reverb with every send at 0. It opens track
  1's reverb send.
- CLAUDE.md: the walkthrough is stages 0 to 19, and the twenty-seventh change is listed
  as not on the device.
- doc/dev/plan.md: the first-grain bug depends on how `Impulse` starts (changed in
  SuperCollider on 2022-07-18), not `CoinGate`. Step 7 also logs each frame's own work
  time: a frame longer than 1/15 s is followed by the next after about 1 ms.
`test/check.lua` passes on Lua 5.3. `check_dsp.sh` passes (45 pass, 45 known).

four, twenty-ninth change: **a short README, the full guide in doc/manual.md, and the
GPL v3 license (documents only)**. The repository is to become public, so that anyone can
install four from maiden.
- README.md is short: what four does, the install line, the first minutes, the pages and
  where to read more. It does not name other instruments.
- The old README is doc/manual.md, the full guide. Its links point from doc/ now, and its
  install section no longer says that the repository is private.
- doc/hero.png is a placeholder picture: a sampler box drawn around a real render of the
  TAKE page. The user plans to replace it with a drawing.
- LICENSE is the GNU General Public License v3, the license of arcologies and many
  other norns scripts.
- doc/dev/ux-feedback.md names the transcript as `~/Downloads/transcript.txt`, not by a path
  in the user's home folder.

four, thirtieth change: **the README shows four on the handheld case (documents and a
picture tool)**. The placeholder picture is gone. `doc/four-on-device.png` is the
isometric render of the handheld case with the TAKE page mapped onto its screen. The
name engraved on the case below the screen is cleared from the picture, so it shows no
device name. `test/uisim/onscreen.py` makes it: it finds the screen's corners from its
flat grey, clears the engraving, and maps a page from doc/ui onto the screen with a
perspective transform. Run it again when the case or a page changes.

four, thirty-first change: **a README that says what four is, and a safer deploy line
(documents only)**.
- The README's opening and "What it does" say what four is and how you play it: live
  sound in, four stereo tracks of up to 60 seconds, a voice, a filter, two effects and
  the sends for each track, and the tape, pads, scenes, MOTION and modulators around them.
  The caption names the picture as a pocket-sized version of the norns shield, built
  around a Raspberry Pi Compute Module 4 and still in design.
- Every documented deploy rsync now has `--exclude='.claude'`. Agent worktrees live in
  `.claude/worktrees`, each with its own `lib/Engine_Four.sc`, and a second copy on the
  norns hangs every script (invariant 1). The worktree of `proposal-dsp-fixes` was there.

four, thirty-second change: **animated screen clips for the website (a test tool only)**.
`test/uisim/export_clips.lua` plays four in the offscreen renderer and writes one PNG
sprite sheet per clip (128 by 64 per frame, 16 grey levels) and `clips.json`, for the
four-site website.
- usage: `$LUA53 test/uisim/export_clips.lua four.lua <outdir> [contact.png]`. Lua has
  no zlib, so it writes a PGM and converts it with `test/uisim/pgm2png.py`.
- 18 clips: the opening, TAKE recording, the five voices, TRACKS and its sends, TAPE,
  FILTER, EFFECT through every type, DELAY, REVERB, MIX, PADS, MOTION and SCENE. Each page
  clip starts with four's own E1 page pop, then loops. About 140 KB in all.
- The first 200 ticks replay render_pages' scenario, and its first shot is byte for byte
  the same as render_pages' `base_01_TAKE`. Two runs give identical files.
- VOICE CLOUD and the ECHO effect are drawn for the first time. Nothing in four's runtime
  changed.

four, thirty-third change: **the SCENE crossfader has two chosen ends (Lua only, the count
stays 198, NOT on the device)**. The user found the morph hard to aim: its left end was
always the sound at the start of the sweep.
- E2 picks B (`scene_slot`, same id). K1+E2 picks A (`scene_slot_a`, new: 0 = LIVE, the
  default, or a stored slot). E3 fades from A to B and back, and it never lands: K2 RCL
  lands B as before.
- The orbit's drift and reach left SCENE's K1 layer. Their params stay in PARAMS > orbit,
  and the presets still name them.
- The fade latches A when it leaves 0 and keeps it until it comes home, so a new A
  mid-fade never jumps. An empty A is LIVE. The orbit, a K2 peek and a GLIDE leave 0 from
  LIVE. Two slots that agree on a value the live sound lacks now move it. Any id a slot
  does not carry falls back to the live sound at that end.
- The rail names both ends (`A LIVE` or `A n`, and `n B`), a small A marks A's cell (dim
  while it waits), and the footer reads `B` and, with K1, `A`.
- `grp_scene` 12 to 13. `scene_slot_a` is in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`. The
  presets carry `scene_slot_a 0`. Tests: test_control 791, test_screen 105, test_set
  9487. The gallery adds `scene-ab.png`. doc/dev/device-gate.md gains row 13.3b, and 13.3
  no longer says K1+E1.
- The README and the website were rewritten by an editor's pass at the same time, with
  the website link and the A and B crossfader.
Nobody has played it yet.

four, thirty-fourth change: **on SCENE, E2 picks A and E3 picks B, and K1+E3 fades (Lua
only, the count stays 198, NOT on the device)**. The user wanted both ends of the
crossfader on their own encoders, with no shift to pick A.
- `ENC_MAP.SCENE` is { `scene_slot_a`, nothing, `scene_slot`, `scene_morph_amt` }: E2 is
  A, E3 is B (the slot K2 recalls and K3 captures into), K1+E3 is the fade, K1+E2 is
  nothing. The fade's footer word is FADE (it was MORPH).
- The footer keeps E3's place in `Mpages.FOOT.e3` for the screen test.
- test_control 794, test_screen 106. doc/manual.md, doc/controls.md, row 13.3b of the
  device gate and the website say the new keys. The website's footer links the user's
  portfolio.

four, thirty-fifth change: **FourCloud, and four installs its own plugin (plugin, engine,
Lua, on the device 2026-11-16, not heard)**.
- CLOUD is Mutable Instruments Clouds from four's own plugin: `FourCloud`, the code of
  mi-UGens' MiClouds copied unchanged into `ugen/vendor/` from v7b1/mi-UGens at `10f6824`.
  It keeps both MIT notices, and `ugen/vendor/README.md` names the source. It has the same
  inputs and gives the same samples as a MiClouds of that commit in all four modes. It has
  its own name, because a second MiClouds class hangs every script. The engine takes
  FourCloud, else MiClouds, else the granulator, and logs which. The count stays 198.
- The engine uses the plugin only when the binary is the one that was there when sclang
  started (`bootPlug`). A newer one waits for the RESTART and the stock voices play, so a
  reload after an install is not silent.
- `lib/mplugin.lua` installs `ignore/plugins/<uname -m>/FourStretch.so` (built by
  `ugen/build_norns.sh`) when none is installed or the shipped one is newer with other
  bytes. It shows `PLUGIN INSTALLED / SYSTEM > RESTART` once. It writes the `.so` alone,
  checks its ELF against scsynth, and leaves mi-UGens alone. No binary is shipped yet.
- Proofs: test_core runs the Clouds core (finite, sounding, no subnormals, silence costs
  what sound does). `test/test_plugin.lua` covers the installer, and test_screen reads the
  notice. check_dsp passes with CLOUD rows. On the Mac, four CLOUD tracks take about 3.3%
  of a core, and 8.8% in SPECTRAL.
- On the device, 2026-11-16: `ugen/build_norns.sh` built the plugin (the proof printed
  `all passed`). With the old plugin moved out of Extensions, the first load of four
  installed the shipped one and printed its RESTART message, at `count: 198`, with the
  stock voices. After the RESTART the log said `four: FourStretch on` and
  `four: CLOUD is FourCloud`. Every voice sounds on a tone take, with no xruns. Four
  CLOUD tracks take 29.1%, 38.7% in SPECTRAL (doc/dev/measurements/2026-11-16/).
- The binary ships under `ignore/plugins/armv7l/` and, the same file, under `aarch64/`
  for a norns whose 64-bit kernel runs the 32-bit system. Nobody has tried that one.
- The README gives the plugin its own section after Install, so a player learns from it
  that four installs the plugin and needs one more restart. The user asked for that.
- Nobody has heard FourCloud.

four, thirty-sixth change: **the plugin installs while the norns starts, so `;install` and
one RESTART give the full sound (engine and Lua, the count stays 198, on the device
2026-11-16)**. The user found the plugin too many steps and asked for maiden alone.
- `lib/install_plugin.sh` now holds the install rule that lib/mplugin.lua held: the same
  cases, the same words (installed, current, none, foreign, failed, unknown), the copy
  beside the file and then the rename. lib/mplugin.lua runs it.
- `Engine_Four.installPlug` runs it from `*initClass`, while sclang starts and before
  StartUp boots the server. With no arch given the script asks uname and acts on Linux
  only, so the Mac bench writes nothing. `bootPlug` is stamped after it, in StartUp, so
  the engine takes the binary the server booted with.
- On the device: with the plugin removed from Extensions, one RESTART logged
  `four: installed the FourStretch plugin at startup`, and four's first load said
  `four: FourStretch on` and `four: CLOUD is FourCloud` at `count: 198`, with no notice on
  screen. The next RESTART said nothing. Every voice sounds on a tone take, no xruns.
- test_plugin runs the script through lib/mplugin.lua and calls it as the startup does
  (off Linux it says unknown and writes nothing): 24 assertions. check_dsp passes.
- The README and the website say that the install needs nothing more than the RESTART.

four, thirty-seventh change: **the documents tidied, with the known limits (documents and
the visuals scripts, nothing on the device changes)**. The user asked for the limits in
the repo and for tidier, more professional documents. The user also listened to four on
the device with the plugin and said "it sounds nice".
- README: Requirements, Install, The plugin, Documentation, Status and known limits
  (tested only on a shield with a Pi 4 and the 32-bit system; other norns not tried; the
  CPU limits, with CLOUD's cost in silence), a link to GitHub issues, Credits and license.
  The first-minutes step for SCENE says K1+E3 fades (it said E3, which picks B since the
  thirty-fourth change).
- doc/README.md is new: every document, for players and for developers.
- doc/manual.md: no internal notes for players. The clone deploy moved to For
  developers, What comes next is the Roadmap, Requirements say that four needs nothing
  else, and Troubleshooting has the plugin and dropouts. SCENE's first step says K1+E3.
- ugen/README.md: for players first (How it installs, Tested on, Uninstall), then the
  build, the proof, FourCloud, the cost (CLOUD measured on the norns) and the files.
- data/README.md: an example set, the audio not included, headings in sentence case, the
  fade is K1+E3 (it said K1+E1).
- visuals/: the README, the page title and the Mac scripts say four (`/tmp/four-bridge.log`,
  `~/.four-visuals`). fields.json lists the `/four/` addresses that mosc.lua and
  bridge.js use (it still said `/mangler/`). The bridge test passes. The visuals are not
  yet tested with four, and the README says so.

four, thirty-eighth change: **the album preset set leaves the repo (presets, tools and
tests; nothing on the device changes)**. The user does not want it public, and asked for
example presets on freely usable ambient samples instead.
- Gone: the twelve presets with their scene and padlock files, `data/layers/`, the set's
  scene list, its builder, its audio and deploy scripts, and `test/test_set.lua`. The user
  keeps them privately.
- `data/` ships the two MIDI maps, and its README says what they map.
- test_control's preset checks now read whatever `data/` ships (`SHIPPED`), instead of
  twelve names and `data/layers/`. With no presets they check the two maps.
  test/check.lua runs no test_set.
- README, doc/README.md, the manual, the visuals guide, the plan and the STATUS block no
  longer point at the set.
- No document names the album or its tools any more, and the set's measurement record of
  2026-11-11 is gone with it. The public history was rewritten without the set: every
  commit keeps its date and its story, and none holds the presets, their tools or the
  album's name.

four, thirty-ninth change: **CLAUDE_PLAN.md is deleted (documents only)**. It was the
first plan of mangler, from before any code, and nothing in it was current. The user
asked whether it needed to be there. Git history keeps it. CLAUDE.md, doc/README.md and
doc/dev/plan.md no longer point at it.
- CLAUDE.md moves to `.claude/CLAUDE.md`, where Claude Code also reads it, so the top
  folder holds only what a player needs. The deploy rsync leaves `.claude` out, so it
  does not go to the norns. doc/README.md and the manual link the new place.

four, fortieth change: **tracks 2 to 4 reach the delay and the reverb (engine and test
tools; the count stays 198; on the device 2026-11-16, measured, not heard)**. Stage 19
of the walkthrough ran on the device for the first time on four, and 19.21 failed:
nothing rang on through the delay or the reverb from track 2.
- The cause: io's arguments for the other tracks' send buses were named `t_dly` and
  `t_rev`. SuperCollider makes an argument named `t_...` a trigger control, which falls
  to 0 after one block, so io read bus 0. The bus came in with mangler2 and is in four's
  first commit, so tracks 2 to 4 never reached the delay or the reverb at any point.
  Track 1 did, through its own `fx_dly`. Before the nineteenth change every `fx_dly`
  was 1, so every earlier figure "with the reverb and the delay on" ran with tracks 2
  to 4 dry. The cost of the effects' own synths does not depend on how many tracks feed
  them, so those CPU figures stand.
- The arguments are now `lanes_dly` and `lanes_rev`. test_control rejects any engine
  argument named `t_`, `a_` or `i_` (the old engine fails it on `t_dly` and `t_rev`).
- On the device, track 2 with a delay send: the tail went from -92.5 to -30.3 dB, and
  19.21 passes (-47.3 dB with `dly_rev` 1).
- gate.py: 19.7 and 19.8 expect two filters (a paused strip's synths are not listed in
  the node tree), and 19.14 ignores bands that no voice holds.
- Stage 19 otherwise: 19.12 (breaks when TYPE steps) and 19.27 (the dense set at 64.1%
  of the scsynth thread, no xruns) are open. The frame clock was logged: 15 frames a
  second, none late, and the FREE modulators keep their rate.
  doc/dev/measurements/2026-11-16/ has all of it.
- A review the same day added: 19.28 in gate.py and doc/dev/device-gate.md, every track's
  delay and reverb send on its own; 19.7 and 19.8 read every lane's filter from the
  engine (`lanes`), since the node tree leaves out a paused strip; the offline probes
  (test/dsp/review/probe1.scd, probe4.scd) pass the new argument names; the static
  check also reads `|a, b|` arguments and NamedControls and drops block comments; and
  doc/controls.md's SCENE prose says E2 picks A, E3 picks B and K1+E3 fades.

four, forty-first change: **two design documents: the Relay proposal and the plan for
one loop of play (documents only)**.
- doc/dev/idea-relay.md proposes one gesture that captures a track's processed sound as
  another track's new take, while the source plays on. It says how that differs from the
  track routing, the tape source and PRINT. It gives a small first version, its safety
  rules and a walkthrough on the device.
- doc/dev/signature-workflow.md is the plan for one loop: record four parts, bend them while
  they play, keep the sound, and fade back to it. It walks the loop on the code of that
  day, ranks what breaks it, and lists the changes C1 to C13 in five phases. Relay is its
  Phase D, in an adapted form.
- doc/README.md lists both, and doc/dev/plan.md points to the new plan. No code changes.

four, forty-second change: **an effect that changes type fills its lines from silence
(engine and test tools; the count stays 198; on the device 2026-11-17, not heard)**. This
is C1 of doc/dev/signature-workflow.md. Gate row 19.12 broke on the device: six TYPE taps
over a tone gave breaks at 1.1, 3.4 and 3.9 s.
- The cause, read from that recording and measured offline: an effect synth is born with
  empty delay lines under a playing sound. The line catches the sound mid-wave, and that
  edge comes out one line length later as a step: 12 ms after a tap into WOBBLE, 15 to
  17 ms into CHORUS, 190 ms into ECHO. RESON's comb rings with the edge for 200 ms.
- The second suspect was the crossover: the old and the new synth are in series on the
  lane's bus, and both write with XOut. The probe builds the same two synths side by side
  from three renders. Every step is the same size or larger side by side, and it sits at
  the line length in both. The series path makes no step. It moves the level of the
  crossover by up to 10 dB for a few ms, up or down, by the pair.
- The fix: a new effect synth reads its bus through a 10 ms fade-in, so its lines fill
  from silence. The shared delay does the same (gate row 10.4). The slot's 50 ms fade is
  now an S curve.
- The fade-in is `EnvGen.ar(Env([0, 1], [0.01], \sin))`. The first version was
  `Line.kr(0, 1, 0.01)`. It passed offline on the Mac, and on the norns the new row
  19.29 found a step of 0.0083 at the head of ECHO's first echo. The norns's scsynth
  (3.13.0-dev) holds `Line.kr`'s first step, 0.1429, for its whole first block. The Mac's
  (3.14.1) starts it at 0. So the line still caught 14% of the edge there.
- The two scsynths differ the other way too: the Mac's frees a released synth one
  control step short of 0 (a straight 20 ms fade ends 6.7% up), and the norns's runs the
  release to its end. The step of 0.013 at a filter family swap is the Mac's alone.
- Offline on the Mac, both builds: the six taps go from 2 to 11 clicks to 0, the 42
  changes of type from 54 to 73 clicks to 0, and the largest step after a change from
  0.098 to 0.0005 with the plugin and 0.0009 without it (the tone alone has 0.0004). The
  shared delay without the plugin: 0.239 to 0.0004. The same scores rendered by the
  norns's scsynth: 0 clicks, 0.0005 and 0.0009.
- On the device, `count: 198`: rows 19.12 and 19.29 have no break in four runs each, and
  the largest step is 0.0008 where the tone alone has about 0.0006 (2026-11-16: seven
  breaks, 0.0215). Rows 10.4, 19.7, 19.8 and 19.10 pass. Row 19.27 reads 56.6% and 64.5%,
  and 56.2% and 64.0% with the engine of the fortieth change in the same hour.
- What stays: a change into WOBBLE, CHORUS or FLANGE crossfades the tone with a late
  copy of itself. For 10 to 20 ms the two comb, and one 5 ms window can lie 11 to 17 dB
  under the tone. No crossfade can avoid that. On a steady tone CHORUS and FLANGE make
  such holes with no change near them. So "no gap" (row A1 of the plan) cannot be scored
  on effect rows by the 5 ms law. The gate scores steps and lists holes, and the dip is
  question 10 of the plan, for the user's ears.
- New: test/dsp/review/probe6.scd and an_probe6.py, which check_dsp.sh runs (four
  targets and two known rows). test/device/norns_nrt.sh renders a probe's scores with
  the norns's own scsynth. Gate row 19.29 is the fade rocked across the middle.
  test/device/audio.py has `breaks` (clicks on every channel), `gaps` and `step`, and
  gate.py scores both channels wherever it scanned the left alone. On the recording of
  2026-11-16 the right channel shows RESON's ring, which the left missed.
  doc/dev/measurements/2026-11-17/ has the numbers.
- The README keeps "Changing an effect's type gives a short dip" until the user has
  listened: the break is gone, and the comb dip is theirs to judge.

four, forty-third change: **the CPU budget, measured part by part (a test tool and
documents; the first step of C5 of doc/dev/signature-workflow.md)**. The plan asked which
part grew from 57.3% (2026-11-13) to 64.1% (2026-11-16) on the dense set.
- `python3 test/device/measure.py budget` builds row 19.27's dense set one part at a
  time. Each state reads the busiest scsynth thread and the norns CPU poll.
- Nothing grew. The 57.3% was the four dense voices inside preset 1, read once over 6 s.
  The 64.1% is row 19.27's set: the same voices with the reverb, shimmer, the delay,
  drive on every track and both effect slots on every track, and the largest of 11
  windows. On the device today the voices alone take 42.0%. The reverb adds 6.0 points,
  the delay 2.7, drive 2.5, four FLANGE 4.8, four ECHO 4.2 and shimmer 0.2: 62.4%.
- The norns poll `cpu_avg` is `Crone.server.avgCPU`, the load of the whole JACK cycle.
  It reads 5.3 to 7.3 points above the scsynth thread at every load, from all tracks OFF
  (3.2% and 10.5%) to the dense set (62.4% and 68.8%).
- Not done: the supported set in the README and the header's `CPU` word. The set is the
  user's choice (question 8 of the plan). doc/dev/measurements/2026-11-17/ has the table.

four, forty-fourth change: **the delay and the reverb leave without a click (engine and
test tools; the count stays 198; on the device 2026-11-17, not heard)**. This is C3 of
doc/dev/signature-workflow.md.
- Before: when `delay_mix` or `rev_mix` reached 0, the engine freed the synth in the same
  moment. io plays a return at its mix through a 30 ms lag, so the tail was cut at its
  full level. DRY, a scene or a fade that took a mix to 0 clicked under a tail.
- Now `updateReverb` and `updateDelay` free the synth `spaceWait` (0.1 s) later, when
  io's return is 100 dB down. Each call counts, and a free that waits runs only if no
  call came since. So a mix that comes back inside the wait keeps the synth and its
  tail. A clear still frees both at once.
- The deliberate decision holds: a mix of 0 frees the synth and cuts its tail, and the
  CPU win stays. It happens 0.1 s later.
- Offline: probe6 has a fourth file, `_leave.wav`, and check_dsp.sh has six new targets
  for each build. The largest step when the mix reaches 0 falls from 0.0204 to 0.0000
  for the reverb and from 0.0794 to 0.0004 for the delay with the plugin, and from
  0.1149 to 0.0003 for the delay without it. The norns's scsynth gives the same.
- On the device, the new gate row 19.30: the reverb's step falls from 0.0046 to 0.0002,
  the delay's from 0.0181 (a break) to 0.0007, and DRY under both from 0.0795 (a break)
  to 0.0008 and 0.0012, where the tone alone has about 0.0006. Each synth is gone half a
  second later. Rows 10.1 to 10.4, 19.7, 19.12, 19.21, 19.28 and 19.29 pass.
  doc/dev/measurements/2026-11-17/ has the numbers.

four, forty-seventh change: **an Exquis driver (Lua; no engine change, the count stays
198; never run on an Exquis)**. The numbers 45 and 46 belong to changes in progress in
doc/dev/device-gate.md.
- lib/mgrid.lua drives an Intuitive Instruments Exquis in its Developer Mode, from the
  maker's "Developer Mode MIDI specification" of 2025-03-10. The driver lives beside the
  grid (`Mgrid.ex`), so a grid and an Exquis work together, and an Exquis works alone.
- Two modes, changed by the push of encoder 4. PADS: the pads are the grid surface. A
  taken pad sends no velocity, pressure or tilt: that is the protocol. KEYS: the pads are
  the Exquis's own keyboard, and its notes reach four as any MIDI keyboard's do. PADS is
  the start when no grid is attached, KEYS when one is.
- The fold of the surface onto 61 hexagons: a strip of eight zigzags along two pad rows
  from the left edge. The top pair is the scenes, the next four pairs are the workspace
  rows 3 to 6, and the bottom row is the state strip's cells 1 to 6. The piano rows are
  not on the pads. Record and Loop are rec and tape rec, Clips is DRY, Play/Stop is STOP,
  Undo and Redo step the page, Down and Up the scene slot. Encoders 1 to 3 are E1 to E3
  and their pushes K1 to K3. Encoder 4 picks the track. Settings, Sound and the slider
  stay the Exquis's own.
- A held pad is released when the mode changes or the Exquis is unplugged. The Exquis's
  Refresh request (after its settings menu) repaints everything. Cleanup leaves Developer
  Mode. lib/minput.lua drops the Exquis's notes only in PADS.
- test/test_exquis.lua (51 assertions) is in test/check.lua. It holds the fold, the SysEx
  frames, the modes and the releases against a stand-in device.
- Not known until a device is here: the ALSA name (the driver looks for "exquis"), the
  encoder step (`EX_ENC_DIV`), how the colours look, and whether norns hands a SysEx to
  the script whole. four reads no pressure or tilt (MPE) yet.

four, forty-fifth change: **the effects are stronger at the same knob, and none is
quieter than the dry sound (engine and test tools; the count stays 198; on the device
2026-11-17, not heard)**. The user tested the forty-fourth change on the device and
said: "the effects should be a bit more punchier, like more noticeable, because they're
a bit too like bland now".
- Measured first. test/dsp/review/probe7.scd plays one phrase through each type at five
  amounts, and an_probe7.py reads the level and how far the spectrum moved, in dB. A
  slot starts at amount 0.5. There CHORUS moved the phrase by 2.3 dB and FLANGE by 2.5,
  the least of the six, and RESON and RING were 3.0 and 4.2 dB under the dry sound. On
  the device, on the gate's tone, RESON was 7.2 dB under OFF and RING 4.3 dB: an effect
  that drops the track sounds weak.
- The amount knob now rises fast at first: `p` is its square root, 0.71 at the knob's
  middle.
  - CHORUS: the wet arm at 0.9 `p` (it was 0.7 `a`), the depth 8 to 50 cents (5 to 30).
  - FLANGE: the wet arm at `p` and the feedback at 0.9 `p`. The gain `1 - 0.55a` holds
    the level: the top was 7 dB over a chord and is 3.6 dB.
  - WOBBLE: the wow reaches 50 cents at the knob's middle and 100 at its top, and the
    flutter 15 and 30, up to the room the line has.
  - ECHO: the echoes at `p` and the feedback at 0.8 `p`. The top is where it was.
  - RESON: the dry sound stays whole up to the knob's middle and the ring is added to
    it. Above the middle the dry sound leaves. The ring is louder in the lower half.
  - RING: the two cross at equal power, and the sine is 3 dB louder (a product with a
    sine has half the power of the sound).
- Offline, at amount 0.5 the phrase now moves by 3.4 dB through CHORUS, 3.2 through
  FLANGE, 4.5 through WOBBLE and 4.1 through ECHO: about what the old knob gave at three
  quarters, and for WOBBLE at its top. No type at any amount is quieter than the phrase
  (the lowest was -4.6 dB and is 0.0). The loudest is RESON's top at +6.7 dB (+6.3
  before). check_dsp.sh runs the probe: fourteen or fifteen new rows for each build.
- On the device, `count: 198`. Row 19.11 now reads each type's level against OFF at
  amount 0.5: CHORUS +1.1 dB (-1.2 before), FLANGE +1.1 (+0.1), WOBBLE -0.1 (0.0), RESON
  -1.2 (-7.2), RING -0.1 (-4.3), ECHO -0.5 (-0.2). Rows 19.12 and 19.29 have no break:
  the largest step is 0.0013 and 0.0012 (0.0008 before), where the tone alone has about
  0.0006. Rows 19.1, 19.7, 19.10, 19.13 and 19.30 pass.
- The cost. A first version of these laws held nine more control-rate operators in
  FLANGE and four more in ECHO, and `measure.py budget` read 5.2 and 4.5 points for
  four slots of each, where the old laws took 4.8 and 4.2. On the norns one such
  operator costs about 0.01% of the scsynth thread for each synth. The laws were
  written again with the same number of UGens as before (RING has one more), and
  check_dsp.sh now holds each def's count. Four FLANGE then read 4.9 points and four
  ECHO 4.0. The dense set of row 19.27 read 63.3% that evening against 62.4% in the
  morning: the states under the effects were 1.0 point higher, at 62 C against 52 C.
- The norns's own scsynth renders the probe within 0.06 dB of the Mac.
- A saved amount sounds stronger than before: a PSET or a scene keeps its number.
- Row 19.11's "largest change" read the band at 884 Hz, where the tone has no partial,
  and its floor moved by 3 to 60 dB from run to run. It now reads only the bands that
  sound in OFF.
- The stock FLANGE (no plugin) is a bare comb, and its peak is far over the phrase:
  1.19 where the phrase peaks at 0.35 (1.75 before). It is a KNOWN row of check_dsp.sh.

four, forty-sixth change: **the tape records what four plays, and says when a pass
hears nothing (Lua and test tools; on the device 2026-11-17)**. The user, the same day:
"I think the tape is not working. Like, I don't know how can I record the tape."
- Found on the device: the tape recorded. Its source `cut_source` started at DRY, the
  line input alone. With a tone at the input a pass came back at -17 dB. With a track
  playing and a silent input, the pass held -93 dB, and the page said `EMPTY - K2 REC`
  again. The knob for the source is K1+E3, and nothing on the page named it.
  doc/dev/ux-feedback.md, item 25, is the user's own wish of July 2026: the tape captures
  the output of the effect chain, not the raw input.
- `cut_source` now starts at 1 (WET): a pass records the engine's output, which is the
  tracks with their effects and the input as far as DRY/WET lets it through. A saved
  PSET or scene keeps its own value.
- TAPE names the source at every setting: `SRC WET` dim, `SRC DRY` or a blend bright.
- A pass says what it did. After a second of silence at the source the page says
  `NO SOUND - K1+E3 SOURCE` while the tape records. A pass that heard nothing closes
  with `NO SOUND RECORDED` for two seconds, and prints a line to the log.
- test_control (the default, both ends of the knob, the four cases of a pass) and
  test_screen (the flag, both messages, when each leaves) hold it. Each new test fails
  when its behaviour is taken out. The render suite has TAPE_DRY, TAPE_NO_SOUND and
  TAPE_NOTHING, and doc/ui/tape.png shows the flag.
- On the device, the new gate row 19.31: a fresh script reads `cut_source` 1. Track 2
  plays, the input is silent. The WET pass comes back at -17.2 dB. The DRY pass holds
  -92.6 dB, counts 47 silent frames and says `NO SOUND RECORDED`. The four screens are
  in doc/dev/measurements/2026-11-17/screens/.
- Found by that row's first run, and open: the tape's head runs on over the 60 s of
  tape, and a pass that crosses the tape's end keeps the whole 60 s as its loop (the
  tape's law). A pass of 8 s does that one time in seven. The README lists it.
- The norns had booted on a stale clock, and the time sync then moved it by 11 hours.
  sclang and matron each took a whole core (98% and 108%), as on 2026-11-06. A restart
  of the services cleared it before any of this was measured.

four, forty-eighth change: **a new tape take starts at the start of the tape (Lua and
test tools; on the device 2026-11-17)**. The forty-seventh number is the Exquis driver's.
- The fault, found by gate row 19.31: the tape's head runs on over its 60 s while nothing
  records, so a pass began anywhere on the tape. A pass that crossed the tape's end could
  not become a loop, because a softcut loop cannot span that join. The whole tape stayed
  open, and the take came back once a minute. A pass of 8 s did that one time in seven.
- A REPLACE pass (overdub at 0) now puts the head at the tape's start when the tape
  plays forward. Its loop is the first seconds of the tape. An overdub pass leaves the
  head alone, and a tape that plays backward keeps the old law.
- A pass longer than the tape comes round its end. The loop is then the whole tape, and
  the page says `TAPE FULL - 60 S`.
- softcut reports the head every 25 ms, and a report from the place the head left can
  still be on its way when the head jumps. `Mdeck.trust` drops up to three reports that
  are not near the place the head went to. On the norns, with that guard taken away, 4
  of 40 passes that closed 10 or 20 ms after they opened kept a wrong loop. With it,
  none of 60 did.
- A pass too short to be a loop still gives back the loop it widened, and it now puts
  the head back on that loop.
- lib/mdeck.lua holds the jump, the guard and the wrap mark, and its own `arm_loop` and
  `close_loop` follow the same law (the rule in lib/mtape.lua: change one, change both).
- test_control: the pass armed 2 s before the tape's end, the late report, the pass
  longer than the tape, the backward tape and the overdub. test_deck: the same for a
  deck. The simulated pass of the render suite and of the clip exporter starts at the
  tape's start.
- On the device, row 19.31 now arms its pass 2 s before the tape's end. Before: the loop
  stayed 0 to 1, and the tape played silence. After: the loop is the first 3.7 s, and the
  tape plays the take at once at -17.3 dB. The older tape rows pass: 7.1 and 7.2 (the
  tape in a PSET), 11.2d (the first pass loops) and 12.6 (a short loop's seam). The
  README no longer lists the fault.

four, forty-ninth change: **each part starts at the start of its own buffer (engine,
Lua and test tools; the count stays 198; on the device 2026-11-18, not heard)**. This is
C4 of doc/dev/signature-workflow.md.
- Before: io's write head is one for the four tracks. It stopped where a pass ended, and
  the next pass went on from there, on any track. Four parts of 20 s did not fit in its
  60 s. On the device the four windows were 16.5 to 36.5 s, 36.6 to 56.6 s, the whole
  60 s (the part crossed the end) and 16.7 to 36.7 s.
- Now a new take (overdub at 0) puts the head at the start of the focused track's
  buffer. The command `rec_track` has a second argument: 1 steps io's `rec_pass`, and
  that step resets the polled phase and both RecordBufs in one block. The count stays
  198, and an arity change does not move it, so the script reads the command's format
  (`engine.commands.rec_track.fmt`). With an engine from before the change it says so
  once and keeps the old law.
- What goes on from where the head is, as before: an overdub, and a START after a STOP
  inside a pass.
- The script takes 0 as the arm phase. A poll of the head that left before the reset can
  still arrive, so for three frames a poll further than the time since the arm allows is
  not believed (`ctx.head_poll`).
- The end of a take is where the head is at the stop, not where its last poll saw it:
  the script adds the time since that poll, one frame at most. On the device ten passes
  of exactly 2 s gave windows 36 to 49 ms short of 2 s, and now within 2 ms of it.
- A pass that comes round the end of its buffer is the whole buffer. The script reads
  the wrap from the polls. By the old law a pass of 70 s that began at 12 s kept 10 s
  of it.
- The focus that moves inside a pass, and ONE-SHOT's hand to the next track: the pass
  goes on with no gap, and its part on the new track starts at 0 of that buffer. The
  plan had the pass arm again one frame later, after the 10 ms ramp. That lost 67 ms of
  what was played at each seam, so it was not built.
- `take_len` is then the length of the take, and a PSET saves that much. It was the
  place the head had reached.
- Offline: test/dsp/review/probe8.scd lays four passes into a buffer of 4 s, and
  check_dsp.sh has eight rows for each build. Before, the four lay end to end, and 1 of
  4 was where a new take puts it. io has one UGen more (107). The norns's own scsynth
  renders the same.
- test_control: four parts of 20 s, the late poll, the STOP and START, the overdub, the
  pass longer than the buffer, the focus change, and the old engine. Section 25 (start
  on sound), the undo tests and ONE-SHOT follow the new law. The simulated take of the
  render suite starts at 0, so fourteen pictures in doc/ui/ moved.
- On the device, `count: 198`, the new row 19.32: each of four parts of 20 s has the
  window 0 to 20.03 s and plays at once. The pass with a STOP in it is one take of
  2.09 s. The pass that moves to track 2 leaves 1.53 s on each track, each from 0.
  Rows 19.1 and 19.4 pass.
- The older rows on this engine: stages 2, 3, 5, 10, 11, 12 and 16, 53 rows that the
  script checks. All pass or are measured as before, except 10.8: a clear with regen
  running leaves 6.7 ms of sound in the buffer. That fault is older (the script stops
  regen after the clear), and it is the next change.
- The README no longer lists "a take that runs past the end of its buffer".

four, fiftieth change: **a clear leaves nothing in the buffer when a write was running
(engine and test tools; the count stays 198; on the device 2026-11-18)**.
- Found by gate row 10.8, on its first run on four. After an erase with regen at 0.4,
  320 frames of the buffer were not zero: 6.7 ms, where regen's write head stood. A
  track that plays that buffer ticks once in its loop.
- The cause: the script clears the buffer and stops regen a moment after. io's write
  then fades out over 10 ms, into the pair that was just zeroed. With regen stopped
  before the erase, nothing stayed.
- The engine's `clear` now zeroes the pair again 60 ms later (`clearWait`). A counter
  for each pair (`bufGen`) stops that second zero when a file, a new take or another
  clear came to the pair since.
- Offline: probe8 has a second file, `_clear.wav`. 576 frames (12 ms) stayed with the
  engine before, and none stay. check_dsp.sh has a row for each build, and the norns's
  own scsynth gives the same.
- On the device, `count: 198`: row 10.8 reads "buffer all zero". A file loaded in the
  same moment as a clear is whole, and so is a take armed in that moment. The other rows
  of stage 10 pass, and rows 19.1 and 19.4.

four, fifty-first change: **a voice change keeps its sound and its place (engine and
test tools; the count stays 198; on the device 2026-11-18, not heard)**. This is C2 of
doc/dev/signature-workflow.md.
- Before: K3 MODE, or a scene that lands, released the old drone over 20 ms and started
  the new one in the same moment. A new WARP, PV or CLOUD drone is silent at first, so
  there was a hole: 149 ms into WARP, 34 ms into PV and 341 ms into CLOUD with the
  plugin. The new head also started at the window's start, so the loop jumped back.
- `swapDrone` in the engine now sends ONE bundle that does three things.
  - Its sound: the old drone stays whole for a hold, then fades over a time and on a
    curve that fit the rise of the new one (`modeFade`, by the mode that comes). Into
    WARP that is 25 ms and then a straight 140 ms. Into PV 12 ms and 24 ms. Into CLOUD
    335 ms and 20 ms. Into GRAIN 5 ms and half of the track's grain size. The hold is a
    stage of the old drone's own envelope (`hold`, `rel`, `crv`), so it runs on the
    server. Into PLAY there is no hold: the two cross in a straight line over 20 ms, and
    the new PLAY drone comes in on that same line (`att`, `acrv`).
  - Its place: the new head starts where the old one is. The new drone reads the phase
    bus itself in its first block (`hfrom`, `hlead`, `hspan` from `headArgs`). A drone's
    sound lies behind its head by the drone's own delay: 2560 frames for PV and 16347
    for CLOUD (`modeLat`). The new head starts ahead by its own delay and behind by the
    old one's, so what is heard goes on from the same place, and the two drones add up
    in step while they cross.
  - The old drone stops writing the phase bus in the block the new one is born in, so
    the screen follows one head.
- The first build read the old head's place in sclang and sent it as a number. Offline
  that is exact. On the device a change from PLAY into PV dipped by 18.5 dB over the
  tone: the number is already old when the server makes the drone, and two copies of a
  tone that are out of step cancel. How old was not measured. The place is now read on
  the server, the dip is 0.9 dB, and the probe reads how far the new drone is out of
  step, in frames.
- One hold at a time (`whenFree`). A scene can change four voices in one frame. With a
  hold for each, eight drones would sound together, and the dense set has no room for
  that. The changes now follow one another, in the engine, so a MIDI map, a motion lane
  and the grid get it too. The plan had this in Lua, one frame apart.
- How a head starts at a given frame, on both scsynths: `Phasor.ar(0, rate, Trig.kr(place,
  0), end)`. A Phasor takes its first place from `start` when it is built, and a synth's
  UGens are built at its first block. A trigger-rate control and `Impulse.kr(0) * place`
  start the head at the wrong place on the norns's scsynth, and a control set back to 0
  in the bundle of the spawn starts it at 0. The place is rounded to a whole frame: the
  exact read needs that.
- With a hold of 0 the hold stage of the envelope still takes a block, so the old drone
  starts to go after the new one starts to come. On the 10 ms start that every drone
  has (fast at first) a change into PLAY read +1.6 dB on the Mac and +3.2 dB on the
  norns's scsynth. On the straight 20 ms line it reads +0.5 and +1.2 dB. Why the norns
  reads more was not looked into.
- Each drone def has five UGens more, at control rate (they place the head), and eight
  controls more. No other cost while nothing changes.
- Offline: test/dsp/review/probe9.scd, over a tone and over a phrase, read against the
  old and the new drone alone. With the plugin, among PLAY, WARP and PV the deepest
  place was -28.6 dB over the tone and -26.9 dB over the phrase, and is -1.5 and -0.5 dB.
  The highest is +0.5 and +0.4 dB. Into CLOUD it was silence for 341 ms and is -1.6 dB.
  What is heard goes on within 0.0 ms of its place (it went back by the whole second
  the loop had run), and the new drone is 0 frames out of step. check_dsp.sh has
  fourteen rows for it with the plugin and thirteen without, and the four KNOWN rows of
  the hole are gone. The norns's own scsynth gives the same, with +1.2 dB at a change
  into PLAY.
- probe 1's section 6 sent the old law. It is removed, and probe9 takes its place.
- On the device (2026-11-18, `count: 198`, doc/dev/measurements/2026-11-18/): the new row
  19.33. Track 2 plays a tone take of 14 s in PLAY, changes to each mode and back, away
  from the loop's seam. The deepest place, with the old engine and with this one: WARP
  -26.4 and -0.4 dB, PV -70.6 and -0.9 dB, CLOUD -71.2 and -1.3 dB, GRAIN -7.5 and
  -7.1 dB (GRAIN alone dips by 5.8 dB). The highest is +1.3 dB. What is heard went back
  by 1.6 to 2.1 s, and now goes on within 14 ms (the row reads the head once a frame).
  Four tracks sent from PLAY to WARP in one moment change after 53, 193, 374 and 546 ms,
  with no xrun. With the old engine all four changed within 52 ms.
- The cost on the device: row 19.27 reads 56.6% of the scsynth thread for four PV at
  pitch 2 and 64.3% for the dense set, as its largest windows (56.6% and 64.5% before),
  with no xrun. The dense set is still over 60%, as before. Rows 19.4, 19.5, 19.7,
  19.10, 19.14, 19.16, 19.32 and 10.8 read as before.
- Found on the way: WARP and PV dip at their own loop seam, by about 27 dB for 82 ms and
  26 ms over a tone. Nothing in this change touches the loop's wrap, and the old engine
  was not read at a seam. It is open (doc/dev/plan.md, Phase 0, item 8). Row 19.33 reads its
  levels away from the seam.

four, fifty-second change: **pressure moves a knob: PRESS, a seventh modulator shape (Lua;
no engine change, the count stays 198; never run with a pressure keyboard)**. The number
51 belongs to a change in progress in this working tree.
- A modulator's shape can be PRESS: the pressure of a MIDI keyboard, 0 to 1, in place of
  a wave. It works like ENV: the target, the depth (negative inverts) and the track are
  the modulator's own, and the knob itself never moves. No new param: `lfoN_shape` has a
  seventh option, appended, so a PSET keeps its shapes.
- lib/minput.lua reads channel pressure (an MPE keyboard, one note a channel: an Exquis in
  KEYS) and key pressure (poly aftertouch). The hardest-pressed key counts. A note-off
  ends its key's pressure, with or without a last zero from the keyboard. Pressure is not
  gated by `keys_enable` or `midi_channel`.
- lib/mlfo.lua smooths the pressure over the frames (15 a second), so a knob follows a
  finger in steps of 67 ms. MOTION draws PRESS as a bar, like ENV.
- A change of the Exquis to PADS, its unplug and four's cleanup let go of the pressure.
- test/test_exquis.lua has nine more assertions (60).
- Not read yet: tilt (the pitch bend and CC 74 of MPE) and velocity.

four, fifty-third change: **a knob that moves once a frame draws lines, not steps (engine
and test tools; the count stays 198; on the device 2026-11-18, not heard)**. This is C6
of doc/dev/signature-workflow.md.
- Before: a modulator, a motion lane and the fade write a value once a frame, 67 ms
  apart. Each knob in the engine had a lag of 20 to 50 ms, so the value moved for a
  third of each frame and stood still for the rest. The staircase probe read it still 61
  to 74% of the time, in stands of 47 to 60 ms.
- Each knob's lag is now a glide: a straight line to the new value over a time (`gl` in
  the defs, VarLag). The time is a control of its own, `<name>_t`, and every write of the
  value sends it (`gset`). The engine works the time out from when the same command last
  came (`glideT`, `glideLaw`). A value that comes 55 to 90 ms after the last one glides
  for 1.2 times that, 75 ms at least: it is still on its way when the next one comes. Any
  other write lands in 20 ms.
- A hand and a key answer as fast as before: a lone write of a level landed (within 1%)
  after 20.1 ms and lands after 19.8 ms. The line is at 46% after 10 ms, where the lag
  was at 75 to 90%. The latency of OPEN, KILL and DRY on the device was not captured.
- The knobs that glide: level, the sends (`fx_dly`, `fx_rev`, `dly_rev`, `send_*`),
  `dry_wet`, `delay_mix`, `rev_mix`, `grain_level`, cutoff, resonance, drive, crush, an
  effect's amount and rate, `delay_fb`, and a drone's scan, pitch and pan. Four had no
  lag at all and glide now: CLOUD's density (its level law spans 14 dB) and feedback,
  and the reverb's decay, damping and shimmer. `delay_time` keeps its 0.2 s glide.
- The head of a stopped track stops on the same line as the level (`run_t`), so a fade
  to silence ends before the head holds a sample.
- No new command. A glide is one UGen where a lag was one, so no def grew, but two:
  `four_clouds` has two more (117) and `four_reverb` two more with the plugin (38).
  check_dsp.py holds the counts of every def that was touched.
- The plan had "a glide that follows the frame clock". The engine reads the pace from
  the writes themselves, so it needs no clock and no word from the script.
- Offline (probe4 job s, an_stair.py): still 0.0% of the time on both paths and both
  clocks, longest stand 0 ms, ripple above 5 Hz -51 to -58 dB (-34 dB before). The
  twelve KNOWN rows are target rows now. The norns's own scsynth renders the same.
  VarLag does nothing to a value at rest when its time alone changes, on both scsynths.
- On the device (`count: 198`, doc/dev/measurements/2026-11-18/): the new row 19.34, a
  0.5 Hz sine from a modulator on track 1's cutoff under a tone. The level stood still
  45.9% of the time and stands still 0.8% and 0.0% (two runs). The line at the frame
  rate fell from 31.0 dB under the swing to 47.2 and 42.5 dB. sclang got the cutoff
  commands 66 to 67 ms apart, 90 of 90 inside the window.
- The other rows read as before: 19.4, 19.5, 19.7, 19.8, 19.10, 19.12, 19.14, 19.16,
  19.20, 19.29, 19.30, 19.32, 19.33, 10.4 and 10.8. Row 19.27 reads 56.8% and 64.7% of
  the scsynth thread (56.6% and 64.3% before): inside what the row moves from run to
  run. Row 19.11 fails by its own limit: CHORUS changes the sound by 1.0 dB, and the
  row asks for more than 1 (it read 1.1). Its levels against OFF are the same.

four, fifty-fourth change: **the header says CPU while the load is near the limit (Lua
and a test tool; no engine change, the count stays 198; on the device 2026-11-18)**.
This is the screen part of C5 of doc/dev/signature-workflow.md.
- four.lua reads the norns poll `cpu_avg` twice a second. That poll is the load of the
  whole JACK cycle, and it reads 5 to 7 points above the scsynth thread, which xruns
  past about 60%. `ctx.cpu_high` comes on at 62 and goes off below 58.
- lib/mpages.lua: CPU is the first flag after the title, bright and steady. When every
  flag is lit on the longest title it has no room: it is then a line under the page's
  title, and takes none of the row.
- test/test_screen.lua has five more assertions (129): the word, its line, and its two
  marks.
- lib/mpages.lua is at Lua's limit of 200 locals, so the title's place is two fields of
  the module.
- On the device: idle the cycle reads 9.9% and the word is off. Four PV at pitch 2 with
  drive, both sends, the delay and the reverb read 58.8%: off. With crush, shimmer and
  a second effect on each track they read 62.9%: on, with no xrun. Back at one PLAY
  track, 21.1%: off. The screen is doc/dev/measurements/2026-11-18/screens/cpu_word.png.
- The supported set of C5 still waits for the user's answer to question 8.

four, fifty-fifth change: **AUTOSAMPLE: four plays other gear over MIDI and records it as
a multisample (Lua; no engine change, the count stays 198; not run on the device)**. The
user asked for the autosampler of other instruments: play every MIDI note in a sequence,
with a set time or a wait for the sound to decay, sample each note at its onset, and play
the result polyphonically.
- lib/msample.lua (new, the fifteenth include): PARAMS > take - autosample, eleven params.
  `autosample` starts a pass on the focused track and stops one that runs. Every note
  from `lowest note` to `highest note`, `semitones apart`, goes out on `autosample midi
  port` and `autosample channel`. TIME holds a note for `note length` and records
  `release time` after it. DECAY waits until the level written (`rec_amp`) is under
  `decay floor` for 0.15 s, at most `release time`.
- The pass is a fresh take of the line input alone: overdub, resample and start on sound
  go to 0 and come back after. A STOP, a take stopped by hand or a new track focus stops
  the pass and releases the note. A port with no device, or a TIME range that does not
  fit in 59 s, is refused with a word on TAKE. A DECAY pass that fills the track keeps the
  notes that fit, and says so.
- Each cut is the time its note went out, 20 ms early. The take is then dumped
  (`ctx.scan_take`, now shared) and each cut moves onto the first sample above -48 dBFS
  in its slice. The scan counts the notes that came back silent: `AUTO: NOTHING CAME
  BACK` when all are.
- four.lua: `ctx.pad_notes` holds the note of each slice. `ctx.route_note` takes the
  MIDI note: on a multisample, a key plays the slice of the nearest note (a tie takes the
  lower), retuned by the difference, at most 24 semitones. `ctx.pad_trigger` takes that
  retune. A slice past the eighth pad plays as a SLICE voice. The notes go with the cuts
  (`pads_uncut`, CHOP) and ride the padlock PSET file.
- lib/mpages.lua: PADS says `AUTO - n NOTES, KEYS PLAY` in place of the CHOP line.
- test/test_control.lua: section 34, 46 assertions. test/amalgamate.lua counts 15
  includes. doc/manual.md and doc/dev/device-gate.md (rows 16.18 to 16.20).
- Not done: a range longer than one track (60 s), and more than one velocity layer.

four, fifty-sixth change: **an effect that is a late copy glides in and out, and the
supported CPU set (engine, test tools, documents; the count stays 198; on the device
2026-11-20)**. This closes Phase A of doc/dev/signature-workflow.md. The user answered
question 8 (the supported set: four PV at pitch 2 with every effect on) and question 10
(fix the dip), and heard the forty-fifth to the fifty-fourth change.
- lib/Engine_Four.sc: WOBBLE is the sound 12 ms late, so a crossfade into it or out of it
  met the sound itself and combed: OFF to WOBBLE dipped by 15.8 dB (six runs on the
  device: 11 to 17 dB). Its delay now starts at 0 and glides to its place over 0.65 s
  (`ramp`), and at the release glides back to 0 before the slot fades. The steepest place
  of the glide bends the pitch by 50 cents, the wow's own reach at the knob's middle.
  Plugin FLANGE's dry side (1.41 ms late) glides the same way over 0.2 s. `fxSlot` takes
  a `hold`: the time the slot stays whole after its release. CHORUS and the stock FLANGE
  keep their dry sound on time and do not glide.
- Offline (probe6, both builds): OFF to WOBBLE -4.4 dB (was -15.8). The deepest change of
  the 42 is now -11.5 to -12.9 dB, WOBBLE gliding out under CHORUS or FLANGE: their own
  comb cuts a steady tone by 9.5 to 10 dB with no change near it. No clicks; the largest
  step 0.0015 (the tone alone 0.0004). The norns's own scsynth renders the same.
  four_fx_mod has 90 UGens (85) and four_fx_flange 33 (31); check_dsp.py holds the new
  counts and the KNOWN row's new place (-12.5 dB).
- On the device (`count: 198`, doc/dev/measurements/2026-11-20/): row 19.12 has no break and
  no hole (one before). Row 19.29 has no break and one hole, CHORUS's own. Row 19.11's
  levels against OFF are as before.
- THE SUPPORTED SET (question 8): four PV tracks at pitch 2, each with drive, FLANGE and
  ECHO and both sends, with the delay, the reverb and shimmer on. The README says so, and
  that PV above pitch 2 or GRAIN at density 200 on several tracks goes past the limit.
  gate.py's row 19.27 now decides on that set and lists the dense set. Measured four
  times on this engine: 62.2%, 57.6% (one xrun), 54.8% and 53.6%; the first two came
  right after the restart and the other stage 19 rows. The engine before this change, the
  same hour: 56.9%. The dense set read 61.6% to 69.1%, with xruns.
- README.md: the supported set, and the effect dip is no longer a known issue. CHORUS
  and FLANGE cutting a steady tone is listed, as the way they sound.

four, fifty-seventh change: **Phase B of doc/dev/signature-workflow.md, the fade is safe: C7
to C10 (Lua; no engine change, the count stays 198; not on the device)**. The user asked
for Phase B on 2026-11-20. The plan's own answers stand for questions 1 and 3: a hand
keeps what it moves, and DRY is a round trip. Merged into `main` on 2026-11-20.
- C7, lib/mscenes.lua: a hand keeps what it moves during a fade. The fade keeps the value
  it last wrote for each id (`fade_val`). A param that no longer holds it, or the origin
  before the first write, left the fade (`left`): the fade skips it, and home leaves it
  where it was put. A window pair moves together or not at all. This covers a hand, MIDI,
  a motion lane and the rec stop, by polling.
- C8, lib/mscenes.lua: an option or a binary crosses once. It goes to B above 0.55, back
  to A below 0.45, and keeps what the fade last wrote in between. The ends are exact.
  `clouds_mode` on every track joins MORPH_EXCLUDE.
- C9: `M.clear` refuses a slot that an engaged fade departed from or aims at, and says
  `FADE ON 3: HOME FIRST`. DRY (K1+K3) is a throw: a second tap gives back every id it
  moved (`ctx.DRY_IDS`). It also opens the filters of tracks 2 to 4, each by its own
  type. A recall still forgets it. While K1 is held, SCENE's land cue reads `LET GO OF K1
  THEN K2`.
- C10: a stored window is clamped against its own track's take (`ctx.take_of`), so a
  recall never opens track 2, 3 or 4 onto silence. `win length` locks the focused
  track's window (`WIN`), and a start that passes its locked end takes the end along on
  every track.
- test/test_control.lua section 35 (36 assertions) and test/test_screen.lua (2). Each
  fix was reverted once, and its rows failed. The 97 renders of the five variants are
  byte-identical to before.

four, fifty-eighth change: **Phase C of doc/dev/signature-workflow.md, the screen says what the
fade and the sends do: C11 and C12 (Lua; no engine change, the count stays 198)**. The
user asked for Phase C on 2026-11-20. Merged into `main` with Phase B the same day.
- C11, lib/mpages.lua `route_grid`: on TRACKS with K1, a D or R cell whose effect has WET
  at 0 draws its send hollow, and opening such a send says `DELAY WET IS 0` (61 px) or
  `REVERB WET IS 0` (66 px) on the top row for a second. The defaults stay: WET at 0 keeps
  the delay and reverb synths free.
- C12, `body_SCENE`: at rest with B filled, the status row reads `K1+E3 FADES` (50 px),
  beside the recall mode. While the fade is up and part of B is out of its reach
  (`unlanded`), `+K2` shows dim under the B end.
- One turn of E3 is a whole fade. The user turned E3 once on the device: the step of 0.01
  moved the fade by 25%. `scene_morph_amt`'s step is now 0.04. MIDI sets the value and is
  not stepped. test_control checks that 25 steps take the fade from 0 to 1.
- test/test_screen.lua: 7 more assertions (138), test/test_control.lua 1. test/uisim/render_pages.lua: a new shot,
  `track2_03_TRACKS_SENDS_WET0`. Four SCENE shots change (the new cue); the other 93 are
  byte-identical. doc/ui is unchanged.

four, fifty-ninth change: **RELAY, Phase D of doc/dev/signature-workflow.md: a take records
from IN, from a track or from the MIX (engine, Lua, test tools; the count stays 198; on
the device 2026-11-20)**. The user said yes to Phase D on 2026-11-20. Question 6 was not
answered: SOURCE is on TAKE's K1+E3, as the plan proposed, and in PARAMS.
- lib/Engine_Four.sc: io's take has a source (`rec_src`, `src_bus`): the line input,
  track 1 after its lane, a track 2 to 4 bus (`outBuses`, after its filter, colour,
  effects and level, before its sends), or the mix before the limiter. `rec_track` takes
  it as a third argument ("iii"); the count stays 198. `resample` still blends the mix
  over whichever source. io has 112 UGens (107); check_dsp.py holds the count.
- four.lua: `rec_source` (IN, T1 to T4, MIX) in PARAMS > take - record, and on TAKE's
  K1+E3 (`@rec_src`), which steps past the focused track. JITTER leaves TAKE's K1+E3: it
  is on VOICE's GRAIN face and in PARAMS. An arm refuses `SOURCE IS THIS TRACK`, `T2
  FEEDS T1 - SEND OFF` (a send from the take's track into the source) and, with an older
  engine, `SOURCE NEEDS A RESTART`. An arm over a take that has no UNDO mark (a PSET
  restored it on another track) marks it first, so UNDO brings it back.
- test/test_control.lua section 36 (14 assertions). The offline DSP check passes.
- On the device (`count: 198`, rec_track "iii"): a tone take on track 1 in PLAY. A pass
  into track 2 wrote at a level of 0.33 to 0.38 from T1 and 0.16 from MIX, and 0.00003
  from IN with nothing at the input. Track 2 alone then played it (0.32). Track 3 relayed
  into track 4 the same way (0.36, played back at 0.33), the bus path. The refusal read
  `SOURCE IS THIS TRACK`. Nobody listened.

four, sixtieth change: **the motion loop needs no trip to MOTION, MIDI faders are the
mixer, and a page on the computer shows and plays four (Lua, the visuals bridge, test
tools; no engine change, the count stays 198)**. The user asked for the three on
2026-11-20: recording motion was "very fiddly" between the pages, a computer interface
to see and play, and the mixer on MIDI faders. They chose each approach.
- lib/mmotion.lua: a first pass starts at its first move, not at the arm. `motion_bars`
  (MOTION K1+E3, PASS: FREE, 1, 2, 4, 8 bars) closes a first pass on the clock by itself
  and plays it, exactly that long. An overdub stays armed loop after loop; each loop's
  first move of a lane replaces that lane. four.lua: a double tap of K1 (no key or knob
  under it) arms and disarms motion record from any page, and pops `MOTION REC` or
  `MOTION OFF`. (The encoder press offered in the question does not exist on a norns.)
- lib/minput.lua: the fader block. `fader channel` and `first fader cc` (PARAMS > mixer
  faders); eight CCs in a row are the four track levels, the delay's and the reverb's WET,
  eng <> tape and the master, with pickup.
- lib/mosc.lua: 26 more fields for the control page (the tracks' modes, levels and sends,
  the mixer, the transports, the scenes, CPU), and `/four/set`, `/four/norm`,
  `/four/press` in, for the ids in ALLOW only. A fix found on the way: `sent_ev` was
  declared below M.tick, so the tick wrote a global and the event cap never opened again
  after 24 MIDI events in a session.
- visuals/bridge.js passes the page's moves on as OSC to the norns (port 10111) and
  serves `/control`; visuals/control.html is the page. visuals/test_bridge.js: 17 checks.
- lib/msample.lua: a due time counted in frames could be missed by the rounding of the
  division (a frame late in the simulator); a hair of 1e-6 s.
- test/test_control.lua sections 37 to 39 (10 assertions each). Two older tests
  follow the new law: a pass's length counts from the first move. The OSC field test now
  steps clear of the 2 s refresh.
- On the device (`count: 198`): the script loads; `/four/norm t2_level 0.25` and
  `/four/set t3_mode 5` sent from the computer moved the params, and `sample_file` was
  refused. The faders and the double tap need hands on the device; nobody tried them.

four, sixty-first change: **Phase E's sheets and its session tool; Phase A's rows again on
the current build (documents, test tools; nothing in the instrument changes)**. The user
asked for Phase E on 2026-11-20. Phase E is people: a first-time player, the user's own
set, and their ears. What a tool can do is done.
- doc/dev/walkthrough.md: the setup, the card for the player, the observer's sheet for Part
  1 with its pass boxes, the sheet for Part 2, the listening script with answer columns,
  and the verdict.
- test/device/session.py: `prepare` (a fresh script, `count: 198`), `snap` and `home`
  (the ids a fade moves before the first fade and after it comes home: the C7 check),
  `takes` (each track's take, and whether it plays) and `record <minutes>` (the output,
  the scsynth thread every 5 s at p95, xruns, and the scan for breaks). Each ran once on
  the device. lib/mscenes.lua exports SCENE_MORPH_IDS for it.
- test/device/gate.py row 19.29 follows C8: the type crosses once (above 0.55, back below
  0.45), so the row expects that law. It passes the type check and has no break.
- On the device, the build of the sixtieth change: rows 19.12 (no break), 19.29 (no
  break), 19.30 (no break), 19.32 (four parts of 20 s, each from 0), 19.33 (WARP -0.4,
  PV -0.9, CLOUD -1.4 dB) and 19.34 (still 0.9% of the time) read as before. Phase A's
  rows A1 to A5 hold.

four, sixty-second change: **the fixes of the review of 2026-11-20 (Lua, the visuals
bridge, test tools; no engine change, the count stays 198)**. The user asked for an
agent to review everything since the fifty-fourth change. Its findings, each checked:
- AUTOSAMPLE kept the take's source. With RELAY left on T2, a pass recorded track 2
  while the notes went to the gear. It now sets the source to IN for the pass and gives
  it back, and a refused arm keeps its own words on the screen.
- An overdub gesture that crossed the loop's seam lost the half before the seam: the
  wrap began a new pass, and the next move cleared the lane. A lane that moved in the
  last 8 frames before the seam now stays in its pass; its next events go in front of
  this pass's earlier ones, in order, until the gesture reaches the place it began.
- A first motion pass counted its 60 s from the arm, so a first move 60 s after a
  double tap recorded nothing. The cap now counts from the first move.
- After DRY, any throw that shares one of its ids (FILTER's OPEN, KILL, BLOOM) brought
  the whole wet path back on all four tracks. Another throw now takes only its own ids
  out of DRY's memory; DRY's second tap brings back the rest.
- `/four/set` passed a value as it came. The norns does not round an option, a number
  or a binary, so `mode 2.5` could break a page. Each value is now rounded and kept in
  range by its param's type.
- The window lock read a focus change as a start that moved when the two tracks' ends
  were equal, and moved the new track's end. A focus change now starts the lock from
  the new track's window (`ctx.win_resync`).
- A ONE-SHOT hand-on that was refused (the next track is the source) said `REC ON`. It
  now keeps the refusal's words.
- The take's source could change during a pass: TAKE K1+E3 now says `SOURCE: STOP REC
  FIRST`, and a change from PARAMS or the network says `SOURCE AT THE NEXT TAKE`.
- The relay refusal follows the sends through other tracks (T1 to T3 to T2). MIX is
  still allowed, on purpose, like `resample`: the comment says so.
- visuals/bridge.js: the socket refuses a page from another site (Origin) and, without
  LAN mode, a Host other than this computer. Only a host that sends `/four/` messages
  becomes where the moves go. The documents say that ALLOW filters `/four/` and that the
  norns's own `/param/` path stays open to the network.
- A new fader channel or first CC lets every fader pick up again.
- Not changed: the UNDO mark at an arm over an unmarked take (a PSET restored it on
  another track) is written while the new pass starts; its first milliseconds may hold
  the new pass (not seen). Two quick K1 taps on TRACKS, to peek at the sends, toggle
  motion record. A slice past the eighth lights no pad cell.
- test/test_control.lua section 40 (14 assertions); each one failed on the code before
  its fix. visuals/test_bridge.js: 19 checks.

four, sixty-third change: **a new take waits for the UNDO copy, and a double tap of K1 on
TRACKS is a look at the sends (Lua, test tools; no engine change, the count stays 198)**.
The two issues the sixty-second change left open.
- The UNDO copy of a take is written by the engine in the background, and a new take
  writes the same buffer from 0. A take armed before the copy was on the card could put
  its first moments into it. That held for any K2 to stop and K2 at once to start the
  next take, not only for the arm over a take a PSET restored. `ctx.undo_mark` now
  clears the slot's old pair and notes what it writes (`ctx.undo_pending`).
  `ctx.undo_settled` is true once both files reach their size. An arm before that waits
  (`REC - KEEPING UNDO`) and arms by itself once the copy is there. A second press calls
  it off (`REC CALLED OFF`). A copy that never arrives is given up after five seconds,
  so a take is never blocked for good. AUTOSAMPLE calls off such a wait and asks for
  another press, so a plain take never starts in its place.
- A double tap of K1 does nothing on TRACKS, where K1 shows the sends: two quick looks
  are not a wish to record motion.
- test/test_control.lua section 41 (12 assertions). The offscreen norns writes no
  files, so the wait is tested with a stand-in clock and files the test writes.
- Not on the device: the norns left the network during the device check.

four, sixty-fourth change: **every test and harness works with an Exquis (test tools and
documents; no change to the script or the engine, the count stays 198)**. The user asked
for it. No Exquis has been on the norns yet, so nothing here ran on one.
- test/uisim/env.lua holds an Exquis stand-in (`h.exquis`, `h.new_exquis()`). It speaks
  raw bytes, as a port does, and `midi.to_msg` in the offscreen norns is now norns's own
  parse (it returned `none` for everything). The stand-in checks every frame that the
  driver sends against the Developer Mode specification: the head, the F7, data bytes
  over 127, the zone mask, an LED frame that leaves the controls, a pad LED written in
  KEYS, a frame after the unplug. It also holds its LEDs to the grid's frame (THE MIRROR):
  a dark cell is a dark LED, a lit cell a lit one, and two cells that look the same on
  the grid look the same on the pads and on the four strip buttons.
- `FOUR_EXQUIS=keys` or `pads` attaches one before the script loads, in any harness or
  render that uses the offscreen norns. In `pads` the Exquis is found before the grid has
  a device, so the driver starts it in PADS by its own rule, and a harness's
  `grid.key(x, y, z)` on a cell that the Exquis carries goes in as the bytes of that pad
  or button. test/harness.lua's report fails on any fault the stand-in kept.
- test/check.lua runs test_control, test_purity and test_screen again in both modes, and
  renders the five variants with an Exquis attached: the screen must not change. Eighteen
  steps, about two minutes. All pass on Lua 5.3.
- Three faults planted in the driver, each found: two pad rows swapped (the mirror), two
  strip buttons swapped (the mirror), an effect byte of 200 in the LED frame (the frame
  check).
- test/test_exquis.lua uses the shared stand-in and bytes (97 assertions, 60 before). New:
  the Exquis alone starts in PADS and is painted and played with no grid, short and stray
  messages do not throw, and the Lua of the device tools runs offline.
- On the device: `Norns.exquis()` and its byte helpers in test/device/norns.py, stage 20
  in test/device/gate.py and doc/dev/device-gate.md (20.1 to 20.3 by the computer, through
  the driver's handler and norns's own `midi.to_msg`; 20.4 to 20.10 by hand), and
  test/device/exquis.py: `status` (the name the norns gives it), `watch` (what it sends,
  and the encoders' step), `sweep` (the order of the pad ids). Those are the three things
  that the driver guesses. The tools were not run: there is no device in this session.
- Not found by any of it: a fault in the driver. The stand-in and the driver come from
  the same reading of the same specification, so stage 20 on a real Exquis is still the
  test.
- A review of this change by its author, the same day. Fixed: the device tools read a
  snippet's answer out of everything the REPL printed meanwhile, and the script logs
  there too (a push of encoder 4 prints a line), so `watch` could stop on a log line and
  a byte count could be a number from one. Each snippet now prints behind `@exq ` and
  `Norns.exquis_ask` reads the marked line. The offscreen `midi.to_msg` was called
  norns's own: it is written from memory of it, says so, and now turns a note-on of
  velocity 0 into a note-off and names the clock messages. The renders are the same,
  byte for byte, as before the sixty-fourth change.
- The review went on with norns's own source (monome/norns, lua/core/midi.lua, commit
  227aa04). The offscreen `midi.to_msg` is now that file's `Midi.to_msg`, copied
  unchanged; like the real one it throws on a message cut short. The stand-in sends a
  message down norns's road, `_norns.midi.event`: the device's handler, then the port's.
  Before, a pad reached the driver alone, so the suite never asked whether a pad pressed
  in PADS also played a note. It does not, in any harness. The device tools' `bytes`
  takes the same road on the norns. Read there too, and true of the driver: `Midi.add`
  runs after the device is listed and has its port, `Midi.remove` before it is unlisted,
  and a script's `cleanup` runs before norns clears the handlers.
- Known and left: in Developer Mode the Exquis's buttons and encoders are CCs 102 to 117
  on channel 16, and they reach the port's handler too. With `fader_ch` 16 and
  `fader_cc` between 95 and 117 an encoder would also move a mixer fader, and a PMAP
  entry on those CCs would follow them. Neither is the default.

four, sixty-fifth change: **the Exquis's numbers are written once (Lua and test tools;
no engine change, the count stays 198)**. The user asked: avoid hardcoded values. The
sixty-fourth change had the Exquis's ids, masks and counts in five places: the driver,
the stand-in, test_exquis.lua, gate.py and exquis.py.
- lib/mgrid.lua names every number of the protocol and of the layout once (the name,
  channel 16, 61 pads, the frames' heads, the zone masks, each button, the encoders, 64,
  the lit range) and hands them out as `M.EX`, with the fold. The driver's own literals
  (60, 113, 16, 0xF7, `+ 4`) are those names now. It behaves as before: the renders are
  the same byte for byte, and every harness passes.
- The stand-in (test/uisim/env.lua) holds none: it loads the driver's table from
  lib/mgrid.lua in a world of its own. It takes the first device id that is free.
- test/test_exquis.lua (120 assertions) pins the table to the specification in one
  section, the only place where those numbers are written out. After it, the harness
  names a pad by the grid cell it carries, a button by its name, an encoder by its
  place, a frame by its mode.
- The device tools ask the driver on the norns: a `proto` snippet prints `grid.EX`, and
  `Norns.exquis_proto()` parses it. gate.py stage 20 and exquis.py use it for every id,
  the channel, the pad count and the encoders' ticks; the pages come from gate.py's
  `PAGES`. exquis.py's timings have names. So the tools test the build that is
  deployed: an older script without `grid.EX` is refused with words.
- test/check.lua finds the harnesses that take an Exquis by reading them (those that
  load the script in the offscreen norns), not from a second list.
- Left as written, on purpose: MIDI's own status bytes (named constants in each file),
  the grid cells that a test presses (four's layout), the gate's row ids, and the
  numbers in doc/dev/device-gate.md's prose where a reader needs them.

four, sixty-sixth change: **the Exquis on the norns for the first time (Lua and test
tools; no engine change, the count stays 198)**. 2026-11-21.
- The Exquis must be on the norns's USB. Over the TRS jack the norns sees only its own
  port (`virtual`), and the driver must also send to the Exquis.
- The norns lists the Exquis as two ports, `Exquis 1` and `Exquis 2`. `ex_find_device`
  took the first one that `pairs` gave, which has no order. It now takes the one norns
  added first (the lowest id), which is port 1. `exquis.py status` names the port the
  driver holds.
- test/device/norns.py: an empty answer of a snippet is the bare mark `@exq` (the REPL's
  line loses its last space), and `exquis_ask` read it as no answer. `watch` stopped at
  the first quiet quarter second. It now reads an empty answer as empty.
- On the device: taken as `Exquis 1` in PADS, rows 20.1 to 20.3 pass. A watch of 180 s
  saw 56 of the 61 pads on channel 16 (not 7, 12, 18, 36, 40: not pressed), each at
  velocity 127, and the pushes of encoders 1 to 3 as 127 and 0. Encoder 1 sent 1 to 15
  ticks below 64 in one message, so a fast turn is many ticks in one message. SysEx
  arrives in pieces of three bytes, and the refresh request ends in `00` or `7F`; the
  driver matches it across the pieces. The user: the lights look like the Launchpad's.
- Not seen yet: the eight buttons, encoders 2 to 4, the push of encoder 4, an encoder
  turned the other way, and the order of the sweep. Rows 20.4 to 20.10 stay open.

four, sixty-seventh change: **an aligned overdub and a head sync (engine, test tools; the
count goes to 199, NOT on the device)**. 2026-11-21. The user's notes of that day
(doc/dev/ux-feedback.md, items 33 and 34; the plan is doc/dev/clock-plan.md): an overdub did not
write where the track played, and two loops of one bar drifted apart.
- `rec_track`'s second argument 2 is an aligned overdub. A small synth, `\four_dub`,
  writes the pass after io. It starts where the track's read head is (it reads the phase
  bus on the server at its first block, one block ahead) and loops inside the track's
  window, on the read head's own law (winBounds, whole frames). It lives only while `rec`
  is up and frees itself 10 ms after it falls. A STOP releases it, and START makes a new
  one at the read head. The window, `rec_level`, `pre_level` and `freeze` follow it.
- io writes nothing for an aligned pass: its `rec` stays 0 and its regen too while the
  pass runs (`ioGate`). A first version kept io's rec up with rec_level 0 and pre_level 1:
  their 10 ms lags printed the pass at -66 dB where io's head stood.
- io sends its record signal to `\four_dub` on a bus of its own (`dub_out`): one UGen
  more (113). The probes that make an io synth give it a spare bus.
- `head_sync` ("i", track 1 to 4): the track's read head goes to its window's start. The
  drones take a plain control `sync` straight into winRead's two Phasors (no UGen more),
  set to 1 and back to 0 20 ms later.
- test/dsp/review/probe10.scd and an_probe10.py, in check_dsp.sh: the write starts 0.0 ms
  from the read head, a pass across the window's end goes on at its start and writes
  nothing past it, io writes nothing (-240 dB), and the head is at the window's start
  3.7 ms after a sync. `\four_dub` has 49 UGens. Both builds pass (stock and FourStretch).
- The count is 199 in test_control, check_dsp.py, gate.py and session.py.

four, sixty-eighth change: **the record head (Lua and test tools)**. 2026-11-21.
- `rec_align` (PARAMS > take - record > overdub head): ALIGN at the start, FREE as before.
  An overdub with ALIGN sends `rec_track(n, 2)`, but only to an engine that has
  `head_sync` (an older one reads 2 as a new take). A new take is unchanged.
- An aligned pass leaves the window as it is when it stops, never counts as a wrap, and
  never ends a ONE-SHOT track. Its seconds on TAKE count by the frame.
- TAKE marks where the next pass writes, while none runs: a small mark under the wave at
  the buffer's start (a new take), the play head (ALIGN) or the write head (FREE).
- The harness's free-overdub rows set FREE. New rows: the arm sends 2, the window stays,
  an old engine never gets a 2, a new take is a new take, the three marks.

four, sixty-ninth change: **the clock (Lua and test tools)**. 2026-11-21.
- `ctx.beats()`: the norns clock's beats, and in the offscreen norns a count from the
  frames.
- LOCKED TRACKS: the window lock (`win_beats`) and a take on the clock lock a track to a
  whole number of beats (`ctx.lock`). A tempo move gives every locked track its length
  again (the lock followed the focused track only). A length that something else changed
  unlocks it.
- LOOP SYNC (`loop_sync`, PARAMS > take - window, ON at the start): one clock coroutine
  calls `ctx.on_beat` on every beat. A locked track of L beats gets `head_sync` on every
  beat that is a multiple of L, unless it is OFF or under a STOP.
- A TAKE ON THE CLOCK (`rec_sync`, PARAMS > take - record > take on clock: FREE, BEAT,
  BAR; FREE at the start). A new take waits for the next line (`REC ON BAR`), and its stop
  too (`STOP ON BAR`, the param stays 1 while it waits). A second press calls the wait off
  or stops at once. The window is the whole lines to the sample, and the track is locked.
  Start on sound does not apply to it, and overdubs do not wait. The arms and stops the
  instrument makes itself (a clear, UNDO, a change of track, a full ONE-SHOT track) go
  through `ctx.rec_set` and never wait. AUTOSAMPLE sets FREE for its pass.
- MOTION ON THE CLOCK: a first pass with PASS in bars counts from the bar line before its
  first move (`sync_origin`), so a move keeps its place in the bar. An overdub's arm and
  PLAY start at the clock's place in the loop, and each wrap is nudged back onto the
  clock by up to three frames (with `motion_len` at AUTO).

four, seventieth change: **the tempo, the input, the documents (Lua and documents)**.
2026-11-21.
- SCENE shows the clock at the top left (`120 BPM`, or `120 MIDI` when another clock
  leads), and K1+E2 there sets the tempo (`@tempo`, `clock_tempo`). With MIDI or link
  leading it pops `TEMPO: MIDI` and moves nothing. TAKE shows the clock while the window
  lock or `rec_sync` is on. The word is built only when the tempo or the source changes.
- MIX with K1 held draws the input's two ways out (MON, the norns's own, and DRY, four's
  dry/wet), and K1+E2 is MONITOR. The input gain leaves MIX for PARAMS > LEVELS.
- doc/manual.md: "Where the input goes", "The clock", the overdub head, SCENE's tempo.
  README: one paragraph. doc/dev/device-gate.md: stage 21 (rows 21.1 to 21.7), and the count
  199. doc/controls.md regenerated. doc/dev/clock-plan.md is the plan of the four changes.
- test_control 1131. All checks pass on Lua 5.3, and the DSP check passes on both builds.

On the device, 2026-11-21: the sixty-seventh to the seventieth change deployed and
restarted. maiden read `count: 199`, the log `four: FourStretch on` and `four: CLOUD is
FourCloud`, with no error. probe10 rendered by the norns's own scsynth: the aligned write
starts 1.33 ms (one block) ahead of the read head (0.0 ms on the Mac), and every other row
reads as on the Mac. A lock of one bar at 60 BPM put track 1's head at its window's start
50 ms after each of four bars. An aligned pass of 1.5 s armed, kept its head in the window
and left the window. Not heard.

four, seventy-first change: **a head sync leaves a loop in time alone (engine and test
tools)**. 2026-11-24.
- Stage 21 ran on the device for the first time, as a test (`gate.py 21`). Row 21.4 found
  a fault of the sixty-seventh change: with loop sync ON, PLAY clicked at three of six
  restarts of a loop that had not drifted (a step of 0.055 over the tone). The command
  arrives up to 2.7 ms early or late, and each one moved the head.
- `\four_sync` (39 UGens, 18 ms at each `head_sync`, right after the drone) reads the head
  on the server. Within 10 ms of the window's start it does nothing. Further, the head
  jumps 8 ms after the command, and lands 8 ms into the window, so the loop is in time. In
  PLAY the jump is faded. The drones' `sync` is mapped to a control bus (`syncBus`), so no
  drone def grows. The count stays 199.
- probe10: a jump 1.3 to 2.7 ms off its command on both scsynths, a sync in time does not
  move the head and adds no step, and a faded jump has a second difference of 0.0008. The
  DSP check passes on both builds. Its first run failed one random GRAIN row (-12.9 dB
  against -12), and the second passed.
- On the device after a RESTART (`count: 199`, FourStretch on): PLAY, WARP, PV and GRAIN
  with sync ON show the same breaks and the same steps as with it OFF. Two loops of one
  and two bars over five minutes: no step over 1 ms, 0.0 ms of drift. A loop run 10% fast
  for 1.2 s comes back to 2.7 ms of its place. No xruns in the run.
- The other rows: an aligned overdub comes back 11.4 ms late each time (the travel of the
  audio through JACK, not compensated). The take on the clock is 4.00000 s for two bars. A
  motion move at beat 1.00 comes back at 0.93. With MIDI clock at 100 BPM through the
  shield's virtual port, SCENE says `100 MIDI`, a locked bar goes from 2.0 to 2.4 s, and
  its hits are 2.4 s apart. The input by DRY comes 8.7 ms after MONITOR.
- The norns booted with an old clock (it had no network) and then jumped by days: sclang
  took 90% of a core and its REPL did not answer. The four services, restarted, cured it.

four, seventy-second change: **no hole at the loop's point in PV and WARP, and a tape clear
makes no xrun (engine, plugin, Lua)**. 2026-11-24.
- PV's frames and WARP's grains reach past the head, so at the loop's point they read what
  lies outside the window: silence, around a fresh take. FourPV and FourWarp take the loop
  as two more inputs (`lo`, `span`). `Buf::setLoop` wraps every read in it, and smooths
  the splice over 240 frames a side with half of its step (no click, no hole, the loop
  keeps its length). At speed 1 both return the looped take sample for sample.
- WARP at another speed: a grain that crosses the end goes on up to 31 ms inside the start,
  where the wave looks most like the end. Without it a tone cancelled between the grains.
- An older binary ignores the two inputs, and an older graph plays as before on the new one.
  The stock voices (no plugin) are unchanged.
- test_core has the loop at speeds 1, 0.5, 1.7 and -1 and pitch 1 and 2, on a tone and on
  noise. The plugin was built on the norns and ships in ignore/plugins/.
- On the device, a take of 4 s, the deepest 20 ms against the median: WARP -74.0 dB before
  and -2.4 now, PV -21.6 and -2.6 (PLAY alone reads -3). At half speed WARP -74.0 and -3.7,
  PV -42.4 and -5.9. Four PV at pitch 2 cost 35.6% (35.4 before), four WARP 14.4% (13.6),
  and at pitch 2 24.4% (22.0).
- THE XRUN OF A PRESET LOAD over four PV tracks is softcut's `buffer_clear_region`, which a
  preset with an empty tape runs. 10 s of region is enough, and a clear of the whole buffer
  makes none. The tape is alone in softcut since the layer decks left, so it clears the
  whole (`Mdeck.zero`). Preset 6 over four PV tracks: 1 to 4 xruns in each of 10 loads
  before, none in 10 loads now.

four, seventy-third change: **levels in dB, mute and solo on TRACKS (Lua and test tools)**.
2026-11-24. Steps 1 and 3 of doc/dev/mix-plan.md, for item 36 of doc/dev/ux-feedback.md.
- E3 on TRACKS moves a level in steps of 0.5 dB, from silence (below -40 dB) to the param's
  top, +3.5 dB. The readout and the bar are in dB. The ids and the ranges are as before,
  and PARAMS names track 1's level `t1 level` (it was `grain level`).
- K2 on TRACKS is MUTE on a tap (at the release) and SOLO while held (from the fifth frame). The
  engine gets the level times `ctx.track_gain`, as the level's `eng_map`, so a modulator's
  sends go through it. The head runs on, and the level param stays.
- K2 no longer turns a track off: K3 held does, and K2 on a track that is off is ON.
- `mute_1` to `mute_4`: binary params, out of scenes and motion, in mosc's ALLOW. A REC
  pass on a muted track unmutes it.
- `track_sounds`, the header cells, TRACKS and `purity()` know the gain. Track 1's level 0
  now reads as silent, as it did on tracks 2 to 4.
- A key def can have `hold_at` (its own threshold) and `release`.

four, seventy-fourth change: **a meter for each track on TRACKS (engine, Lua, test tools)**.
2026-11-24. Step 2 of doc/dev/mix-plan.md.
- `\four_meter` (26 UGens, one synth after io): how loud each track is after its lane and
  its level, the louder side, as the polls `amp_t1` to `amp_t4`. No command: the count stays 199.
- TRACKS fills the level bar with the sound, and the knob is a tick on it. 0 dB is a dot
  over and under the bar. An engine without the polls draws the knob alone, as before.
- probe10 reads a sine of 0.25 as 0.23. Stage 22 of doc/dev/device-gate.md, as a test.
- A review of the seventy-second to the seventy-fourth change, with its faults fixed in the
  plugin (a WARP grain keeps the loop it started in, so a window that moves does not click,
  where the second difference was 0.143 and is 0.007. A grain longer than its loop fades at
  every crossing. The splice is found again each second, for a new take in the same window)
  and in Lua (the norns menu ends a held SOLO, a take from a muted track is refused, an
  old PSET loads with no mute, the grid and the visuals know the mute).

Tidied on 2026-11-25 (documents and test tools): CLAUDE.md's status and lessons, the meters in
doc/manual.md, `Norns.ready` (a device test waits for the REPLs), row 22.8 (the loop's point
in WARP and PV, with a window edge that moves).

On the device, 2026-11-25 (the seventy-fourth change): stage 22 passes but row 22.7 (ears). The
meter's time in SuperCollider is a fall of 20 dB, so the first 1.5 s was too slow (a muted track
read -53 dB after 3 s) and 0.5 s missed drum peaks by 4 dB. It is 1 ms up and 0.8 s down (25 dB
a second): tones and drums read within 0.6 dB of the output's peak. Cost 0.23 points.

four, seventy-fifth change: **proposal A, three small DSP fixes (engine and plugin, on the
branch `proposal-a`, not on the device)**. 2026-11-25. The lines of `proposal-dsp-fixes`
(7578dda and 0ceeabb), written again on the present engine.
- The LeakDCs on the take's dry arm and the regen arm run at 0.9995, a corner of 3.8 Hz (38 Hz
  before: 2.8 dB off at 40 Hz on each take and each regen pass). A relay from a track or the MIX
  has no LeakDC, as before. The sends between tracks keep 0.995: with 3.8 Hz two tracks that
  send into each other rang at 9 to 14 Hz.
- A DC blocker (3.8 Hz) before every reverb: FourRoom passes DC with 16 dB of gain.
- FourDelay, FourGrain and FourBBD print a line when there is no real-time memory.
- The LeakDC row and the room's DC row of check_dsp.py are PASS rows now.
- On the norns since 2026-11-25 and measured (doc/dev/measurements/2026-11-25/README.md). Then by ear:
  more low end on each take.
- The reverb has two UGens more (the blocker, one a side), so check_dsp.py's limits for it are
  40 and 35 (38 and 33 before). On the norns the reverb costs 5.0 points (4.8 before).

four, seventy-sixth change: **a loaded file no longer holds the screen (Lua, a device tool)**.
2026-11-25, from the user's note that the screen freezes at times.
- `Mwav.load_tick` (the wave strip that draws in after a load) was bounded in bins and not in
  samples. A file much shorter than the 60 s strip has few bins, so its 200000 reads fell in
  two frames: 110 and 80 ms on the norns for a loop of 8 s, at each step through a folder. A
  frame now reads 10000 samples at most. The picture is the same, bin for bin.
- test/device/freeze.py: logs each time Lua was held over 120 ms, while somebody plays.
- CORRECTED: the first run of the watcher crashed at its first hold (a float in `%d`, 11:39:02
  on the norns), so it did see one over 120 ms and said none. The tool is fixed and checks that
  it lived. At rest for 150 s it saw none, with 15.0 frames a second. The freezes that the
  user meant are not reproduced, so this can be a part of them only.

four, seventy-seventh change: **the visuals link no longer holds the script (Lua)**. 2026-11-25.
- With `osc_on` and a host given as a name, lib/mosc.lua looked the name up once a minute with
  a popen read on the frame clock. Measured on the norns: 12 to 15 ms when the computer is on
  the network, 5.0 s when it is not. The lookup goes to `norns.system_cmd` now, which calls
  back. Drawing is not the cause: each page draws in 1 to 3 ms on the norns.

four, seventy-eighth change: **the plugin's README says what its identity is (documents)**. 2026-11-25.
- ugen/README.md said that the three stretch voices return the take "sample for sample". Only PLAY
  does, for whole frames at pitch 1 or below. `test_core.cpp` accepts a residual under -90 dB for
  PV and WARP at speed 1. The text says so now.
- Its cost section said that four PV at pitch 2 take 64%, over the budget. That was 2026-11-13.
  The later figures are beside it now: 35.4% without effects (2026-11-17), and 53.6% to 62.2%
  for the supported set (2026-11-20).

four, seventy-ninth change: **the plugin's memory messages print (documents)**. 2026-11-26.
- The seventy-fifth change made FourDelay, FourGrain and FourBBD print a line when `RTAlloc`
  fails. Nobody had seen the lines. The plugin of `proposal-a` was built with ugen/build_mac.sh
  and run offline on the Mac's scsynth (3.14.1) with a small real-time pool (`memSize`).
- 256 KB: `FourDelay: no real-time memory for 524288 bytes` (a 2 s delay). 48 KB: `FourBBD: no
  real-time memory for 32768 bytes`. 18 to 27 KB: `FourGrain: no real-time memory for 10248
  bytes`. 17 KB: the server refuses the synth itself (`/s_new out of real time memory`).
- With 64 MB nothing prints. Not run on the norns's scsynth.

four, eightieth change: **a plan to follow alone, and one number put right (documents)**. 2026-11-27.
- doc/dev/plan.md's "What comes next" is written to be followed without an assistant: the rows to
  hear, the commands to merge or drop proposal A, and what to write down after each row.
- Two decisions joined its list and were answered the same day: `proposal-a` is pushed to
  GitHub, and the three old agent worktrees are removed (their branches stay local).
- Phase 5, read against the engine: items 2 (the shimmer lives in the reverb's synth), 3 (the
  open filter), 4 (`preLim` after the level) and 6 (`Limiter.ar` on two channels limits each
  side alone) are still open.
- The visuals doodles' entry was a second "Hundred-and-fourteenth change". It is the
  hundred-and-fifteenth now.
- On the norns the time sync moved the clock 25 hours after the boot, and sclang took a whole
  core, as CLAUDE.md warns. The restart over SSH cleared it, and four loaded at `count: 199`.

four, eighty-first change: **the shimmer is a synth of its own (engine, test tools; branch `perf`,
not on the norns)**. 2026-11-28. Phase 5, item 2 of doc/dev/plan.md.
- The reverb's synth held the shimmer: a PitchShift on each side, a high-pass, a low-pass and a
  tanh. They ran whenever the reverb did, also at shimmer 0, which is where shimmer starts and
  stays unless the player raises it. Offline on the Mac (20 synths, 120 s, FourRoom) the room
  alone took 7.08 s and the room with the shimmer chain 8.79 s: the chain was about a fifth of
  the synth. On the norns the reverb adds 6.0 points (2026-11-17), so the change should save
  about 1 point there. That is a guess until `measure.py budget` runs on the device.
- `\four_shimmer` comes after the reverb. It reads the reverb's return in the same block and
  writes its tail, already times the glided shimmer, to `shimBus`. The reverb reads that with
  InFeedback one block later, as it read its LocalIn. `updateShimmer` spawns it while the reverb
  plays and shimmer is above 0. It frees it with the reverb at once, and otherwise after the
  glide and `spaceWait`, if shimmer did not rise again. A clear frees it with the reverb.
- `shim_on` is 0 unless the engine sets it, so a reverb made without a `shim_bus` (a probe)
  never reads bus 0.
- At shimmer 0 the output is the old one bit for bit: every render of check_dsp.sh that repeats
  from run to run (260 files) is identical before and after. The 28 others differ between two
  runs of the same engine too (unseeded noise), and their rows pass. With shimmer up, the tail
  differs where PitchShift's random grains fall, and a new shimmer starts with an empty line.
- The UGens: the reverb 21 with the plugin and 16 without (40 and 35), the shimmer 23. probe1
  and probe4 spawn the shimmer after each reverb, as the engine does. The count stays 199.
- To do on the norns: the engine ritual, then `measure.py budget`, and a look that
  `four_shimmer` is in the node tree only while shimmer is above 0.

four, eighty-second change: **what is not in use costs nothing: the open filter, the sends, the
meters (engine, Lua, test tools; branch `perf`, not on the norns)**. 2026-11-28. The user: "when
you're not using them, they should cost nothing".
- THE OPEN FILTER. A low-pass at its end stop (cutoff 19 kHz or more, resonance 0.02 or less: the
  purity mark's own test) is `\four_filt_open`, a copy of 6 UGens, where it was a DFM1 ladder of 26.
  It is the identity now (DFM1 open added a third harmonic 37 dB down). Into OPEN the lane waits
  0.3 s, so a knob or a modulator that brushes the end stop does not swap the filter at each pass,
  and out of it at once. The swap is the families' 20 ms crossfade. Phase 5, item 3 of the plan.
- THE SENDS INTO A TRACK. `\four_lane_in` held four InFeedback pairs, their glides, a LeakDC and a
  tanh for the sends from the other tracks, which are 0 unless the player opens one. They are
  `\four_lane_send` now, after the lane's in synth, and it exists only while a send into that
  track is open (it goes 0.5 s after the last one reaches 0). lane_in is 8 UGens (28). The send
  synth adds onto the bus that lane_in wrote, so the sum is the old one. It starts at 0 and the
  sends glide up 10 ms later, from 0 as before.
- THE METERS. The script polls `amp_t1` to `amp_t4` only while TRACKS is on the screen, and the
  engine pauses `\four_meter` when no poll read it for a second (0.23 points on the norns). A
  read runs it again. An older script polls all the time, so its meters stay on.
- Gate rows 19.7 and 19.8 expect `four_filt_open` for an open lane. check_dsp.sh holds the new
  UGen counts. Every render of check_dsp.sh that repeats from run to run is identical to the
  seventy-ninth change's (260 files). The count stays 199.
- On the norns the same day (doc/dev/measurements/2026-11-28/): every state of `measure.py budget`
  costs less with the eighty-first and this change: 1.5 points with every track OFF, 5 to 8 with tracks
  playing. The dense set reads 57.7% (64.2), the
  supported set 51.0% (58.0). The swaps, the send synth, the shimmer and the meter come and go
  as written. Rows 19.7 to 19.9 and stage 22 pass, and 22.7 needs ears.

four, eighty-third change: **one def for each effect type (engine, test tools; branch `perf`)**.
2026-11-28. The user asked for "the more professional approach".
- CHORUS, the stock FLANGE and WOBBLE were one def, `\four_fx_mod` (90 UGens), that ran all three
  laws and picked one, so a change between them glided for 100 ms and each slot paid for three
  sets of LFOs and gains. They are `\four_fx_chorus` (38), `\four_fx_flange_stock` (35) and
  `\four_fx_wobble` (43) now. A change between any two types is the S-curve crossfade that every
  other change already was: one algorithm in each slot, as on a hardware unit. The laws are the
  old ones. Each def is the old def with the other two branches taken out, and every render that
  repeats from run to run is the same file as before.
- `Engine_Four.fxKind` holds the table of types and defs once. probe6 and probe7 read it.
- On the norns (`count: 199`): four CHORUS slots cost 1.6 points (2.5 before), four WOBBLE slots
  1.7 (2.3). Rows 19.10 and 19.11 read as before, 19.12 and 19.29 have no break.
- Also measured: a silent CLOUD track no longer costs more than one that sounds. Four CLOUD
  tracks read 19.6% on a tone and 19.7% on silent takes, one CLOUD track 6.6% and 6.7%. The
  difference of 2026-11-16 is gone, so nothing is changed for it.

four, eighty-fourth change: **THE ROOM a block at a time (plugin; branch `perf`)**.
2026-11-28. Measured on the norns first: the reverb synth costs 4.1 points, the delay synth 2.8,
and io 1.1 (so moving io's record path out would save at most about half a point; not done).
- `Room::process` runs a chunk of up to 64 samples: each of the 40 delay lines is read and
  written in one straight run (memcpy), and the Hadamard steps run on rows, four samples at a
  time with NEON. On the norns's CPU the room alone took 0.73 to 0.76 s per 20 s with tick
  and 0.33 to 0.38 s with process: about half.
- `FourRoom_next` calls it. ugen/test_core.cpp proves it: three sizes, three decays, blocks of
  1 to 200 samples and a decay that moves between blocks, 1,728,407 samples, none different
  from `tick()`. The proof passes on the Mac and in `build_norns.sh` on the norns (with NEON).
- The plugin is built on the norns (`ignore/plugins/armv7l/`, the same file for aarch64). The
  RESTART installed it at startup (`four: installed the FourStretch plugin at startup`), then
  `four: FourStretch on`, `count: 199`. The plugin of 2026-11-25 is kept in
  `~/fourstretch-backup/` on the device.
- `measure.py budget` (doc/dev/measurements/2026-11-28/README.md): the reverb adds 3.3 points
  (4.8 before). The dense set reads 56.6% (57.7), the supported set 50.0% (51.0), with no
  xruns. The states without the reverb moved by 0.6 points or less either way.

On 2026-11-28 the user asked to merge `perf` into `main`: the eighty-first to the eighty-fourth change and proposal A are on `main` (a fast-forward).

four, eighty-fifth change: **the review's fixes to THE ROOM's block path (plugin, test tools)**.
2026-11-28, from `/code-review high` on the eighty-fourth change.
- A diffusion line of any length works with any chunk: sample j reads the ring while j is
  under the line's length and the chunk's own input after it. A line at DMAX - 1 (96 kHz at
  the largest size) had cut every chunk to one sample. The chunk length is set once in
  `init` (`cmax`), not scanned at every block.
- An input under 1e-20 (-400 dB) is 0 in `tick` and in `process` (`floorIn`), so the NEON
  rows and the scalar code cannot part on a denormal. On the norns the two paths agreed
  without it too: the proof with the floor taken out still passes there, except the floor's
  own check.
- test_core: the decay, the colour or both move at random blocks, back and forth; a line at
  DMAX - 1 at 96 kHz; the floor; a send fading below 1e-45; denormals among the noise; no
  denormal in the output. The old order of the diffusion copy fails the 96 kHz check
  (173,794 samples differ). All pass on the Mac and in `build_norns.sh`.
- bench_core times `process` beside `tick`: 2.0% and 4.4% of a norns core. ugen/README.md
  says what FourRoom runs and how it is proved.
- On the norns: plugin built there, `count: 199`, `four: FourStretch on`. `measure.py budget`
  as after the eighty-fourth change: the reverb adds 3.1 points, the dense set 56.6%, the
  supported set 50.4%, no xruns. The plugin before it is `~/fourstretch-backup/FourStretch-2026-11-28a.so`.

four, eighty-sixth change: **the deep review of THE ROOM's block path (plugin, test tools)**.
2026-11-28, from a second review (Fable) of the eighty-fourth and eighty-fifth changes. It
found no case where `process` differs from `tick`: 864 cases of rate, size and block length
under the address sanitizer, and clang and g++ at every level of optimisation.
- One diffusion step is one pass (`signedHadamard`): the sign, the Hadamard and the scale on
  8 rows held in NEON registers, four samples at a time, where the step was three passes over
  memory. The same bits as `tick`. bench_core on the norns: 1.55% of a core (2.0% before,
  4.2% with `tick`).
- test_core: the case the floor decides (no loss, denormal noise into an empty room: on the
  norns 799 samples differ without `floorIn`), and the chunk rule (at 500 Hz a late line is
  29 samples; without the rule 4,131 samples differ). The comment on the floor and the README
  say what it does and does not prove. The comment above `process` no longer says that cache
  misses were the cost: the review measured fewer instructions as the gain. `chunk` is private.
- On the norns: plugin built there, `count: 199`, `four: FourStretch on`. `measure.py budget`:
  the reverb adds 2.6 points (3.1 after the eighty-fifth change, 4.8 before the eighty-fourth),
  the dense set 56.0%, the supported set 48.5%, no xruns. The plugin before it is
  `~/fourstretch-backup/FourStretch-2026-11-28b.so`.
- Found and not changed (it changes the sound): at decay 0.1 s with damp 1, `a1` rounds to
  -1.0 on every line, so the loss filters hold a DC offset (a mean of 0.003 on the left in the
  review's run, not falling). Waits for the user.

On 2026-11-28 doc/dev/plan.md was brought up to the merge: its next steps listen to what is on `main`, and the performance list names the eighty-first to the eighty-sixth change.

four, eighty-seventh change: **THE ROOM keeps no DC at short decays (plugin, test tools)**.
2026-11-28, as doc/dev/room-dc-plan.md recommends (the user said yes the same day).
- `Room::setDecay` puts a floor under q, so each loss filter's pole stays inside the circle of
  the room's own 0 Hz decay, `10^(-3 / (fs decay))`. What a filter remembers falls 60 dB in
  `decay` seconds or sooner. Before, a short decay with a dark colour put the pole at 1 as a
  float (all 8 lines at 0.1 s and colour 0.15), and a fast knob move left a DC offset in the
  room for good (0.0045 in the plan's run). The gains at 0 Hz and at the top do not move.
  `poleT60` reads a line's pole for the test.
- The sound changes only at short decays: no sample changes from 0.83 s up at any size, or
  from 0.5 s up at the default size, and the largest change is -62.7 dB, below 125 Hz
  (doc/dev/room-dc-plan.md, section 5). Not heard.
- test_core, section 6 of THE ROOM: no pole at 1 at any knob place (3 rates, 3 sizes, decay
  0.05 to 60 s, colour 0.05 to 1), no pole slower than the decay, no line at the floor from
  1 s up, the 0 Hz decay at the corner, silence 1 s after the knobs reach 0.1 s and 0.3 s,
  and `process` against `tick` there. With the floor taken out 5 rows fail. All pass on the
  Mac, also without NEON.
- On the norns (2026-11-28, later): plugin built there, its proof `all passed` with the new
  rows, RESTART, `count: 199`, `four: FourStretch on`. `measure.py budget` unchanged: the
  dense set 56.0%, the supported set 48.6%, no xruns. The plugin before it is
  `~/fourstretch-backup/FourStretch-2026-11-28c.so`. The fault was never captured on the
  device itself, and nobody listened.

On 2026-11-29 the user answered four of the plan's decisions: the local folder becomes `four`, the `../mangler2` worktree is removed (done), the MIDI controller is a Korg nanoKONTROL, and DELAY and REVERB stay two pages.

four, eighty-eighth change: **a map for the Korg nanoKONTROL2 (data, documents)**. 2026-11-29.
The user's controller. `data/nanokontrol2.pmap`: the knobs are the four cutoffs, the delay
feedback, the reverb decay, the delay into the reverb and the scene fade; the M buttons the
four mutes; PLAY, STOP, REC and CYCLE the scene recall, stop all, record and freeze. The
faders are the fader block (fader channel 1, first CC 0), which picks up. Read off norns's
source: a pmap on a binary param toggles it when the CC is above 0 and ignores the release,
so the controller's momentary buttons toggle. doc/nanokontrol2-midi.md says how to set it up.
test_control finds every id of it (a wrong id fails). Never run with the controller.

four, eighty-ninth change: **LIVE, a granulator on the line input (engine, Lua, test tools,
documents)**. 2026-11-29, item 2 of doc/dev/s4-plan.md (the user: "go with the recommended").
- A seventh voice, LIVE (engine mode 6, `\four_live`). The track writes the line input
  round its own window (`\four_live_w`), and grains read behind the write head. `clouds_pos`
  is the distance (its square times 4 s, 1 s at the default), `scan` the read's speed
  against the write head: 1 follows (DELAY), 0 stands (POSITION), between them it stretches
  and comes back a ring later (STRETCH). A grain never reads across the place where the
  newest sample meets the oldest, now or while it plays, and it stays inside the window.
  A cloud holds 24 pairs at most. No command is added: `count: 199`.
- The lock is `pv_freeze` (VOICE K2). The writer lives only while the track is LIVE and
  open, and frees itself 10 ms after its gate falls (`updateLive`). It starts where it
  stopped. A track that holds a take enters LIVE locked (the lock is sent before the mode),
  and leaves it unlocked again. Opening a locked ring on the focused track keeps an UNDO
  copy first and waits until it is on the card (`LIVE - KEEPING UNDO`). A locked ring is a
  take: PLAY, WARP and PV play it.
- VOICE: LIVE is on the rail after CLOUD, E2 is POS and E3 SIZE, K1 keeps scan and pitch.
  The page says LOCKED or WRITING. The cloud picture is GRAIN's.
- probe11 and its rows in check_dsp: over a tone whose ring holds no whole number of
  cycles, no step above 2.5 kHz at the head at pitch 1 (-57.8 dB), pitch 2 (-33.7 dB, the
  grains' own, the same far from the head), STRETCH round the ring and a locked ring.
  Without the guard pitch 2 reads -7.2 dB. A locked ring holds its level within 0.3 dB, an
  open one empties. `\four_live` has 116 UGens with the plugin (119 without), the writer 43.
  check_dsp now starts its sclangs a second apart: eleven at once lost a UDP port.
- The offscreen norns honours `params:set`'s `silent`, as norns does.
- Not on the norns yet: it left the network before the deploy. Not heard. The cost is not
  measured (the plan's estimate: about 1 point for a track at the default knobs).

four, ninetieth change: **LIVE's review fixes (engine, Lua, test tools, documents)**.
2026-11-29. A review of the eighty-ninth change found nine faults. All are fixed here, and
each has a test.
- A voice change that waits for its crossfade (`whenFree`) no longer gets a writer while
  the old voice is still LIVE. The script sends the unlock right after the mode, and the
  engine made a writer then: it wrote the input over the take for up to 0.4 s, with no
  UNDO copy. The engine keeps the voice each track was asked for (`liveReq`). It makes a
  writer only when the voice asked for and the voice playing are both LIVE, and a writer
  stops as soon as another voice is asked for.
- After a lock the read is at the grain position's delay again. The drift went on while
  the ring was locked, and nothing set it back: at POS 1 s a lock of 1.3 s left the read
  3.7 s behind for good. The drift starts at 0 each time the writer starts. The writer's
  run flag reads over 0.2 of its envelope, not 0.5, so a start and a stop each cost 2 ms,
  not 5.
- A short ring with a dense cloud reads no grain from the wrong place where the ring
  wraps. The write head came from a control bus, and any operator that mixes a control
  value with an audio signal ramps it over the block (SuperCollider's `_ak` operators,
  not only `K2A`). In the block where the ring wraps the ramp swept back through the
  whole ring. The drone now carries the head on at the writer's speed from the bus's
  place at each block's start. A grain that would run past the window's end moves back
  to end there, or on to the window's start when moving back would cross the head. The
  margin is three blocks.
- `liveBus` is freed with the engine.
- Script: an open ring is a writer, like regen. The strip repaints a second after it locks,
  and that marks the state UNDO goes back from. UNDO, a file, a PSET take, REC and a clear
  lock an open ring first (`ctx.live_lock`), and UNDO and REC mark what it left. An opening
  ring drops a job in flight for the old take, and a save writes at least its window.
  A track whose UNDO state is empty marks it before its ring opens.
- A K3 cycle through LIVE on an empty track leaves it EMPTY: a ring is material once it
  ran a second, or when the track held a take.
- Another track's ring that holds a take does not open from a scene, MIDI or OSC
  (`LIVE T2 KEPT - OPEN IT THERE`): its UNDO copy is kept only in focus.
- A read in `clear_recording` and `read_into_buffer` of `FOCUS` would have read a global:
  FOCUS is declared further down. They use `ctx.focus()`.
- probe12 and its rows in check_dsp: the writer over six voice changes, the delay after a
  lock (0.036 s off 1.0 s, a grain's half is 0.025; was 2.7 s) and after a first open at
  1.5 s, and a ring of 0.5 s at densities 113.7 and 131.1 (-45.1 and -40.9 dB off the
  sweep; -3.4 and -2.9 dB before the head fix). test_control has the cases of the script.
  `\four_live` has 124 UGens with the plugin and 127 without (116 and 119 before).
- Left as they are: two writers can share the bus for 10 ms when a lock and an unlock come
  within 10 ms (only MIDI or a modulator is that fast). The writer keeps writing at STOP,
  at level 0 and on a muted track. A window edge moved while the ring is open leaves steps
  in the ring. `\four_live` reads `pitch`, `pan` and `density` without a glide. VOICE's
  footer says FRZ in LIVE. An older engine reads mode 6 as nothing: the deploy ritual
  covers that, the count does not.
- Not on the norns yet. Not heard.

four, ninety-first change: **THE KIT, the shared objects of the new screen (Lua, test tools)**.
2026-11-29. The first step of doc/dev/ui-design.md, with the fixes of doc/dev/ui-design-review.md.
The steps are built in the review's order, so the numbers differ from the design's table:
the kit (91st), the chrome (92nd), TRACKS and MASTER (93rd), the mix pop (94th), TAKE
(95th), VOICE and the picker (96th), the fold of LIVE (97th), FILTER and EFFECT (98th),
DELAY and REVERB (99th), TAPE (100th), PADS (101st), MOTION (102nd), SCENE (103rd).
- A new module, `lib/mui.lua`. It holds the five greys (HAND 15, VAL 10, LAB 5, RAIL 3,
  HAIR 1), the chip, the tag, the title row, the say, the map, the needle, the flag, the
  stereo meter, the level bar, the row law's cell, pan and mark, the chain, the sends row,
  the picker, the invitation, the two ease tables and the string tables (seconds, percent,
  milliseconds, dB in half steps, the pan in words).
- RAIL is 3, not 2 (the review's finding 9): it must separate from HAIR in a dark room.
- four.lua includes it once and hands it ctx (`Mui.init`). lib/mpages.lua receives it as
  `ctx.ui` and binds it as `U`. `REC_THEN` and `REC_LAST` became one table to free the
  local: a chunk-level local also counts under the nested loops further down.
- No page calls the kit yet. The renders do not change (103 shots).
- test_screen has a new section K: the chip, the tag, the title row, every string table
  over its whole range, the map, the two heads, the level bar, the ease tables, the picker.
- The single-file build inlines 16 modules.
- Not on the norns. Nothing to hear.

four, ninety-second change: **THE CHROME (Lua, test tools, documents)**. 2026-11-29. The
second step of doc/dev/ui-design.md: what every page shares.
- The page MIX is titled MASTER (`Mpages.TITLE`). `PAGES`, the key and encoder maps and
  every param id still say MIX.
- THE SAY: `ctx.say(msg, detail)` (the kit's `say`) puts one sentence in the title row,
  a RAIL band with the words at HAND, for 1.2 s. Its last frame is at LAB. It belongs to
  the page that said it. `take_say` goes through it, and the two pops that told the tempo
  and MOTION REC are says now. The pages' own message places move to the say step by step.
- THE VALUE POP is there on the first detent and stays 0.7 s after the last (it was 1.2 s).
  It leaves in 2 frames: dim, then gone. Its frame ends at x 126.
- THE PAGE POP: the name at 2x (with the track on a track page) and under it the twelve
  dots at twice the header's size, this page as a block. It leaves the same way.
- The header: a track that sounds is at VAL, one that does not at RAIL + 1.
- The erase's ring in the footer is eight pips that fill.
- THE OPENING: the four bars fly up in 4 frames (the kit's ease) and become the four track
  cells of the header. The name fades as they fly. 22 frames, it was 24.
- The render suite has two more shots: the opening at 17 and 19 (one at 21 is gone) and
  the page pop over FILTER.
- test_screen has a section H: MASTER, the say's band, its last frame and its page, the
  value pop's three frames, the page pop's dots and its leave, the bars in the cells.
- Not on the norns. Nothing to hear.

four, ninety-third change: **TRACKS and MASTER on the row law (Lua, test tools,
documents)**. 2026-11-29. The third step of doc/dev/ui-design.md (3.3, 3.6).
- TRACKS: four rows at y 12, 22, 32 and 42. The cell is white for the focus, on a hair
  band. Then the voice, the window on the take with the head (31 px), the mark of a
  modulator, the pan (a pip on a 7 px rail, at LAB in the middle) and the level bar (36
  px: travel, meter, knob, 0 dB). The pan had no place on any page before.
- TRACKS with K1 held keeps the four rows. The strip, pan and bar become six cells: 1 2 3
  4, a hairline, D R. The column heads sit on the floor, the cursor's at HAND, and the
  cursor is a white frame. A send into an effect whose WET is 0 is hollow, and opening one
  says so in THE SAY. The words on the right are gone: the footer reads the amount at rest
  (`AMT.40%`), and its turn has no value pop, so nothing covers the heads.
- K3's word on TRACKS is VOICE (it was MODE). Its hold is still OFF.
- MASTER (the page MIX): four rows. IN with MON and DRY as words and a stereo meter. ENG
  and TAPE with what each holds at its real gain, a head, and a gain bar each, and the
  crossfade handle between the two bars. OUT with a stereo meter and the level bar. The
  meters' peak pips fall slowly, as before. K1 held: MON and DRY as two wide rows with a
  bar each, `BOTH UP: HEARD TWICE` and `NO FILTER OR FX ON EITHER`.
- The rows are `Mpages.TR.head` and `Mpages.TR.tail`, for the mix pop of the next change.
  The old grid's locals are fields of `Mpages.TR` now, which freed seven locals.
- test_screen: C11 is rewritten for the rows and the say (the say covers row 1 while it
  lives), and a new section T: the focus band, the pan's pip, the level's tick, MUTE in
  the bar's place, MASTER's handle and bars, K1's two rows. test_control reads K1 held on
  MASTER off the new rows. doc/ui is rendered again.
- Not on the norns. Nothing to hear. The design asks to look at HAIR against RAIL on the
  OLED after this step.

four, ninety-fourth change: **THE MIX POP (Lua, test tools, documents)**. 2026-11-29. The
fourth step of doc/dev/ui-design.md (2.8, 3.5), section 2 of doc/dev/s4-build-plan.md, with the
review's fixes.
- K1 held and E1 turned, on every page but TRACKS: the first detent opens the pop on the
  track in the focus, and the later detents change the track (doc/dev/ui-design-review.md,
  finding 1). K1's release closes it, and so does the norns menu. On TRACKS K1+E1 moves
  the track as before.
- The pop is the TRACKS rows over the page (`Mpages.draw_mix_pop`, the 93rd change's
  `TR.head` and `TR.tail`), with a line at y 54. The header and the footer stay.
- While it shows, E3 is the focused track's level (0.5 dB steps) and E2 its pan
  (`@trk_pan`). On DELAY and REVERB, E2 is the track's send into that effect
  (`@pop_send`): the strip shows the send. Elsewhere the strip shows the pan as a handle
  off the middle. The page's own K1 knobs are untouched until E1 turns.
- No value pop in the pop: it would cover track 4's bar (finding 10). The turning knob's
  value reads small under its own column, y 49.
- The meters run while the pop shows.
- `lib/msample.lua`: a time kept for later no longer keeps the hair (1e-6) that is added
  to a comparison. With it kept, both sides of the next comparison carried it, and at a
  large frame count AUTOSAMPLE's note held 4 frames for 0.2 s, not 3. The new tests
  moved the frame count enough to show it.
- The render suite has two more shots: the pop over VOICE and over DELAY. test_control has
  a section for the pop (the first detent, the track, the level step, the pan, the send on
  DELAY and REVERB, TRACKS, the double tap, the meters). test_screen has a section P.
- Not on the norns. Nothing to hear.

four, ninety-fifth change: **TAKE (Lua, test tools, documents)**. 2026-11-29. The fifth
step of doc/dev/ui-design.md (3.1).
- The stage is the take, not the buffer: from the buffer's start as far as the material,
  the window or the write head reach, 8 s at least, so a first pass fills the stage from
  the left. The floor is THE MAP: the window in the 60 s, the material and the read head.
- The take's picture has 1024 bins for each track (`DECK_BINS`), where it had 128. Every
  reader takes any length (`wave_lane`, `paint_bins`, the wav fill). Nothing saves the
  strip: a PSET's take is painted again from its file, so an old PSET needs no stretch.
- Inside the window the wave is at VAL, outside at LAB. The window is two brackets at
  HAND. The bracket a knob moves is 2 px thick and the other drops to VAL. THE NEEDLE is
  the track's read head. THE FLAG is where a pass writes: solid while it writes, hollow
  where the next one starts (the 67th change's mark).
- The title row: the chip REC while a pass writes (a tag while it is armed and waits),
  the source of the next take as a tag (`IN`, `T1`, `MIX`), then quiet words: `UNDO`,
  `DUB`, `RSMP`, `REGN`, `ON SND`, `ON BAR`, the window lock. The state word is the
  window's length, or the tempo while a take waits for the clock. TAKE's message row is
  gone: its sentences are THE SAY (`take_say`), AUTOSAMPLE's progress too.
- While a pass records or waits: the floor is the stereo input meter with the clean zone
  over it, and the count's place at the bottom right says the seconds (from the kit's
  table: no `string.format` in the redraw), `WAIT` with the threshold as a tick on the
  meter, or four squares that fill to the bar line.
- The landing: a pass that closes says `TAKE 5.2S`, and the stage zooms onto the take in
  3 frames while the brackets come in from the edges. The map has the true window on
  the first frame.
- The erase (K1+K3 held): the hatch fills the wave from the left in step with the footer's
  ring.
- The render suite has three more shots, the landing's frames. test_screen has a section
  A (the stage, the bins, the brackets, the thick bracket, the tag, the map, the chip, the
  flag, the say and the landing) and the erase's hatch that grows. test_control finds the
  flag where the next pass writes.
- Not on the norns. Nothing to hear.

four, ninety-sixth change: **VOICE and THE PICKER (Lua, test tools, documents)**.
2026-11-29. The sixth step of doc/dev/ui-design.md (3.2, 2.8), with the review's finding 2.
- VOICE's title row: the voice as a chip, white while it sounds and a dim tag where
  nothing sounds (OFF, an empty track, STOP). The quiet word `ERODE` and the state words
  `GEN 3`, `HELD`, `LOCKED` and `WRITING` (from tables: no allocation). The mode rail is
  gone (`VOICE_RAIL` and `mode_rail` with it).
- The stage is the window, drawn from the real take, and each voice has its picture:
  PLAY the take at VAL with a comet behind the needle, as long as the speed and on the
  side the head came from, and with erosion the take loses pieces. GRAIN the take at
  RAIL under the grains (`grain_cloud` keeps its law on the window). WARP four lenses
  round the head, the one that reads at HAND with its piece of the take at VAL; WINDOW
  is their width and RANDOM their scatter. PV the take as columns 4 px apart, bright and
  restless at the head. CLOUD soft blocks that swell and fade. LIVE the ring: the flag
  writes, the fresh input behind it, the POS line to the grains, a hollow flag when
  locked. The needle crosses the stage once a loop, and the floor is THE MAP.
- A voice change is drawn as it sounds: the old picture dim under the new one for 5
  frames.
- OFF and an empty track have no white on the page. An empty track says
  `EMPTY - REC ON TAKE` in the kit's invitation.
- THE PICKER: K3 held past a tap on VOICE and on TRACKS (the review: the same picker on
  both, OFF in the wheel). The body is a wheel: the choice at 2x, two neighbours each way,
  what it is in two lines and the knobs it brings (no encoder names, finding 3). E3 turns
  it one row a detent and moves no param. The voice changes once, at the release
  (`ctx.pick_close`). K1, E1 and the norns menu close it with no change. A tap still
  steps the voice. The hold no longer moves the focus: K1+E1 does. OFF picked on TRACKS
  goes through ON's memory, so K2 brings the voice back.
- The picker's hold has no arc in the footer: its word VOICE stays.
- K3's word on VOICE is VOICE (it was MODE). WARP's E2 word is `WIN`.
- The render suite has a shot of the picker. test_screen's section 3 counts the cloud on
  the window's stage, and a new section V: the chip, the window across the stage, the
  map, OFF and an empty track with nothing white, the cross, WARP's lens, the picker's
  word before and after `TAP_FRAMES`, its wheel, E3 moving nothing, K1. test_control has
  a section for the picker (one mode call at the release, K1, E1, track 2) and the track
  switch and TRACKS's OFF rewritten for it.
- Not on the norns. Nothing to hear.

four, ninety-seventh change: **THE FOLD: LIVE is GRAIN with the source LIVE (Lua, test
tools, documents)**. 2026-11-29. The seventh step of doc/dev/ui-design.md (3.2, 4), the user's
decision, with the review's finding 6 (the tag reads LIVE, not IN).
- Four new params: `grain_src` and its twins `t2_grain_src` to `t4_grain_src`, TAKE or
  LIVE, in `voice - stretch` and each track's group. They are a view of the mode: the
  mode param keeps its option 7 (LIVE) and the engine its mode 6, so every PSET, scene,
  MIDI map and motion lane reads as it did, and no load shim is needed. Setting the source
  to LIVE on GRAIN sets the mode to 7, TAKE on mode 7 sets GRAIN, and the mode keeps the
  source in step. The source is in SCENE_EXCLUDE and MOTION_EXCLUDE: the mode is what a
  scene recalls and a lane records.
- LIVE leaves the K3 cycle (PLAY GRAIN WARP PV CLOUD) and the picker's wheel. On GRAIN the
  picker's E2 picks the source (`SRC` in the footer), and the release lands GRAIN on LIVE
  once. The picker says `GRAINS OF THE INPUT` and brings SIZE and POS. The picker's source
  row drops its label when the options would not fit by x 126.
- VOICE on LIVE: the chip GRAIN and the tag LIVE, the state word WRITING or LOCKED. E2 is
  SIZE and E3 POS (the user's decision; they were POS and SIZE). K2 is LOCK.
- TRACKS still names a live track LIVE in its row: the source is what tells it apart there.
- test_control: the cycle without LIVE, the face SIZE POS, and a section for the fold (the
  source on the picker's E2, one mode call, LOCK, the picker opening on GRAIN LIVE, the
  source param both ways and on another voice, the twins). The render suite has the
  picker with the source LIVE.
- Not on the norns. Nothing to hear.

four, ninety-eighth change: **FILTER and EFFECT (Lua, test tools, documents)**. 2026-11-29.
The eighth step of doc/dev/ui-design.md (3.5), with the review's finding 8.
- FILTER's title row: the type as a chip (white while the track sounds), `DRIVE` and
  `CRUSH` as quiet words while they are up, `OPEN` at HAND while the throw holds, and THE
  CHAIN at the right with F underlined. The curve keeps its law, on the stage (y 22 to
  45), with the rails' names on the floor. OPEN keeps the carved curve as a dotted ghost
  at LAB until the second tap (`ctx.throw_mem`). The spectrum under the curve stands
  still on a silent track. The curve's law is one function (`Mpages.FI.curve`).
- EFFECT: one wire through two slots, slot 1 at x 2 to 59 and slot 2 at x 68 to 125, each
  type drawn as before at half the width. A slot that is off lets the wire through flat.
  The title row is the series in words: the slot in the hand (K1 moves it to slot 2) is
  the chip, the other a tag, an off slot a dim tag. THE CHAIN underlines 1 or 2. The floor
  has each slot's amount and rate as bars, the hand's at VAL with HAND ticks. A silent
  track draws the whole wire at LAB.
- THE PICKER on FILTER (LP HP BP) and EFFECT. On EFFECT E2 picks the slot and E3 its type,
  so the second slot's type has a key at last. After slot 2's type the say reads
  `SLOT 2 RESON - K1 SHAPES` (finding 8: the bare knobs stay on slot 1). K3's tap still
  steps the type, and its hold no longer moves the focus: `switch_track` and `flash_page`
  are gone (K1+E1 picks the track).
- The picker's choice stands at x 4 and its rail at x 66, so a word of six letters at 2x
  (FLANGE, WOBBLE) clears it.
- test_screen's section 7 is rewritten for the wire (both off one flat line, each type
  bends slot 1 and moves, slot 2 flat, the chips, K1, slot 2's bars, a silent track), and
  a section F: the chain on FILTER and EFFECT, a stage that is on and off, OPEN's ghost and
  its word, the spectrum that stands still. test_control: the picker on both pages and
  the track steps on FILTER by K1+E1. The render suite has both pickers.
- Not on the norns. Nothing to hear.

four, ninety-ninth change: **DELAY and REVERB (Lua, test tools, documents)**. 2026-11-29.
The ninth step of doc/dev/ui-design.md (3.5). The mix pop's E2 as the send on these two pages
came with the ninety-fourth change.
- DELAY's title row: its time as a chip (`300MS` from the kit's table, or the division on
  the clock, `1/8.`), white while the WET is up and a dim tag at 0. `INF` and `KILL` at
  HAND while their throw holds (`ctx.throw_mem`), `>REV` while the echoes go into the
  reverb, and THE CHAIN with D underlined.
- The echoes keep their law (the onset, the taps spaced by the time and falling by the
  real feedback) on the stage, over a base line with a tick at each second. The light
  walks the echoes at the delay's own time while a track that sends is sounding; with no
  sound going in the taps rest at LAB.
- REVERB's title row: its decay as a chip, `WASH`, `BLOOM` or `SHIM`, the chain with R. The
  four squares of the 18th change are four rooms as wide as the screen. Their laws stay:
  each denser than the one inside it, SIZE their size, DECAY how long each glows after the
  pulse reached it, a pulse only while a track that sends is sounding. The inner room is
  the brightest (a room's top level falls by 2 for each step out). DAMP is a second dim
  line on the outer two. The shimmer's motes climb through the room. The tracks left the
  corners.
- The floor of both is THE SENDS ROW: each track's number and a 20 px bar of its send,
  bright while that track sounds, a line under the focus. With nothing sent the stage
  says `NO SEND - K1+E1 THEN E2` (the review's finding 10).
- THE CHAIN draws the page's own stage at HAND only while it works, at LAB while not: a
  page that does nothing has no white.
- test_screen has a section D: nothing white at wet 0, the chip, the invitation, the chain
  at LAB and at HAND, a send bar's width, the walking light and its rest, every time chip
  fits, REVERB's chip and the rooms' size.
- Not on the norns. Nothing to hear. The user has not seen the wide rooms (`reverb.png`).

four, hundredth change: **TAPE (Lua, test tools, documents)**. 2026-11-29. The tenth step
of doc/dev/ui-design.md (3.4).
- The stage is the tape between its two reels: the reels stand at the two ends (x 11 and
  116) and the loop is the strip between them, zoomed onto the loop as before. The reels
  turn at the rate, backward in reverse, and stand under STOP. New: the pack of tape moves
  from the left reel to the right one as the loop goes round.
- THE NEEDLE is the head. While a pass records it is THE FLAG, with the fresh sound bright
  behind it (when the pass hears one). The floor is THE MAP: the loop in the 60 s.
- The title row: the chip PLAY or REC (STOP, a dim tag, on an empty tape). The source is
  a tag in every state: `WET` at LAB, `DRY` or the blend (`WET 60%`, from a table) at VAL.
  Quiet words: REV, DUB, FRZ. The state word is the loop's length, or `SEE MASTER` for a
  tape that plays unheard (its chip is then a dim tag and the strip at LAB).
- `NO SOUND - K1+E3 SOURCE` is THE SAY's band for as long as it is true, and the closing
  messages (`NO SOUND RECORDED`, `TAPE FULL - 60 S`) are the band for two seconds. The
  pocket over the reels, `src_flag` and `view_map` are gone.
- test_screen's section 14 is rewritten: the tag's level at WET and DRY and its place in
  every state, the band after a second of silence and as long as it lasts, its leave, the
  closing message, and the pack that winds from the left reel to the right.
- Not on the norns. Nothing to hear.

four, hundred and first change: **PADS (Lua, test tools, documents)**. 2026-11-29. The
eleventh step of doc/dev/ui-design.md (3.7).
- The title row: the chip `PAD 3` with its sound lock (`GRAIN +5`, `SLICE`, from a table),
  `CHOP` or `AUTO` as a quiet word, `KEYS` (a chip at VAL while the keys play the pads)
  and one pip for each voice at the right, the voices that sound at HAND.
- The take is eight tiles over the window, each holding the slice its pad plays, with
  the real edges after a chop. A tile is at HAND for the one frame of its hit (kept by
  the frame), then at VAL while it rings, with its wave cut out in black. The cursor's
  tile is framed at HAND. A pitched pad has a dot in its corner, a slice voice a line
  under its tile, and the numbers stand under the tiles. The head is a line across them.
- The sequencer's row is on the floor (y 51 to 53) at all times.
- test_screen's section 6 is rewritten: the step row on the floor, dim while stopped, the
  framed cursor, the eight tiles, a tile's edge at its cut after a chop, the hit's white
  frame, VAL while it rings, dark when it stops.
- Not on the norns. Nothing to hear.

four, hundred and second change: **MOTION (Lua, test tools, documents)**. 2026-11-29. The
twelfth step of doc/dev/ui-design.md (3.8).
- The title row: the loop's state as a chip, PLAY or REC while it sounds, a dim tag STOP,
  and REC as a tag while it is armed with no move yet, with `MOVE A KNOB`. The pass length
  (`FREE`, `2 BAR`) is a quiet word, and the state word is the loop (`LOOP 4.0S`, from a
  table built once) or `EMPTY - K2 ARM`.
- Three rows on THE ROW LAW at y 24, 34 and 44 (four fitted before, with no title row), the
  lanes first and the four modulators after them. The selection has the focus band and
  the white cell, and a bar at x 126 shows where the three rows are in the stack.
- A lane: the cell is the track its knob belongs to (`-` for a shared knob, worked out once
  for each id), the word its knob, the strip (x 50 to 120) its step curve over the loop.
  One needle, the loop's head, crosses every lane, with the value that sounds as a dot on
  it. While a first pass records, a lane is drawn only behind the head, and the lane in
  the hand at HAND.
- A modulator: the cell is its track, the word `1>CUT` (or `1 OFF`), the strip its wave as
  high as its depth with a dot that rides it at its rate. `>OUT`, `>CC` and `>CV` stay after
  the wave.
- test_screen has a section M: STOP and REC as tags, `MOVE A KNOB`, the REC chip of a pass,
  the three rows with their cells, the cells' tracks, the needle and the PLAY chip, the
  stack's bar, the selection scrolled into view.
- Not on the norns. Nothing to hear.

four, hundred and third change: **SCENE (Lua, test tools, documents)**. 2026-11-29. The
last step of doc/dev/ui-design.md (3.9). Every page is now on the new screen.
- The title row: the tempo (`120 BPM`, `96 MIDI`) and the recall's quantize word at the
  right; the chip ORBIT while the orbit runs. `K1+E3 FADES` is a quiet word at rest while B
  is filled and the fade is at 0, and leaves during the fade (DECISION 2).
- The bank: the < cell, filled at LAB while it holds the way back, and eight tiles. B is
  the white tile (a frame when its slot is empty), a filled slot a LAB tile, an empty one
  a dim number on a hairline, a queued recall a VAL tile. A is a bar under its cell, at
  VAL, or LAB while it waits. The scene that plays wears a black ring inside its tile:
  `Mscenes.plays`, the slot last recalled or captured, which a clear forgets.
- The fade: A and B at 2x at the two ends, each with its slot or LIVE beside it, the nearer
  end at HAND and the other at LAB. The bar grows behind the handle, the end ticks are
  VAL and RAIL, and a tick under the rail marks the middle, where the switches cross.
  `+K2` under the B end while part of B is out of the fade's reach.
- What the page did (`SAVED 6`, `RECALL 4 - SAME`, `MARKED <`) is THE SAY's band, and so is
  the cue at the end of a fade: `K2 TO LAND THE REST`, or `LET GO OF K1 THEN K2` while K1
  is held (the review's finding 4). The queued recall's wedge is a ring of eight pips.
  `dotted_box` and `slot_brackets` are gone.
- test_screen's section 12 is rewritten for the new ends (A and B at 2x, their slots, the
  bright end, the bar under A, B white, the ring, the middle tick, the footer, the cue in
  the band, A kept mid-fade, the widest labels clear of the rail).
- A new section G: no page's frame costs more primitive calls than FILTER's (745 here),
  and on a screen of no-ops 30 redraws of each page allocate under 4 KB. Some bytes a
  redraw are left on every page, 2 to 9 under Lua 5.5 and 30 to 110 under Lua 5.3 (the
  norns's). No string function runs in them: their source is not found yet.
- Not on the norns. Nothing to hear.

four, hundred and fourth change: **EVERY THROW IS A PARAM (Lua, test tools, documents)**.
2026-11-29. Section 3 of doc/dev/s4-build-plan.md (the plan's 92nd change).
- A new group in PARAMS, `throws`: twelve momentary params, `throw_open_1` to
  `throw_open_4` (FILTER's OPEN on that track), `throw_inf`, `throw_kill`, `throw_wash`,
  `throw_bloom`, `throw_eng`, `throw_tape`, `throw_heal` and `throw_dry`. A MIDI button
  reaches each from any page (CHOICE 3: all twelve, DRY, ENG, TAPE and HEAL included).
- The law: a throw's param is 1 exactly while its snapshot exists. A key press sets the
  param and its action engages the throw; a release, a second tap or a 0 from MIDI lets it
  go. Whatever drops a snapshot (a scene recall, a fade, DRY, another throw on the same
  knob) sets the param back to 0 silently. The pills light from the same snapshot as before.
- DRY's K1+K3 tap and the grid's DRY pad set `throw_dry` to the other value
  (`ctx.fx_dry`); its action runs DRY (`ctx.dry_apply`).
- A throw engaged while its page is not shown (or another track is in focus) says its name
  in THE SAY, and its name and OFF when it lets go.
- No throw rides a PSET (`params:set_save(id, false)`), so a latched throw never fires at
  a load. The offscreen norns has `set_save`.
- All twelve are in SCENE_EXCLUDE and MOTION_EXCLUDE. No page draws anything new: the
  renders are byte for byte as before.
- test_control has a section for the throws: each param against its key's values, the say
  from another page, REVERB's K2 both ways, ENG then TAPE, a recall while WASH holds, DRY
  from the param, the tap and the grid, `throw_open_3` with the focus elsewhere.
- Not on the norns. Not heard. Open: whether a nanoKONTROL2 button held rides a throw or
  latches it (section 9 of the plan).

four, hundred and fifth change: **FOLLOW from any track (Lua, test tools, documents)**.
2026-11-29. Section 4 of doc/dev/s4-build-plan.md (the plan's 93rd change).
- Each modulator has three more params in `modulators` (the group is 36, it was 24):
  `lfo<i>_src` (`LFO i follows`: IN, T1, T2, T3, T4), `lfo<i>_rise` (0.01 to 2 s) and
  `lfo<i>_fall` (0.1 to 5 s). They are in PARAMS only (CHOICE 4), in SCENE_EXCLUDE and
  MOTION_EXCLUDE.
- An ENV modulator now has its own envelope of its source: the input for IN, the track's
  meter (`amp_t`) for a track. It rises and falls by `1 - exp(-dt / tau)` a frame. The
  defaults, 0.073 s and 0.41 s, are the old fixed steps of 0.6 and 0.15 at 15 frames a
  second, so an old PSET sounds the same. The plan said 0.07 and 0.4; at those the first
  step is 0.61, not 0.6. The shared input envelope (`Mlfo.env`, read by the modulation
  out and the visuals) keeps its law.
- The meter polls run while a modulator follows a track (`Mlfo.follows`), on any page.
- MOTION: a modulator row that follows a track names it before its bar (`T1`), and the bar
  is that modulator's own envelope.
- test_control has a section: a duck of track 2 by T1 within 2%, the rise and the fall,
  a modulator on IN that T1 does not move, IN at the defaults against the old law, the
  meters on VOICE while one follows and off at depth 0. It runs the script's own frame
  clock. The render suite has a shot of the row (`MOTION_FOLLOW`); the other shots are
  byte for byte as before.
- Not on the norns. Not heard.

four, hundred and sixth change: **SCENES THAT CHAIN, and Program Change (Lua, test tools,
documents)**. 2026-11-29. Section 5 of doc/dev/s4-build-plan.md (the plan's 94th change).
- Four params in `scenes` (17, it was 13), before `chaos_throw`: `scene_rule` (STAY, NEXT,
  RANDOM, SAME), `scene_chance` (0 to 100 %), `scene_hold` (`scene bars`, 1 to 64) and
  `scene_pc` (`program change`, off). One rule for the whole bank (CHOICE 5). All four in
  SCENE_EXCLUDE and MOTION_EXCLUDE.
- The law (lib/mscenes.lua): a scene lands and the rule is not STAY. One clock coroutine
  counts `scene_hold` bar lines, then draws `scene_chance`. On a yes it picks NEXT (the
  next filled slot), RANDOM (another filled slot; the one that plays when no other is
  filled) or SAME (the one that plays: the knobs a hand moved go back), sets the slot,
  marks the way back and lands at once. In GLIDE it calls the recall, so the glide starts
  on the bar. On a no it counts again. At STAY nothing draws `math.random`.
- `chain_arm` is called where a scene lands: the recall's NOW and queued paths, the
  glide's landing and the chain's own. It cancels the old coroutine first; the coroutine
  drops its own handle before it lands, so an arm never cancels the thread that runs it.
  The way back, a clear of the scene that plays, the orbit, a PSET load, cleanup and STAY
  cancel it. Setting a rule while a scene plays arms it. The orbit and the chain do not
  walk together.
- Program Change (lib/minput.lua): with `scene_pc` on and a channel that passes, program 0
  to 7 sets `scene_slot` to 1 to 8 and pulses `scene_recall`, so it lands by the recall
  quantize, and an empty slot says so. A higher program prints one line (CHOICE 6: off at
  first).
- SCENE: while a chain runs the title row's right end reads `NEXT 3`, `RND 3` or `SAME 3`
  (the bars left, at level 9) in place of the quantize word. The strings are built once.
- test_control has a section with the clock stubbed: STAY arms nothing and draws nothing,
  NEXT walks 1, 3, 5, 1, chance 0, RANDOM never the one that plays, SAME puts a cutoff
  back, a hand recall cancels and re-arms, the BAR and GLIDE landings arm it, the six ways
  that stop it, a chain that swaps the voice sends what a hand recall sends, and Program
  Change on, off, out of range and on another channel. test_screen has a section C: the
  word reads at the right end and the widest (`SAME 64`) clears the words before it. The
  render suite has a shot `SCENE_CHAIN`; the other shots are byte for byte as before.
- Not on the norns. Not heard.

four, hundred and seventh change: **COPY A TRACK (Lua, test tools, documents)**.
2026-11-29. Section 6 of doc/dev/s4-build-plan.md (the plan's 95th change).
- Two params in `tracks` (8, it was 6): `copy_from` (T1 to T4) and `copy_track`
  (`copy to focus`, momentary). Both in SCENE_EXCLUDE and MOTION_EXCLUDE.
- `Mscenes.copy_track(a, b)`: every `t2_` id of the scene lists, less the window
  (`pos_start`, `pos_end`) and the hold (`pv_freeze`), goes from track a onto track b, in
  the lists' order, so the voice changes last. The mute, the file and the sends between
  tracks are not `t2_` ids of the lists, so they stay too (CHOICE 7). The copy marks the
  way back first (CHOICE 8: the `<` cell undoes it) and lands through `apply`, which
  forgets the throws as a recall does. A track that was OFF gets track 1's window first,
  as ON does.
- On TRACKS the K1+K3 arc is COPY, not ERASE (`erase_label`, read by the footer's arc and
  by doc/controls.md's Erase column). The first arc picks the focus as the source: its
  row's cell reads `C` and the say reads `COPY T2 - PICK, K1+K3`. K1+E1 moves the focus,
  and the second arc copies: `T2 > T3 COPIED - < UNDOES`. A copy onto itself says
  `COPY - SAME TRACK`. Leaving TRACKS forgets the pick. The K1+K3 tap is still DRY. The
  plan put a `C` at x 14 beside the row; the row's own cell reads `C` instead, because
  the voice word stands at x 12 and K1 (held for the gesture) shows the sends' rows.
- test_control has a section: every `t2_` knob is copied or left out by name, a copy of
  GRAIN with a cutoff, an effect, a reverb send and a level onto track 3 (the window, the
  hold, the mute and a track send stay; `t3_mode` is the engine's last call; a latched
  OPEN is forgotten), the way back, a copy onto itself, LIVE onto a track with a take stays
  locked, and the two arcs on TRACKS. The render suite has a shot `TRACKS_COPY`; the
  other shots are byte for byte as before. `ctx.tick_keys` is handed out for the harness.
- Not on the norns. Not heard.

four, hundred and eighth change: **THREE GRAIN RANDOMS (engine, plugin, Lua, test tools,
documents)**. 2026-11-29. Section 7 of doc/dev/s4-build-plan.md (the plan's 96th change).
`count: 211`.
- Three engine controls for GRAIN and LIVE, with twins on tracks 2 to 4: `grain_rev`
  (`grain reverse`, the chance a grain plays backwards), `grain_scale` (`pitch scale`:
  FREE, OCT, 5TH, MIN, MAJ) and `grain_amp` (`grain level rand`). They are three keys of
  `playParams`: 3 commands for track 1 and 9 for tracks 2 to 4, so the count is 211. Not
  in `glideKeys`: a grain reads them at its trigger. `grain_scale` and its twins are
  switches of a scene and stay out of MOTION; `grain_rev` and `grain_amp` are timbre, are
  appended to the end of MOTION_IDS (all four tracks) and to the modulators' targets. The
  pad voices do not have them. No encoder (CHOICE 9).
- The laws (`grainRandoms` in the engine, shared by `\four_grain` and `\four_live`):
  SCALE snaps the detune to a row of `grainScale`, a buffer of five rows of nine filled
  before the `s.sync`, so the pitch spread is the reach (12 st is four steps each way).
  FREE takes the detune itself (a `Select`), so a drone started without the buffer, as
  the offline probes start them, keeps the old pitch. REVERSE plays a grain from the top
  of its stretch down. LEVEL is `(1 + u).sqrt` for `u` even in `-grain_amp..grain_amp`:
  the mean power is 1, so the level law needs no term; it is built only with a FourGrain
  that reads a gain.
- LIVE's seam rule with a reversed grain: its top end must start a margin behind the
  head, and its low end, which it reads last, must stay clear of the head that comes
  round the ring meanwhile (`bmin`, `bmax`). Without the two terms a reversed grain at the
  head read -2.4 dB above 2.5 kHz; with them -59.4. A grain that the window-end rule moved
  plays forwards.
- The plugin: `FourGrain.ar(..., maxGrains, amp = 1)`. `Grains::process` takes a last
  `amp` (null is 1, bit for bit); a gain is read at a grain's trigger, held, and kept
  from 0 to 2 (NaN is 0). `FourGrain_next` reads input 10 only when the unit has more than
  ten, so a new binary under an old class file never reads past its inputs. The no-memory
  message names `FourGrainAmp`, and the engine asks `plugHas("FourGrainAmp")`: an older
  binary logs `four: grain level rand needs a newer FourStretch` and the level random does
  nothing. ugen/test_core.cpp has a GRAINS section: no gain and a gain of 1 are the same
  samples, 0.5 is half, 0 is silence, a gain changes only the grain whose trigger read it,
  3 is held to 2. The repo's `ignore/plugins/` binaries are not rebuilt: they are built on
  the norns.
- The script says `four: the engine is older than the 108th change` when the engine has
  no `grain_rev`.
- VOICE on GRAIN and LIVE names the randoms that are up as quiet words after the chip:
  `REV`, the scale, `AMP`, each only where it clears the state word.
- probe13 (one seeded render a row) and its rows in check_dsp: over a rising chirp the
  pitch inside a grain rises 123 Hz forwards and falls 123 Hz backwards; OCT over a tone
  of 437.3 Hz leaves -48.6 dB (plugin) and -47.1 dB (stock) outside 6% bands round its
  octaves, and all five bands sound; the level moves 0.01 dB with reverse and 0.03 dB with
  the level random (the stock build: the same samples); LIVE reversed -59.4 and -34.1 dB
  above 2.5 kHz at the head at pitch 1 and 2, and -43.1 dB off the sweep in a ring of
  0.5 s. The UGens: `four_grain` 122 with the plugin and 121 without (104 and 107
  before), `four_live` 150 and 149 (124 and 127), under the plan's estimates. The count
  211 in check_dsp, test_control, gate.py and session.py.
- test_control: the randoms reach the engine (the scale as its index less 1), the twins,
  a copy carries them, the scene and motion lists, the modulators' targets, VOICE's words.
  The render suite has two shots, `VOICE_LIVE_RAND` and `VOICE_RAND` (grain variant).
- Not on the norns. Not heard. The cost is not measured (the plan's estimate: 0.2 to 0.5
  points a GRAIN track).

four, hundred and ninth change: **LIVE, SECOND VERSION: the feedback and the delay in
beats (engine, Lua, test tools, documents)**. 2026-11-29. Section 8 of
doc/dev/s4-build-plan.md (the plan's 97th change). `count: 211`, no new command.
- THE FEEDBACK: `clouds_fb` (`grain feedback`) is LIVE's feedback. `\four_live_w` reads the
  drone's own bus (`fb_bus`: `playBus` for track 1, the track's bus for the others) with
  `InFeedback` (a block late: the writer runs first), blocks DC (3.8 Hz, as the take's
  input), soft clips it and adds it to the input it writes. The grains before the filter
  and the effects (CHOICE 10): the loop does not die with the level or a mute, and nothing
  in it can ring. A locked ring has no writer, so no feedback; the pad voices on track 1's
  bus go into an open ring too. `liveWindow` became `liveSet` (with `gset`, so the
  feedback glides), and both command loops call it for the window's edges and the
  feedback. The writer has 51 UGens (43 before).
- THE DELAY IN BEATS (Lua): `live_sync` in `voice - clouds` (6, it was 5) and
  `t<n>_live_sync` in each track's group (40): FREE, 1/16, 1/8, 1/8., 1/4, 1/4., 1/2,
  1 BAR. No engine command. `ctx.live_sync_tick` (each frame, after the delay's sync) sets
  a LIVE track's `clouds_pos` to `sqrt(secs / 4)` (the seconds clamped to 0.005 to 4) and
  tells the motion looper; a hand's turn is put back the next frame. A switch of a scene,
  out of MOTION.
- VOICE on LIVE: K1+E2 is FB (`clouds_fb`), K1+E3 the pitch; the read's speed (`scan`)
  moves to PARAMS and MIDI (CHOICE 11, `ctx.LIVE_ALT`). The state word is `WRITING`,
  `WRITING FB` while the feedback is up, and the division while synced
  (`WRITING FB 1/4`), from a table built once.
- DRY zeroes the feedback of tracks 2 to 4 too (`DRY_IDS`) and brings it back.
  `clouds_fb` is appended to the modulators' targets.
- probe14 and its rows in check_dsp: at fb 1 a tone of 2 s and 118 s of silence peak at
  0.324 on the drone's bus and leave no DC; the loop falls about 5 dB a second, so even
  fb 1 does not hold; fb 0.5 is 9.1 dB lower 2 s after the input than 1 s after; at fb 0
  the open ring empties; fb 0.7 reads -55.0 dB above 2.5 kHz at the head; a step of the
  knob from 0 to 1 adds no click (second difference 0.00054, as before it); the writer
  over probe12's six voice changes with fb 0.5 lives exactly when it did.
- test_control: the delay at 120, 60 and 40 BPM, FREE and a hand's turn, a track that is
  not LIVE, K1+E2 and K1+E3 on VOICE in LIVE, DRY on every track's feedback, both command
  loops naming `liveSet`. The render suite has a shot `VOICE_LIVE_FB` (grain variant).
- Not on the norns. Not heard. The ritual's step 1 greps the file on the norns for
  `fb_bus`: the count cannot tell this engine from the 108th's.

## The 110th change: TAPE runs past a head that stands still (2026-11-29)

The user saw TAPE on the norns and called it ugly. The stage is new, in lib/mpages.lua
(`body_TAPE`, `M.TP.reel`, `M.TP.band`, `M.TP.strip`):
- The head stands at the middle of the screen (x 64) and the sound on the tape runs past
  it, wrapped round the loop. The loop's splice is a dotted line where the wrap falls.
  The sound is drawn as bars on every second column, and the ends of the band fade.
- Each reel has a hairline flange, a pack of tape that grows and shrinks over the loop,
  three windows cut through the pack that turn at the rate, and a hub.
- The tape's two edges leave each pack at its top and its bottom, so the band is
  physically wound on the reels.
- The title row, the say, the map and the keys are as in the 100th change.
- Lua only. On the norns 2026-11-29 with the 89th to the 109th change (`count: 211`).

The same day the 89th to the 109th change went to the norns with the ritual: probes 11 to
14 rendered with the norns's scsynth agree with the Mac, the plugin was built there and
installed itself at the RESTART, the log read `count: 211` and `four: FourStretch on`.
The budget (doc/dev/measurements/2026-11-29/): the dense set 56.4% of the thread, the
supported set 49.4%, no xruns. Four GRAIN tracks at density 200 take 44.2%, and 45.3%
with every grain random at 1.

**The review of pull request 2 (2026-11-29, no number).** Two notes from the review. FourGrain's
message when it has no real-time memory said `FourGrainAmp:`, the word that tells
`Engine_Four.plugHas` that the binary reads each grain's gain. It says `FourGrain:` again,
and the word is its own string in the binary (`four_grain_amp_mark`, kept with `used`). The
shipped binaries still hold the old text until the next build on the norns, and they carry
the word either way. doc/dev/s4-plan.md's status said LIVE was not yet run on the norns. It now
says what runs there and what nobody has heard yet.

## The 111th change: the chrome in words (2026-11-29)

The first of the polish after the review of the 110th build (its renders are the
evidence; doc/dev/ui-design.md is the language). Lua only.
- THE FLAGS are words: CPU, TAPE, MOTION, FRZ, TAPE FRZ, REPEAT, SEQ, MOD. The header
  shows at most two, writers first, and counts the rest as `+3`. A writer behind the `+N`
  keeps its blinking dot before it, so a pass that records never hides. The 2 px stripes
  and the codes (`LF`, `FZ`, `SQ`, `RP8`) are gone. K1 held lists every lit flag in words
  in the title row while some hide (`REPEAT 1/16` names its division there).
  `Mp.draw_hflag_list`, `Mp.hf_hidden`, `Mp.hf_more_x`.
- THE CHAIN reads on the OLED: a stage that does not sound is at LAB (it was RAIL), the
  stage the page edits at HAND (VAL while it does not sound, so a page that does nothing
  still has no white).
- THE INVITATION stands in a box of black 6 px clear of its words each side, so the hair
  line of an empty page stops short of the words.
- THE MIX POP is the mixer: each row has a short level bar and its level in dB at its end
  (`U.dbn`, a table built once: `-12.5`, `0.0`, `-INF`), white on the focused row while E3
  turns. The floor names the columns (`PAN` or `SEND`, `DB`), and the pan reads
  `PAN R12` while E2 turns. The nanoKONTROL2 map already has the four levels on its
  faders (data/nanokontrol2.pmap): unchanged.
- COPY on TRACKS: the source's row reads `FROM` and the focus's `TO` in the strip, where
  the cell read `C`.
- test_screen: the flags' law (two words, the `+N`, the writer's dot, K1's list), every
  row's dB in the pop, the chain at LAB. The render suite has `00_FLAGS` and
  `00_FLAGS_LIST`.
- Not on the norns. Nothing to hear.

## The 112th change: the first send (2026-11-29)

A fresh set has every send at 0, so DELAY and REVERB opened on `NO SEND` and WET did
nothing. Lua only.
- THE FIRST SEND: E2 on DELAY or REVERB raising WET from 0 while no track sends into that
  effect sets the focused track's send to half and says `T1 SENDS 50%`
  (`ctx.first_send`, `ctx.FIRST_SEND`, `ctx.FIRST_SAY`). Only the hand on the page: a
  PSET, a scene, a motion lane or MIDI that moves WET leaves the sends as they are, and so
  does a turn while any track already sends.
- With WET up and still no send, DELAY draws no echoes and REVERB its rooms at HAIR: the
  invitation sits on a hair line in its box, and nothing cuts through its words.
- test_control: the first send on both pages, the focus, the say, the cases that leave it
  alone; the page sweep puts track 1's sends back. The render suite has
  `DELAY_FIRST_SEND`.
- Not on the norns. Not heard.

## The 113th change: TAKE while it records, and LOAD (2026-11-29)

Lua only.
- WHILE A PASS RUNS (base_01_TAKE_REC and _WAIT in the review): REC showed twice (the
  title's chip and the footer's word), the meter and the 2x count crowded the floor, the
  map went away and a grey frame floated over the meter. Now the source is the title's
  chip (white while it writes, a dim tag while it waits), and the count stands at 2x where
  the window's length stands at rest (1x when the title's words leave no room). `WAIT` and
  the four pips of a take on the clock stand there too (`M.TK.count`). The map stays on
  the floor, its head the write head, and under it the input is two 1 px lines, left over
  right, with the clean zone (-12 to -3 dB) a RAIL stretch of their rails and the
  threshold a white tick across both (`M.TK.meter`). The floating frame is gone.
- LOAD: on an empty TAKE, K3 is LOAD. A tap opens norns's file browser (`fileselect`, the
  one PARAMS > LOAD opens) on `dust/audio`, and the file goes to the focused track through
  its file param (`sample_file`, `t<n>_file`): the load path every file takes. Held, K3
  is UNDO, as on a full take. The invitation reads `EMPTY - K2 REC` over `OR K3 LOAD`.
  `ctx.TAKE_LOAD`, `ctx.take_browse`, `ctx.FILE_ID`.
- doc/controls.md's rows show a track that holds a take (the generator sets the focus's
  take), and its prose names LOAD.
- test_control: LOAD on an empty take, the browser's folder, the file param of the focus,
  a cancel; SNAP needs material.
- Not on the norns. Nothing to hear. The file browser has not been opened from a script's
  key on the device yet: norns's `fileselect.enter` takes the keys and the screen until it
  calls back, as it does for PARAMS.

## The 114th change: VOICE, the picker's rows, the same keys on every track (2026-11-29)

Lua only.
- THE PICKER'S ROWS: a choice can bring a short list of its own knobs at the picker's
  right, in place of its words. GRAIN brings SRC (TAKE or LIVE, as before), SCALE, REV and
  AMP, and on LIVE also SYNC (the live delay sync): the 108th and 109th changes' knobs had
  no key until now. The row in the hand stands on a HAIR band at HAND. K2 is NEXT while
  the picker shows rows; E2 turns the row in the hand. SRC is part of the choice and lands
  with it at the release; the other rows are knobs that move at once, so they are heard,
  and K1 (or E1, or the menu) puts them back. `ctx.PICK_ROW`, `ctx.PICK_ROWS`,
  `ctx.pick_rows`, `ctx.pick_row_turn`, `ctx.PICK_NEXT`, `M.pick_rows`; the footer's E2
  word is the row's (`@pick_row`), with no value pop (the row reads its own value). The
  framework takes a kind's `rows`, `row_id`, `commit` and `draw`, for MOTION's and
  SCENE's pickers to come.
- VOICE OFF, or a silent track: the take is its outline at RAIL (`M.VO.outline`), 1 px at
  its top and its bottom. The filled ground read as a solid grey slab.
- An empty VOICE says `EMPTY - K2 REC`, the one invitation, and K2 records there as on
  TAKE; while a pass records K2 on VOICE is REC, so a take begun there ends there.
- THE SAME KEYS ON EVERY TRACK: VOICE K2 on LIVE was LOCK on track 1 and FRZ on tracks 2
  to 4; it is LOCK on all four. What stays different is engine work: the erosion (ERODE,
  WEAR, HEAL) runs on track 1 alone, so VOICE in PLAY keeps SPEED and PITCH on K1 and FRZ
  on K2 on tracks 2 to 4 (doc/controls.md lists it).
- test_control: the rows (four on GRAIN, five on LIVE, NEXT, E2 on the focused track's
  knob, K1 puts them back, the release keeps them, none on PV), REC on an empty VOICE,
  LOCK on track 2. The render suite has `00_PICK_VOICE_ROWS`.
- Not on the norns. Not heard.

## The 115th change: EFFECT in two halves (2026-11-29)

EFFECT (base_06_EFFECT_* in the review) drew a cartoon sine over 45% of the screen and a
flat line after it, slot 2 at HAIR was invisible, and OFF over OFF was an empty screen.
Lua only.
- TWO HALVES, one for each slot (x 2 to 59 and 68 to 125), each named in the title row
  above it: the slot in the hand is the chip, the other a tag, an off slot a dim tag. The
  chain is not drawn here: the page's two halves are its two middle stages.
- EACH HALF IS THE TRACK'S RECENT SOUND: the take behind the read head, about 1.5 s, as a
  bar every 2 px (`M.FX.listen`), and the type acting on it (`M.FX.act`): CHORUS a copy
  that drifts later, FLANGE notches that sweep, WOBBLE time that bends, RESON hits that
  ring on, RING beats, ECHO repeats as far apart as the time. What passes is at VAL, what
  the slot adds at HAND, what it takes away a RAIL ghost (`M.FX.bars`, three fills). The
  right half takes the left half's result: the slots are in series, and a `>` stands
  between them. A slot that is off lets the sound through at RAIL; a silent track is
  flat and still.
- test_screen: both off pass the sound dim, each type lights slot 1's half and the
  moving ones move on material that varies, slot 2 off stays dim, slot 2's type stands
  above its half.
- Not on the norns. Nothing to hear.

## The 116th change: MASTER finished (2026-11-29)

MASTER (base_09_MIX) was the least finished page: lumpy grey blobs for ENG and TAPE, three
bar styles in the right column, and a K1 layer in prose (`BOTH UP: HEARD TWICE`). Lua only.
- ONE BAR STYLE: every row's right column is THE LEVEL BAR (IN its meter, ENG and TAPE
  their real gain, OUT its level knob, meter and 0 dB dots).
- THE CROSSFADE ONCE: one upright fader in the pan's column (x 83), from the ENG row to
  the TAPE row, its handle up for the engine and down for the tape. The gains it gives are
  the two bars to its right.
- THE STRIPS: the take and the tape's loop as one 1 px line of their loudness
  (`M.MI.line`), LAB while that deck is heard, RAIL while not, with the head as a white
  tick. OUT's strip is empty.
- K1: a diagram (`M.MI`). IN branches into MON (NORNS) and DRY (FOUR); each path is lit
  while it is up and carries its level as a bar; they join at OUT, which reads `2X` while
  both are up. No prose.
- K1's flag list (the 111th change) is not drawn on TRACKS and MASTER: K1 there is a whole
  layer of its own (`M.K1_PAGE`).
- test_screen and test_control read the fader and the diagram.
- Not on the norns. Nothing to hear.

## The 117th change: TAPE's map on the loop (2026-11-29)

Lua only. The 110th change's scrolling tape stays.
- THE MAP zooms as TAKE's stage does: from the tape's start to a quarter past the loop's
  end (as far as the material while no loop is set), 8 s at least. A loop of 4.8 s was a
  7 px stub on the 60 s rail; it is now most of the map. `U.map` takes a sixth argument,
  the view's span (`nil` for the whole buffer, as on TAKE and VOICE).
- The reels' flanges are at RAIL (HAIR did not read).
- test_screen: a 4 s loop spans more than 40 px of TAPE's map, and TAKE's map is the
  whole 60 s again.
- Not on the norns. Nothing to hear.

## The 118th change: eight modulators, MOTION in words, the SHAPE picker (2026-11-29)

Lua only. The S-4 work's modulator knobs (the shape, so FOLLOW and ENV; the modulator's
track; what an ENV follows, its rise and fall) were in PARAMS only, and MOTION read like a
spreadsheet (`1 1 OFF`, `- ECHO`, `1>CUT`).
- EIGHT MODULATORS (lib/mlfo.lua `N = 8`). `lfo5_*` to `lfo8_*` are new ids, nine each,
  in the group `modulators` (72 params); an old PSET loads and leaves them at their
  defaults. They join `MOTION_EXCLUDE` and `SCENE_EXCLUDE` as the first four do (machines,
  not sounds); `MOTION_IDS` is not touched. `mod_focus` has LFO 5 to LFO 8 appended. The
  frame's tick runs eight; the modulation out and the visuals still read LFO 1 and 2.
- GROUPED BY TRACK: MOTION lists the modulators by their track, each group in its own
  order (`Mlfo.order`, `Mlfo.ORD`, `Mlfo.POS`, two tables reused), and E2 walks them in
  that order.
- THE ROWS IN WORDS: a modulator reads `1 LFO3 ~ CUT`: its track in the cell, its name, a
  7 x 5 glyph of its shape (`M.MO.GLYPH`, built once), the knob it moves by its own word,
  then its wave. A lane of a shared knob has an empty cell (it was `-`). With nothing
  recorded the title row asks `K2 ARM - THEN MOVE A KNOB` (no comma in the font) over the
  modulators.
- THE SHAPE PICKER: with a modulator selected, K3 tapped is PLAY as before, and held is
  the picker: the wheel is the shape, landing at the release, and its rows are the
  modulator's TRACK and, on ENV, its SOURCE, RISE and FALL (`ctx.PICK.SHAPE`,
  `ctx.MOTION_K3`; the picker's rows from the 114th change).
- K1+E2 on an ENV is its SOURCE, where a wave has its PERIOD.
- test_control: eight modulators, the walk to LFO 8 and the grouping, the SHAPE picker,
  its rows, the release, ENV's SOURCE on K1+E2; test_screen: the empty cell.
- Not on the norns. Not heard.

## The 119th change: the CHAIN picker on SCENE (2026-11-29)

Lua only. The 106th change's chain (`scene_rule`, `scene_chance`, `scene_hold`) was in
PARAMS only.
- K3 on SCENE: a tap captures (on the release now, where it was the press: a hold must
  not capture first), and a hold is THE CHAIN PICKER (`ctx.PICK.CHAIN`). The wheel is the
  rule, STAY NEXT RND SAME, landing at the release; its rows are CHANCE and BARS (K2 steps
  the row, E2 turns it, K1 puts them back).
- The brief asked for E2 the chance and E3 the bars. On every picker E3 turns the wheel,
  so here E3 is the rule and the two numbers are its rows: one law for every K3 hold.
- While any picker is open, its key's pill names the picker (`SHAPE`, `CHAIN`) instead of
  the key's tap word.
- test_control: CAP and CHAIN on K3, the wheel moves nothing while it turns, CHANCE and
  BARS at once, the release lands the rule, K1 puts a row back. The render suite has
  `00_PICK_SHAPE` and `00_PICK_CHAIN`.
- Not on the norns. Not heard.

## The 120th change: the polish's documents (2026-11-29)

Documents only. doc/ui/ is rendered again from the 119th change's pages
(`test/uisim/gallery.py` with Lua 5.3), so the manual's pictures show the flags in words,
TAKE's count, EFFECT's halves, MASTER's fader, MOTION's rows and TAPE's map. CLAUDE.md's
STATUS names the polish (the 111th to the 119th change), the header's rule in words, and
the next work: deploy them as Lua only (rsync and reload, no RESTART, `count: 211`) and
walk them on the OLED. Left from the review: the erosion on tracks 2 to 4 is engine work.
## The new effects: PITCH, SHIFT and VOWEL (2026-11-29, no number)

The user played the 110th change on the norns and said "the effects are a bit boring",
"add a couple of different ones" (doc/dev/ux-feedback.md, item 37a). The seven types were all a
moving delay, a comb or a product. Three types join them, after ECHO (`EFFECT_NAMES` is
append only: a PSET stores the index, so PITCH is 8, SHIFT 9 and VOWEL 10). Each is one
SynthDef on `fxSlot`, like the others since the 83rd change, and each is built on a stock
UGen that no other type uses, so the norns needs no new plugin build. No command is added:
the types ride `effect` and `effect2`, and maiden still reads `count: 211`.
- **PITCH** (`\four_fx_pitch`, PitchShift): the sound transposed beside itself. RATE picks
  the step from eight, -24 -12 -7 -5 +7 +12 +19 +24 semitones (a new slot's 0.5 is +7).
  The grain is 0.1 s with 4 ms of time dispersion. PitchShift's grains come out 4.6 dB
  under a sine and 6.5 dB under noise, so its output counts twice in the mix.
- **SHIFT** (`\four_fx_shift`, FreqShift): every frequency moved up by the same hertz, 2 Hz
  to 1 kHz on an exponential law (45 Hz at 0.5). The two sides shift a quarter turn apart,
  so the beat moves across the field. FreqShift reads its phase only at audio rate: a
  control-rate phase was dropped and both sides came out the same, so the phase is `DC.ar`.
- **VOWEL** (`\four_fx_vowel`, BPF): the first two formants of a voice. RATE walks U O A
  E I, dark to bright (A at 0.5), through `IEnvGen`. The amount narrows the formants (rq 0.3
  to 0.08) and the gain grows as they narrow; a tanh bounds a peak. A third formant at a
  fixed 2.7 kHz cost two band passes and four UGens more and told the vowels no further
  apart, so it went.
- All three use RESON's law of the amount: the dry sound stays whole up to the middle, the
  effect is added at the knob's square root (the 45th change), and above the middle the dry
  sound leaves. At amount 0 the slot is the dry sound. PITCH and SHIFT feed their output
  back above the middle, one block late (LocalIn) and through a tanh, at a loop gain of at
  most 0.45 and 0.7. A first PITCH at 1.1 rang to full scale at the top of the knob (+27.9
  dB over the phrase): PitchShift's grains reach twice the sound where they meet in phase.
- The engine's table of the types is `fxKinds` (`fxKind` reads it), and `laneFx` clips a
  type to its size. probe6 and probe7 take their types from it.
- Lua: the names, the picker's words for each (`M.PICK_FX`), RATE's unit on the footer
  (the step in semitones, the shift in Hz, the nearest vowel) and the picker's word for it
  (STEP, HZ, VOWEL), and a law in `M.FX.act` for each, so the 115th change's halves draw them
  as they draw the other seven: PITCH adds a copy of the bars read at the step's speed,
  SHIFT runs a beat through them (faster for more Hz), VOWEL thins them by how closed the
  vowel is (A the least, U and I the most), in a slow talk along them. doc/ui has
  `effect-pitch.png`, `effect-shift.png` and `effect-vowel.png` (gallery.py names them).
- Offline (probe7, rate 0.5, against the phrase): PITCH moves it by 4.8 dB at the start
  amount, SHIFT 3.9, VOWEL 3.8 (CHORUS 3.4, FLANGE 3.3, RING 5.2). No lane is quieter than
  the phrase (the quietest of the three, VOWEL at 1, is +0.2 dB) and the loudest is SHIFT
  at 1, +2.8 dB. A sweep of RATE at amount 1 peaks at 0.57 (the phrase 0.35). probe6: the 90
  changes of type have no click, the deepest dip is -12.5 to -12.8 dB over three runs (the known
  row), and SHIFT's own beat against the dry sound is the only gap the walk reads (a row
  holds that). UGens: PITCH 34, SHIFT 34, VOWEL 35 (FLANGE 33, ECHO 20, CHORUS 38).
- The cost, estimated, not measured on the norns: each is in the class of FLANGE and ECHO
  (1.2 and 1.1 points a slot on the norns, 2026-11-17). PITCH is a PitchShift pair, as the
  shimmer, which adds 1.3 points with its two filters (2026-11-28): about 1.0 to 1.3. SHIFT
  is a FreqShift pair (each a Hilbert pair of allpass chains and an oscillator): about 1.1
  to 1.3. VOWEL is four biquads: about 0.9 to 1.2. An offline render of 40 slots of each
  type on the Mac put all three between ECHO and FLANGE, within that bench's noise (the
  Mac was shared, and one type moved by half from run to run).
- test_control: K3 steps through the three to VOWEL and wraps to CHORUS, the picker's wheel
  ends at VOWEL, and the page and its picker draw each one in both slots at three rates.
  The render suite has `EFFECT_PITCH`, `EFFECT_SHIFT` and `EFFECT_VOWEL`. gate.py's
  `EFFECTS` names them.
- Not on the norns. Not heard. The ritual, then probe6 and probe7 with the norns's scsynth.

## The 121st change: THE FADE and THE SIGNAL (2026-11-29)

The user played the 110th change on the norns ("pretty nice, I like it a lot", doc/dev/ux-feedback.md
item 37) and asked for the grey to white range on every page (b), for animations that tell
what the device does without reading (c), and for the chain to read better (d). Lua only.
- THE FADE, one law in the kit (lib/mui.lua: `U.fade`, `U.appear`, `U.tween`, `U.LIT`,
  `U.SLOT`): a thing that starts, stops, appears or leaves climbs or falls over the greys in
  four steps, one a frame, instead of popping. What is drawn is true on the first frame. A
  key's pill is white at once on a press (the result of a hand) and fades only as it goes
  out. A slot not drawn for more than 8 frames takes its state at once, so a page you come
  back to shows no stale fade. Where: the header's track cells, the page dot just left (an
  afterglow), every page's chip (the box fills with light inside the tag's frame), THE
  CHAIN's stages, THE SAY (in at VAL, out over VAL, LAB, RAIL), VOICE (a voice that starts
  rises out of the take's outline, STOP sinks it back; a voice change is a crossfade, the
  dimmer picture drawn first), TRACKS's rows, DELAY's echoes, THE INVITATION, THE SENDS
  ROW's bars, the value pop and the page pop (they leave over three frames).
- THE SIGNAL: once a beat a light runs THE CHAIN of the focused track, F, 1, 2, the step,
  then D and R in the same frame. A stage that works flashes white, one that lets the sound
  through as it is flashes to VAL, a shut send is not reached. Only while the focused track
  is heard (`Mp.flows`).
- THE DESCENT: D and R stand 2 px lower than F 1 2 after a 3 px step; the letters moved
  (`U.CH_X` 96 102 108 117 123), and D's and R's line is at y 21.
- THE FLOW: on THE SENDS ROW a pip every 5 px runs along the bar of a track that sends and
  sounds, toward the effect.
- THE BAR: on SCENE the tempo is underlined in four parts, and the beat that falls flashes
  white and fades (`U.t_beat`, `U.beat`, `U.flash`).
- `U.still` holds every fade at its end and the signal off: test_screen sets it for the
  promises that read settled states, and the render suite for its shots (`FOUR_FADE=1`
  lets them run).
- test_screen, section F: the chip's levels over four frames each way (11 7 3 0, 3 7 11
  15), the pill (15, then 11 7 3 0), the signal's order (slot 1, then D three frames later,
  a shut R never lit), the flow moving, VOICE sinking under STOP, the invitation rising,
  each beat of THE BAR. The say and the value pop are read on their new law.
- The cost, the offscreen renderer with Lua 5.3, the pages' Lua alone (the screen of
  no-ops), the least of three runs of 3000 redraws: the mean of the twelve pages 145.2 us a
  frame (142.7 before), FILTER +5.8 us, DELAY +8.3, REVERB +7.8, SCENE +2.7, the others
  within 2 us. Primitive calls: FILTER 985 (983), DELAY 466 (462), REVERB 738 (735), SCENE
  550 (546). The garbage of 30 redraws is unchanged on every page.
- Not on the norns. Nothing to hear.

## The 122nd change: THE SEND (2026-11-29)

The user, after playing the 110th change (doc/dev/ux-feedback.md item 37 e): the send into DELAY
and REVERB "would be a little easier. It's a bit hidden". It was K1+E1, then E2 in the mix
pop. Lua only.
- K3 HELD ON DELAY AND REVERB IS THE SEND, a picker with no wheel drawn
  (`ctx.PICK.SEND`, `ctx.send_k3`, `ctx.SEND_BASE`): E2 is a track's send into the page's
  effect, heard at once; E3 walks the track (the focus first), and the focus lands on it at
  the release; K1 puts the sends back. The page stays as it is, so the echoes or the rooms
  answer as the send rises; the floor's row holds the track in the hand (a white cell, its
  bar at HAND) and the title row says what is sent (`T2 INTO DELAY 30%`, `M.SP.SAYS`,
  built once). The footer reads SEND and TRACK, K3's pill SEND. K2 stays INF or WASH inside
  it (THE SEND has one row: no NEXT).
- Why not K1+E2, the brief's suggestion: K1+E2 is TIME on DELAY and SIZE on REVERB, so it
  would hide a sound knob to show another. K3 held is the picker on six pages already.
- A TURN OPENS THE PICKER: E2 or E3 turned while K3 is down, before the hold is due, opens
  any picker at once and takes the turn (VOICE, TRACKS, FILTER, EFFECT, MOTION, SCENE and
  now THE SEND). `K3+E2` is one gesture; the release then closes it and does not tap. It
  was a turn of the page's knob, followed by a tap at the release.
- A tap of K3 is KILL or BLOOM as before. Their hold, the throw while held, is no longer on
  the key: it stays the momentary param `throw_kill` or `throw_bloom` for MIDI.
- The invitation names the gesture: `NO SEND - K3+E2`. The first send (the 112th change)
  and the mix pop's E2 stay.
- THE DESCENT is 1 px (it was 2 in the 121st change): D's and R's line at y 21 stood below
  THE SAY's band. Their line is at y 20.
- doc/controls.md: DELAY `KILL, hold SEND`, REVERB `BLOOM, hold SEND`, and a paragraph on
  THE SEND.
- test_control: the hold, E2 on the focus, E3 to track 3 with the focus waiting, the
  release landing the focus and not tapping, K1 putting the send back, KILL's tap and its
  return, K3+E2 at once, REVERB's send and BLOOM. test_screen: the invitation, the white
  cell, the bar at HAND as long as the send, the sentence at HAND, the pill, the stage still
  drawn.
- Not on the norns. Not heard.

## The 123rd change: THE LIVE DOTS, and the pictures (2026-11-29)

Lua only, with the manual's pictures.
- THE LIVE DOTS: a page's dot in the header is at LAB, not 2, while that page's part of the
  instrument works now, so the twelve dots show from any page what runs (`Mp.DOT_TEST`,
  `Mp.DOT_LIVE`, `Mp.DOT_LV`): TAKE a pass, VOICE the focused track heard, TRACKS any track,
  TAPE heard or recording, FILTER and EFFECT acting on a heard focus, DELAY and REVERB fed
  by a sounding track, MASTER sound at the output (`amp_out`, a system poll that always
  runs), PADS the sequencer or a held pad, MOTION a loop or a modulator, SCENE a fade, an
  orbit or a chain. STOP rests them all. Read every 8 frames; a first version read every 4
  frames and faded each dot, and cost 10 us a frame on every page in the bench (2 to LAB is
  too short a ramp to show a fade). The page's own dot stays white, and the dot just left
  keeps its afterglow over a live one.
- THE SEND's sentence takes the say's place: the first send's `T1 SENDS 50%` no longer
  covers `T1 INTO DELAY 35%` when K3 is held right after it.
- The render suite: `DELAY_NO_SEND` and `DELAY_SEND`. doc/ui is rendered again with Lua 5.3
  (`test/uisim/gallery.py`, now with `delay-send.png`): the chain's descent, the live dots.
  The manual shows THE SEND under DELAY and says what the dots mean.
- test_screen: VOICE's and DELAY's dots at LAB while they work, TAKE's and PADS's at 2, all
  at 2 under STOP.
- The cost of the 121st to the 123rd change, the offscreen renderer with Lua 5.3, the
  pages' Lua alone (a screen of no-ops), the least of three runs of 3000 redraws a page:
  the twelve pages' mean 147.4 us a frame against 141.0 at the 120th change in the same
  session (+6.4 us, 4.5%). The most: FILTER +11.1, DELAY +10.7, REVERB +10.7 (the chain's
  signal and the flow), SCENE +6.0 (the bar), the others +4 to +6 (the header's and the
  footer's fades, the dots). Primitive calls: FILTER 985 (983), DELAY 466 (462), REVERB 738
  (735), SCENE 550 (546), the others the same. No page allocates more in 30 redraws.
- Not on the norns. Nothing to hear.

## The 124th change: lighter text and less dead code (2026-11-29)

Lua and test tools only. Every page draws the same pixels: the five render variants (base,
empty, grain, filter, track2), 135 PGMs, are byte for byte the same before and after with
Lua 5.3.
- lib/mfont.lua: each glyph is a list of rectangles, built once at load (a run of lit pixels
  in a row, carried down while the next rows repeat it). `ptext` draws those instead of one
  rect for each pixel.
- lib/mpages.lua: one fill for each run of columns at one level in `body_TAKE` and in
  `M.VO.ground`, and one fill for each run of page dots at one level in the header (the
  dots never touch, so THE LIVE DOTS and the afterglow keep every pixel).
- Unused exports removed (each one grepped again in four.lua, lib, test, visuals and data):
  lib/mui.lua `M.TITLE_Y`, `M.STAGE_Y0/Y1/YM`, `M.FLOOR_Y`, `M.X0/X1` and `M.stereo` (a
  meter nothing drew); lib/mlfo.lua `M.on_track`, `M.track_of`; lib/mscenes.lua the
  `M.chain_cancel` wrapper; lib/mgrid.lua `M.repeat_key`; lib/mpages.lua `M.DECK_BINS`,
  `M.on_t2`, `M.track_sounds`. The local functions they exported stay.
- `ctx.play_phase2` is gone: it was `ctx.play_phases[2]` again, and lib/mosc.lua's
  `t2_play` reads `play_phases[2]`.
- `ctx.live_sync_tick` returns at once while no track's `live_sync` is above FREE: it read
  eight params and the tempo through a pcall every frame. `ctx.live_synced` is counted again
  by every `live_sync` action (the forced tick) and after a PSET read, which can be silent.
  With a track synced it does what it did.
- test_screen's garbage check: the 30 to 110 bytes a redraw under Lua 5.3 (2 to 9 under 5.5)
  were the Lua stack growing back after the test's own full collect. One redraw now runs
  between the collect and the first count, and the bound is 0 on both Luas.
- The cost, the audit's bench (`NOOP=1`, Lua 5.3, the least of three runs): the twelve pages'
  mean frame 216.8 us against 150.5 (redraw alone 162.6 against 97.8). The most: MOTION 238
  to 138, TRACKS 235 to 148, DELAY 207 to 133, SCENE 191 to 120. Primitive calls: TAKE 631
  to 338, FILTER 1028 to 785.
- Not on the norns. Nothing to hear.

**The deploy of 2026-11-30 (no number).** The 111th to the 124th change and the new effects
went to the norns at 192.168.1.201 with a RESTART: `count: 211`, `four: FourStretch on`,
`four: CLOUD is FourCloud`, the plugin of 2026-11-29. probe6 and probe7 rendered with the
norns's scsynth agree with the Mac: no click on any type change, the deepest dip -12.6 dB
(-12.3 on the Mac), each new type moves the phrase as on the Mac (PITCH 4.8 dB at 0.5, SHIFT
3.9, VOWEL 3.8). The cost (doc/dev/measurements/2026-11-29/performance.jsonl, `fxcost`): four
PLAY tracks with every slot OFF 6.2% of the thread. One slot on each track: FLANGE 10.6,
ECHO 9.9, PITCH 9.0, SHIFT 10.0, VOWEL 8.3. PITCH in both slots 11.9, SHIFT then VOWEL 12.0.
So a slot costs PITCH 0.7 points, SHIFT 1.0, VOWEL 0.5, under FLANGE (1.1). No xruns. matron
read 8 to 11% of a core with the fades and the signal running.

## The 125th change: THE TEN PICTURES, and the idle dim on THE FADE (2026-11-30)

The user, after playing on the norns: "the effects look so boring. They need a
differentiation that is clearer, but more polished. More visual feedback." Lua and test
tools only.
- EFFECT: each type draws its own figure on the track's sound (`M.FX.PIC[type]`), each
  read off its def in lib/Engine_Four.sc. CHORUS: two copies between the bars that drift
  up and down a quarter turn apart (the two sides' LFOs). FLANGE: a comb of black notches,
  evenly spaced, that crowd and spread on the sweep's exponential law. WOBBLE: the late
  copy alone, weaving at the wow's own rate. RESON: a string as long as the note (RATE)
  that each hit lifts and that falls in the decay's time (AMOUNT). RING: the product's
  lobes above and below the middle in turn, as long as the carrier is slow. ECHO: the
  sound now, then the sound of one, two, three echo times ago, a gap as wide as the time,
  each smaller and dimmer by the feedback. PITCH: the copy's outline lifted or dropped by
  its step (a row for about three semitones), stacked once more above the middle (the
  feedback). SHIFT: stripes that climb through the sound, always one way, a second set
  above the middle. VOWEL: a mouth as open as F1 and as wide as F2 through U O A E I.
- One language: 1 px strokes on the 2 px grid, mirrored about y 33. The sound enters at
  the left and is 1.9 s old at the right, a frame of sound a bar, read in whole bars so a
  bar keeps its height as it runs (`M.FX.at`). The dry sound is at VAL and dims as it
  ages, what the slot adds at HAND, what it takes away a RAIL ghost. AMOUNT is the depth
  and the light (at 0 every picture is the plain bars), RATE the speed or the spacing, on
  the slot's own phase (`M.FX.PH`, `M.FX.speed`), which stands still while the track is
  silent. A type change crossfades the old picture and the new one on THE FADE, the
  dimmer first. A slot that is off and a silent track are dim.
- The idle dim (two minutes with no touch, every level at 0.4) comes on THE FADE over four
  frames, and a touch wakes it at once (`M.DIM_F`, `U.SLOT.DIM`). The settled levels were
  NOT the same as before: the rounding moved from `floor(l * 0.4)` to `floor(l * 0.4 +
  0.5)`, one step brighter at levels 4, 7, 9, 12 and 14. The 126th change restores them. doc/dev/ui-design.md's table had RAIL at 2: it is 3 since the 111th change.
- The cost (fxlook bench: the audit bench's method, NOOP, Lua 5.3, the least of three runs
  of 600 frames), EFFECT's whole frame with one slot on, before and after: OFF 191 to 180
  us, CHORUS 196 to 190, FLANGE 203 to 202, WOBBLE 203 to 187, RESON 199 to 209, RING 200
  to 192, ECHO 199 to 196, PITCH 200 to 203, SHIFT 208 to 213, VOWEL 203 to 199. Both
  slots of one type: the most is SHIFT 211 to 227 and RESON 203 to 225. Primitive calls:
  the most is SHIFT x2, 385 to 651, under FILTER's 785. No garbage.
- test_screen: the ten types draw ten different halves on the same sound, a type change
  fades the new picture in, a silent track's half stands still, the idle dim fades in and
  a touch wakes it. test_control's EFFECT cases pass unchanged.
- Not on the norns. Nothing to hear.

## The 126th change: the review of THE TEN PICTURES (2026-11-30)

The 125th change's review, eight findings in lib/mpages.lua. Lua and test tools only. Each
finding has a promise in test_screen's new last section, and each promise failed on the
125th change (23 checks) before its fix.
- The idle dim, settled, gives every level `floor(l * 0.4)` (1 at least) again, as before
  the 125th change: `M.DIM_F` is 0.4 exactly at the end of the fade, and the rounding is
  `floor`. The fade in is unchanged. Test: the sixteen levels under the settled dim.
- ECHO repeats what comes into its slot (`src`), not the take: in slot 2 it echoes slot
  1's result. The oldest echo reaches 38 bars back and the half draws 29, so every slot now
  passes `M.FX.NX` (41) bars on to the next one, and ECHO's own output reads the take past
  that in slot 1 (`M.FX.tap`). RESON's ring now also counts hits up to 41 bars back. Test:
  slot 2's echoes differ under slot 1 VOWEL and RING from slot 1 OFF.
- The motion state is each track's own: `M.FX.PH`, `CUR`, `OLD`, `AT` and `SEEN` are
  `[track][slot]` tables made at load. A focus change shows the new track's picture at once
  and on its own phase. Tests: the frame after a focus change to another type is the
  settled picture, and track 1's motion leaves track 2's phase alone.
- A silent track draws every type as OFF (the sound flat at RAIL). VOWEL drew its mouth
  there, and CHORUS its copies off the middle. Test: the ten types on a silent track draw
  OFF's half.
- At amount 0 every type is the plain bars (`M.FX.draw` draws them itself). ECHO and PITCH
  did not, and FLANGE, RING, SHIFT and VOWEL laid their figure over the dry sound's ages.
  Test: at amount 0 the nine types draw one half, with OFF's lit pixels (OFF is dimmer: a
  slot that is off is dim).
- The fade's levels are `U.tween(0, L, k)`. CHORUS draws through `M.FX.rib`, which takes a
  stride; the stage's rows 22 and 44 are `M.FX.TOP` and `M.FX.BOT`, used by rib and PITCH.
  PITCH's header comment is rewrapped.
- The cost (fxlook bench, NOOP, Lua 5.3, the least of two runs of three, the 125th change
  then this one): OFF 178 to 182 us, CHORUS 189 to 194, FLANGE 201 to 206, WOBBLE 187 to
  191, RESON 211 to 213, RING 191 to 196, ECHO 202 to 198, PITCH 204 to 207, SHIFT 206 to
  214, VOWEL 198 to 200. Both slots of one type: the most is SHIFT 224 to 229 and RESON 223
  to 230. The bench moves 5 us between runs. Primitive calls are unchanged. No garbage in a
  frame: the first redraw after a full collect grows the Lua stack by about 2 KB more than
  before (the frame of `body_EFFECT` holds the track's tables), which test_screen's
  garbage check already sets aside.
- Not on the norns. Nothing to hear.

## The 127th change: even margins in every box with a word (2026-11-30)

The user saw on the norns that a chip (`ECHO`, `FLANGE`) had more room left of its word than
right of it. The kit drew a chip `text_w + 5` wide with the word 3 px in, so 3 px of box on the
left and 2 on the right. A tag had 2 and 1 inside its frame.

- `U.chip`, `U.tag` and the title row's fading chip are `text_w + 6` wide: 3 px each side of
  the word in a chip, 2 above and below, and 2 px each side inside a tag's frame.
- PADS's `KEYS` box and the picker's row of options follow the same width.
- The other boxes with a word in them, found by a scan of every render for uneven margins:
  the focused track's white cell in the header (now 1 px round its digit, 7 rows tall), a
  footer word's pill (2 px each side, 1 above and below, from y 57), the title's STOP box on
  MASTER (the same), THE SEND's track cell on DELAY and REVERB (1 px each side of the digit,
  2 above and below) and THE VALUE POP (4 px inside the frame each side, 2 above and below,
  y 40 to 55).
- One stays: SCENE's slot `1`. Its digit is 3 px wide in a frame made for the 4 px digits, so
  it sits 1 px off centre. Every slot keeps the same frame.
- test_screen pins the new width (a chip is its word and 6) and TAPE's tag at its new place.
- Every chip in a title row is 1 px wider, so what follows it moves 1 px right. All pages were
  rendered and looked at: nothing reaches the edge.
- Lua only. Not on the norns yet.

## The 128th change: THE TEN MACHINES on EFFECT (2026-11-30)

The user found the effect pictures of the 125th change dull, liked the numbers of an
Elektron-style prototype (not adopted), and asked for a full redesign in the spirit of
teenage engineering. A Fable agent designed it (scratchpad brief REDESIGN.md) and an Opus
agent reviewed it.

- The slot in the hand gets an open stage of 84 px. The other slot plays the same picture
  small, at 35 px and a step dimmer. K1 moves the hand: the two stages trade widths in three
  frames.
- Each type is a machine true to its def: OFF a wire, CHORUS a rope of two copies, FLANGE the
  bars with the comb's notches as contour lines (the wrinkles the user liked), WOBBLE a plate
  that turns untrue, RESON a string between a nut and a bridge, RING a twisting ribbon, ECHO
  a hall of frames, PITCH pendulums, SHIFT a barber pole, VOWEL a mouth.
- Under the large stage, the hand's slot shows two names with their numbers
  (`FB 62%  TIME 190MS`). A turned value becomes the kit's chip in place, so EFFECT has no
  value pop. The footer still says AMOUNT and RATE.
- Both slots draw the track's own sound: slot 2 no longer draws slot 1's result.
- A stopped or silent track lays the machine dim and still.
- THE LIVE DOTS are off (`M.DOT_GLOW = false`): the page dots are uniform again, as the
  screen rules ask. The user asked whether the uneven dots were right. The afterglow stays.
- A fix that `live` needed: `body_EFFECT` never called `U.title()`, so the type chip took a new
  fade slot every frame. It never faded in, and the kit's fade table grew by one entry a frame.
- The review's fixes: STOP left the machines bright, the turned rate's chip ran past its
  stage, the dots' reads ran with the glow off. CHORUS reads a sine table, FLANGE and RING
  step their sine along the columns.
- Cost (EFFECT's frame, one slot): 178 to 219 us; both slots up to 239 us (SHIFT). No
  garbage per frame. test_screen's section 7 is rewritten for the machines.
- Lua only. Not on the norns yet. Open: PITCH is the weakest picture, SHIFT reads heavy,
  VOWEL reads as an eye, and three value words want units.

## The 129th change: full words at rest on VOICE, and the plan brought up to date (2026-11-30)

Phase 4, step 2 of doc/dev/plan.md: fewer words that need a legend.

- The footer showed two short words at rest: DTUN (`grain_pitch_spread`, GRAIN's K1+E3) and
  FB (`clouds_fb`, LIVE's K1+E2). They now read DETUNE and FEED (`FULL` in lib/mpages.lua).
  FEEDBACK was tried first: it fits, but it sits 4 px from DRY and reads as one phrase
  ("DRY FEEDBACK"). With a wider gap it falls back to FB. FEED fits with a word's gap.
- While the knob turns, the footer and the MOTION lanes keep the short words.
- test/uisim/render_pages.lua renders the shift layer on GRAIN and on LIVE
  (`VOICE_GRAIN_SHIFT`, `VOICE_LIVE_SHIFT`). No other render changed.
- doc/dev/plan.md: "What comes next" covers the 89th to the 128th change (the new effects, the
  S-4 list, the screen walk), the count is 211, Phase 5 item 7 and mix-plan step 4 are done.
- Lua only. Not on the norns yet.

## The 130th change: the website's clips follow four (2026-11-30)

test/uisim/export_clips.lua, the clips the website plays. Lua test tools only: nothing on
the norns changes.

- The opening hands off to TAKE. The intro clip ended on TAKE 1 recording at 2.6 s with a
  TAPE flag, and the take clip opened on TAKE 2 at 21.0 s: a jump on the site. The flag was
  real state, not an artifact: the first 200 ticks replay render_pages' scenario, which arms
  a take at tick 10 and a tape pass at tick 20, inside the opening. The intro is now the
  script's own opening played again (`splash_from`, as init sets it) over the empty TAKE 2,
  and the take clip is the next tick of the same state: EMPTY - K2 REC, the arm, a 6 s take
  at the real speed of the write head, the close, then K1+K3 held erases it. The loop starts
  where EMPTY has faded in and closes on it. The intro's last frame and the take's first
  differ by one step of THE FADE. The first 200 ticks still replay the scenario, so the
  proof frame is unchanged. Track 2 records its 24 s take for the other clips again after.
- The offscreen norns has no engine, so the erase stands in `engine.clear`, as test_control does.
- EFFECT steps all nine types (PITCH, SHIFT and VOWEL after ECHO), 135 frames of loop.
- A new clip, `voice_live`: GRAIN with the source LIVE, the ring open, feedback at 0.5,
  so the title row reads WRITING FB.
- REVERB runs at size 4.5, so the four rooms are as wide as the screen.
- The captions follow the screen: EFFECT's nine types, REVERB's rooms and sends row, MASTER,
  SCENE's K1+E3, MOTION's rows, TAKE's input as two 1 px lines.
- 19 clips (18 before).

## The 131st change: the opening lands on the focus, and the clips loop with no seam (2026-11-30)

A review of the website's clips. Lua, and test tools.

- The opening's flight lit track 1's bar whatever the focus was, so with track 2 in focus it
  landed lit on cell 1 and the header then lit cell 2. The flight now lights the focused
  track's bar (`draw_splash` in lib/mpages.lua). With track 1 in focus nothing changes: all
  render_pages shots (the five variants) are byte for byte the same. Lua only. Not on the
  norns yet.
- test/uisim/export_clips.lua:
  - Every page clip started its loop on the frame where the page pop leaves dim, so each
    loop showed a ghost of the pop. The loop now starts one frame later, and the clip runs
    one more frame, driven as frame 0, so the last frame runs on into the first.
  - The take clip's first looping frame was the same as its last: one held frame at the
    wrap. The loop starts one frame later.
  - The take is 6 s for real: the close reads the write head's poll of the frame before,
    so the screen read 5.9S. It now reads 6.0S.
  - EFFECT's wrap from VOWEL to CHORUS had no crossfade, where every step inside had one.
    The slot waits on VOWEL under the pop and frame 0 steps it to CHORUS, so the wrap
    crosses as the other steps do.
  - `voice_live` landed while the say still read LIVE OPEN (the ring's open in its setup).
    It runs 45 frames on the page first, so it lands on the settled page.
  - SCENE's morph touched 0 once a loop, where the say and slot 1's cell change for one
    frame. It now stays above 0.02.
  - The summary prints each loop's wrap (the pixels that change from its last frame to
    its first) beside the median and the largest step inside the loop. Every wrap is now
    within the steps around it.

## The 132nd change: VOICE with K1 held in the manual (2026-11-30)

- test/uisim/gallery.py renders the grain variant too, and doc/ui gains `voice-grain-k1.png`
  (JITTER and DETUNE) and `voice-live-k1.png` (FEED and PITCH). The other 43 pictures are
  the same bytes.
- doc/manual.md shows them under GRAIN's K1 knobs.
- Documents and a test tool only. Nothing on the norns changes.

## The 133rd change: the screen as GIFs, the device picture (2026-12-01)

- test/uisim/gifs.py (new, stdlib only) runs test/uisim/export_clips.lua and writes one
  GIF for each clip into doc/gifs/: 19 GIFs, the opening, TAKE, the six voices, TRACKS
  and its sends, TAPE, FILTER, EFFECT, DELAY, REVERB, MASTER, PADS, MOTION and SCENE.
  Each is 128 x 64 at 4x with nearest scaling, in the website's OLED colour, at 15 frames
  a second (delays of 7, 7 and 6 hundredths). A GIF holds the clip's loop only, so it
  repeats with no jump; the opening plays once and holds. Every GIF decodes back to the
  clip's frames exactly. The largest is EFFECT, 182 KB.
- test/uisim/export_clips.lua: the EFFECT clip shows all ten machines. K2 turns the slot
  OFF (the wire), then K3 steps the nine types. It is 160 frames (145). The clips after
  it (DELAY, REVERB, MOTION, SCENE) start from a slightly different state and changed
  too. Their wraps stay within their steps.
- README.md: doc/four-on-device.png is the norns shield XL in the black shieldXL snug
  case, rendered from the website's model with the VOICE page in GRAIN on its screen. The
  old picture showed the pocket-sized design on a Compute Module 4, which is not the
  device. A new section shows four of the GIFs and links doc/gifs/.
- doc/dev/ui-design.md: its mock-ups and their GIFs are marked as design history. The code's
  screen is in doc/ui/ and doc/gifs/.
- Documents and test tools only. Nothing on the norns changes.

## The 134th change: VOICE as machines (2026-12-01)

The user, next to EFFECT on the website: VOICE "looks old". VOICE now speaks EFFECT's
language (the 128th change): a stage with one machine for each voice, the knobs in numbers
under it, and the light through one table. Lua and test tools.

- The machines, each drawn from the take, the read head and the knobs (`M.VO.MAC` in
  lib/mpages.lua):
  - PLAY: a tape head at x 64. The take runs through it at the head's own speed, 4 s of it
    across the stage (the window, when it is shorter), between the tape's two edges and
    their sprocket marks. A cut across the tape is the splice, where the loop joins. What
    the head just played glows behind it, as long as the speed. Erosion bites flecks out of
    the tape, keyed on the take, so they travel with it; GEN and HEAL stay on track 1.
  - GRAIN: a nozzle on the read head. Grains fly out of it, land in their place in the first
    third of their life and fade: DENSITY how many, SIZE how long, JITTER how far along the
    window, SPREAD and PAN where in the stereo field. A reversed grain drifts back, and the
    level random dims some.
  - WARP: lenses below that play an even step apart (the window over WARP OVERLAPS) and pass
    the head, the one that sounds holding its piece of take. On a rail above, where each one
    reads: SPEED times the step apart, thrown by RANDOM. A dotted line joins each read to its
    play, so slow reads crowd, fast ones part, and at speed 0 every line meets in one point.
  - PV: 31 bars, the spectrum the head reads, a frame every 0.3 s of take melting into the
    next. HELD keeps the frame, restless. PITCH slides the bars, 8 to an octave, over a
    ghost of where they were.
  - CLOUD: soft blocks, three nested blocks with cut corners, dimmest first. Each swells and
    fades in its own place in the middle of the stage and drifts the way SPEED reads.
    DENSITY how many (3 to 10), SIZE how big and how long they live.
  - GRAIN on LIVE: the window as a ring. The flag writes round it, the ring is bright where
    it is fresh and dims as it ages, and as thick as the take is loud. The grains spray out
    of the ring POS behind the flag. FEED keeps the ring lit and runs a dotted line back into
    the flag. LOCKED: the flag hollow, the ring at one level.
  - OFF: the take's outline at RAIL, as before. An empty track still says `EMPTY - K2 REC`.
- THE VALUES: under the stage, the two knobs the encoders turn, by name and in their units
  (`SPEED +1.00X  PITCH +5ST`, `SIZE 100MS  DENSITY 20HZ`, `WIN 250MS  RANDOM 0%`,
  `POS 1.00S`). With K1 held, the K1 pair (JITTER and DETUNE, ERODE and WEAR, FEED and
  PITCH). A turned value is the kit's chip in place, so VOICE has no value pop (it stays over
  the picker). A value's string is made when the value moves (`M.VO.val`).
- THE THIN MAP: a HAIR line at y 55, the window on it at VAL between two ticks, the head a
  HAND tick. It took the old map's place.
- THE LIGHT: every machine draws through `M.FX.LUT`. A stopped or silent track lays its
  machine dim and still: each track has its own clock (`M.VO.FR`), which runs only while it
  is heard. A voice change crossfades the two machines, the dimmer first, as EFFECT's type
  change (`M.VO.CUR`, `OLD`, `AT`, each track its own). Every key, encoder, the picker and
  its rows, the header and the footer are as they were.
- The window's picture is made again when the window or the strip changes, and every fourth
  frame while it stands (a take that records paints its strip in place). It cost 40 us a
  frame, now 8.
- The cost (the fxlook bench's method on VOICE: NOOP, Lua 5.3, the least of three runs of
  600 frames, the best of two runs), the whole frame before and after: OFF 210 to 190 us,
  GRAIN 239 to 233, WARP 306 to 252, PV 208 to 217, PLAY 228 to 243, CLOUD 244 to 205,
  LIVE 262 to 256, PLAY with erosion 274 to 273. No garbage in a frame.
- test_screen: section 3's CLOUD checks follow the blocks (centred at SPREAD 0, wider at 1,
  PAN by the middle row). Section V reads the tape head, the values (a turned one a chip,
  no pop), K1's pair, the thin map, WARP's reads crowding at speed 0.25 and parting at 2,
  PV's spectrum sliding up at pitch 2, six different machines, LIVE's feed and its lock. A
  new section M: GRAIN, WARP, CLOUD and LIVE move while heard, every machine lies dim and
  still under STOP, a track keeps its own clock, and 200 frames of each voice allocate
  nothing. Section G's cost check takes the most of eight frames: FILTER's own count moves
  by 5 calls from frame to frame, and one frame's count made REVERB's 509 against FILTER's
  508 a matter of luck.
- test/uisim/render_pages.lua renders CLOUD (`grain_02_VOICE_CLOUD`); doc/ui gains
  `voice-cloud.png` and `voice-live.png`, and the VOICE pictures are rendered again.
- test/uisim/export_clips.lua: the voice clips set the machine's clock to the place in the
  loop, so each one loops on itself; CLOUD's clip is one life of its blocks (75 frames at
  SIZE 100MS); the captions describe the machines. The website's clips and doc/gifs follow.
  DELAY, REVERB and FILTER's clips start from a slightly different state and changed too;
  their wraps stay within their steps.
- doc/manual.md's VOICE section and README's caption describe the machines.
- Lua only. Not on the norns yet. Open: doc/four-on-device.png still shows the old VOICE
  page on the device's screen.

## The 135th change: VOICE's machines drawn again (2026-12-01)

The user looked at the 134th change's VOICE page and said it looks ugly: what is drawn must
be well put together, tasteful and expensive. Each machine is drawn again with fewer and
cleaner shapes, one bright thing on quiet greys, and motion that eases. The keys, the
values, the thin map, the crossfade on a voice change, the clocks and the dim, still
machine of a silent track are as they were.

- One language for all of them. The take is always a comb (a bar every second column, so
  the bars stand still and the sound flows through them). The read head is always a white
  hairline. A grain is always a 1 px dash whose ends are a step dimmer, and it eases into
  its place (`p * (2 - p)`).
- PLAY: the grey slab between two tape edges is gone. The take is a comb at one grey, the
  head a hairline from row 21 to 44 with a cap at each end, and what it just played a
  comet behind it that falls fast at first (a square law). Small marks on rows 22 and 44
  travel with the take. The splice is one line. Erosion bites the bars as before.
- GRAIN: the diamond is gone, the head is the hairline. The grains sit in eleven lanes two
  rows apart, so no two touch. A grain lives 6 frames at least (2 before, which
  flickered), and DENSITY draws 3 to 32 of them (3 to 40).
- WARP: the outlined lenses and the dotted lines are gone. The windows are filled bells (a
  raised cosine, made once for each width in `M.VO.HL`), drawn the far ones first, their
  light a smooth law of the distance to the head, so a bell brightens as it comes and
  dims as it leaves and nothing switches. The nearest holds its piece of take as a comb.
  The reads are ticks over a rail, the one that sounds a row taller, and one stem joins
  it to its bell.
- PV: the bars stand on a row of feet (every bar's place, also when it is silent), a bar
  is lighter the taller it stands, and each wears a white cap. HELD's restlessness steps
  every third frame, by one row.
- CLOUD: the two rounded boxes are gone. The stage is a matrix of dots, 25 by 5, five
  pixels apart, centred on the stage. Each puff is a soft hill of light (`M.VO.F`, filled
  in place), and a dot under it brightens and grows: a point, a cross, a square. Where
  puffs meet, their light adds up.
- LIVE: the ellipse of uneven ticks is gone. The loop is two straight runs (a point every
  second column, rows 26 and 40) and two round ends of radius 7, mirrored left and right.
  On the runs it stands outward as tall as the take is loud, so its inside edge is
  straight. The fresh part is a comet behind the flag (`M.VO.age`). The grains leave the
  diamond and fly into the loop's middle. FEED is a lane of dots inside the loop from the
  diamond to the flag, with a light running along it.
- The cost (a bench of 600 frames with the screen stubbed, Lua 5.3, the least of five
  runs, this change against the 134th in the same run): OFF 67 and 67 us, GRAIN 95 and
  96, WARP 103 and 107, PV 101 and 93, PLAY 95 and 97, CLOUD 92 and 74, LIVE 116 and 111.
  CLOUD pays 18 us for its field and stays under the others. No garbage in a frame
  (section M).
- test_screen: PLAY's three checks read the comb (62 bars, the columns between them
  empty), the hairline with its caps, and the comet's fall. New: CLOUD lights nothing off
  its matrix, the matrix is centred, LIVE's loop has two even runs and two ends that
  mirror each other. 458 assertions.
- doc/ui's VOICE pictures, doc/gifs' six voice GIFs and the website's six voice clips are
  rendered again; the manual, the captions and the website's words follow.
- Lua only. Not on the norns yet.

## The 136th change: LOAD's file browser stays on the screen (2026-12-01)

The user: "the sample browser only flashes". K3 on an empty TAKE opened norns's file
browser, and four's screen came back at once.

- norns's `fileselect.enter` sets `redraw` to nothing and then calls `norns.menu.init()`,
  which in play mode hands `redraw` back to the script (lua/core/menu.lua, `set_mode`).
  The browser draws only when it is touched, and four's frame clock redraws 15 times a
  second, so the next frame drew TAKE over it.
- `ctx.browsing` is set while the browser is open, and `redraw()` draws nothing then. The
  browser's callback (a pick, or K2 back) clears it.
- A file picked again (after a clear) loaded nothing: a file param that already holds
  the path ignores the set. The pick now bangs the param in that case.
- test_control: the browser stops four's drawing, no frame draws over it, a cancel
  gives the screen back.
- Lua only.

## The 137th change: AUTOSAMPLE shows itself and refuses a silent input (2026-12-02)

The user pressed `autosample` in PARAMS and saw nothing happen. On the norns the input
level (PARAMS > LEVELS > input) was at -inf dB, so a pass would have recorded silence, and
every message of the pass was in the title row of TAKE, under the menu.

- A press made in the norns menu leaves it for TAKE (`ctx.show_take`). A press from a
  MIDI button on another page stays there: THE SAY reads on every page.
- An input at -60 dB or lower refuses the pass: `AUTO: INPUT IS OFF`.
- Seen on the norns: the shield XL's TRS jack (`virtual`) is now MIDI port 1, the only
  MIDI device there.
- test_control: the refusal, the menu left for TAKE, a press outside the menu stays.
- Lua only.

## The 138th change: AUTOSAMPLE saves to disk and shows its pass, LOAD over a take (2026-12-03)

The user autosamples several instruments tomorrow. A pass lived in the track's memory
only, its files came with a PSET save or `export take (wav)`, and TAKE did not say which
of the two it was. LOAD opened only from an empty TAKE.

- **Saved by itself.** When the scan has moved the cuts onto the attacks, the pass is
  written to `dust/audio/four/<name>/`: one stereo wav for each note that sounded
  (`<name>_060_C4.wav`), the whole take (`<name>.wav`) and its notes and cuts as text
  (`<name>.four`). `as_name` (a text param) is the folder. Empty, the folders are
  AUTO-001 and up. A folder that exists is never written into: JUNO, then JUNO-002.
  `as_save` OFF keeps the pass in memory.
- **No engine command.** The files are cut by the wav layer (`Mwav.write_slice`) from the
  dump the scan already makes, in the scan's own background job, so no frame waits and
  `count: 211` stays. `scan_take` takes a fourth argument, called when there is no dump.
- **Bit depth** (`as_bits`: 16, 24, 32 float), for the save and for `export take (wav)`.
  The engine's `write_take` writes `int24`, so 24 is exact, 16 is that rounded with no
  dither, and 32 float holds the same 24 bits. A float file with more than 24 bits needs
  an engine change: `write_take` with a third argument for the sample format (`"float"`)
  and `ctx.TAKE_BYTES` following it. Not done: the engine stays as it is.
- **TAKE says where the take is.** At rest the title row reads `MEM ONLY` (bright) for an
  autosample's take that is in memory alone, and `DISK <name>` (dim) once its files are
  written. The says: `SAVING <name>`, `SAVED 25 NOTES`, `SAVED 23 NOTES, 2 SILENT`,
  `AUTO: SAVE FAILED`, `AUTO: NOT SAVED`, `AUTO: STILL SAVING`. The log names the folder.
- **The pass on TAKE.** A line along the foot of the say grows with the pass and with the
  save (`ctx.auto_prog`). A note that brought no level is counted while the pass runs:
  `AUTO 2/25 C#3 - NO SOUND`, then `- 2 SILENT`. The scan's count after the pass decides.
- **The params read as steps.** `start / stop`, `instrument name`, `save to disk`,
  `bit depth (save, export)`, `midi port`, `midi channel`, `sample every (semitones)`,
  `decay: quiet under`. No id changed. The group holds 14.
- **A saved pass loads back.** A file that lands in a track with a `.four` beside it
  brings its notes and cuts, turns `pad input` on, and TAKE reads `DISK <name>`.
- **LOAD over a take.** K1+E3 (SRC) one step past MIX reads FILE (`ctx.src_file`, the
  chip, the value pop, the say `FILE - LET GO OF K1 TO LOAD`), and K1's release opens the
  browser. A step back leaves it. The load goes through the file param as before, so
  `buffer_replaced()` and the UNDO mark run, and K3 held brings the take back.
- **The browser opens in dust/audio/four** when that folder exists, one step under its
  root, so K2 goes up to dust/audio. norns's `fileselect` has no argument for this: its
  `folders`, `depth` and `getlist` are set under pcall (read in norns's source on
  GitHub), and it lists sound files only (`"audio"`).
- test_control: the hint and the line during a pass, the files at 16, 24 and 32 bits with
  their sizes and samples, the names, save off, a save that fails, the load back with its
  notes, the source wheel's FILE and the browser.
- Lua only. Not run with gear, and the save has not run on the norns.
- The review: FILE's release comes after the K1+K3 erase's abort, so an erase held with it is still called off, and FILE while a take records says `NOT WHILE REC` instead of nothing.
- A 16 bit save from the 24 bit dump drops each sample's low byte in one `gsub` instead of decoding it in Lua: 10 s of audio take 0.10 s on the Mac (0.19 s at 32 float, 0.01 s at 24). test_wav proves `write_slice` at all three depths, the empty range and an unknown depth.

## The 139th change: AUTOSAMPLE hears a quiet instrument, LOAD opens with norns's own call (2026-12-03)

The two risks the review of the 138th change left.

- **What counts as sound is measured.** The scan kept a file only for a note over a
  fixed -48 dB, so a quiet instrument could lose its notes. Now the pass reads the
  input's noise in its 0.2 s lead (`rec_amp`, before the first note), and a note counts
  when it rises 12 dB over it, never under -66 dB and never over -30 dB
  (`M.heard_level`). The live hint (`NO SOUND`, `N SILENT`) and the scan (`onset_bounds`'s
  threshold) use the same level.
- **LOAD opens with `fs.pushd`**, norns's own call for a start folder (its file params
  use it since 2020), not the browser's inner fields. It opens in the folder of the
  track's last file when that is under dust/audio and still there, else in
  dust/audio/four, else at dust/audio (`ctx.browse_dir`). The 138th change's text said K2
  goes up: in norns's browser K2 cancels, and `../` (K3) goes up. The manual says so now.
- test/uisim/norns_fileselect.lua is norns's fileselect copied unchanged (commit
  44dc502), and test_control opens LOAD on it: the start folder, `../` at the top, no
  `.four` in the list, the fallbacks, K2's cancel. test_control: the heard level's law,
  a -62 dB note over a clean input is heard, a note of noise alone is silent, the scan
  gets the same level.
- Lua only.

## The 140th change: a PSET keeps the clock locks (2026-12-30)

A loaded PSET brought back each track's window and the tempo, but not `ctx.lock`. Only
the focused track came back locked (through `win_beats`), so the other tracks got no
`head_sync` and no new length on a tempo move, and they drifted against track 1.

- `ctx.locks_pset_write/read/delete`, a new part of `PSET_PARTS` ("clock locks"). The
  locks save as `locks-NN.lua` beside the pset: the beats and the tempo of each locked
  track. On load, every lock is dropped first. A saved lock comes back when its window
  still fits its beats at the saved tempo (then `sync_locks` gives it the clock's tempo on
  the next frame), or else through `ctx.lock_track` at the clock's tempo. A window that
  fits neither loads unlocked.
- A pset with no `locks-NN.lua` (saved before this change) loads unlocked, as before.
- test_control: a load brings back the lock of track 2, drops a lock the file did not
  have, refuses a window that no longer fits, and a load at another tempo keeps the saved
  tempo and the next frame gives the window its beats at the clock's tempo.
- Lua only.
