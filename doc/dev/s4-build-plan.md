# four against the S-4: the build plan (2026-11-29)

> Status: a plan, nothing here is built. It covers every open item of doc/dev/s4-plan.md
> section 3 except item 9. It was written against commit 861cda9 (branch `live`, the
> ninetieth change, `count: 199`). Line numbers are those of that commit. Choices that the
> user can overrule are marked CHOICE and listed again in section 10.

## 0. Rules for the coder

- Read .claude/CLAUDE.md first. Its lessons bind every item here.
- No ssh, no network, no norns. Everything in sections 1 to 8 is proved offline. Section 9
  is the user's list.
- One commit for each change, 91 to 97, in the order of section 1. Each commit holds its
  changelog entry (end of doc/dev/changelog.md), its row in CLAUDE.md's table ("On the
  device: no", "Heard: no"), doc/manual.md, and the generated files (`lua test/controls.lua`,
  `lua test/amalgamate.lua`). Another session can share the checkout: stage only your own
  hunks and build `dist/` in a clean export.
- After each commit: `LUA53=~/lua53/lua-5.3.6/src/lua lua test/check.lua` passes. After
  96 and 97 also `FOUR_PLUGIN_DIR=<folder> test/dsp/check_dsp.sh <folder outside the repo>`
  with a plugin from `ugen/build_mac.sh`, and the plugin's proof (`ugen/test_core.cpp`).
- four.lua and lib/mpages.lua are at Lua's limit of 200 locals in the main chunk. Every
  new value is a field of `ctx` (four.lua), of `M` (a module) or of a table that exists.
  This plan names the field each time. Add no `local` at chunk level in those two files.
- A function defined above a local's declaration reads that name as a global. In four.lua
  `tsel` is declared at 649, `FOCUS` at 1885, `LV` at 2157, `fit_new_track` at 783. Put
  each new function below what it reads, or reach it through `ctx`.
- Every new param is classified (scene list, motion list, SHORT word where an encoder or a
  lane shows it, group count). test_control fails until it is.

## 1. Build order and the count

| Change | Item | Kind | Count after |
|---|---|---|---|
| 91st | 1. the mix from any page | Lua | 199 |
| 92nd | 6. every throw is a param | Lua | 199 |
| 93rd | 5. FOLLOW from any track | Lua | 199 |
| 94th | 7. scenes that chain | Lua | 199 |
| 95th | 8. copy a track | Lua | 199 |
| 96th | 3. three grain randoms | engine, plugin, Lua | 211 |
| 97th | 4. LIVE, second version | engine, Lua | 211 |

Why this order: the five Lua changes are proved whole offline and need no RESTART. The two
engine changes then share one plugin build and one RESTART with the eighty-ninth and
ninetieth changes, which are not on the norns yet. CHOICE 1.

The count moves once, in the 96th change: three new keys in `playParams` are 3 commands
for track 1 and 9 for tracks 2 to 4. 199 + 12 = 211. The 97th adds none.

## 2. The 91st change: the mix from any page (Lua)

doc/dev/mix-plan.md, step 4. The plan's condition (row 22.7 with the faders first) is set
aside by the user's request to plan it.

**The gesture.** K1 held and E1 turned picks the track, as today. On every page but
TRACKS that turn now opens THE MIX POP. While K1 stays down and the pop shows, E3 is the
focused track's level (0.5 dB steps, `ctx.level_step`) and E2 rests. K1 up closes it. A
page's own K1+E2 and K1+E3 are untouched until E1 turns under K1. CHOICE 2.

**Params.** None. **Count** 199.

**four.lua.**
- `enc` (4191): in the branch `n == 1 and ctx.alt`, after the `track_sel` delta, set
  `ctx.mix_pop = PAGES[ctx.page] ~= "TRACKS"`. If the pop is up, do not arm
  `ctx.page_flash`.
- `key` (4279), `n == 1`: on `z == 0` set `ctx.mix_pop = false`.
- `enc_param` (1155), first lines: with `ctx.mix_pop` set, return `"@trk_level"` for E3
  and nil for E2. The `@trk_level` branch of `enc` then does the rest, and the footer and the
  big value already know that id.
- `frame_tick` (4073): `local meters = PAGES[ctx.page] == "TRACKS" or ctx.mix_pop == true`.
- `ctx.menu_keys` (1220): the norns menu also clears `ctx.mix_pop` (a K1 release can be
  taken by the menu, as SOLO's is).

**lib/mpages.lua.** `M.draw_mix_pop()` (a field of M), called in `M.redraw` after
`draw_footer`, in place of `draw_page_flash` while `C.mix_pop`.
- A black box x 12 to 115, y 10 to 54, framed at level 12. The header and the footer's
  key words stay.
- Four rows, 10 px apart, the first at y 14.
- The track number is at x 18, at level 15 for a track that sounds (`track_sounds`) and 5
  for one that does not. The focus has `>` at x 14.
- The bar is at x 30 and 48 px wide. That is twice `TR_LW`, so 0 dB is at pixel 44, with
  two dots as on TRACKS.
- The knob's travel is drawn at level 3, the meter over it at 12 (`C.amp_t`), and the knob
  is a tick. The meter needs `C.has_meter` and an audible mix.
- A muted track says MUTE in place of its bar.
- The focused row has its dB value right-aligned at x 112 (`-6.0`, `-inf` below the floor).
- Reuse `M.level_bar`. No allocation per frame: the dB strings are built once in a table
  of M, keyed by the half-dB step.

**Tests.**
- test_control, a new section: on VOICE, K1 down, E1 +1: `track_sel` 2 and `ctx.mix_pop`.
  E3 +1 moves `t2_level` by one 0.5 dB step and leaves `pitch` and `scan`. E2 moves
  nothing. K1 up: the pop is gone, and K1+E3 is VOICE's own again. On TRACKS the pop never
  opens. A K1 tap after the pop is not half a double tap (`k1_used`).
- test_screen, a new section, with the pop up: the pixels of the four bars and the frame
  are there. A level move also moves the focused tick. The K2 and K3 words are still drawn.
- test/uisim/render_pages.lua: one shot `mixpop` in the base variant. Look at it.
- The five render variants of every other shot are byte for byte as before.

**Risks.** A release belongs to the press: only the K1 release and the menu close the pop.
When the pop closes, the meter polls must stop again (the engine pauses its meter synth
a second later). 200 locals.

## 3. The 92nd change: every throw is a param (Lua)

**Params.** A new group `grp_throws`, "throws", 12, after `grp_repeat`. All
`add_binary(id, name, "momentary", 0)`.

| id | name | the throw |
|---|---|---|
| `throw_open_1` to `throw_open_4` | `open t1` to `open t4` | FILTER K2 on that track |
| `throw_inf` | `delay inf` | DELAY K2 |
| `throw_kill` | `delay kill` | DELAY K3 |
| `throw_wash` | `reverb wash` | REVERB K2 |
| `throw_bloom` | `reverb bloom` | REVERB K3 |
| `throw_eng` | `mix engine` | MIX K2 |
| `throw_tape` | `mix tape` | MIX K3 |
| `throw_heal` | `heal` | VOICE K2 in PLAY, track 1 |
| `throw_dry` | `dry` | K1+K3 tap |

All 12 go in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`. No SHORT word (no encoder). Each is
kept out of a PSET: a latched throw saved as 1 fires at a load. Read in
lua/core/paramset.lua how norns marks a param unsaved (`params:set_save`, or the param's
`save` field). Do that, and give the offscreen norns the same call. CHOICE 3 (all throws, not only five).

**The law.** For each throw, the param is 1 exactly while its snapshot exists
(`throw_mem[key] ~= nil`).

**four.lua.**
- `throw(label, ids, apply, key, pid)` (549). The old `pon` body becomes `engage`, the old
  `poff` body `release`. New `pon = function() params:set(pid, 1) end`, `poff = function()
  params:set(pid, 0) end`. `lit` stays. The def is stored in `ctx.THROWS[pid]` and
  `ctx.THROW_KEY[key] = pid` (two tables made beside `throw_mem`, as fields of ctx).
- Each `throw(...)` call gets its pid: KEYS.FILTER (track 1, key "OPEN"), `T_KEYS[n].FILTER`
  (key "OPEN" .. n), DELAY, REVERB, MIX, `VOICE_HEAL`.
- `throw_restore(label)` (528) and `ctx.throws_forget` (524): for each key they drop, also
  `params:set(ctx.THROW_KEY[key], 0, true)` (silent). So the law holds after a recall, DRY
  or another throw on the same knob takes a throw's "back" away.
- `init_params`: each param's action looks up `ctx.THROWS[id]`. A 1 calls its `engage`,
  a 0 its `release`. A stray 0 does nothing (with no snapshot `throw_restore` returns).
- DRY: `throw_dry`'s action: 1 and DRY not lit calls `ctx.fx_dry()`, 0 and DRY lit calls
  it again. `ctx.THROW_KEY.DRY = "throw_dry"`. The K1+K3 tap in `key` (the `dryerase`
  release) and lib/mgrid.lua line 378 no longer call `ctx.fx_dry()`: they set the param to
  the other value. `fx_dry` calls `throws_forget` before it stores its own snapshot, so
  `throw_dry` is not zeroed by its own engage.
- A throw from a page that does not show its key says so. If the def's page is not the
  page shown, `engage` sets `ctx.pop_text = label` for 0.7 s, and `release` sets
  `label .. " OFF"`.

**Screen.** No page changes. The pill of a key is lit from the same `lit` as before, so a
MIDI button lights it.

**Tests** (test_control, a new section).
- From TAKE: `throw_wash` 1 sets `rev_decay` 30, 0 puts the old value back. The same for
  each of the 12, with the values their keys give today.
- REVERB K2 tapped: `throw_wash` reads 1. Tapped again: 0, and `rev_decay` is back.
- `throw_eng` 1 then `throw_tape` 1: `throw_eng` reads 0, `mix` is 1, and `throw_tape` 0
  brings `mix` home (the shared-knob rule).
- A scene recall while `throw_wash` is 1: the param reads 0, and a later 0 moves nothing.
- `throw_dry` 1 and 0 is a round trip of every id in `DRY_IDS`. The grid's DRY pad too.
- `throw_open_3` with the focus on track 1 opens track 3's filter and nothing else.
- A PSET written with `throw_inf` at 1 loads with the throw off.
- The classification checks and the group count pass. doc/controls.md regenerated.

**Risks.** The sibling path: the key, the grid pad and the param must all go one way
(through the param). A set of an unchanged value runs no action in norns. So nothing writes
a throw param except through the law above. `key_state` still routes the release to
the def of the press.

## 4. The 93rd change: FOLLOW from any track (Lua)

**Params**, per modulator i = 1 to 4, in `grp_lfo` (count `6 * N` becomes `9 * N`):

| id | name | kind | range | default |
|---|---|---|---|---|
| `lfo<i>_src` | `LFO i follows` | option | IN, T1, T2, T3, T4 | IN |
| `lfo<i>_rise` | `LFO i rise` | control, exp | 0.01 to 2 s | 0.07 |
| `lfo<i>_fall` | `LFO i fall` | control, exp | 0.1 to 5 s | 0.4 |

The defaults are the old fixed law, so an old PSET sounds the same. The old steps of 0.6
and 0.15 a frame, at 15 frames a second, are 0.073 s and 0.41 s. All 12 go in `SCENE_EXCLUDE` and
`MOTION_EXCLUDE`, beside the other `lfo` ids. They live in PARAMS: MOTION's modulator row
has no free encoder. CHOICE 4.

**lib/mlfo.lua.**
- `PID` gets the words `src`, `rise`, `fall`. Each `M.mods[i]` gets `env = 0`.
- `M.tick(amp)`: `M.env` keeps its old law (lib/mout.lua and lib/mosc.lua read it). A
  modulator whose shape is ENV gets its own envelope, in four steps:
  - `x` is `amp` for the source IN, and `C.amp_t[src - 1]` for a track.
  - `a = sqrt(clamp(x, 0, 1))`.
  - `k = 1 - exp(-dt / tau)`, with `dt = C.frame_dt or 1 / FPS`. tau is the rise for
    `a > m.env`, and the fall for the rest.
  - `m.env = m.env + (a - m.env) * k`. The wave `w` of an ENV modulator is `m.env`.
- `M.follows()` is true for a modulator with shape ENV, a depth other than 0, a target and
  a `src` above IN. No allocation.
- `M.SRC = { "IN", "T1", "T2", "T3", "T4" }`.

**four.lua.** `frame_tick`: `meters = ... or Mlfo.follows()`. No engine change:
`\four_meter` runs while a poll reads it.

**lib/mpages.lua.** `lfo_row` (2178): line 2221 reads `L.mods[k].env` in place of `L.env`.
An ENV row with a track as its source draws the source word (`L.SRC`) at the wave's
start, at the row's level. The wave starts after it. Measure with `text_w`.

**Tests** (test_control, a new section. Silence orbit and motion first.)
- Modulator 1: ENV, source T1, target `grain_level` on track 2, depth -0.5. Push
  `amp_t1` = 0.25 through the poll for 30 frames: the last `engine.t2_level` value is the
  knob less 0.5 x sqrt(0.25) in the knob's unmapped space, within 2%.
- Rise 0.07 s: 63% of the way after 1 frame (within 5 points). Fall 0.4 s: 63% of the way
  down after 6 frames (within 8 points). Rise 2 s: under 10% after 2 frames.
- Source IN with the defaults gives the old numbers to 1%.
- While a modulator follows a track, the meter polls run on VOICE. At depth 0 they stop.
- A second modulator following IN is not moved by `amp_t1`.

**Limits to write in the manual.** A modulator moves 15 times a second, so a duck is soft
and about 70 ms late. The meter falls 25 dB a second, so a fall under about 0.4 s is the
meter's, not the knob's. The meter is read after the track's level and mute: a muted track
moves nothing. The meters cost 0.27 points while a modulator follows a track.

## 5. The 94th change: scenes that chain (Lua)

**Params**, in `grp_scene` (13 becomes 17), added before `chaos_throw`:

| id | name | kind | range | default |
|---|---|---|---|---|
| `scene_rule` | `scene rule` | option | STAY, NEXT, RANDOM, SAME | STAY |
| `scene_chance` | `scene chance` | number | 0 to 100 % | 100 |
| `scene_hold` | `scene bars` | number | 1 to 64 | 4 |
| `scene_pc` | `program change` | binary, toggle | 0 or 1 | 0 |

All four go in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`. The rule is one for the bank, not
one for each slot: a rule in each slot changes the scene file. CHOICE 5. `scene_pc` starts
off: an Octatrack on the MIDI input sends a Program Change at every pattern change.
CHOICE 6.

**The law** (lib/mscenes.lua). A scene lands, and the rule is not STAY. Then one clock
coroutine counts `scene_hold` bar lines (`clock.sync(4)` in a loop) and draws once
(`math.random() * 100 < scene_chance`). On a no it counts again. On a yes it picks a slot:
- NEXT: the next filled slot (the search of `M.next`).
- RANDOM: a filled slot other than the one that plays. With one filled slot, that one.
- SAME: the slot that plays. The knobs a hand moved go back.

It sets `scene_slot`, marks the way back (`M.auto_safe`) and lands at once. The recall
quantize is left out: it is on the bar already. In GLIDE it calls `M.recall`, so the glide
starts on the bar.

- New local functions `chain_cancel()` and `chain_arm(slot)`, and `M.chain = { slot, left }`
  for the page (bars left). `chain_arm` cancels the old coroutine first: one coroutine,
  always cancelled (the norns clock race).
- `chain_arm(slot)` is called where a scene lands: the NOW path and the queued path of
  `M.recall` (642), and the landing in `glide_tick` (1132).
- `chain_cancel()` is called by `M.safe_restore` (a rescue stops the chain), `M.clear` of
  the playing slot, `M.orbit_set(true)` (the orbit and the chain do not walk together),
  `M.pset_read`, `M.cleanup`, and the action of `scene_rule` at STAY. Setting the rule
  from STAY while a scene plays arms it.
- At STAY nothing draws `math.random`, so the orbit's sequence and the seeded renders do
  not move.

**Program Change** (lib/minput.lua, `midi_event`, before the note branch). It needs
`scene_pc` at 1 and a channel that passes `midi_channel` (0 is every channel). A
`program_change` with `val` 0 to 7 then does `params:set("scene_slot", val + 1)` and
pulses `scene_recall` (`C.pulse`). So it lands by the recall quantize, and an empty slot
says `SLOT n EMPTY`. A higher number does nothing and prints one line.

**Screen** (`body_SCENE`, the status row, line 19 of the body). With a rule other than
STAY, the right end reads the rule and the bars left: `NEXT 3`, `RND 3` or `SAME 3`, at
level 9. That takes the place of the recall quantize word. At STAY the row is as today. Strings prebuilt in a
table of M. Measure: the widest (`SAME 64`) must clear the centre cue.

**Tests** (test_control, a new section, with `clock.run`, `clock.sync` and `clock.cancel`
stubbed as section 31 does, and `math.random` stubbed).
- NEXT, hold 2, chance 100, slots 1, 3, 5 filled, recall 1: one job. Finished: slot 3
  landed, `scene_slot` is 3, one new job. Twice more: 5, then 1.
- Chance 0: the job ends, nothing lands, a new job waits.
- With two slots filled, RANDOM never picks the playing one. SAME puts a moved `cutoff`
  back.
- A hand recall mid-wait cancels the old job and arms a new one (count the cancels).
- `scene_safe_restore`, the orbit, a PSET load and `cleanup` leave no job.
- A Program Change 2 on the stand-in MIDI port recalls slot 3 with `scene_pc` 1, and
  nothing with 0. Program 9 does nothing.
- A recall that swaps voices under the chain: the same calls reach the engine as a hand
  recall (compare the stub's log).
- test_screen: the status row reads `NEXT 2` and does not touch the centre text.

**Risks.** The clock race (`clock.lua:62`): never cancel under a running sync without the
replace rule above. A landing path that forgets `chain_arm` is a sibling-path bug: the
test recalls through NOW, BAR and GLIDE.

## 6. The 95th change: copy a track (Lua)

**Params**, in `grp_tracks` (6 becomes 8):

| id | name | kind |
|---|---|---|
| `copy_from` | `copy from` | option T1 to T4, default T1 |
| `copy_track` | `copy to focus` | binary, momentary |

Both in `SCENE_EXCLUDE` and `MOTION_EXCLUDE`.

**What is copied.** Every id of the source track that the scene lists hold goes onto the
same knob of the focused track. The order is the lists' order, so the voice changes last.
Five things are left out:
- the window (`pos_start`, `pos_end`): it belongs to the take
- the hold (`pv_freeze`): it is LIVE's lock
- the mute, the file, and the sends between tracks

The level, the pan, the voice, the grain knobs, the filter, the colour, both effect slots
and the two FX sends go.
CHOICE 7.

**UNDO.** Before it writes, the copy marks the way back (`Mscenes.auto_safe()`). The `<`
cell on SCENE, or `scene_safe_restore`, brings every knob back. CHOICE 8.

**lib/mscenes.lua.** `M.copy_track(a, b)`:
- Built once at init: `M.TRACK_KNOBS`, from the entries of `SCENE_RECALL_IDS` that match
  `^t2_(.+)$`, in order, less `pos_start`, `pos_end` and `pv_freeze` (the mute, the file and the track sends are not `t2_` ids of the lists). Track 1's id for a rest is the rest
  itself, and `grain_level` for `level`. Track n's is `"t" .. n .. "_" .. rest`.
- `a == b` returns false. Else build a table `{ [dst id] = params:get(src id) }` (one
  reused table), call `M.auto_safe()`, `apply(tbl, SCENE_RECALL_IDS)`, and return the
  number moved. `apply` calls `M.invalidate`, which forgets the throws, as a recall does.

**four.lua.**
- `ctx.copy_go()` (below `LV`, so it sees `fit_new_track` and `tsel`): source
  `copy_from`, destination the focus. Same track: `take_say("COPY - SAME TRACK")`. If the
  destination was OFF and the source is not, `fit_new_track(dst)` first, as T_ON does.
  Then `Mscenes.copy_track`, and `take_say("T2 > T3 COPIED - < UNDOES")` (measure it:
  124 px at most). `copy_track`'s action calls it.
- The gesture on TRACKS: K1+K3 held to the arc. `KEYS.TRACKS.erase` is a function: the
  first arc sets `copy_from` to the focus and `ctx.copy_armed = true`, and says
  `COPY T2 - PICK, K1+K3`. The second arc pulses `copy_track` and clears the flag. Leaving
  TRACKS clears the flag. `KEYS.TRACKS.erase_label = "COPY"`, and `ctx.page_erase_label()`
  returns it.
- lib/mpages.lua `arc_start` (606): the word is `C.page_erase_label() or "ERASE"`.
  `body_TRACKS`: while `C.copy_armed`, a `C` at x 14 on the source row.

**Tests** (test_control, a new section).
- Track 1 in GRAIN with a cutoff, an effect and a send to the reverb, copied to track 3:
  every id of `TRACK_KNOBS` matches. What is left out did not move (`t3_pos_start`,
  `t3_pos_end`, `t3_pv_freeze`, `mute_3`, `send_3_1`). `t3_mode` was the last call to the
  engine.
- `scene_safe_restore` puts all of track 3 back.
- A copy onto the same track moves nothing and says so.
- A latched OPEN on track 3 is forgotten by the copy (`throw_open_3` reads 0).
- LIVE copied onto a track that holds a take leaves that take locked (`pv_freeze` 1).
- The two arcs on TRACKS do the same as the params. The arc's word is COPY on TRACKS and
  ERASE on TAKE. Nothing is erased on TRACKS.
- test_control's count of track ids: every `t2_` id in the scene lists is copied or is one
  of those three (so a param added later cannot be missed).

**Risks.** The eraser's gesture now has a second meaning on one page: the word on the arc
must say COPY from the first frame past the tap. The K1 release still aborts the arc.

## 7. The 96th change: three grain randoms (engine, plugin, Lua)

GRAIN and LIVE both get them. The pad voices do not.

**Params.** All three are engine controls. Tracks 2 to 4 get `t<n>_` twins with the same specs.

| id | name | kind | range | default | SHORT |
|---|---|---|---|---|---|
| `grain_rev` | `grain reverse` | `add_eng_control`, unit | 0 to 1 | 0 | `REV`, `T2 REV` |
| `grain_scale` | `pitch scale` | `add_eng_option` | FREE, OCT, 5TH, MIN, MAJ | FREE | `SCALE`, `T2 SCL` |
| `grain_amp` | `grain level rand` | `add_eng_control`, unit | 0 to 1 | 0 | `GAMP`, `T2 GAMP` |

- Groups: `grp_grain` 9 becomes 12, each `grp_t<n>` 35 becomes 38.
- Scenes: `grain_rev`, `grain_amp`, `t2_grain_rev`, `t2_grain_amp` in `TIMBRE_IDS`.
  `grain_scale`, `t2_grain_scale` in `SWITCH_IDS` beside `grain_shape`. Tracks 3 and 4
  follow by `more_tracks`.
- Motion: APPEND at the end of the `do` block of lib/mmotion.lua, after `dly_rev`: for
  n = 1 to 4, `grain_rev` then `grain_amp` with the track's prefix. Do not add `t2_` ids to
  the base table: the block copies them, and every later index then moves. `grain_scale`
  and its three twins go in `MOTION_EXCLUDE`, beside `grain_shape`.
- Modulators: append `grain_rev`, `grain_amp` to `TARGETS` in lib/mlfo.lua.
- No encoder: PARAMS, MIDI, a modulator, a scene, a motion lane. CHOICE 9.

**The laws**, in `\four_grain` (1269) and `\four_live` (1372). The new args are
`grain_rev = 0`, `grain_scale = 0`, `grain_amp = 0` and `scale_buf = 0`.
- `free` is the detune that exists: `TRand.ar(grain_pitch_spread.neg, grain_pitch_spread, trig)`.
- SCALE. A buffer `grainScale` of 45 frames, five rows of nine, filled with
  `loadCollection` beside the grain envelopes, BEFORE the `s.sync` (the rule). Row 0
  (FREE) is zeros. The rows are semitones for the steps -4 to 4:
  OCT `-24 -24 -12 -12 0 12 12 24 24`, 5TH `-24 -17 -12 -5 0 7 12 19 24`,
  MIN `-17 -12 -9 -5 0 3 7 12 15`, MAJ `-17 -12 -8 -5 0 4 7 12 16`.
  `st = BufRd.ar(1, scale_buf, MulAdd(grain_scale, 9, 4) + (free * (1/3)).round, 0, 1)`
  and `semis = (free * (grain_scale < 0.5)) + st`. So the spread knob is the reach: 12 is
  four steps each way. `pch = pitch * semis.midiratio`. About 8 UGens.
- REVERSE. `dirn = TRand.ar(0, 1, trig) < grain_rev` (1 is backwards). The rate handed to
  the granulator is `pch * (1 - (2 * dirn))`, and its start is the grain's low end plus
  `readLen * dirn`. `readLen` and every window rule keep using the unsigned `pch`: a
  reversed grain reads the same stretch from its other end. About 7 UGens.
- LIVE's seam rule with a reversed grain. `behind` is the low end's distance behind the
  write head, as now. The two bounds become:

  ```
  fwdMin = (pch - wrun).max(0) * durF
  fwdMax = (wrun - pch).max(0) * durF
  bmin = marg + fwdMin + (dirn * (readLen - fwdMin))
  bmax = span - marg - (fwdMax + (dirn * ((wrun * durF) - fwdMax)))
  ```

  A grain that the window-end rule moved plays forwards: keep `over = rpos > edge` in a
  variable and use `dirn * (1 - over)` for the rate and the start. About 9 more UGens.
- LEVEL. With the plugin: `amp = (1 + TRand.ar(grain_amp.neg, grain_amp, trig)).sqrt`,
  handed to FourGrain as its eleventh input. The mean power is 1 at every setting, so the
  level law needs no new term. Build these UGens only in the plugin branch. Without the
  plugin `grain_amp` does nothing. 4 UGens.

**The engine** (lib/Engine_Four.sc).
- `playParams` (992): add `\grain_rev -> 0.0, \grain_scale -> 0, \grain_amp -> 0.0`. The
  `extra` tracks copy them. That is the whole of the 12 commands.
- `setMode` and `setModeN` (514 to 552): add `\scale_buf, grainScale` to the drone args.
  Free the buffer in `free`.
- Not in `glideKeys`: all three are read at a grain's trigger.
- No argument name starts with `t_`, `a_` or `i_` (test_control rejects them).

**The plugin.**
- lib/FourStretch.sc: `FourGrain.ar(..., envbuf = -1, maxGrains = 64, amp = 1)`, appended
  to `multiNew`. The engine's two calls pass it positionally after the cap.
- ugen/four_core.h, `Grains::process`: a last parameter `const float* amp = nullptr`. At a
  trigger, `a = amp ? clamp(amp[i], 0, 2) : 1` multiplies the four gains. The other
  callers (test/dsp/review/core_probe.cpp, core_probe2.cpp) compile unchanged.
- ugen/FourStretch.cpp, `FourGrain_next`: if `unit->mNumInputs > 10`, read input 10, with
  `headOf` for an input that is not full rate. If not, hand `process` a null. A new binary
  under an old class file must not read past its inputs.
- An old binary under the new class ignores the input: no crash, no random level. Put the
  word `FourGrainAmp` in the no-memory message, so `Engine_Four.plugHas("FourGrainAmp")`
  can tell. If it is false, the engine logs
  `four: grain level rand needs a newer FourStretch`.
- ugen/test_core.cpp, a new GRAINS section, four checks. A null `amp` and an `amp` of all
  1 give the same output bit for bit. 0.5 gives exactly half. 0 gives silence. A value
  changes only the grain whose trigger read it.
- The repo's `ignore/plugins/armv7l/FourStretch.so` stays the old one until the user
  builds on the norns (section 9).

**The count: 211.** Change it together in:
- test/test_control.lua (1613). Add a check that the three new ids and their nine twins
  are commands.
- test/dsp/check_dsp.py (101 to 106), test/device/gate.py (`COUNT`), test/device/session.py.
- CLAUDE.md: the fingerprint paragraph ("199 and three grain randoms for each track"), the
  ritual's step 3 and the workflow's comment.
- doc/dev/device-gate.md and doc/manual.md, where they name the count.

If `engine.grain_rev` is nil at init, the script prints
`four: the engine is older than the 96th change`.

**UGen counts that check_dsp holds.** These are estimates. Write the measured counts as
the new limits. A measured count above its estimate is a fault to explain.

| Def | Now, plugin / stock | After, plugin / stock |
|---|---|---|
| `four_grain` | 104 / 107 | 123 / 122 |
| `four_live` | 124 / 127 | 152 / 151 |

**Tests offline.** A new probe, test/dsp/review/probe13.scd with an_probe13.py, joined to
`JOBS` in check_dsp.py. It prints `COMMANDS` and the two `UGENS` lines. Rows:

| Row | Needs |
|---|---|
| GRAIN over a rising sweep, `grain_rev` 0: the slope of the pitch inside grains | above 0 |
| the same at `grain_rev` 1 | below 0 |
| GRAIN over a 437.3 Hz tone, OCT, spread 12: energy outside 6% bands at x0.25, 0.5, 1, 2, 4 | under -30 dB of the whole |
| the same: bands that hold more than -20 dB | at least 2 |
| GRAIN level, `grain_rev` 1 against 0 | within 1 dB |
| GRAIN level, `grain_amp` 1 against 0 (plugin) | within 1 dB |
| the same without the plugin | within 0.2 dB (it does nothing) |
| LIVE, `grain_rev` 1, probe11's tone and ring, pitch 1: above 2.5 kHz at the head | under -50 dB |
| the same at pitch 2 | under -30 dB |
| LIVE, `grain_rev` 1, a ring of 0.5 s at density 113.7 (probe12's sweep method) | under -30 dB |
| the UGens of the two defs | the table above |

The rows of probes 9, 11 and 12 must still pass with the three knobs at 0. test_control:
- the params reach the engine (`engine.grain_scale` gets the index less 1)
- the twins exist, and the classification and the groups hold
- a copy (the 95th change) carries all three

The test/uisim renders are byte for byte as before.

**Risks.**
- Cost. About 20 to 28 UGens more in a grain drone, most at audio rate. The estimate is
  0.2 to 0.5 points a track. If `measure.py budget` on the norns reads more than 0.5 for a
  GRAIN track, a later change moves the three randoms into FourGrain. Its new inputs are
  then the chance, the row and the depth.
- A control value in an audio operator is ramped over the block. `grain_scale` in the
  index ramps for one block at a change: a grain born in that block can read a row between
  two. `.round` the index.
- The first block: `TRand.ar` on the first trigger (`Impulse.ar(0)`) must give a legal
  step. Render probe13 on the norns's scsynth (section 9) before the RESTART.
- `grainScale` is one more buffer: probe scores need `numBuffers` room and must load it.

## 8. The 97th change: LIVE, second version (engine, Lua)

STRETCH exists (`scan` between 0 and 1). This change adds the feedback and the delay in
beats. **Count** 211, no new command.

**Feedback.** `clouds_fb` ("grain feedback", 0 to 1) is LIVE's feedback. The track's own
grains go back into its ring.
- `\four_live_w` (2297): new args `fb_bus = 0, clouds_fb = 0, clouds_fb_t = 0.02`.
  `fb = th.(LeakDC.ar(InFeedback.ar(fb_bus, 2), 0.9995)) * gl.(clouds_fb, clouds_fb_t)`.
  The two writes become `((in + fb) * env) + (old * (1 - env))`. `fb_bus` is the drone's
  own bus (`playBus` for track 1, `tr[\bus]` for the others): the writer sits at the head
  of the group, so it reads the block before. The soft clip bounds what goes back to 1,
  and the 3.8 Hz blocker is the one the take's input has. CHOICE 10 (the grains before the
  filter, not the track after its lane).
- `updateLive` (490): pass `\fb_bus` and `\clouds_fb, p[\clouds_fb] ? 0`.
- `liveWindow` (511) becomes `liveSet { arg i, name, v, t }` and uses `gset`. Both command
  handlers call it for `clouds_fb` as well as the window edges: the `allKeys` loop (2658)
  and the `extra` loop (2742). The two are sibling paths: change both.
- A locked ring has no writer, so no feedback. Track 1's bus also carries the pad voices:
  they go into an open ring too. Say both in the manual.
- UGens of `four_live_w`: 43 now, 53 at most after.

**The delay in beats** (Lua only).
- Params: `live_sync` in `grp_clouds` (5 becomes 6) and `t<n>_live_sync` in each
  `grp_t<n>` (38 becomes 39): `add_option`, "live delay sync", FREE, 1/16, 1/8, 1/8.,
  1/4, 1/4., 1/2, 1 BAR. The default is FREE. No engine command (plain
  `params:add_option`).
- Scenes: `live_sync`, `t2_live_sync` in `SWITCH_IDS` beside `delay_sync`. Motion: all
  four in `MOTION_EXCLUDE`. SHORT: none (no encoder).
- `ctx.live_sync_tick(force)`, called from `frame_tick` after `sync_delay_time()`. It
  looks at each track whose voice is LIVE and whose `live_sync` is not FREE.
  `secs = beats * 60 / tempo`, clamped to 0.005 to 4, and `want = sqrt(secs / 4)`. If the
  track's `clouds_pos` is off by more than 0.0025, it is set and `ctx.motion.account` is
  told, as `sync_delay_time` does (2831).
- The beats table is a field: `ctx.LIVE_BEATS = { 0, 0.25, 0.5, 0.75, 1, 1.5, 2, 4 }`.
  The option's action calls the tick with `force`.
- While synced the clock owns POS: a hand's turn is put back the next frame, as on DELAY.

**The knobs on VOICE in LIVE.** K1+E2 becomes FB (`clouds_fb`), K1+E3 stays pitch. The
read's speed (`scan`, STRETCH) moves to PARAMS and MIDI. In `enc_param` (1155) add a
branch like GRAIN's: `ctx.LIVE_ALT = { "clouds_fb", "pitch" }`. test/controls.lua must
print it. CHOICE 11.

**Other Lua.**
- `DRY_IDS` (2855) and `ctx.fx_dry`: add `t<n>_clouds_fb` for tracks 2 to 4, set to 0 with
  the rest. Track 1's is there already. Without it DRY leaves a feedback loop running on
  three tracks.
- lib/mlfo.lua: append `clouds_fb` to `TARGETS`.
- `body_VOICE` (1154): in LIVE the word is `WRITING`, `WRITING FB` while the track's
  `clouds_fb` is above 0.001, and the division after it while synced (`WRITING 1/4`).
  Strings prebuilt. Measure against the mode rail.
- `purity()` already goes dark on `clouds_fb`.

**Tests offline.** A new probe, probe14.scd with an_probe14.py, in `JOBS`:

| Row | Needs |
|---|---|
| fb 1, a tone for 2 s, then 118 s of silence: the largest peak on the drone's bus | 1.0 at most |
| the same: the mean of the last 10 s (DC), each channel | under 0.001 |
| fb 0.5: the level 2 s after the input stops against 1 s after | at least 3 dB lower |
| fb 0, after the input stops: the open ring is empty (probe11's row) | under -100 dB |
| fb 0.7 over probe11's tone, pitch 1: above 2.5 kHz at the head | under -45 dB |
| a `clouds_fb` step from 0 to 1 while the tone plays: the largest second difference | under 0.004 |
| the UGens of `four_live_w` | 53 at most |
| the writer over probe12's six voice changes, with fb 0.5 | the same true and false as now |

test_control:
- At 120 BPM `live_sync` 1/4 sets `clouds_pos` to 0.3536 (within 0.003). A tempo of 60
  moves it to 0.5. 1 BAR at 40 BPM clamps to 1.
- FREE leaves a hand's value. A track that is not LIVE is left alone.
- K1+E2 on VOICE in LIVE turns `clouds_fb` on the focused track.
- DRY zeroes `t3_clouds_fb` and brings it back.
- The engine source test: both command loops name `liveSet`.

**Risks.**
- A writer that stays parked still writes: nothing here keeps the writer alive longer. The
  feedback must not be a reason to keep it (a lock still frees it 10 ms after its gate).
- Feedback outlives its command: the writer's 10 ms fade writes fed-back sound after a
  lock. That is the ring's own sound, so it is fine, but a `clear` must still lock first
  (`ctx.live_lock`, the ninetieth change).
- The first block: `InFeedback` reads what the bus held one cycle ago, and `LeakDC` starts
  on a step. The writer's 10 ms `EnvGen.ar` fade covers both. Do not use `Line.kr`. Render
  probe14 on the norns's scsynth before the RESTART.
- An older engine has no feedback and the count cannot tell (211 both ways). The ritual's
  step 1 greps the file on the norns for `fb_bus`.

## 9. Only on the norns (the user's list)

The coder does none of this. One SSH session, kept open to the end.

1. Before the RESTART, with the norns's own scsynth, offline: `test/device/norns_nrt.sh`
   on the scores of probes 11, 12, 13 and 14, then the four `an_probe` scripts on the Mac.
   The first block differs between the two scsynths.
2. Deploy with the rsync line of CLAUDE.md. Grep the engine on the norns for `grain_rev`
   and `fb_bus`.
3. `ugen/build_norns.sh` on the norns. Its proof must say `all passed` with the new GRAINS
   section. Keep the old binary in `~/fourstretch-backup/` first. Copy the new
   `ignore/plugins/armv7l/FourStretch.so` back into the repo and commit it.
4. RESTART (the four services, CLAUDE.md), wait for `compile done` and the `engines:` line,
   load four. Maiden must read `count: 211`, `four: FourStretch on`, and no
   `grain level rand needs a newer FourStretch`.
5. `python3 test/device/measure.py budget`. Read the cost of one LIVE track, which nobody
   measured since the eighty-ninth change. Read a GRAIN track with the three randoms at 0
   and at 1, and an open ring with feedback. Read the dense and the supported sets (56.0%
   and 48.6% before). Past 0.5 points a track for the randoms: tell the coder (section 7,
   risks).
6. `python3 test/device/gate.py 19:19.7-19.12,19.27,19.33 22`: the old rows on the new
   engine.
7. By hand and by ear:
   - the mix pop from VOICE (K1+E1, then E3), and row 22.7
   - a throw on a nanoKONTROL2 button: does a held button release it, or does norns latch
     it (both are fine, the manual must say which)
   - FOLLOW: a kick on track 1 ducks track 2, read from a recording
   - the chain over four bars at 120 BPM, and a Program Change from the Octatrack
   - a copy on TRACKS and the way back
   - reverse, each scale and the level random in GRAIN and in LIVE
   - LIVE's feedback at 0.5 and at the top for two minutes, the delay at 1/4 against a
     click, a lock under feedback.
8. Write the date, the count and what was heard into CLAUDE.md's table, rows 89 to 97.

## 10. The choices, for the user to overrule

1. Order: the five Lua changes first, then the two engine changes. Why: one plugin build
   and one RESTART cover 89, 90, 96 and 97.
2. The mix pop opens on K1+E1, E3 is the level, E2 rests. Why: it takes no knob from any
   page. The other candidate for E2 is the focused track's pan.
3. All twelve throws become params, DRY, ENG, TAPE and HEAL included. Why: one mechanism
   is less code than five special cases, and it is invariant 4.
4. FOLLOW's source, rise and fall are in PARAMS only. Why: MOTION's modulator row has no
   free encoder.
5. One rule, chance and length for the whole bank. Why: a rule in each slot changes the
   scene file, which decision 6 of doc/dev/s4-plan.md ruled out.
6. Program Change starts off (`scene_pc`). Why: the Octatrack sends one at every pattern
   change.
7. A copy leaves out the window, the hold, the mute, the file and the track sends. Why:
   they belong to the take or to the mixer, not to the sound's settings.
8. The copy's UNDO is the `<` cell. Why: it is the undo for knobs that exists, and it
   costs no new state.
9. The three grain randoms have no encoder on VOICE. Why: both layers of GRAIN and LIVE
   are full.
10. LIVE's feedback takes the grains before the filter and the effects. Why: it does not
    die with the level or a mute, and nothing in the loop can ring. The other way puts the
    filter and the effects in the loop, like a dub delay.
11. In LIVE, K1+E2 becomes FB and the read's speed (STRETCH) moves to PARAMS. Why:
    feedback is this change's point and needs a hand. The other way gives up pitch.
