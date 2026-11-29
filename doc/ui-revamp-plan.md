# four: the screen revamp (plan of 2026-11-29)

> Status: a plan with mock-ups. Nothing here is built. It was written against commit
> 861cda9 (branch `live`, the ninetieth change) and against doc/s4-build-plan.md.
> The mock-ups are pictures of a proposal, drawn by a scratch script with the offscreen
> norns's screen and the script's own font. They are not renders of code that exists.
> Choices for the user are marked DECISION and listed again in section 9.

The user's words: the pages must look "more expensive and well done". VOICE shows every
voice at once and that is "too much". MIX "feels different from TRACKS". SCENE and PADS
"do not look nice and expensive".

## 1. What was looked at

Today's build was rendered in its five variants: base, empty, grain, filter and track2.
The 107 shots are in the scratchpad folder as PGM. The contact sheets are PNG:

```
/private/tmp/claude-501/-Users-alejandrodeleon-Documents-NewMedia-Master-mangler/302d0ede-e1df-4bce-a574-e797a8cb3544/scratchpad/ui-review/
  now/                 today's pages, PGM
  now_png/             today's base pages, PNG at 4x
  sheet_voice.png  sheet_mix.png  sheet_scene.png  sheet_tracks.png   today, side by side
  mock.lua             the script that draws the proposal
  mock/  mock_png/     the proposal, PGM and PNG at 4x
```

The scratchpad does not survive a cleanup. When a design is accepted, copy its PNGs to
`doc/ui/revamp/` in the change that builds it.

## 2. What makes a small screen look cheap or expensive

A few rules make a 128 x 64 screen with 16 greys look expensive. They must hold on every
page. The OP-1, the Digitakt, the S-4 and the T-1 all keep them.

1. **One hero for each page.** One object takes most of the body and is the sound. The
   rest is small and quiet. FILTER, DELAY and TAKE do this today. SCENE and PADS do not.
2. **One grid.** The same margins, the same row heights and the same columns on every
   page. Today text starts at x 2, 3, 4, 5 and 18, and the first row sits at y 11, 12 or
   13, by page.
3. **Few greys, each with one meaning.** Today the bodies use levels 1 to 13 and 15, picked
   by eye in each function. Two greys one step apart do not read as two things on an OLED.
   They read as dirt.
4. **Two sizes of type, used with intent.** Everything is the 4 x 5 font at 1x, except the
   value pop. A page where every word has the same size and the same grey has no order.
5. **No manual on the screen.** `K1+E3 FADES`, `THE INPUT GOES OUT TWO WAYS` and
   `PLAY>DRONE` are sentences that explain. A good page shows state, and the footer names
   the hands.
6. **No dotted lines, no strike-through.** A dotted box at a 2 px pitch (SCENE's empty
   slots) shimmers. `EMPTY` printed over a hairline (TRACKS) reads as crossed out.
7. **One idiom for one thing.** A level is drawn three ways today: a horizontal bar with a
   tick (TRACKS), a boxed vertical VU (MIX) and a flat bar (MIX with K1). A choice from a
   list is drawn two ways: one chip (FILTER, EFFECT) and a rail of every word (VOICE).
8. **Only what is heard moves.** This rule is already in CLAUDE.md and the pages keep it.
   It stays.

## 3. The faults, page by page

**VOICE** (`sheet_voice.png`)
- The rail holds six words in 122 px. The gaps are 2 px, so it reads as one word:
  `PLAYGRAINWARPPVCLOUDLIVE`. The chip of the active word touches its neighbours.
- The rail is on screen all the time, and it is used for one second in a minute. It takes
  the best row of the page from the sound.
- A seventh entry (OFF) is not on the rail. It is a word at the right, under it.
- K3 steps through the voices in order. PLAY to CLOUD is four taps and four crossfades,
  and the cycle passes through LIVE, which can write.
- The state word (`HELD`, `LOCKED`, `WRITING`, `GEN 3`) sits in a second row at y 22, over
  the texture. In PLAY with erosion it needs a black pocket to be read.
- LIVE draws GRAIN's cloud and nothing of its own: no write head, no distance. The footer
  says FRZ where the key locks the ring (listed as left open in the ninetieth change).
- FILTER and EFFECT, the pages next to it, show their type as one chip at the top left.
  VOICE is the odd one.

**MIX** (`sheet_mix.png`)
- It speaks another language than TRACKS: boxed vertical meters, labels that float
  (`ENG` over a lane, `TAPE` under one), a fader tick with no rail ends.
- The name promises the mix of the tracks. The page holds the engine against the tape,
  the input and the output. doc/mix-plan.md already says so.
- With K1 the whole page becomes five lines of text. Two of them are a sentence.
- IN and OUT are mono meters though the polls are stereo.

**TRACKS**, where it meets MIX (`sheet_tracks.png`)
- The level bar is 24 px wide for a range of more than 60 dB. The user's note 36 says the
  tracks are hard to mix. The window strip gets 49 px, twice the room of the job the page
  is for.
- `>` and `T1` say the focus and the track with two marks. The header says it with one
  white cell.
- `EMPTY` sits on the strip's hairline.

**SCENE** (`sheet_scene.png`)
- Three rows, three objects, no hero. The status row holds three texts at the same grey.
- Nine dotted boxes. The cursor is four corner brackets round a dotted box.
- A loose letter `A` floats under a cell. The fader's ends are text (`A LIVE`, `4 B`) at
  the same size as everything else.
- The fader, which is the point of the page, is a 1 px line with a 5 px handle.
- The page does not show which scene plays.

**PADS** (`sheet_mix.png`, bottom row)
- The take is drawn twice: once as a wave with eight cuts, once as eight boxes under it.
  The boxes hold only a number.
- The selected cell is a larger square that breaks the row.
- Three status texts at the top (`PLAY>DRONE`, `GRN`, `0/8V`), the sequencer as unnamed
  dim bars, and a line of text squeezed against the footer.

## 4. The house rules of the revamp

These are the rules every mock-up keeps. They are a small kit of fields of `M` in
lib/mpages.lua (the file is at 200 locals: no new local at chunk level).

**The grid.** Header y 0 to 7 and footer y 56 to 63, both as today. The body is y 10 to
53. Its first row is THE TITLE ROW, y 11 to 19: the page's state at the left as a chip
(x 2, 9 px high, as FILTER and EFFECT draw it), and one state word right-aligned at x 126
(text at y 13). The hero has y 22 to 53. The left margin is x 2, the right edge x 126.

**Five greys.**

| Name | Level | Meaning |
|---|---|---|
| HAND | 15 | what plays now, a head, the thing the hand holds |
| VAL | 10 | a value, a meter, a word that is on |
| LAB | 5 | a label, a thing that is there and at rest |
| RAIL | 2 | a rail, a travel, a thing that is off |
| HAIR | 1 | a floor line, an empty bar |

**Two idioms for a word in a box.** A CHIP is a white box with black text: the one state
of the page. A TAG is a 1 px frame with text in it: a second fact beside the chip.

**Type.** 1x everywhere. 2x only for the value pop, the picker's choice and the two ends
of SCENE's fade.

**One row law for every level** (section 5.2): TRACKS, the mix pop and MIX draw the same
row with the same columns.

**Motion.** Nothing new blinks. A head moves, a meter moves, grains live and die, a tile
lights while its voice sounds. The picker's list steps one row for one detent, with no
animation: a list that eases looks slow on a 15 fps screen.

## 5. The redesign, page by page

### 5.1 VOICE

Mock-ups: `voice_1_play`, `voice_2_pick`, `voice_2b_pick_in`, `voice_2c_pick_seven`,
`voice_3_grain`, `voice_3b_grain_turn`, `voice_4_grain_in_writing`,
`voice_5_grain_in_locked`, `voice_6_live_seventh`, `voice_7_empty`, `voice_8_off`.

**At rest: one chip, not a rail.**
- Title row: the voice as a chip at x 2 (`PLAY`, `GRAIN`). OFF is a dim tag, not a chip:
  nothing sounds, so nothing is white.
- After the chip, tags and quiet words for what the knobs of the page do not show. A
  framed `IN` is the source (section 6). Then, at LAB, one short word for each hidden
  state that is not at its default: `REV`, the scale's name and `AMP` (the 96th change),
  `FB` and the delay's division (the 97th). At the defaults the row shows the chip alone.
  The words are measured with `text_w` and drop from the right before they meet the state
  word.
- The state word at the right: `HELD`, `LOCKED`, `WRITING`, `GEN 3`. One place for all
  four, in the title row. The pocket over the texture goes.
- The hero is the voice's own texture, y 22 to 46, drawn by today's code: the wave, the
  grain cloud, the warp ghosts, the spectral columns. `voice_wy` and `grain_cloud` keep
  their geometry, so test_screen's cloud section holds.
- The window bar stays at y 48, with two end ticks (y 45 to 49). The head is y 22 to 49.

**Choosing: the picker.** Hold K3. After the tap time the body becomes the picker
(`voice_2_pick`):
- Left, x 0 to 62: the list as a wheel. The choice is in the middle at 2x (y 27 to 36)
  with a 2 px bar at x 0. One neighbour each way at LAB (y 19 and y 41), the next at RAIL
  (y 12 and y 48). The list stops at its ends, as E1 does.
- A hairline at x 64. Right of it: two lines that say what the voice is (VAL), then
  `E2 SIZE` and `E3 DENSITY`, the two knobs the voice will put under the hands.
- E3 turns the wheel while K3 is down. When K3 comes up, the voice changes, ONCE. PLAY to
  CLOUD is one hold, one turn and one crossfade, and no voice in between is ever made.
- Released on the voice that plays, nothing changes and the page is back.
- K1 pressed while the picker is open closes it with no change (the eraser's abort rule).
- The footer: K3 reads `PICK` in its lit pill, E3 reads `VOICE`.

**What the hands do.**

| Control | Today | Proposed |
|---|---|---|
| K3 tap | next voice | next voice, as today. The new name pops at 2x for 0.7 s (the `pop_text` idiom). |
| K3 hold | focus to the next track (`TRK 2`) | the picker |
| K3 hold + E3 | nothing | scroll the voices |
| K3 hold + E2 | nothing | in GRAIN: the source, TAKE or IN (only with the fold, section 6) |
| K2, E2, E3, K1 pairs | by voice | unchanged |

- What leaves the page: K3 held as "next track". It stays on K1+E1 (every page) and on
  TRACKS E2. DECISION 2.
- Invariant 4: the voice is still `mode` and its `t<n>_` twins. The picker's cursor is
  transient state (`ctx.pick`), like the pad cursor. The release does one `params:set`.
  MIDI, PARAMS and scenes set the param as before.
- K3's footer word becomes `VOICE` on VOICE and on TRACKS (it is `MODE` today).
- The release belongs to the press: `key_state` already routes K3's release to the def
  resolved at the press, so a page change under a held K3 still closes the picker.

**LIVE's own picture** (`voice_4_grain_in_writing`, `voice_5_grain_in_locked`).
- The write head is a flag: a 5 x 5 block on a line, solid while the ring writes, hollow
  and dim while it is locked. This is the record head the user asked to see (notes 30
  and 34).
- A dotted line at y 23 runs from the grains to the write head: its length is POS.
- Behind the write head the input fades out over 22 px while the ring writes. A locked
  ring shows its whole content dim, because a locked ring is a take.
- K2's word is `LOCK`, lit while locked.

**How the page proves what it did.** A voice change shows in the chip and in the texture,
and a tap pops the name. A lock turns the flag hollow, the word to `LOCKED` and the pill
on. An empty track says `EMPTY - REC ON TAKE` as today, under the chip.

### 5.2 TRACKS, the mix pop and MIX: one console

Mock-ups: `tracks_1`, `tracks_2_level_mute`, `mixpop_on_voice`, `master_1`,
`master_2_tape_throw`, `master_3_input`.

**The row law.** Four rows, y 12, 22, 32 and 42 (today's `TR_Y0` and `TR_RH`). Five columns:

| Column | x | On TRACKS | On MIX |
|---|---|---|---|
| cell | 1 to 8 | the track's number. White box for the focus. | the name starts here |
| word | 12 to 36 | the voice | `IN`, `ENG`, `TAPE`, `OUT` (from x 3) |
| strip | 40 to 75 | the window on the take, the head | what the row holds |
| mark | 79 to 83 | a modulator moves this track | free |
| bar | 88 to 125 | level: travel, meter, knob, 0 dB | level or gain, same drawing |

**TRACKS.**
- The bar grows from 24 to 38 px and the strip shrinks from 49 to 36. The page is for
  mixing, so the level gets the room. `TR_ZERO` is computed from `level_bar(1)`.
- The focus is the number in a white cell, as in the header, on a HAIR band. `>` and the
  `T` go.
- `EMPTY` is a word at RAIL with no line under it.
- An open ring (LIVE) shows its write head on the strip as a 3 x 3 block.
- Keys, encoders and the sends grid under K1 are unchanged.

**MIX becomes the master section of the same console** (`master_1`).
- `IN`: in the strip column the two ways out as two words, `MON` and `DRY`, each at VAL
  while its path is open and at RAIL while it is shut. In the bar column the stereo input
  meter, two 2 px bars with peak pips. This answers note 35 at a glance, with no sentence.
- `ENG`: the focused take as a small wave with its head (today's lane), and in the bar
  column the engine's real gain under the crossfade law (`C.mix_gains`).
- `TAPE`: the loop as a small wave with its head, and its real gain.
- Between the two gain bars, at y 29: the crossfade as a rail with a 3 x 5 handle. The
  fader sits between the two bars it feeds, so a turn of E2 moves a handle and two bars
  together. At the middle both bars are full: the plateau law, drawn true.
- `OUT`: the stereo output meter with peak pips in the strip column, and in the bar
  column the output level on the track's bar drawing: travel, meter, knob tick, unity
  marked.
- A deck that is thrown away lies at HAIR and its name at RAIL (`master_2_tape_throw`).
- K1 held (`master_3_input`): the IN row stays, and two rows on the same grid show
  `MON` (NORNS) and `DRY` (FOUR) as wide bars with ticks. The row of the knob that turns
  has the focus band. Two lines of words stay, because the user asked what happens to
  the input: `BOTH UP: HEARD TWICE` only while both are up.
- Hands: E2 MIX, E3 OUT, K1+E2 MONITOR, K1+E3 DRY/WET, K2 ENG, K3 TAPE. All as today.
  Nothing leaves the page.
- The title. TRACKS is the mixer, and this page is the master bus. The mock-ups title it
  MASTER. The param ids (`mix`, `out_level`) do not change. DECISION 3.

**The mix pop** (the 91st change of doc/s4-build-plan.md, `mixpop_on_voice`). The pop is
the four TRACKS rows drawn over the page's body, by the same function, with a line at
y 52 over the footer. The header keeps the page's own title. See section 7 for what this
changes in that plan.

### 5.3 SCENE

Mock-ups: `scene_1_rest`, `scene_2_fade`, `scene_3_chain`, `scene_4_saved`,
`scene_5_empty`.

The hero is the fade from A to B. The slots are the bank above it.

- **Title row.** Left: the tempo as a value (`120` at VAL) and its clock as a label
  (`BPM` or `MIDI` at LAB). `ORBIT` as a chip takes this place while the orbit runs, as
  today. Right: the recall quantize word, or the chain's rule and bars left (`NEXT 3`,
  the 94th change) at VAL. A message (`SAVED 6`, `RECALL 4 - SAME`) is a centred chip over
  the row, as today.
- **The bank**, y 22 to 34. The `<` cell at x 2 to 12, then eight cells at x 16 + 14 (i - 1),
  12 wide. These are today's positions.
  - A filled slot is a solid tile at LAB with a black number.
  - An empty slot is its number at RAIL on a HAIR floor line. No box.
  - B, the slot the keys act on, is a white tile. An empty B is a white frame.
  - A is a bar 12 x 2 under its cell (y 36 to 37), at VAL, and at LAB while it waits for
    the fade to come home. The loose letter goes.
  - The scene that plays has a pip 4 x 2 over its cell (y 19 to 20). The chain's next
    slot has a 2 x 2 pip at LAB. A queued recall keeps its tile at VAL, and the wedge
    moves left of the quantize word.
  - The refusal shake of an empty slot stays.
- **The fade**, y 39 to 53. `A` at 2x at x 2 and `B` at 2x at the right edge, each with its
  slot beside it at 1x (`LIVE`, `1`, `4`). The nearer end is at HAND and the other at LAB.
  The rail runs from x 38 to x 104 at y 44, with end stops. The part behind the handle is
  3 px thick at VAL. The handle is 5 x 11 with a black slit.
- The cue `K1+E3 FADES` (C12 of doc/signature-workflow.md) moves from the status row to
  under the rail (y 48), at rest only. `+K2` sits under the B end (y 51).
- With `<` selected or with B empty, the fade zone holds today's one line of words
  (`K2 = THE WAY BACK`, `SLOT 3 EMPTY - K3 CAP`, `EMPTY - K3 CAP`).
- Hands: E2 A, E3 B, K1+E2 TEMPO, K1+E3 FADE, K2 RCL (hold PEEK), K3 CAP, the eraser. All
  as today. Nothing leaves the page.
- Proof: a capture fills the tile and pops `SAVED n`. A recall moves the pip. A fade moves
  the handle and swaps which end is bright at the middle, which is also where the
  switches cross.

### 5.4 PADS

Mock-ups: `pads_1_rest`, `pads_2_play`, `pads_3_chop_seq`.

The hero is the take as eight tiles. The wave and the pads become one object.

- **Title row.** A chip names the selected pad (`PAD 3`). After it, at VAL, its sound lock
  in whole words (`GRAIN +5`, `SLICE`). At the right: the voices as eight pips 1 x 5, one
  bright for each voice in use (today's `2/8V`). Left of them `KEYS`: a filled tag while
  notes are routed to the pads, a word at RAIL while they go to the drone (today's
  `PLAY>PADS` and `PLAY>DRONE`). Left of that `CHOP` or `AUTO 24` at LAB while a chop or
  an autosample is in force.
- **The tiles**, x 4 to 124, y 23 to 40. Each tile runs from its slice's real start to its
  real end, with a 1 px gap. After a chop the tiles have different widths, so the picture
  says what the chop did (`pads_3_chop_seq`). Each tile holds its own piece of the take's
  wave at LAB on a HAIR ground.
  - The selected tile has a white frame and its wave at HAND. It keeps its size.
  - A sounding tile fills at VAL with its wave in black. A selected one fills at HAND.
  - A pitched pad has a 2 x 2 pip in its top right corner.
  - A pad on the SLICE voice has a floor line under its tile (y 43).
  - The track's head crosses the tiles as one line, as today.
- **The numbers**, y 45 to 49: the slice each pad plays, under its tile.
- **The sequencer**, y 51 to 53: one row over the tiles' width. Hits are bars, rests are
  dots, the step the clock is on is at HAND and one pixel taller. Dim while stopped.
- The two sentences are `CHOP - 6 SLICES ON THE HITS` and `AUTO - 24 NOTES, KEYS PLAY`.
  When the chop or the autosample lands, the page says its sentence once, as a message chip.
- Hands: E2 SLICE, E3 PITCH, K1+E2 VOICE, K1+E3 RELEASE, K2 PAD, K3 ROUTE. All as today.
- Empty: `EMPTY - K2 REC`, as today.

## 6. LIVE: a seventh voice, or GRAIN with a source

**The UI view: fold it. GRAIN gets a source, TAKE or IN.** DECISION 1.

Why, from the screen and the hands:
- LIVE draws GRAIN's cloud and shares its knobs. Two names for one picture is the kind of
  thing that makes a list feel long.
- The picker's list is then six entries with OFF. Five are visible at once and the sixth
  is one detent away.
- The source is a second fact beside the chip, which the title row has a place for:
  `GRAIN` and a framed `IN`.
- A tap of K3 no longer passes through a voice that can write over a take. The ninetieth
  change needed four rules to make that cycle safe. With the fold a ring opens only on
  purpose: K3 held, E2 to IN.
- "Lock it and it is a take" becomes one line of thought: GRAIN on the input, K2 locks,
  and the same grains go on over what is now a take.

What the fold must fix to be honest:
- The two faces must agree on one knob. Proposed: E2 is SIZE in both. E3 is DENSITY on a
  take and POS on the input. The 89th change has POS on E2 and SIZE on E3.
- K2 reads `FRZ` on a take and `LOCK` on the input.
- TRACKS shows `GRAIN` for both and marks the write head on the strip.

What it costs, as far as the UI lead can see:
- Lua only. The engine keeps `\four_live` and its mode number, and the count does not
  move. For a track on GRAIN with the source IN, the script sends the LIVE mode.
- Four new params, `grain_src` and `t2_grain_src` to `t4_grain_src` (option TAKE, IN).
  They are switches in a scene and stay out of motion. The option `LIVE` leaves `mode`.
  No param id is renamed. A PSET written on branch `live` with the seventh mode needs one
  line at load: GRAIN with the source IN. The 89th change is not on the norns, so no such
  PSET is known.
- Every reader of "is this track LIVE" (lib/mpages.lua, lib/mgrid.lua, the rules of the
  ninetieth change) asks one function. The 89th and 90th changes' cases in test_control
  are rewritten onto it.

The other way is drawn too (`voice_2c_pick_seven`, `voice_6_live_seventh`): LIVE stays a
seventh voice with its own chip. The picker and the title row work the same. The list is
one longer, and K3's tap still passes through it.

The fold is cheap now and dear later: once LIVE is on the norns and in a preset, the
seventh option is a value that PSETs hold.

## 7. Room for doc/s4-build-plan.md, and where this plan changes it

| Change | What it adds to these pages | The room | What changes in that plan |
|---|---|---|---|
| 91st, the mix pop | four level bars on any page | the row law of 5.2 | `M.draw_mix_pop` draws the TRACKS rows, not a framed box with 48 px bars. The bar is 38 px with 0 dB where TRACKS has it. The focused row's dB shows in the value pop, as on TRACKS. test_screen's pixels follow the shared row. Build 5.2's TRACKS row first. CHOICE 2: the mock-up gives E2 the focused track's pan. DECISION 4. |
| 92nd, throws as params | none | none needed | The names `mix engine` and `mix tape` hold whatever the page is called. |
| 93rd, FOLLOW | a source word on MOTION | not in this plan's pages | The modulator mark on TRACKS moves to x 79 to 83. |
| 94th, scene chains | the rule and the bars left | the title row's right word, and the two pips over the cells | The plan's measure against the centre cue goes: the cue is under the rail now. Add the two pips (the scene that plays, the next one). |
| 95th, copy a track | a `C` on the source row | the number cell | The plan puts `C` at x 14, which is the voice word's column now. The source row's number cell reads `C` instead. |
| 96th, grain randoms | three knobs with no encoder | the title row's quiet words | New: `REV`, the scale's name and `AMP` show after the chip while they are not at 0. At the defaults nothing is drawn, so the plan's "renders byte for byte as before" still holds for that change. |
| 97th, LIVE feedback | `WRITING FB 1/4` | `FB` and the division as quiet words, `WRITING` as the state word | "Measure against the mode rail" goes: there is no rail. With the fold, `ctx.LIVE_ALT` is the K1 pair of GRAIN with the source IN (FB, PITCH), and `live_sync` keeps its ids. |

Order between the two plans (section 8): the kit and the console before the 91st, SCENE
before the 94th, VOICE and the fold before the 96th and 97th.

## 8. Build order

Each step is one change with its changelog entry, its row in CLAUDE.md's table, the
manual and the generated files. All of it is Lua. No engine file changes, the count stays
199 and no RESTART is needed.

| Step | What | Files | Tests |
|---|---|---|---|
| R0 | The kit: the five greys, `tag`, the row law as fields of `M`. No page changes yet. | lib/mpages.lua | All five render variants byte for byte as before, and the single-file build too. |
| R1 | TRACKS on the row law, then MIX as the master section. | lib/mpages.lua. A new title also needs four.lua. | test_screen: a new section reads the bars, the 0 dB mark and the focus cell off the pixels. C11's sends section holds (the grid is untouched). The TRACKS and MIX shots change by design. Every other page's shots stay byte for byte. |
| (91st) | The mix pop on R1's rows. | per doc/s4-build-plan.md, as changed in section 7 | |
| R2 | SCENE. | lib/mpages.lua | test_screen section 12 reads `A 1` at (4, 43): rewrite it for the 2x ends and the new rail. Keep its three promises: both ends named, A kept mid-fade, the widest labels clear of the rail. |
| (94th) | Chains, on R2's title row and pips. | | |
| R3 | VOICE: the chip, the quiet words, the state word, LIVE's picture, the picker. | lib/mpages.lua, four.lua (`KEYS.VOICE`, `T_KEYS[n].VOICE`, `enc`, `enc_param`, `ctx.pick`) | test_control: K3 tap still cycles. K3 hold with E3 commits once at the release (count the engine's mode calls: one). K1 aborts. E2 and E3 under a held K3 move no param of the page. The hold no longer changes the focus. test_screen's section 3 (the cloud follows its knobs) must hold unchanged. New shots: the picker, LIVE writing, LIVE locked. doc/controls.md regenerated. |
| R3b | The fold. It needs a yes to DECISION 1. | four.lua, lib/mpages.lua, lib/mgrid.lua, lib/mscenes.lua (classification) | test_control: the 89th and 90th changes' cases on the new source param, the load shim, the group counts, the classification checks. |
| (96th, 97th) | On R3's title row. | | |
| R4 | PADS. | lib/mpages.lua | test_screen section 6 (the sequencer's row) reads fixed pixels: rewrite it for y 51 to 53. A new check: after a chop the tile edges are the cut positions. |
| R5 | Optional and later. The same picker on FILTER, for its type. The same picker on EFFECT, for its type. There E2 picks slot 1 or 2, so the second slot's type gets a key at last. | | |

For every step:
- `LUA53=~/lua53/lua-5.3.6/src/lua lua test/check.lua`, with the three Exquis runs.
- The render suite's shot count (103 in the build check) moves with each new shot. Say
  the new number in the change.
- `lua test/amalgamate.lua` and `lua test/controls.lua`.
- The manual's pictures in `doc/ui/` for the changed pages, and its page table.
- Look at every changed shot before the deploy. A redraw error on the device is a black
  screen.

**Risks.**
- 200 locals in lib/mpages.lua and four.lua. Everything new is a field of `M` or `ctx`.
  R3 frees `mode_rail` and `VOICE_RAIL`, and R2 frees `dotted_box` and `slot_brackets`.
- The redraw path allocates nothing. `PAD 3`, `GRAIN +5`, `NEXT 3` and the quiet words
  are built once in tables, as `SLOT_STR` and `PCT` are.
- The picker is a third thing an encoder can mean under a held key, after K1 and the
  91st change's pop. `enc` must test it first, and the value pop must not show for a
  param the turn did not move. Build it on the same guard as `ctx.mix_pop`.
- K3 held meant "next track" on VOICE, FILTER and EFFECT. After R3 it means two things on
  three sibling pages until R5. Either do R5 with R3, or keep `TRK` on FILTER and EFFECT
  and say so in the manual.
- A wider level bar is still 38 px for the whole range: a pixel is more than one step of
  0.5 dB. The number in the value pop stays the exact reading.
- The stereo meters on MIX draw two polls where one was drawn. No new poll runs.
- Nobody saw any of this on the OLED yet. Levels 1 and 2 are close on the device, and
  HAIR against RAIL carries meaning on TRACKS and MIX (an empty bar against a travel).
  Deploy R1 alone first and look at it there. If the two do not separate, RAIL goes to 3.
- A chip that never moves can burn in. The idle dim after two minutes covers it, as it
  covers the header.
- The Exquis and the grid mirror PADS. R4 changes pixels only, but run the three Exquis
  variants.

## 9. Decisions for the user

1. **LIVE**: fold it into GRAIN as a source (TAKE or IN), or keep it as a seventh voice.
   The UI view is to fold, now, before LIVE is on the norns.
2. **K3 held on VOICE** becomes the picker, and "next track" stays on K1+E1 and TRACKS.
   Or keep the hold as it is and put the picker elsewhere.
3. **The page MIX is titled MASTER**, or keeps its name with the new layout.
4. **The mix pop** draws the TRACKS rows (this plan) or the framed box (the build plan).
   And in the pop, E2 is the focused track's pan, or rests.
5. **The picker on FILTER and EFFECT** (R5): with VOICE, later, or never.
6. **K3's word**: `VOICE` in place of `MODE` on VOICE and TRACKS.
7. **The fold's knob face**: E2 SIZE and E3 POS on the input, which swaps the 89th
   change's two knobs.
8. **The order**: R0 and R1 before the 91st change, as section 8 has it, or the seven
   changes of the build plan first and the revamp after.

## 10. The mock-ups

All in
`/private/tmp/claude-501/-Users-alejandrodeleon-Documents-NewMedia-Master-mangler/302d0ede-e1df-4bce-a574-e797a8cb3544/scratchpad/ui-review/mock_png/`,
128 x 64 at 4x. `_sheet_all.png` holds all of them on one sheet.

| File | What it shows |
|---|---|
| `voice_1_play.png` | VOICE at rest in PLAY: one chip, the wave, the window |
| `voice_2_pick.png` | the picker, K3 held: GRAIN on the take |
| `voice_2b_pick_in.png` | the picker with the source turned to IN (the fold) |
| `voice_2c_pick_seven.png` | the picker with LIVE as a seventh voice (no fold) |
| `voice_3_grain.png` | GRAIN on track 2, with the quiet words of the 96th change |
| `voice_3b_grain_turn.png` | GRAIN held, SIZE turning, the value pop |
| `voice_4_grain_in_writing.png` | the ring writing: the write head, POS, feedback and sync words |
| `voice_5_grain_in_locked.png` | the ring locked |
| `voice_6_live_seventh.png` | the same picture with a LIVE chip (no fold) |
| `voice_7_empty.png` | an empty track |
| `voice_8_off.png` | OFF |
| `tracks_1.png` | TRACKS on the row law |
| `tracks_2_level_mute.png` | a level turning, a track muted |
| `mixpop_on_voice.png` | the 91st change's pop as the same rows, over VOICE |
| `master_1.png` | MIX as the master section |
| `master_2_tape_throw.png` | thrown to the tape: the engine lies flat |
| `master_3_input.png` | K1 held: the input's two ways out |
| `scene_1_rest.png` | SCENE at rest, A on LIVE, B on 4 |
| `scene_2_fade.png` | a fade at 62% from 1 to 4, with `+K2` |
| `scene_3_chain.png` | a chain: scene 4 plays, 7 is next in 3 bars, MIDI clock |
| `scene_4_saved.png` | a capture says what it did |
| `scene_5_empty.png` | an empty bank |
| `pads_1_rest.png` | PADS at rest |
| `pads_2_play.png` | two pads sounding, notes routed to the pads, a pitched pad |
| `pads_3_chop_seq.png` | after a chop, with the sequencer running |
