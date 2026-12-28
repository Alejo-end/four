# four: the screen design (2026-11-29)

> Status: a design with mock-ups. Nothing here is built. This document replaces
> doc/dev/ui-revamp-plan.md as the reference for the screen. That plan covered five pages.
> This one covers all twelve, the header, the footer, the pops and the opening.
> It was written against commit 861cda9 (branch `live`, the ninetieth change).
> The mock-ups are pictures of a proposal. `doc/dev/ui-design/mock.lua` draws them with the
> offscreen norns's screen and the script's own font. They are not renders of four.lua.
> Choices for the user are marked DECISION and listed in section 9.
>
> Since the 133rd change (2026-12-01) the mock-ups are design history. They stay as
> they were drawn and are not drawn again. The build has moved on from them: EFFECT's
> machines (the 128th change), the footer's words (the 129th) and the opening (the 131st)
> differ. The screen as the code draws it is in `doc/ui/` (stills, test/uisim/gallery.py)
> and `doc/gifs/` (animations, test/uisim/gifs.py).

The bar is the OP-1 Field: tidy, every page organised the same way, and animation that
means something. The rule for motion is one line: what moves shows what sounds.

The two sheets:

- `doc/dev/ui-design/_sheet_pages.png`: every page and state at rest, 75 pictures.
- `doc/dev/ui-design/_sheet_animations.png`: the key frames of the 23 animations.
- `doc/dev/ui-design/anim_<name>.gif`: each animation at 15 frames a second.
- `doc/dev/ui-design/<name>.png`: each picture alone, at 4x.

To draw them again:

```sh
lua doc/dev/ui-design/mock.lua . <a folder outside the repo>
uv run -q --with pillow python -I doc/dev/ui-design/sheets.py <that folder> <an output folder>
```

## 1. What was looked at

Today's build was rendered in its five variants (base, empty, grain, filter, track2), 294
shots. The faults of VOICE, TRACKS, MIX, SCENE and PADS are in doc/dev/ui-revamp-plan.md,
section 3. The other pages add these:

- **TAKE.** The stage shows the whole 60 s buffer, so a take of 5 s is a sliver of 10 px.
  The page holds five marks (two brackets, a dashed head, a caret, a foot mark) and the top
  row holds six kinds of text. While it records, the meter and the count sit in the wave.
- **TAPE.** The reels, the strip, the source flag and the messages each have their own
  place and their own grey. The source is small text under the title.
- **FILTER.** Good. Its chip is the model for the others. On a silent track the spectrum
  under the curve still flickers.
- **EFFECT.** The second slot is one dim word at the top right. Its type has no key.
- **DELAY and REVERB.** Each says `NO SEND - TRACKS K1`. The cure is on another page,
  under a held key. REVERB shows who sends (the corners) and DELAY does not.
- **MOTION.** The rows start at four different x positions. The state (`LOOP 1.3S`,
  `EMPTY - K2 ARM`) sits above the grid at y 9.
- **The four effect pages** share no layout. A player cannot see on one of them what
  the other three do to the same track.

## 2. The design system

### 2.1 The grid

Every page is built from the same five bands.

| Band | Rows | What it holds |
|---|---|---|
| HEADER | y 0 to 7 | the four track cells, the page's name, the flags, the twelve dots |
| TITLE ROW | y 10 to 20 | The page's one state as a chip at x 2 (y 11 to 19). Then tags and quiet words (text at y 13). One state word is right-aligned at x 126 |
| STAGE | y 22 to 44 | the one object that is the sound. Its centre row is y 33 |
| FLOOR | y 46 to 53 | the place or the time of the stage: a map, an axis, or the sends |
| FOOTER | y 56 to 63 | the hands: K2, K3 at the left, E2, E3 at the right (text at y 58) |

The left margin is x 2 and the right edge is x 126.

There are two templates:

- **A hero page** has a title row, a stage and a floor: TAKE, VOICE, TAPE, FILTER,
  EFFECT, DELAY, REVERB, PADS, SCENE.
- **A console page** is rows on THE ROW LAW (2.6): TRACKS and MASTER have four rows at
  y 12, 22, 32 and 42. MOTION has a title row and three rows at y 24, 34 and 44.

### 2.2 The five greys

| Name | Level | Meaning |
|---|---|---|
| HAND | 15 | what plays now, a head, the thing the hand holds |
| VAL | 10 | a value, a meter, a word that is on |
| LAB | 5 | a label, a thing that is there and at rest |
| RAIL | 3 | a rail, a travel, a thing that is off (2 until the 111th change: it must separate from HAIR in a dark room) |
| HAIR | 1 | a floor line, an empty bar |

A ramp between two of them is allowed only for a thing that fades in the sound: the
fresh sound behind a write head, a grain as it ages, an echo, a room that rings.
The header and the footer keep two more levels of their own (8 for the title, 6 for a
resting word), as today.

### 2.3 Type

The 4 x 5 font at 1x everywhere. 2x is for five things only: the value pop, the page
pop, the picker's choice, a count while something records (TAKE's seconds, `WAIT`), and
the two ends of SCENE's fade. 3x is the opening's name.

### 2.4 Words in boxes

- **A CHIP** is a white box with black text: the one state of the page. It is white only
  while that state sounds. Where nothing sounds, the same word is a dim tag (VOICE OFF,
  DELAY at wet 0, an empty track).
- **A TAG** is a 1 px frame with text in it: a second fact beside the chip (the source
  `IN`, the tape's `WET`, an armed `REC`).
- **A QUIET WORD** is plain text at LAB after the chip: a hidden state that is not at its
  default (`REV`, `DUB`, `SHIM`, `DRIVE`). At the defaults the row shows the chip alone.
  A quiet word that a held key puts there is at HAND (`OPEN`, `INF`, `WASH`).

### 2.5 The shared objects

One idiom for one thing, on every page.

| Object | Drawing | Used on |
|---|---|---|
| THE NEEDLE | a 1 px line at HAND, y 23 to 43: a head that READS | TAKE, VOICE, TAPE, PADS, MASTER |
| THE FLAG | a 5 x 5 block on a line: a head that WRITES. A pass that runs: solid. The place of the next pass: hollow. A locked ring: hollow and dim | TAKE, VOICE on the input, TAPE |
| THE MAP | the floor of a page that holds material. The 60 s are a HAIR rail. The recorded part is at LAB. The window or loop is 3 px high at VAL. The head is a HAND tick | TAKE, VOICE, TAPE |
| THE CHAIN | `F 1 2` and, after a step down, `D R` 1 px lower (the 122nd change; 2 px in the 121st put their line under THE SAY), at x 96 to 126 of the title row: the focused track's path, and its descent into the shared effects (the 121st change). The stage this page edits is at HAND with a line under it (VAL while it does not sound). A stage that sounds is at VAL, one that does not is at LAB (the 111th change: RAIL did not read on the OLED). THE SIGNAL runs it on the beat (2.9) | FILTER, DELAY, REVERB (EFFECT's two halves are its two middle stages since the 115th change) |
| THE SENDS ROW | the floor of the two shared effects: for each track its number and a 20 px bar of its send. Bright while that track sounds. A line under the focused track's number. THE FLOW runs along a bar that feeds (2.9) | DELAY, REVERB |
| THE LEVEL BAR | travel at RAIL, meter at VAL, knob as a tick, two dots at 0 dB | TRACKS, the mix pop, MASTER |
| THE STEREO METER | two 2 px bars with peak pips | TAKE (while it records), MASTER |
| THE FOCUS BAND | a HAIR band 9 px high behind the row in the hand, with a white cell | TRACKS, the sends, the mix pop, MASTER, MOTION |

### 2.6 The row law

Rows are 10 px apart. The text of a row is at y, and its band is y - 2 to y + 6.

| Column | x | TRACKS | The mix pop | MASTER | MOTION |
|---|---|---|---|---|---|
| cell | 1 to 8 | the track's number | the same | (the name starts at x 3) | the track the row acts on |
| word | 12 to 36 | the voice | the same | `IN` `ENG` `TAPE` `OUT` | the lane's knob, or `1>CUT` |
| strip | 40 to 70 | the window on the take, the head | what E2 turns: the pan, or the send | what the row holds | the lane or the wave (x 50 to 122) |
| mark | 73 to 77 | a modulator moves this track | the same | free | |
| pan | 80 to 86 | the pan, a pip on a 7 px rail | | free | |
| bar | 90 to 125 | level: travel, meter, knob, 0 dB | the same | level or gain | |

Changed from the first review: the bar is 36 px (it was 38) and the strip 31 (it was 36),
to make room for the pan. The pan is a param today with no place on any page.

### 2.7 The header and the footer

Both stay as they are built: they are praised and tested. Three changes:

- The page MIX is titled MASTER (the user's decision). The param ids do not change.
- A track that sounds is at VAL and one that does not at RAIL + 1, on the five greys.
- STOP still inverts the title into a white chip (`pop_stop.png`).

The footer keeps its four quiet words. A word of a held key is a white pill. A turning
knob's word is at HAND. A selector reads its value at rest (`TRACK.3`, `AMT.40%`).
A hold that counts shows a ring of eight pips after its word (`take_erase.png`).

### 2.8 The pops

| Pop | When | Drawing | Mock-up |
|---|---|---|---|
| THE VALUE POP | a knob turns | a framed number at 2x, bottom right, y 40 to 54. On the first detent it is there. It stays 0.7 s after the last. It leaves in 2 frames: dim, gone | `pop_value.png`, `anim_pop_value.gif` |
| THE PAGE POP | E1 turns | the page's name at 2x in a framed box. Under it are the twelve dots at twice the header's size, with this page as a block. On a track page the name starts with the track (`2 FILTER`). 0.7 s | `pop_page.png`, `anim_pop_page.gif` |
| THE SAY | the page did something | the title row becomes a RAIL band with one sentence at HAND, for 1.2 s. Its last frame is at LAB. One place, on every page | `pop_say.png`, `anim_take_land.gif` |
| THE PICKER | K3 held on VOICE, FILTER, EFFECT | the body becomes a wheel: the choice at 2x, two neighbours each way, and at the right what the choice is and the two knobs it brings | `voice_pick.png`, `filter_pick.png`, `effect_pick.png` |
| THE MIX POP | K1 held and E1 turned | the four TRACKS rows over the body, a line at y 53 | `mixpop.png`, `mixpop_send.png`, `anim_mixpop.gif` |
| THE NOTICE | the instrument needs the player, once | a framed box with two lines | `pop_notice.png` |

THE SAY replaces four things: TAKE's message row, TAPE's pocket over the reels, SCENE's
centred chip and TRACKS's `DELAY WET IS 0` line. A message that holds as long as its cause
(TAPE's `NO SOUND - K1+E3 SOURCE`) is the same band, with no time limit.

An empty page asks in one voice, in the middle of the stage: `EMPTY - K2 REC`.
An effect that is up with nothing sent into it asks the same way: `NO SEND - K3+E2` (the 122nd change).

### 2.9 Motion

**What moves.**

1. Sound: a head, a meter, a grain, an echo, a room, a reel, a step. It reads a poll or a
   phase and has no easing. A peak pip falls 1 px a frame.
2. The result of a hand: a pop, a chip, a bracket, a handle. It is right on the first
   frame.
3. A landing: a thing that takes its new place after the instrument did something (the
   take lands, OPEN flies out, the opening's bars fly up). At most 4 frames.

**How fast.** A frame is 67 ms. A landing takes 3 frames, 4 for the opening's flight.
The places are tables built once: 3 frames stand at 0.5, 0.85 and 1 of the way. 4 frames
stand at 0.4, 0.7, 0.9 and 1. A pop leaves in 2 frames.

**What an animation must never do.**

- Delay the truth. The state is drawn right on frame 1 (THE FADE changes how bright it
  is for four frames, never what is drawn). A landing is drawn over a state
  that is already true, and a key or knob during it is obeyed at once.
- Move in silence. A silent track's spectrum, cloud, echoes and room stand still
  and dim. STOP holds every head.
- Blink. The header's recording cell and the dots of T and M stay the only fast blink.
- Ease a list. The picker and the lane list step one row for one detent.
- Allocate. No `string.format`, no `..`, no table and no closure in the redraw path. Every
  string a page shows is built once in a table. Examples: the seconds of TAKE's count
  from 0.0 to 60.0, the dB steps, the percents, the delay's names.
- Cost more than the page it replaces. The budget is in primitive calls: one `rect` or one
  `move` with its `line`. The limit for every body is the calls of the heaviest body
  today (FILTER). test_screen counts them (section 8).
- Run on a second clock. Everything is a function of `ctx.frame`.

**THE FADE (the 121st change).** The user, after playing the 110th change: the fade of a
drawing in and out over the grey levels "is really good", and should be on every page.
One law in the kit (`U.fade`, `U.appear`, `U.tween`, `U.LIT`): a thing that starts,
stops, appears or leaves climbs or falls over the greys in four steps (0.2, 0.45, 0.75 and
1 of the way, one a frame: 267 ms) instead of popping. What is drawn is true on the first
frame; only its light lags. The result of a hand is still right at once: a key's pill is
white on the press and only its going out fades. A slot that was not drawn for more than
8 frames (a page away) takes its state at once, so a fade is seen only where it happens.

| Where | What fades |
|---|---|
| the header | a track's cell as it starts or stops sounding; the dot of the page just left (an afterglow of three frames: which way E1 went) |
| the title row | the chip: as its state starts to sound the box fills with light inside the tag's frame, and as it stops it goes out the same way. THE CHAIN's stages as they turn on or off. THE SAY comes in at VAL and leaves over three frames (VAL, LAB, RAIL on a HAIR band) |
| the stage | VOICE: a voice that starts rises out of the take's outline and one that stops (STOP, a mute, OFF) sinks back into it, the needle with it; a voice change is a crossfade, the old picture falling (VAL, LAB, RAIL) as the new one rises, the dimmer drawn first. TRACKS: a row's voice word and head. DELAY: the echoes as a feed starts or stops. THE INVITATION comes up over four frames |
| the floor | THE SENDS ROW: a send that opens or shuts |
| the footer | a key's pill goes out over three frames; the value pop and the page pop leave over three |
| the whole screen | the idle dim (two minutes with no touch) comes over four frames; a touch wakes it at once (the 125th change) |

**THE SIGNAL (the 121st change).** The user: animations "that tell you what is going on in
the device without you having to read much", inspired by the OP-XY and not copied. The
OP-XY lent one idea: a small light that moves at the instrument's own pulse and shows a
path. four's version is in its greys and on its own grid, and each one is data:

| Name | What moves | What it means |
|---|---|---|
| THE SIGNAL | once a beat a light runs THE CHAIN: F, 1, 2, the step, then D and R in the same frame. A stage that works flashes white, one that lets the sound through as it is (an open filter, an empty slot) flashes to VAL, a send that is shut is not reached | the direction of the sound through the focused track, which stages act on it, and that the two sends are two taps of one sound. Only while the focused track is heard |
| THE DESCENT | D and R stand 1 px lower than F 1 2, after a step of three pixels | the sends leave the track's path for the shared effects |
| THE FLOW | on THE SENDS ROW, a pip every 5 px runs along the bar of a track that sends and sounds, 1 px a frame, toward the effect | sound going down into the effect, as much as the bar is long. A silent track's bar stands still |
| THE BAR | a line under SCENE's tempo in four parts; the beat that falls flashes white and fades over the greys | the clock: the beat and its place in the bar, which the recall quantize, the chains and a take on the clock wait for |
| THE LIVE DOTS (the 123rd change) | a page's dot in the header is at LAB, not 2, while that page's part works. Read every 8 frames (`Mp.DOT_TEST`, `Mp.DOT_LIVE`, `Mp.DOT_LV`). It does not fade: 2 to LAB is too short a ramp to show, and twelve fades a frame cost more than the dots | what runs in the whole instrument, from any page: TAKE a pass, VOICE the focused track heard, TRACKS any track, TAPE heard or recording, FILTER and EFFECT acting on a heard focus, DELAY and REVERB fed, MASTER sound at the output (`amp_out`), PADS the sequencer or a held pad, MOTION a loop or a modulator, SCENE a fade, an orbit or a chain. STOP rests them all |

Every one of them is a function of `ctx.frame` or the clock's beats, allocates nothing and
costs a few rects (section 6.4 lists the cost). `U.still` (the tests and the gallery) holds
every fade at its end and the signal off, so a shot shows the settled state.

**The 23 animations**, each with its key frames on the sheet and its GIF:

| Name | What moves | What it means |
|---|---|---|
| `opening` | four bars rise, the name lands, the bars fly up into the four header cells | the four tracks live in the header |
| `take_rec` | the flag writes, the 10 px behind it are bright, the count runs. Past 8 s the stage widens | this is what goes in |
| `take_land` | the stage zooms onto the take in 3 frames, the brackets come in from the edges, the say reads `TAKE 5.2S` | this is your loop now |
| `voice_play` | the needle crosses the window with a comet behind it | the comet is as long as the speed and lies on the side the head came from |
| `voice_grain` | dashes are born round the needle and fade | size, density and spray, as today's cloud |
| `voice_warp` | four windows overlap, the one the head is in is bright | the overlap that makes the stretch |
| `voice_pv` | the take as columns, bright at the head, restless near it | frames of spectrum |
| `voice_cloud` | soft blocks swell and fade | Clouds' grains have slow edges |
| `voice_in` | the flag writes round the ring, the grains follow at POS behind it | the write head, the distance |
| `voice_change` | the old voice's picture fades under the new one over 5 frames | the sound crosses over (0.17 to 0.36 s) |
| `voice_pick` | the picker opens, the wheel steps, the release lands once | one change, not five |
| `tape` | the reels turn at the rate, the tape pack moves from the left reel to the right once a loop | where in the loop, how fast, which way |
| `filter_open` | the node flies to the top in 3 frames, the carved curve stays as a ghost, a second tap flies back | where the throw comes back to |
| `effect` | each slot bends the wire its own way, the echo that sounds is the bright one | the two slots are in series |
| `delay` | a light walks the echoes at the delay's own time, only while a track that sends is sounding | time and feedback, and whether it is fed |
| `reverb` | a pulse reaches each room later, each room glows as long as the decay | size, decay, and whether it is fed |
| `master` | one handle, two bars | the crossfade law: full in the middle |
| `pads` | a tile is white on its hit for one frame, then lit while it rings, the step bar walks | which pad, when |
| `motion` | the head crosses the lanes, a dot rides each modulator's wave | the loop's place, each modulator's rate |
| `scene_fade` | the bar grows behind the handle, the bright end swaps at the middle | where the switches cross |
| `pop_value`, `pop_page`, `mixpop` | the pops | section 2.8 |

### 2.10 How a page proves what it did

Every action answers in one of four places, and the "nothing moved" case answers too.

| Action | The proof |
|---|---|
| a knob | its footer word at HAND, the value pop, and the thing it moves on the stage (a bracket, a node, a bar) |
| a key that latches | its word as a white pill, and a quiet word at HAND in the title row for a throw (`OPEN`, `INF`) |
| a choice | the chip changes |
| something the instrument did | THE SAY: `TAKE 5.2S`, `SNAP - WHOLE BUFFER`, `SAVED 6`, `RECALL 4 - SAME`, `TAPE FULL - 60 S` |
| something refused | THE SAY, with the reason and the cure: `T2 FEEDS T1 - SEND OFF`, `FADE ON 3: HOME FIRST` |
| nothing can sound | the middle of the stage, in the voice of `EMPTY - K2 REC` |

## 3. The pages

Nothing a player reaches today is lost. Every key and encoder below drives the same
params as today unless the row says "moves". Section 4 lists what moves.

### 3.1 TAKE

Mock-ups: `take_rest`, `take_edit`, `take_rec`, `take_wait`, `take_onbar`, `take_erase`,
`take_src`, `take_empty`. Animations: `take_rec`, `take_land`.

- **The stage is the take, not the buffer.** It shows the recorded material from its
  start, 8 s at least, so a first pass fills the stage from the left. This is the law the
  tape has (`deck_view`). The floor is THE MAP: where that sits in the 60 s.
- The take's picture needs finer bins for this: 1024 for each track (the tape's
  `DECK_BINS`), where it has 128 today.
- Inside the window the wave is at VAL, outside at LAB. The window is two brackets at
  HAND. The bracket a knob moves is 2 px thick and the other one drops to VAL.
- THE NEEDLE is the track's read head. THE FLAG, hollow, is where the next pass writes:
  at the start for a new take, at the play head for an aligned overdub, at the write head
  for a free one. This is the 67th change's mark with a shape of its own (notes 30 and 34).
- **Title row.** At rest there is no chip: nothing records. A tag names the SOURCE of the
  next take (`IN`, `T1`, `MIX`). Quiet words: `UNDO` (there is a take to go back to),
  `DUB` (overdub is up), `ON SND`, the clock's rule, the window lock (`1 BAR`). The state
  word is the window's length (`6.2S`).
- **While it records**: the chip `REC`, the source tag, `THEN 2` for a one-shot chain. The
  flag is solid and sweeps. The floor becomes the stereo input meter with the clean zone
  marked over it. The count is at 2x at the bottom right, where the value pop lives: the
  big number is always in that corner.
- **Armed and waiting**: `REC` is a tag, not a chip. On sound, the count's place says
  `WAIT` and a tick on the meter is the threshold: the meter crosses it and the pass
  starts. On the clock, the count's place is four pips that fill to the bar line.
- **The erase** (K1+K3 held): the hatch fills the wave from the left in step with the
  footer's ring. When it is full the take is gone.
- **Hands.** E2 START, E3 END, K1+E2 MOVE, K1+E3 SRC, K2 REC, K3 SNAP (hold UNDO),
  K1+K3 held ERASE. All as today.
- **Proof.** A closed pass lands (`take_land`) and says `TAKE 5.2S`. SNAP, UNDO and a
  refused source say their sentence.

### 3.2 VOICE

Mock-ups: `voice_play`, `voice_erode`, `voice_grain`, `voice_grain_held`, `voice_warp`,
`voice_pv`, `voice_cloud`. Also `voice_in_writing`, `voice_in_locked`, `voice_cloud_in`,
`voice_empty`, `voice_off`, `voice_pick`, `voice_pick_in`. Animations: `voice_play`,
`voice_grain`, `voice_warp`, `voice_pv`, `voice_cloud`, `voice_in`, `voice_change`,
`voice_pick`.

Kept from the first review: one chip in place of the rail, the tag for the source and
the quiet words. Also one state word, the picker, the write flag and the POS line.

Changed from the first review:

- **The stage is the window**, drawn from the real take. The first review kept today's
  sine. Now every voice is drawn on the sound it plays, and the needle crosses the whole
  stage once a loop. THE MAP on the floor shows the window in the buffer.
- **Each voice has a picture that says how it reads the take.**
  - PLAY: the take solid at VAL, and a comet behind the needle. With erosion the take
    loses pieces and the state word is `GEN 3`.
  - GRAIN: the take lies at RAIL and the grains are the bright thing. Today's
    `grain_cloud` keeps its law (size, density, spray, pan).
  - WARP: four lens-shaped windows overlap round the head. The one that reads is at HAND
    and holds its piece of the take at VAL. WINDOW is their width, RANDOM their scatter.
  - PV: the take as columns 4 px apart. The columns at the head are bright and restless.
    A held head keeps them restless: the sound goes on while the place stands.
  - CLOUD: soft blocks of 1 to 4 px that swell and fade.
  - GRAIN on the input: the ring with the flag, the fresh input bright behind it, the POS
    line from the grains to the flag. Locked: the flag is hollow and the ring is a take.
  - CLOUD on the input (later): the same ring with CLOUD's blocks (`voice_cloud_in`). The
    picker already shows `SRC TAKE IN` for CLOUD, so its build moves nothing.
- **A voice change is drawn as it sounds**: the old picture fades under the new one for
  5 frames.
- OFF and an empty track have no white on the page: the chip is a dim tag.
- WARP's E2 word is `WIN` (WINDOW met K3's new word VOICE in the footer).

**Hands.**

| Control | Today | Design |
|---|---|---|
| K3 tap | next voice | next voice |
| K3 hold | focus to the next track | THE PICKER. E3 turns the wheel. In GRAIN (later CLOUD) E2 picks the source. The voice changes once, at the release. K1 closes it with no change |
| K2 | FRZ, HEAL in PLAY on track 1 | the same. `LOCK` on the input |
| E2, E3 | by voice | the same. On the input: E2 SIZE, E3 POS (the user's decision) |
| K1+E2, K1+E3 | by voice | the same |

Room for doc/dev/s4-build-plan.md: `REV`, the scale's name and `AMP` (grain randoms) and
`FB` with the delay's division (LIVE's second version) are quiet words after the chip.

### 3.3 TRACKS

Mock-ups: `tracks`, `tracks_level`, `tracks_sends`.

Kept from the first review: the row law, the white cell, the wider level bar, `EMPTY` as
a word. Changed:

- **The pan has a column** (2.6). Centred, its pip is at LAB.
- **The sends (K1 held) keep the four rows.** The cell and the voice stay, and the strip,
  pan and bar columns become six cells: 1 2 3 4, a hairline, D R. The column heads sit on
  the floor. The cursor is a white frame. A send into an effect whose WET is 0 is hollow,
  as today. The amount reads in the footer (`AMT.40%`), so no pop covers the heads.
- The source of a copy shows `C` in its cell (`tracks_level`).

Hands: E2 TRACK, E3 LEVEL, K1+E2 TO, K1+E3 AMT, K2 MUTE (hold SOLO, ON for a track that is
off), K3 next voice (hold OFF). All as today. K3's word is `VOICE`.

### 3.4 TAPE

Mock-ups: `tape`, `tape_rec`, `tape_nosound`, `tape_silent`, `tape_empty`. Animation: `tape`.

- **The stage is the tape between its two reels.** The reels stand at the two ends and
  the loop is the strip between them, zoomed onto the loop as today.
- The reels turn at the rate, backward in reverse, and stand under STOP, as today. New:
  the pack of tape moves from the left reel to the right one as the loop goes round.
- THE NEEDLE is the head. While a pass records it is THE FLAG, with the fresh sound bright
  behind it. The floor is THE MAP: the loop in the 60 s.
- **Title row.** The chip is `PLAY` or `REC`. A tag always names the source of a pass:
  `WET`, `DRY`, or the blend. Quiet words: `REV`, `DUB`, `FRZ`. The state word is the
  loop's length.
- A tape that plays unheard is drawn at LAB, its chip is a dim tag, and the state word is
  `SEE MASTER`. `NO SOUND - K1+E3 SOURCE` is the say, for as long as it is true.
- Hands: E2 RATE, E3 LOOP, K1+E2 PRE, K1+E3 SOURCE, K2 REC, K3 REV, K1+K3 held ERASE. All
  as today.

### 3.5 The effects: FILTER, EFFECT, DELAY, REVERB

The four pages become one family. A player finds an effect by the chain and shapes it
the same way on each page.

| | FILTER | EFFECT | DELAY | REVERB |
|---|---|---|---|---|
| Belongs to | the focused track | the focused track | all tracks | all tracks |
| Chip | the type: `LP` | the two types in series: `CHORUS > ECHO` | its time: `300MS`, `1/8.` | its decay: `2.4S` |
| Chain | F | 1 or 2 | D | R |
| Stage | the curve | one wire through two slots | the echoes | four rooms |
| Floor | the frequency rail | each slot's two knobs as bars | the sends row | the sends row |
| E2, E3 | CUTOFF, RESO | AMOUNT, RATE | WET, FEEDBACK | WET, DECAY |
| K1+E2, K1+E3 | DRIVE, CRUSH | AMT 2, RATE 2 | TIME, SYNC | SIZE, DAMP |
| K2 (a throw) | OPEN | ON | INF | WASH |
| K3 tap | next type | next type | KILL | BLOOM |
| K3 hold | the picker | the picker | THE SEND (the 122nd change; KILL while held is `throw_kill`) | THE SEND (BLOOM while held is `throw_bloom`) |
| Off | the curve is flat at the top | the wire is flat | flat and dim, a dim tag | flat and dim, a dim tag |

**THE CHAIN** is the map of the family. On FILTER it shows that slot 1 is on and that the
track sends to the delay. On DELAY it shows whether the focused track reaches the delay
at all. The pages sit in the chain's order under E1.

**FILTER** (`filter`, `filter_color`, `filter_open`, `filter_pick`, animation `filter_open`).
- The curve, the node and the stairs and grit of CRUSH and DRIVE stay as built.
- The spectrum under the curve moves only while the track sounds.
- `DRIVE` and `CRUSH` are quiet words while they are up, so the K1 layer is never hidden.
- OPEN keeps the carved curve as a ghost at LAB until the second tap.
- K3 held is the picker (LP, HP, BP). Moves: K3 held was "next track".

**EFFECT** (`effect`, `effect_slot2`, `effect_one`, `effect_reson`, `effect_flange`,
`effect_off`, `effect_pick`, animation `effect`).
- **One wire runs through two slots.** Slot 1 bends it at x 2 to 59 and slot 2 at x 68
  to 125. A slot that is off lets the wire through flat. Each type keeps today's drawing,
  at half the width.
- **THE TEN PICTURES (the 125th change).** Each half is the track's sound, a bar every
  2 px, newest at the left, about 1.9 s across, and each type draws its own figure on it
  (`M.FX.PIC[type]`): CHORUS two copies between the bars a quarter turn apart, FLANGE a
  comb of notches whose spacing sweeps, WOBBLE the sound weaving with no dry sound, RESON a
  string as long as the note that each hit lifts, RING lobes above and below the middle,
  ECHO the sound and its repeats stepping right and dimming, PITCH the outline lifted or
  dropped by its step, SHIFT stripes that climb, VOWEL a mouth as open as F1 and as wide
  as F2. One language: 1 px strokes on the 2 px grid, mirrored about y 33; the dry sound
  at VAL dimming as it ages, what the slot adds at HAND, what it takes away a RAIL ghost.
  AMOUNT is the figure's depth and its light (at 0 every picture is the plain bars), RATE
  its speed or spacing, on the slot's own phase (`M.FX.PH[track][slot]`), which stands
  still while the track is silent. A type change crossfades the two pictures on THE FADE;
  each track keeps its own types and phases, so a focus change shows the new track at once.
  Every type reads what comes into its slot (ECHO in slot 2 repeats slot 1's result), over
  `M.FX.NX` bars, more than the half draws, for the oldest echo.
- The title row is the same series in words. The slot in the hand is the white chip, the
  other one is a tag, and an off slot is a dim tag.
- The floor: under each slot two bars, amount and rate, in the footer's order. The bars of
  the slot in the hand are at VAL with HAND ticks.
- K1 held moves the hand to slot 2: its chip turns white and the footer reads AMT 2 and
  RATE 2, as today.
- **K3 held is the picker, and E2 in it picks the slot.** The second slot's type has a
  key at last. A slot is turned off by picking OFF.
- A silent track draws every slot as OFF: the sound flat at RAIL (the 126th change).

**DELAY** (`delay`, `delay_sync`, `delay_inf`, `delay_nosend`, `delay_off`, animation `delay`).
- The echoes stay: the onset and the taps, spaced by the time and falling by the real
  feedback. The base line has a tick at each second.
- **The light walks the echoes** at the delay's own time while a track that sends is
  sounding. With no sound going in, the taps rest at LAB.
- `INF`, `KILL` and `>REV` (the echoes go into the reverb) are quiet words.
- The floor is THE SENDS ROW. With no send open the stage says `NO SEND - K3+E2`.

**REVERB** (`reverb`, `reverb_shimmer`, `reverb_small`, `reverb_off`, animation `reverb`).
- The four squares of the 18th change become **four rooms as wide as the screen**. Their
  laws stay. Each is denser than the one inside it. SIZE is their size. DECAY is how
  long each glows after the pulse reached it. DAMP is a second dim line on the outer two.
- The inner room is the brightest: a ring's top level falls by 2 for each step out.
- The shimmer is motes that climb through the room.
- The tracks leave the corners for THE SENDS ROW, the same as DELAY's.

**The sends from where they are heard.** In the mix pop on DELAY and REVERB, E2 is the
focused track's send into that page's effect.
See `mixpop_send` and `anim_mixpop`. K1 held, E1
picks the track, E2 sends it. The grid on TRACKS stays for the sends between tracks.
DECISION 1.

**THE SEND (the 122nd change).** The user, after playing the 110th change: the send into
DELAY and REVERB "would be a little easier. It's a bit hidden" (K1+E1, then E2). The
brief suggested K1+E2 on a live sends row. K1+E2 is TIME on DELAY and SIZE on REVERB, so
that gesture would hide a sound knob to show another. K3 held is THE PICKER on six pages
already (VOICE, TRACKS, FILTER, EFFECT, MOTION, SCENE), so on DELAY and REVERB it is the
picker of the sends:

- K3 held: E2 is a track's send into this page's effect, heard at once. E3 walks the
  track, the focus first, and the focus lands on it at the release. K1 puts the sends back
  and closes it, as every picker does.
- It draws no wheel: the page stays, so the echoes or the rooms answer as the send rises.
  The floor's row holds the track in the hand (a white cell, its bar at HAND), and the
  title row says what is sent (`T2 INTO DELAY 30%`, strings built once).
- A turn of E2 or E3 while K3 is down opens any picker at once, so `K3+E2` is one gesture
  and the hold's wait (`TAP_FRAMES`) is only for a hold with no turn. The release then
  closes it and does not tap.
- A tap of K3 is KILL or BLOOM as before. Their hold (the throw while held) stays a param,
  `throw_kill` and `throw_bloom`, for MIDI. K2 stays INF or WASH inside it (one row: no
  NEXT).
- The invitation names it: `NO SEND - K3+E2`. The first send (the 112th change) and the
  mix pop's E2 stay.

### 3.6 MASTER (was MIX)

Mock-ups: `master`, `master_tape`, `master_input`. Animation: `master`.

Kept from the first review without change, on the new columns:

- IN with its two ways out as words, and a stereo meter.
- ENG and TAPE with what each holds and its real gain.
- The crossfade handle between the two gain bars.
- OUT with a stereo meter and the level bar.

K1 held shows MON and DRY as two wide bars and the two sentences.

Hands: E2 MIX, E3 OUT, K1+E2 MONITOR, K1+E3 DRY/WET, K2 ENG, K3 TAPE. All as today.

### 3.7 PADS

Mock-ups: `pads`, `pads_play`, `pads_chop`. Animation: `pads`.

Kept from the first review: the chip `PAD 3` with its sound lock, and `KEYS` and the
voice pips at the right. Also the take as eight tiles with real edges, the numbers and
the sequencer row. Added: a tile is at HAND for the one frame of its hit, then at VAL while it rings.

Hands: E2 SLICE, E3 PITCH, K1+E2 VOICE, K1+E3 RELEASE, K2 PAD, K3 ROUTE. All as today.

### 3.8 MOTION

Mock-ups: `motion`, `motion_mods`, `motion_rec`, `motion_armed`, `motion_empty`.
Animation: `motion`.

- **Title row.** The chip is the loop's state: `PLAY` or `REC`. Armed with no move yet,
  `REC` is a tag and the words say `MOVE A KNOB`. Stopped, it is a dim tag. A quiet word
  is the pass length (`2 BARS`, `FREE`). The state word is the loop (`LOOP 4.0S`), or
  `EMPTY - K2 ARM`.
- **Three rows on the row law**, the lanes first and the four modulators after them. A
  bar at x 126 shows where the three rows are in the stack. Today four rows fit, so one
  row less is seen at a time.
- **A lane**: the cell is the track its knob belongs to (`-` for a shared knob), the word
  is the knob's short name, and the strip is its curve over the loop. The loop's head is
  one needle across all the lanes. A pass records: the lane a hand moves is written at
  HAND behind the head. The rest of that lane is drawn only behind the head.
- **A modulator**: the cell is its track, the word is `1>CUT`, and the strip is its wave,
  as high as its depth, with a dot that rides it at its rate. An off modulator is a
  hairline.
- **A follower** (FOLLOW, doc/dev/s4-build-plan.md): the strip is its level as a bar, and the
  track it listens to is a word at the strip's end (`T2`, `IN`).
- Hands: E2 LANE, E3 DEPTH, K1+E2 LENGTH, K1+E3 PASS. On a modulator: E3 DEPTH, K1+E2
  PERIOD, K1+E3 TARGET. K2 REC, K3 PLAY, K1+K3 held ERASE. All as today.

### 3.9 SCENE

Mock-ups: `scene`, `scene_fade`, `scene_chain`, `scene_saved`, `scene_orbit`,
`scene_empty`. Animation: `scene_fade`.

Kept from the first review: the tempo and the quantize word in the title row, and the
bank of tiles. B is the white tile and A is a bar under its cell. The fade has A and B
at 2x and a bar that grows behind the handle. Changed:

- **The scene that plays wears a black ring inside its tile.** The first review put a pip
  over the cell, which read as a line under `BPM`.
- The chain's next slot has a 4 px line over its cell at VAL.
- A tick under the rail marks the middle, where the switches cross. The words
  `K1+E3 FADES` leave the screen: with K1 held the footer names FADE. DECISION 2.
- The orbit: the chip `ORBIT`, and the handle moves by itself.
- A capture or a recall says its sentence in THE SAY.

Hands: E2 A, E3 B, K1+E2 TEMPO, K1+E3 FADE, K2 RCL (hold PEEK), K3 CAP, K1+K3 held ERASE.
All as today.

### 3.10 The opening

Mock-up `opening`, animation `opening`. 24 frames, as today, and any key or knob ends it.
Four bars rise. The name lands on them. Then the bars fly up in 4 frames and become the
four track cells of the header, and the first page is under them.

## 4. What moves, and where it went

| Today | In the design |
|---|---|
| K3 held on VOICE, FILTER, EFFECT: focus to the next track | The picker. The next track is on K1+E1 (every page) and TRACKS E2 |
| The second effect slot's type: PARAMS only | EFFECT, K3 held, E2 to slot 2, E3 the type. PARAMS too |
| LIVE as a seventh voice | GRAIN with the source IN: VOICE, K3 held, E2. E2 SIZE, E3 POS |
| A send into the delay or the reverb: TRACKS, K1+E2, K1+E3 | The same, and the mix pop's E2 on DELAY and REVERB |
| The pan: PARAMS, MIDI, a modulator | The mix pop's E2 on every other page. TRACKS shows it |
| The page named MIX | MASTER |
| `K1+E3 FADES` on SCENE | The footer's word FADE under K1 |
| `SILENT / SEE MIX` on TAPE | The state word `SEE MASTER` |
| `NO SEND - TRACKS K1` | `NO SEND - K3+E2` (the 122nd change; `NO SEND - K1+E1 THEN E2` from the 99th) |
| Messages in four places | THE SAY |

Every param id stays. The new state is transient (`ctx.pick`, `ctx.mix_pop`, `ctx.land`),
like the pad cursor. The fold adds four params (`grain_src` and its `t<n>_` twins).

## 5. Room for doc/dev/s4-build-plan.md

| Item | Where it lands in the design |
|---|---|
| the mix from any page | THE MIX POP. It is step 97 of the revamp (section 6) |
| every throw is a param | no screen. The title row's HAND words show a throw from MIDI too, because they read the params |
| FOLLOW from any track | MOTION's follower row: the level bar and the source word |
| scenes that chain | SCENE's state word (`NEXT 3`) and the line over the next slot |
| copy a track | TRACKS: `C` in the source's cell. The say reads `T1 > T3 COPIED` |
| three grain randoms | VOICE's quiet words `REV`, the scale, `AMP` |
| LIVE, second version | VOICE's quiet words `FB` and the division, on GRAIN with the source IN |

## 6. The build plan

### 6.1 The order

One commit and one change number for each step. Each commit holds its changelog entry,
its row in CLAUDE.md's table, doc/manual.md with its pictures, and the generated files
(`lua test/controls.lua`, `lua test/amalgamate.lua`). Steps 91 to 103 are Lua only: no
RESTART, and the count stays 199.

| Change | Step | Files | What changes |
|---|---|---|---|
| 91st | THE KIT | new `lib/mui.lua`. lib/mpages.lua, four.lua (one include, one `init`) | The five greys, `tag`, `say`, `title_row`, `map`, `needle`, `flag`, `stereo`. Also `level_bar`, `row`, `chain`, `sends_row`, `picker`, the two ease tables, the string tables. No page calls them yet |
| 92nd | THE CHROME | lib/mpages.lua (`draw_header`, `draw_tracks`, `draw_page_flash`, `draw_big_value`, `draw_splash`, `page_title`), four.lua (`PAGES`: MIX's title) | MASTER, the page pop with its dots, the value pop's leave, the opening's flight, THE SAY as `M.say(str)` with `C.say_at` |
| 93rd | TAKE | lib/mpages.lua (`waves` at `DECK_BINS`, `update_wave`, `body_TAKE`, `take_top_row`). four.lua (`ctx.land`, `take_say` to `M.say`). lib/mwav.lua and lib/mgrid.lua where they read the 128 bins | The view law, the map, the flag, the landing, the count from a table |
| 94th | VOICE and the picker | lib/mpages.lua (`body_VOICE`, `mode_rail` and `VOICE_RAIL` go), four.lua (`KEYS.VOICE`, `T_KEYS[n].VOICE`, `enc`, `enc_param`, `key`, `ctx.pick`, `ctx.menu_keys`) | The chip, the textures on the window, the cross, K3 held |
| 95th | THE FOLD | four.lua (`grain_src` and twins, `VOICE_FACE`, the load shim, the mode sent to the engine), lib/mpages.lua, lib/mgrid.lua, lib/mscenes.lua, lib/mmotion.lua | LIVE leaves the list. GRAIN on IN draws the ring |
| 96th | TRACKS and MASTER | lib/mpages.lua (`body_TRACKS`, `route_grid`, `body_MIX`, `vu`, `M.mix_input`) | The row law, the pan, the sends on the rows, the master section |
| 97th | THE MIX POP (the build plan's 91st) | as doc/dev/s4-build-plan.md section 2, with `M.draw_mix_pop` drawing the 96th's rows, and E2 the pan | |
| 98th | FILTER and EFFECT | lib/mpages.lua (`body_FILTER`, `body_EFFECT`, `fx_wave`, `fx_stroke`), four.lua (`KEYS.FILTER`, `effect_keys`, `T_KEYS`, the picker's two lists) | The chain, the ghost, the wire through two slots, K3 held |
| 99th | DELAY and REVERB | lib/mpages.lua (`body_DELAY`, `body_REVERB`, `spc_frame`, `spc_onset`), four.lua (`enc_param`: the pop's E2 on these two pages) | The time chips, the walking light, the wide rooms, the sends row, the send in the pop |
| 100th | TAPE | lib/mpages.lua (`body_TAPE`, `tape_say`, `src_flag`) | The reels at the ends, the pack, the map, the tag |
| 101st | PADS | lib/mpages.lua (`body_PADS`) | The tiles, the hit frame |
| 102nd | MOTION | lib/mpages.lua (`body_MOTION`, `lfo_row`) | The title row, three rows, the shared needle |
| 103rd | SCENE | lib/mpages.lua (`body_SCENE`, `dotted_box` and `slot_brackets` go) | The bank, the ring, the fade |

Each page step can ship alone: an old page next to a new one works, because the header
and the footer do not change shape.

### 6.2 The seven items of doc/dev/s4-build-plan.md, renumbered

| Was | Is | Item | Count after |
|---|---|---|---|
| 91st | 97th | the mix from any page (inside the revamp) | 199 |
| 92nd | 104th | every throw is a param | 199 |
| 93rd | 105th | FOLLOW from any track | 199 |
| 94th | 106th | scenes that chain | 199 |
| 95th | 107th | copy a track | 199 |
| 96th | 108th | three grain randoms (engine, plugin, Lua) | 211 |
| 97th | 109th | LIVE, second version (engine, Lua) | 211 |

Built on the new pages, that plan's text changes here:
- Section 2 (the pop): the framed box, the 48 px bars and the `>` go. The rows are the
  96th change's. E2 is the pan, and the send on DELAY and REVERB.
- Section 4 (FOLLOW): `lfo_row` is the 102nd change's row. The source word is drawn.
- Section 5 (chains): "measure against the centre cue" goes. Add the line over the next
  slot.
- Section 6 (copy): `C` goes in the number cell, not at x 14.
- Sections 7 and 8: "measure against the mode rail" goes. The words are the title row's.
  `ctx.LIVE_ALT` is the K1 pair of GRAIN with the source IN.

### 6.3 The 200 locals

lib/mpages.lua and four.lua are at Lua's limit of 200 locals in the main chunk.

- The kit is a new module, `lib/mui.lua`, included in four.lua as the others are
  (`local Mui = include "lib/mui"`). That is one new local in four.lua, so free one first.
  Fold two that stand together into one table. `REC_THEN` and `REC_LAST` are such a
  pair in lib/mpages.lua, and four.lua has such pairs too.
- `include` has no cache. mui is handed the font and `ctx` through `Mui.init(ctx)`, and
  mpages receives the instance as `ctx.ui`. mpages never includes it.
- In mpages, a page reaches the kit as `U.say`, `U.row`. `U` takes the place of one local
  that the kit makes useless (`dotted_box` at the latest by the 103rd, and `mode_rail` by
  the 94th: bind `U` in the step that frees one, and use `C.ui` until then).
- Everything else new is a field of `M`, `U` or `ctx`. No new `local` at chunk level in
  the two files.
- A function above a local's declaration reads that name as a global. The amalgamated
  build inlines mui: `lua test/amalgamate.lua` must list it, and test_control's freshness
  check will say so.

### 6.4 The tests

| Test | What to do |
|---|---|
| The render suite, 91st | All five variants byte for byte as before, source and single file. The kit draws nothing yet |
| The render suite, later steps | Only the step's own pages change. Say the new shot count in each change (the build check prints it). New shots: the picker (three pages), the ring writing and locked, the mix pop (pan and send). Also the landing's three frames, the sends on rows, the page pop |
| test_screen 1, 5, 9, 11 (the header) | Must hold unchanged through every step |
| test_screen 2 (the erase arc), 8 (a held key's word) | Hold. Add: K3 held on VOICE shows the picker only after `TAP_FRAMES`, and the footer's word is still `VOICE` before |
| test_screen 3 (the GRAIN cloud follows its knobs) | Rewrite its box for the window stage. Keep its promise: size, density and spray each change the pixels on the same frame |
| test_screen 4 (one blink) | Hold, and extend to every new chip and tag: steady on every phase |
| test_screen 6 (PADS's sequencer row) | Rewrite for y 51 to 53. Add: after a chop, the tile edges are the cuts |
| test_screen 7 (EFFECT off is flat, on moves) | Rewrite for the wire: both slots off is one flat line, a slot that is on moves between two frames, a silent track is dim |
| test_screen 10 (numbers stay on the screen) | Extend to the count table at 60.0S and every chip of DELAY (`1/16` to `1 BAR`, `2000MS`) |
| test_screen 12 (SCENE names both ends) | Rewrite for the 2x ends. Keep the three promises: both ends named, A kept mid-fade, the widest labels clear of the rail |
| test_screen 14 (TAPE says what a pass records) | Rewrite: the tag is there in every state, and the say holds while the source is silent |
| test_screen C11 (a hollow send) | Rewrite its cell positions for the rows. Keep the promise and the one-second sentence, now in the say |
| test_screen, new | The chain: on each of the four pages its own stage is at HAND, and a stage with its param on is lit. The sends row: a bar's width follows its send. Nothing white on VOICE OFF, DELAY at wet 0, an empty track. A landing never hides a state: frame 1 already has the brackets' true window in the map |
| test_screen, new: the cost | Count the stub's `rect`, `line` and `circle` calls for each body. None above today's FILTER |
| test_screen, new: no garbage | With the collector stopped and a screen of no-ops, 30 redraws of each page leave `collectgarbage("count")` where it was. If the stub cannot be made silent, read the count around the body alone |
| test_control | K3 tap still cycles (three pages). K3 held with E3 commits once at the release: count the engine's mode calls. K1 aborts. E2 and E3 under a held K3 move no param of the page. The hold no longer changes the focus. On EFFECT, E2 in the picker reaches `effect2`. The fold's cases. The mix pop's cases of doc/dev/s4-build-plan.md, with E2 on the pan, and on `fx_dly` on DELAY and `fx_rev` on REVERB |
| test_control, the lists | `grain_src` and twins classified. Group counts. The single file fresh. doc/controls.md fresh |
| The three Exquis runs | Every step. PADS and TAKE change pixels only |
| test_screen F (the 121st change) | THE FADE read over frames: a chip goes out 11 7 3 0 and lights 3 7 11 15, a pill is white at once and goes out 11 7 3 0, STOP sinks VOICE, the invitation rises. THE SIGNAL reaches slot 1, then D three frames later, never a shut R; THE FLOW moves; every beat of THE BAR flashes |
| The cost of a motion (the 121st change on) | The offscreen renderer with Lua 5.3, the screen of no-ops, the least of three runs of 3000 redraws a page (a bench outside the repo). The 121st change: the twelve pages' mean 145.2 us a frame against 142.7, DELAY +8.3, REVERB +7.8, FILTER +5.8, SCENE +2.7 |

For every step: `LUA53=~/lua53/lua-5.3.6/src/lua lua test/check.lua`, then look at every
changed shot. A redraw error on the device is a black screen.

### 6.5 The risks

- **The take's picture at 1024 bins** (93rd) is the one change under the screen. Every
  reader of the 128 bins must be found first: `body_TAKE`, `body_PADS`, the PSET's saved
  strip, `fill_wave_bins`, lib/mgrid.lua, lib/mosc.lua. `paint_bins` and `wave_lane`
  already take any length. A PSET written with 128 bins must still load: stretch it.
- **A wave drawn 124 columns wide on three pages** costs what TAKE costs today. The two
  textures of a voice change double VOICE's cost for 5 frames. The cost test decides.
- **The picker** is a third meaning of an encoder under a held key. `enc` tests it first.
  The value pop must not show for a param the turn did not move. K3's throws on DELAY and
  REVERB keep their hold, so the picker is on three pages only: the manual must say so.
- **`string.format` in the redraw path** is there today (TAKE's count, TAPE's seconds,
  MOTION's loop). The tables that replace it must cover the whole range, or a page shows
  nil as a black screen.
- **HAIR against RAIL** (levels 1 and 2) carries meaning: an empty bar against a travel.
  Nobody saw it on the OLED. Deploy the 96th alone and look. If the two do not separate,
  RAIL goes to 3 in the kit, in one place.
- **A chip that never moves can burn in.** The idle dim covers it, as it covers the header.
- **One row less on MOTION.** With many lanes the list scrolls sooner.
- **The reverb's rooms** were never seen by the user as squares either. The wide rooms
  are a new picture of the same laws: show the user `reverb.png` before the 99th.
- **A shared working tree.** Stage only your own hunks, and build `dist/` in a clean export.
- **The mock-ups use a made-up take.** Real takes have silence and clipping. Look at each
  page with an empty, a short and a full buffer before the deploy.

## 7. The first review's designs: kept and changed

| Page | Kept | Changed |
|---|---|---|
| VOICE | the chip, the tags, the state word, the picker, the ring's flag and POS line | the stage is the window on the real take. Each voice has a new picture. The cross and the map are new. The picker's lines are 11 letters at most |
| TRACKS | the row law, the white cell, `EMPTY` as a word | a pan column, a 36 px bar, the sends drawn on the rows |
| MASTER | all of it | the columns of 2.6 |
| The mix pop | the rows over the page | its strip column shows what E2 turns (the pan, or the send) |
| SCENE | the bank, the fade | the ring for the scene that plays, the middle tick, no cue words, the say |
| PADS | all of it | the hit frame |

## 8. The mock-ups

All in `doc/dev/ui-design/`, 128 x 64 at 4x. The names are those in section 3, with `.png`.
The animations are `anim_<name>.gif`. `mock.lua` and `mock2.lua` draw them and
`sheets.py` builds the PNGs, the GIFs and the two sheets.

## 9. Decisions for the user

1. **The mix pop on DELAY and REVERB**: E2 is the track's send into that effect (this
   design), or the pan as on every other page.
2. **SCENE's cue `K1+E3 FADES`** leaves the screen (this design), or stays under the rail.
   It was C12 of doc/dev/signature-workflow.md.
3. **EFFECT's bare knobs stay on slot 1** and K1 reaches slot 2, as today (this design).
   The other way: the slot picked in the picker stays in the hand, which needs a new
   param `fx_slot`.
4. **TRACKS, K3 held stays OFF** (this design), or becomes the same picker as on VOICE.
5. **The reverb as four wide rooms** in place of the four squares.
6. **MOTION shows three rows**, with a title row, in place of four without one.
7. **The take's picture at 1024 bins** for the zoomed stage, with the PSET stretch.
8. **The order**: the thirteen steps of 6.1, then the six of 6.2. TAKE and VOICE come
   first because the user named them.
