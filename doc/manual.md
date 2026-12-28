# four: the full guide

four is a four-track live sampler for [norns](https://monome.org/docs/norns/). The
[README](../README.md) is the short version. This guide has every page, its pictures and
the details.

![The twelve pages of four](ui/four.png)

Each track has its own take of up to 60 seconds, its own voice, filter, colour and two
effects. A track can send to the other tracks, to the delay and to the reverb. Three keys
and three encoders reach everything. A grid is welcome and never needed. Every parameter
maps to MIDI.

four is in active development. It is built, measured and played on a norns shield with a
Raspberry Pi 4.

## Requirements

- A norns with current software. four is tested on a norns shield with a Raspberry Pi 4.
  The README lists what is not tested yet.
- A sound at line level on the norns input.
- Optional: a MIDI controller, a USB typing keyboard, a crow.
- Optional: a grid. A monome grid and a Launchpad Mini MK3 work directly. Other Launchpad
  and APC models work through [midigrid](https://github.com/jaggednz/midigrid).

four needs nothing else. It ships its own plugin, and it uses JPverb (sc3-plugins) when
it is there. Without the plugin, four plays stock versions of its voices and effects, and
CLOUD uses MiClouds (mi-UGens) if it is installed, or else GRAIN.

## Install

In maiden, type this line:

```
;install https://github.com/Alejo-end/four
```

Then do SYSTEM > RESTART and pick four in SELECT.

The `FourStretch` plugin holds the instrument's own stretch, grain, delay, reverb and
Clouds code. The repo ships it, built on a norns shield with a Raspberry Pi 4, in
`ignore/plugins/`, and it installs itself while the norns starts: the SYSTEM > RESTART
after `;install` puts it in place, and the log says
`four: installed the FourStretch plugin at startup`. When four loads, the SuperCollider
log says `four: FourStretch on` and `four: CLOUD is FourCloud`. If four's screen says
`PLUGIN INSTALLED / SYSTEM > RESTART`, four installed it at load instead (after an update
without a restart): do the restart, and until then four plays its stock voices. To build
the plugin yourself, see [ugen/README.md](../ugen/README.md).

## First session

1. Plug in your gear. On TAKE, press K2, play a phrase and press K2 again. The take loops
   back dry. The small diamond beside the title means that you hear the recording exactly.
2. Turn E2 and E3 to move the edges of the loop.
3. Turn E1 to VOICE. K3 steps through PLAY, GRAIN, WARP, PV and CLOUD. Hold K3 for the
   picker, where GRAIN can also take the live input. The picture is the voice's own
   mechanism.
4. FILTER and EFFECT start at zero. Turn them up.
5. DELAY and REVERB are silent until a track sends to them. On either page, hold K3 and
   turn E2. Or on TRACKS, hold K1 and open the send D or R of the track.
6. Hold K1 and turn E1 two clicks to pick track 2. TAKE now records into track 2. TRACKS shows the
   four tracks together.
7. On SCENE, K3 keeps the whole sound in a slot. Change everything, then hold K1 and turn
   E3 to fade toward the stored scene.
8. Two moves work on every page. K1 plus K2 stops and starts all sound. A tap of K1 plus
   K3 turns all effects off.

| | |
|---|---|
| ![TAKE, empty](ui/take-empty.png) | ![TAKE, recording](ui/take-rec.png) |
| An empty track asks for a take: K2 records, K3 loads a file. | K2 records. The flag writes, the count runs at the top right, and the two thin lines at the bottom are the input. |

## Controls

Every key follows one rule. A tap turns the key on, and it stays on. A longer hold keeps it
on only while you hold. A press on a key that is on turns it off.

| Control | Action |
|---|---|
| E1 | Change the page. The name of the page shows large for a moment. |
| E2, E3 | The two knobs of the page. The value shows while you turn. |
| K1 | Hold for the second pair of knobs. |
| K2, K3 | The two keys of the page. The foot of the screen names them. |
| K1 + E1 | The mix: the first click shows the four tracks over the page, the next ones pick track 1 to 4. While K1 is down, E3 is that track's level and E2 its pan (on DELAY and REVERB, its send into that effect). Each row shows its level in dB at the end of its bar, and the pan reads `PAN R12` while E2 turns. Let go of K1 to close it. On TRACKS, K1 + E1 picks the track. |
| K1 + K2 | Stop or start everything. Every head resumes in its place. |
| K1 + K3 | Tap: all effects off and every filter open (DRY). Tap again: the effects come back. Hold for a second: erase what the page holds. |

[doc/controls.md](controls.md) holds the full map of each page. It is generated from
the code.

## Pages

| Page | What it does | K2 | K3 |
|---|---|---|---|
| TAKE | Record a sound and set its loop | record | snap the loop, hold: undo |
| VOICE | How the track plays the take | freeze (heal in PLAY) | next voice, hold: the picker |
| TRACKS | The four tracks: level, mute, solo and sends | tap mute, hold solo | next voice, hold: the picker |
| TAPE | A loop deck that records what four plays, or the input alone | record | reverse |
| FILTER | Low-pass, high-pass or band-pass, with drive and crush | open | type, hold: the picker |
| EFFECT | Two effects in series for the track | on | type, hold: the picker (E2 the slot) |
| DELAY | The echoes of the tracks that send to it | hold forever | kill, hold: the sends |
| REVERB | A room for the tracks that send to it | wash | bloom, hold: the sends |
| MASTER | Engine, tape and output levels. K1 held: the input's two ways out | throw the engine | throw the tape |
| PADS | The take as eight slices to play | play the slice | route notes |
| MOTION | Record knob moves, and set the eight modulators | record | play (held on a modulator: its shape) |
| SCENE | Keep a sound, call it back, fade from A to B | recall, hold: peek | capture |

TAKE, VOICE, FILTER and EFFECT edit the focused track. The header shows the focus as
1 2 3 4. The page MASTER was called MIX, and its params keep their names.

Every page answers in the same places. When a page does something (a snap, a capture, a
refusal), one sentence fills the row under the header for about a second. A knob that
turns shows its value big at the bottom right while it turns (on EFFECT the value lights
in place instead). E1 shows the page's name
with a row of twelve dots, this page as a block.

Nothing pops on or off. A thing that starts or stops sounding climbs or falls through the
greys in about a quarter of a second: the white box of a page's state, a track's number
in the header, the picture on VOICE (STOP lets it sink into its outline), a send's bar.
What is drawn is right at once; only its light follows.

### VOICE

The voice's name is the box at the top left (dim when the track is silent). The stage under
it is a small machine for each voice, drawn from the take, the read head and the knobs:

- PLAY: a playhead. The take is a comb of fine bars that runs through a white hairline at
  the head's own speed, 4 seconds of it across the stage (the whole window when it is
  shorter). A line across the take is the splice, where the loop joins. What the head just
  played is a comet behind it.
- GRAIN: a spray. The head's hairline stands in the window, and the grains leave it and
  settle over the window and the stereo field (left at the top), in lanes: DENSITY sets how
  many, SIZE how long, JITTER how far along the window, SPREAD and PAN where.
- WARP: the time stretch. Below, the windows are bells that play an even step apart and
  slide past the head, lit as they come near it; the nearest holds the piece of take it
  reads. Above, on a rail, a tick shows where each window reads: SPEED times that step
  apart. Slow, the reads crowd together; fast, they part; at speed 0 they stand in one
  place. A stem joins the read that sounds to its bell. WIN is the bells' width, RANDOM
  throws the reads.
- PV: the spectrum the head reads, low on the left, as bars with white caps on a row of
  feet. It changes as the head moves through the take, and HELD keeps it, restless. PITCH
  slides the bars along, with the unmoved spectrum as a ghost under them.
- CLOUD: light on a matrix of dots. Each puff swells, drifts and fades, and the dots under
  it brighten and grow. DENSITY sets how many puffs, SIZE how big.
- GRAIN on LIVE: the loop (below).
- OFF: the take's outline, flat and dim.

Under the stage are the two knobs the encoders turn, by name and in their units
(`SPEED +1.00X  PITCH +5ST`, `SIZE 100MS  DENSITY 20HZ`). With K1 held they are the K1
pair. A value whose knob turns becomes a white box in place, so VOICE has no value pop.
The thin line at the bottom is the 60 seconds: the window on it between two ticks, and
the head as a white tick. A change of voice crossfades the two machines. A track that is
stopped or silent lays its machine dim and still, and each track keeps its own machine's
motion. An empty track says `EMPTY - K2 REC`, and there K2 records as on TAKE (while a
pass records, K2 on VOICE stops it).

K3 steps to the next voice. Hold K3 for the picker: the voices as a wheel, with what each
one is and the knobs it brings. Turn E3 to choose, and let go of K3 to change the voice
once. K1 (or E1) closes the picker with no change. The same picker is on TRACKS, where
OFF is in the wheel.

| | |
|---|---|
| ![PLAY](ui/voice-play.png) | ![GRAIN](ui/voice-grain.png) |
| PLAY: a clean loop, exact at pitch 1. | GRAIN: a cloud of small pieces of the take. |
| ![WARP](ui/voice-warp.png) | ![PV](ui/voice-pv.png) |
| WARP: slow or fast at the same pitch. | PV: a phase vocoder. A held head is a freeze. |
| ![CLOUD](ui/voice-cloud.png) | ![GRAIN on LIVE](ui/voice-live.png) |
| CLOUD: Mutable Instruments Clouds. | GRAIN on LIVE: the loop, the flag writing. |

CLOUD is Mutable Instruments Clouds, for texture: `FourCloud` from the plugin, or
MiClouds. OFF silences the track and frees its CPU. A change of voice on a track that
plays crosses over: the sound does not stop, and the loop goes on from where it is.

GRAIN can read the line input live, with no take needed: hold K3, turn E3 to GRAIN, turn
E2 to LIVE and let go. The box `LIVE` beside GRAIN says so (this was the voice LIVE before;
`PARAMS > voice - stretch > grain source` is the same switch). The track writes the input
round its window, and the grains read behind the write head, which is the small flag. On
the stage the window is a loop with two straight runs: it is brightest where the flag has
just written and dims as it ages, and the grains leave it at the diamond, where they read,
and fly into its middle. The feedback keeps the loop lit and runs a light along a dotted
lane inside it, from the diamond to the flag. E2
is the grain size and E3 (POS) sets how far behind the flag the grains read: 0 is as near
as the grains can read, the middle is 1 second, the top is 4 seconds. Hold K1 for the
feedback (FEED, FB while it turns) and the pitch. The feedback sends the track's own grains back into its ring,
before its filter and effects, so they come round again and again; at the top the loop
still falls about 5 dB a second. A locked ring has no feedback, and on track 1 the pad
voices go into an open ring too. `PARAMS > voice - clouds > live delay sync` (and each
track's own) puts POS on the clock: 1/16 to 1 BAR, and the page says it (`WRITING FB 1/4`).
While synced, a turn of POS is put back. `scan rate` is the speed of the read against the
write head (PARAMS and MIDI): 1 follows it at the same distance, 0 stands on one place
until the ring comes round, and the values between them stretch the sound and catch up a
ring later. K2 is LOCK: nothing more is written, and the
grains go on over what the ring holds (LOCKED, the flag hollow). A locked ring is a take,
so PLAY, WARP and PV can play it. A track that holds a take starts locked, so nothing is
lost. K2 then opens it, after four keeps an UNDO copy of the take. An empty track starts
open (WRITING). The window is the ring: a shorter window is a shorter ring. The density,
spray and the other grain knobs are in PARAMS.

GRAIN (on the take and on LIVE) has three randoms in PARAMS > voice - grain, and each
track has its own in its group: `grain reverse` is the chance that a grain plays
backwards; `pitch scale` (FREE, OCT, 5TH, MIN, MAJ) snaps the pitch spread onto a scale,
and the spread is then its reach (12 st is four steps each way); `grain level rand` throws
each grain's level up or down while the cloud keeps its loudness (with the FourStretch
plugin only). A scene keeps them, a copy carries them, a modulator and a motion lane can
move the reverse and the level. VOICE names the ones that are up after the voice's box
(`REV`, the scale, `AMP`). They are in the picker too: hold K3 with GRAIN in the wheel,
and its rows stand at the right, SRC, SCALE, REV, AMP, and SYNC (the live delay sync) on
LIVE. K2 (NEXT) steps the row, E2 turns it, and the sound follows at once. Let go of K3
to keep them, or press K1 to put them back as they were.

On GRAIN with the take, hold K1 for JITTER (how far each grain's start strays) and DETUNE
(the spread of the grains' pitch). At rest the footer spells the K1 knobs out in full
(`DETUNE`, `FEED`); while one turns it reads the short word.

| | |
|---|---|
| ![GRAIN, K1 held](ui/voice-grain-k1.png) | ![LIVE, K1 held](ui/voice-live-k1.png) |
| GRAIN with K1 held: JITTER and DETUNE. | GRAIN on LIVE with K1 held: FEED and PITCH. |

In PLAY on track 1, hold K1 for erode and wear. Each pass of the loop then rewrites the
take a little darker and quieter, and GEN counts the passes. K2 becomes HEAL: it parks the
decay. Recording is never affected.

![PLAY with erosion](ui/voice-erode.png)

### TRACKS

| | |
|---|---|
| ![TRACKS](ui/tracks.png) | ![TRACKS, the sends](ui/tracks-sends.png) |
| E2 picks the track and E3 sets its level. | Hold K1: E2 picks where the track sends, E3 how much. |

Each row is one track: its number (white for the focus), its voice, its window on the
take with the head, a small wave when a modulator moves it, its pan as a pip on a short
rail, and its level. E3 moves the level in steps of 0.5 dB, from silence to +3.5 dB. The
bar is in dB too, and the two dots on it are 0 dB. The pan is set with the mix pop's E2 on
any other page but DELAY and REVERB, where that E2 is the send (hold K1, turn E1), or in PARAMS. The bright bar is how loud the track is now, after its level,
and the tick is where the knob stands. Compare the four bright bars to set a balance.

K2 is MUTE on a tap. The loop runs on under the mute, and the level stays as it was. Hold
K2 for SOLO: you hear that track alone (also when it is muted) until you let go. Its sends
and the tails of the delay and the reverb ring on. A muted track says `MUTE`, and its
number in the header is dim. A scene and the motion loop leave the mutes alone. A preset
keeps them. A new pass of REC on a muted track takes its mute off. Each mute is a param
(PARAMS > tracks), so a MIDI button reaches it.

K3 picks the next voice. Hold K3 for the picker, the same as on VOICE: turn E3 to OFF and
let go to turn a track off. This is how you save CPU. K2 on a track that is off turns it
on again, with the voice it had.

With K1 held the same rows show the sends: a column for each track, D for the delay and R
for the reverb, with the column names under the rows. The white frame is the cell that
E2 picks, and the footer reads its amount (`AMT.40%`). Every
send starts at zero. The echoes and the tail are added to the dry sound, which never ducks.
A send into the delay or the reverb while that effect's WET is 0 makes no sound, so its
cell is drawn hollow. When you open one, the row under the header says `DELAY WET IS 0`
or `REVERB WET IS 0` for a second.

Copy a track: on TRACKS, hold K1+K3 until the ring fills (its word is COPY here, not
ERASE). The track in focus is the source: its row reads `FROM`, the track in focus then
reads `TO`, and the page says
`COPY T1 - PICK, K1+K3`. Hold K1 and turn E1 to the track to copy onto, and hold K1+K3
again. Every knob of the source that a scene holds goes onto the same knob of that track:
the level, the pan, the voice, the grain knobs, the filter, the colour, both effect slots
and the two sends into the delay and the reverb. The window, the hold, the mute, the file
and the sends between tracks stay. The page says `T1 > T3 COPIED - < UNDOES`: the `<`
cell on SCENE puts every knob back. Leaving TRACKS forgets the pick. In PARAMS > tracks,
`copy from` and `copy to focus` do the same for a MIDI button.

### FILTER and EFFECT

| | |
|---|---|
| ![FILTER](ui/filter.png) | ![FILTER with crush](ui/filter-crush.png) |
| E2 is the cutoff and E3 the resonance. | Hold K1 for drive and crush. |
| ![CHORUS](ui/effect-chorus.png) | ![FLANGE](ui/effect-flange.png) |
| CHORUS | FLANGE |
| ![WOBBLE](ui/effect-wobble.png) | ![RESON](ui/effect-reson.png) |
| WOBBLE: tape wow. | RESON: a tuned resonator. RATE is its note. |
| ![RING](ui/effect-ring.png) | ![PITCH](ui/effect-pitch.png) |
| RING: a ring modulator. | PITCH: the sound a step away. RATE is the step. |
| ![SHIFT](ui/effect-shift.png) | ![VOWEL](ui/effect-vowel.png) |
| SHIFT: a frequency shifter. RATE is the shift in Hz. | VOWEL: a voice's formants. RATE is the vowel. |

The sixth type is ECHO, a delay of the track's own. On every type, E2 is the amount and E3
the rate. Hold K1 to turn the same two knobs of the second slot. The slots are in series:
slot 1 feeds slot 2.

The last three types are new:
- **PITCH** plays the sound transposed beside itself. RATE picks the step from eight:
  -24, -12, -7, -5, +7, +12, +19 and +24 semitones (a new slot starts at +7, a fifth up).
- **SHIFT** moves every frequency of the sound up by the same number of hertz, 2 Hz to
  1 kHz (45 Hz at the start), so a chord goes out of tune with itself. Low shifts beat
  slowly and move across the stereo field, high ones ring like a bell.
- **VOWEL** puts the formants of a voice on the sound. RATE walks the vowels U O A E I,
  dark to bright (A at the start). A modulator on RATE makes the sound talk.

On these three the amount works as on RESON: up to its middle the sound stays whole and the
effect is added to it, above the middle the sound leaves and the effect is what is left. On
PITCH and SHIFT the top half of the amount also feeds the effect back into itself: a step
on a step, and the rising spiral of a barber pole. On VOWEL the amount narrows the formants.

EFFECT is two stages side by side, slot 1 on the left and slot 2 on the right, with a `>`
between them. The slot your knobs turn has the open stage, 84 pixels wide, and its type is
the white box above it. The other slot plays the same picture small and a step dimmer, its
type in a frame (dim when it is off), with two short bars for its amount and its rate. Hold
K1 and the hand moves to slot 2: the two stages trade their widths.

Each type is a small machine that the track's sound drives, so you can tell them apart
without reading. Under the open stage are the slot's two knobs, by their names in that
type and in its units (`FB 64%  RATE 0.50HZ`). The value of a knob that turns lights in
place as a white box, so EFFECT has no big value at the bottom right. The footer still says
AMOUNT and RATE.

| Type | The machine | E2 reads | E3 reads |
|---|---|---|---|
| OFF | a wire, with the sound on it dim | | |
| CHORUS | a rope: the sound and two copies of it that slide along it, a quarter turn apart, and braid | CENT | RATE |
| FLANGE | the sound as bars, with the comb's notches through it as contour lines that sweep | FB | RATE |
| WOBBLE | a plate that turns untrue: it tilts and rocks, and the sound runs in along its grooves | WOW | RATE |
| RESON | a string between a nut and a bridge: as long as the note is low, lifted by each hit, ringing as long as the decay | RING | KEY |
| RING | a ribbon that twists: the front face bright, the back face dim | MIX | FREQ |
| ECHO | a hall: one frame for each echo, further in and dimmer | FB | TIME |
| PITCH | pendulums: the copy's is shorter and swings faster for a step up, longer and slower for a step down | MIX | STEP |
| SHIFT | a barber pole: stripes that run one way for ever | MIX | UP |
| VOWEL | a mouth: as open and as wide as the vowel, moving with the sound | MIX | SAYS |

Both stages draw the track's own sound. A new type fades in over the old one, and a change
of track shows that track's machines at once (each track keeps its own). A stopped or
silent track, or a track thrown away on MASTER, lays the machines dim and still.

After two minutes with no key, knob or pad, the whole screen fades to a dim copy of itself
to spare the OLED. The first touch brings it back at once.

K3 steps the type. Hold K3 for the picker, as on VOICE. On FILTER it picks LP, HP or BP.
On EFFECT, E2 picks the slot and E3 its type, so the second slot's type has a key: let go
of K3 and the row under the header says `SLOT 2 RESON - K1 SHAPES` (its knobs are under
K1). Picking OFF turns a slot off.

The letters `F 1 2` and, a step lower, `D R`, at the top right of FILTER, DELAY and REVERB
are the track's path: the filter, the two slots, and the descent into the delay and the
reverb. The one this page edits is underlined, a stage that works is bright, one that does
nothing is dim. While the track is heard, a light runs the path once a beat, left to right
and then down into D and R together: a stage that works flashes white, one that lets the
sound through as it is flashes grey, and a send that is shut stays dark. On FILTER, `DRIVE`
and `CRUSH` show while they are up, and OPEN (K2) keeps the carved curve as a dotted ghost
to come back to.

### DELAY, REVERB and MASTER

| | |
|---|---|
| ![DELAY](ui/delay.png) | ![DELAY held](ui/delay-inf.png) |
| Each bar is one echo. A light walks them while a track feeds the delay. | K2 holds the echoes forever. |
| ![THE SEND](ui/delay-send.png) | |
| Hold K3 and turn E2: the track sends into the delay as you turn. | |
| ![REVERB](ui/reverb.png) | ![REVERB with shimmer](ui/reverb-shimmer.png) |
| The room: four rooms, each denser than the one inside it. SIZE is their size. | K3 adds the shimmer. |

The box at the top left of DELAY is its time (`300MS`, or the division on the clock), and
of REVERB its decay. Both are dim while the effect's WET is 0. The bottom row of both pages
is the sends: each track's number and a bar as long as its send, bright while that track
sounds and feeds the effect; light runs along the bar of a track that feeds, toward the
effect. To send a track, hold K3 on DELAY or REVERB and turn E2: the track in the focus
sends into this page's effect as you turn, its bar on the bottom row turns white, and the
row under the header says how much (`T1 INTO DELAY 30%`). E3 picks another track while
K3 is held, and the focus moves to it when you let go. K1 puts the sends back. A tap of K3
is still KILL or BLOOM. On a fresh set no track sends, so
the first turn of WET up from 0 also sends the track in the focus at half, and the page
says `T1 SENDS 50%`. With nothing sent and WET up, the page says
`NO SEND - K3+E2`. The mix pop (hold K1, turn E1 one click, turn E2) sends too. With the plugin, the reverb is `FourRoom`, a room of our own, and the delay
is `FourBBD`, a model of a bucket brigade chip: a long time is dark.

| | |
|---|---|
| ![MIX](ui/mix.png) | ![TAPE](ui/tape.png) |
| MASTER: IN, the engine, the tape and OUT, one to a row, each with its level bar. E2 moves the upright fader between ENG and TAPE: up is the engine, down the tape. | TAPE: a loop deck with its own speed and direction. |

### Where the input goes

The line input reaches the output in two ways, and both are always open:

1. MONITOR is the norns's own path, from the input straight to the output. It runs with
   or without a script. That is the sound you hear when no script is loaded.
2. DRY/WET is four's path. At 0.5 (the start) it mixes the input, about 3 dB down, with
   what four plays. Only the output level and the limiter act on it.

Neither path has a filter, an effect, the delay or the reverb on it. With both up you hear
the input twice, 6 ms apart, which sounds hollow. Hold K1 on MASTER to see the two as a
picture: IN branches into MON (NORNS) and DRY (FOUR), each path lit while it is up with
its level as a bar on it, and they join at OUT, which reads `2X` while both are up. K1+E2
is MONITOR and K1+E3 is DRY/WET. For the input alone through four, turn MONITOR down. For
four alone, turn DRY/WET to 1 and MONITOR down. The input gain is `PARAMS > LEVELS > input`.

A take records the input clean, whatever these two say.

A tape pass records what four plays: the tracks and their effects, and the input as far
as DRY/WET on MASTER lets it through. The box beside PLAY or REC says `WET`. Hold K1 and
turn E3 down to `DRY`, and a pass records the line input alone. If the source is silent
while the tape records, the row under the header says `NO SOUND - K1+E3 SOURCE` for as
long as it is true. TAPE draws the loop between two reels: they turn at the tape's speed,
and the tape winds from the left reel onto the right one as the loop goes round. The line
at the bottom is the tape from its start to a little past the loop's end (8 seconds at
least), so a short loop is long on it. A tape
that plays unheard (MASTER thrown to the engine) is dim and says `SEE MASTER`. A new take starts at the start of
the tape. A take longer than the tape's 60 seconds fills it, and the page says
`TAPE FULL - 60 S`.

### PADS

| | |
|---|---|
| ![PADS](ui/pads.png) | ![PADS with the sequencer](ui/pads-seq.png) |
| E2 picks one of eight slices and K2 plays it. | The sequencer draws its pattern under the pads. |

The take is eight tiles, each with the slice it plays. The framed tile is the one E2
picked, and the box at the top left names it with its voice and pitch (`PAD 3 GRAIN +5`).
A tile flashes white when it is hit and stays lit while it sounds. After a chop the tiles
are the real slices, as wide as they are. A line under a number is the slice voice, a dot
in a tile's corner a pitch.

Each slice has its own voice and pitch. Tap K3, and a MIDI or typing keyboard plays the
slices with many voices: KEYS lights at the top right, beside one pip for each voice.

The sequencer (`PARAMS > pads - sequencer`) plays the pads on the clock. By default it
steps through four pads, a bar each. `steps that play` spreads that many hits over `steps`.
`pad order` walks the pads up, down, back and forth or at random. `step chance` skips hits
and `step gate` shortens them. Map `sequencer run` to a footswitch.

### MOTION

| | |
|---|---|
| ![MOTION](ui/motion.png) | ![MOTION, a modulator](ui/motion-lfo.png) |
| K2 records your knob moves and K3 loops them. | Turn E2 past the last lane for the modulators. |

A motion loop of about a musical length snaps to that length, so it stays on the clock.

The box at the top left is the loop's state: PLAY, REC, or a dim STOP. The word after it is
the pass length, and the right end says the loop's length. With nothing recorded the row
says `K2 ARM - THEN MOVE A KNOB`. Three rows show at a time, the lanes first and the eight
modulators after them, grouped by track, and a thin bar on the right says where the three
are in the list. A row's number is the track its knob belongs to (none for the delay and
the reverb, which all tracks share). One line, the loop's head, crosses the lanes. A
modulator's row reads like `1 LFO3 ~ CUT`: its track, its name, a small picture of its
shape, the knob it moves, then its wave.

Record a motion loop without coming back to this page:

1. Pick the pass length with K1+E3 here: FREE, or 1, 2, 4 or 8 bars on the clock.
2. Arm with K2, or double-tap K1 on any page but TRACKS (there K1 shows the sends; the
   double tap is not yet tried on the device). The
   row under the header says `MOTION REC`, and the header shows MOTION with a blinking
   dot.
3. Go to any page and move knobs. The pass starts at your first move.
4. With a length in bars, the pass closes itself after that length and plays. With FREE,
   double-tap K1 again (or K2 here) to close it.

An overdub stays armed loop after loop: each loop, a knob you move replaces its own lane.
Double-tap K1 to stop it.

A modulator moves what the engine hears, never the knob. The knob stays where you, a scene
or a motion lane put it, and the sound swings around it. Each of the eight modulators has a
target, a shape, a period and a depth. The shapes are sine, triangle, square, ramp,
random, ENV and PRESS. ENV is the envelope of the input. PRESS is the pressure of a MIDI
keyboard with aftertouch, for example an Exquis in KEYS (not yet tried with such a
keyboard). A negative depth inverts the
wave, so ENV with a negative depth ducks the sound while your gear plays. With a modulator selected on MOTION,
E3 is its depth, K1+E2 its period (its SOURCE on an ENV) and K1+E3 its target. A tap of
K3 is still PLAY; hold K3 for the SHAPE picker: E3 turns the shape and the release lands
it, and the rows at the right are its TRACK and, on ENV, its SOURCE, RISE and FALL (K2
steps the row, E2 turns it).

FOLLOW: an ENV modulator can follow a track instead of the input. In the SHAPE picker or
in PARAMS > modulators, `LFO n follows` is IN or T1 to T4, and `LFO n rise` and
`LFO n fall` are how fast its envelope rises and falls (0.07 s and 0.41 s at first, the old law). So a kick on
track 1 can duck track 2: target track 2's level, follows T1, a negative depth. The row
names its source before the bar (`T1`). Three limits: a modulator moves 15 times a second,
so a duck is soft and about 70 ms late. The track's meter falls 25 dB a second, so a fall
under about 0.4 s is the meter's, not the knob's. The meter reads the track after its
level and mute, so a muted track moves nothing. The meters cost about a quarter of a point
while a modulator follows a track.

### SCENE

| | |
|---|---|
| ![SCENE](ui/scene.png) | ![SCENE, A and B](ui/scene-ab.png) |
| E2 picks A and E3 picks B. Hold K1 and turn E3 to fade. | With A on a slot, the fade runs from A to B and back. |
| ![SCENE, the peek](ui/scene-peek.png) | ![SCENE, the orbit](ui/scene-orbit.png) |
| Hold K2 to borrow B. | The orbit wanders between the stored scenes. |

- K3 captures the sound into the selected slot (on its release; held, it is the CHAIN picker). K2 recalls it. Hold K2 to borrow the
  scene, and release to come back.
- SCENE is a crossfader with two ends, and each end has its own encoder. E2 picks A, the
  left end: LIVE or a stored slot. E3 picks B, the right end, which is also the slot that
  K2 and K3 act on. Hold K1 and turn E3 to fade: one turn is the whole fade. A and B stand
  big at the two ends of the fade, each with its slot (or LIVE), and the nearer end is the
  bright one. B is the white tile, and a bar sits under the cell of slot A. The scene that
  plays (the one last recalled or captured) wears a black ring inside its tile. A tick
  under the rail marks the middle, where the switches cross. At rest, with B filled, the
  top row reads `K1+E3 FADES`. A capture or a recall says what it did in the row under the
  header.
  When part of B is out of the fade's reach (a voice mode or a hold), `+K2` shows under
  the B end for the whole fade.
- With A on LIVE, the fade starts from the sound you have when it leaves 0. Back at 0 you
  hear that sound again.
- The top left reads the tempo (`120 BPM`, or `120 MIDI` when MIDI clock leads), and
  K1+E2 sets it. The line under it is the bar in four parts: each beat flashes as it
  falls. See [The clock](#the-clock).
- With A on a slot, the fade at 0 is A and at 1 is B, both ways. A new A changes nothing
  while the fade rests at 0. The first turn of the fade brings A in at once.
- If you pick another A during a fade, the fade keeps its A until it is back at 0, so the
  sound never jumps. The new A shows dim under its cell until then.
- An empty slot as A counts as LIVE. With B empty, the fade does nothing.
- A knob you turn during a fade stays where you put it, also on the way home. The same is
  true of a new take's window, a MIDI knob and a motion lane. Every other knob comes home
  exactly.
- An effect type, a filter type or any other switch changes once: to B above 0.55, and
  back to A below 0.45. A fade rocked around the middle does not switch it on and off.
  Clouds' mode never changes in a fade, because Clouds goes silent for a moment at a
  mode change. A recall changes it.
- A scene that is an end of the fade cannot be cleared until the fade is home. The page
  says `FADE ON 3: HOME FIRST`.
- The fade never lands a scene. At 1 the holds, the note routing, the buffer writers and the
  voice count are still as you left them, and K2 lands the rest of B. While K1 is held,
  K2 is STOP, so the cue then reads `LET GO OF K1 THEN K2`.
- The orbit, a K2 peek and a GLIDE recall start from the sound you have, whatever A is.
- Slot zero, the left arrow, is the way back. Every recall parks the sound before it there.
- The orbit picks a scene, morphs part of the way, rests, and picks the next one. Start it
  with the `orbit run` parameter. Its drift time and its reach are in PARAMS > orbit.
- `recall quantize` sets the moment of a recall: NOW, the next BEAT or BAR, or GLIDE, a
  morph over `glide beats`.
- `capture scope` makes a scene of the effects only. It then lands on any material.
- Scenes can chain. Hold K3 on SCENE for the CHAIN picker: E3 turns the rule and the
  release lands it, and its rows are CHANCE and BARS (K2 steps the row, E2 turns it). The
  same knobs are in PARAMS > scenes. `scene rule` is STAY (the default: a scene stays),
  NEXT (the next filled slot), RANDOM (another filled slot) or SAME (the scene that plays
  lands again, so the knobs a hand moved go back). After a scene lands, four counts
  `scene bars` bar lines, then draws `scene chance`: on a yes the next scene lands on the
  bar line, on a no it counts again. In GLIDE the glide starts on the bar line. The rule
  is one for the whole bank. While a chain runs, the top right reads the rule and the
  bars left (`NEXT 3`, `RND 3`, `SAME 3`) in place of the quantize word. The way back, the
  orbit, a PSET load, a clear of the scene that plays and STAY stop it.
- `program change` (off at first: an Octatrack sends one at every pattern change) lets a
  MIDI Program Change 0 to 7 recall slots 1 to 8, by the recall quantize, on the MIDI
  channel of PARAMS > keys. A higher program does nothing. It is in PARAMS > scenes.

## The header

The header shows what runs, from every page. It starts with the four track cells:

- A white box is the track that the page edits. On a shared page such as DELAY, a line
  under the number marks the focused track.
- A bright number is a track that sounds. A dim one is silent. It brightens and dims over
  a quarter of a second as the track starts and stops.

- The track that records blinks as a box.

The twelve dots at the top right are the pages, all the same, this one white. When E1
turns, the dot of the page you left fades out behind you.

After the title come the flags, in words. TAPE or MOTION with a blinking dot means that
the tape or the motion loop records. FRZ and TAPE FRZ are the freezes, REPEAT is a held
beat repeat, SEQ is the pad sequencer and MOD is a modulator that moves a knob. CPU means
that the load is near the limit: turn a track OFF or take an effect out before the sound
breaks up. The header has room for two words. The others are counted as `+3`, with a
blinking dot before it when one of them records. When CPU has no room for its word, it is
a line under the page's title. While some flags are hidden, hold K1 to read them all in
full words (`TAPE REC`, `MOTION REC`, `FREEZE`, `CPU HIGH`) in the row under the header.
On TRACKS and MASTER, K1 shows the sends and the input instead.

## Recording

| | |
|---|---|
| ![TAKE waits for sound](ui/take-wait.png) | ![TAKE, the undo arc](ui/take-undo.png) |
| With `start on sound`, an armed take waits. | Hold K3 for a second to undo the last change. |

- `PARAMS > take - record > start on sound`: the take starts where the sound starts, with a
  short pre-roll that keeps the attack.
- `PARAMS > take - window > win length`: the loop's length locks to the clock, from one beat
  to eight bars. It locks the window of the track you are on.
- TAKE shows the take, not the whole buffer: from the buffer's start as far as the take
  reaches, 8 seconds at least. The line at the bottom is the whole 60 seconds, with the
  window on it. When a pass closes, the row under the header says how long the window is
  (`TAKE 5.2S`). At rest the box at the top left names the source of the next take (`IN`,
  a track or `MIX`), and the words after it say what else is on: `UNDO`, `DUB`, `ON SND`.
- The small square on a line at the top of the wave is the flag: where the next pass
  writes (hollow), or where a pass writes now (solid). A new take writes from
  the start of the buffer. An overdub (overdub above 0) writes where the track plays:
  `PARAMS > take - record > overdub head` is ALIGN at the start. It loops inside the
  window, so what you play lands where you hear it. At speed 1 in PLAY the two heads stay
  together. In another voice or at another speed the write goes on at speed 1. FREE is the
  old law: the overdub goes on from where the last pass stopped.
- While a pass records, the source is a white box at the top left and the count is big at
  the top right, where the window's length stands at rest. The map stays at the bottom, and
  under it two thin lines are the input, left over right; the slightly brighter stretch of
  their rails is the clean zone, -12 to -3 dB. Armed and waiting for sound the count says
  `WAIT`, and a tick across the lines is the threshold. Waiting for the clock, four squares
  fill to the bar line.

## The clock

four runs on the norns clock. SCENE shows the tempo at the top left (`120 BPM`), and K1+E2
on SCENE sets it. To follow another device's MIDI clock, set `PARAMS > CLOCK > source` to
midi. SCENE then reads `120 MIDI`, and K1+E2 says `TEMPO: MIDI` and moves nothing.

These follow the clock:

- The window lock (`win length`) and a take on the clock (below) LOCK a track: its window
  is a whole number of beats. A locked track keeps that length when the tempo moves.
- `PARAMS > take - window > loop sync` (ON at the start): a locked track's head starts
  again at its window's start on the clock. A track of one bar starts on every bar, one of
  two bars on every second bar. So the four loops start together, and a loop that drifts
  is put back each time round. A hand, a scene or SNAP that changes a window's length
  unlocks that track.
- `PARAMS > take - record > take on clock`: BEAT or BAR. A new take waits for the next
  line (`REC ON BAR`), and its stop waits for the next line too (`STOP ON BAR`). So the
  take is whole bars, to the sample, and its track is locked. Press again while it waits
  to call it off, or to stop at once. Overdubs do not wait.
- A motion pass with PASS in bars (MOTION K1+E3) counts from the bar line before your
  first move. A move keeps its place in the bar, and the loop stays on the clock.
- The pad sequencer, the synced delay, the beat repeat and the scene recall quantize.
- Hold K3 on TAKE to go back to the take before the last change. Hold it again to come
  forward. A "<" at the top left means that there is a take to go back to.
- The copy that UNDO keeps is written to the card when a take stops. A new take armed
  before that copy is written waits for it, and TAKE says `REC - KEEPING UNDO`. That is a
  few frames for a short take. Press K2 again to call it off.
- Hold K1 plus K3 for a second to erase the take. The arc shows the time left.
- Hold K1 and turn E3 on TAKE to pick the SOURCE of the next take: IN (the line input),
  a track (T1 to T4) or MIX (everything you hear). A track is its sound after its filter,
  colour, effects and level, without the delay and the reverb. The track you are on is
  skipped: a track never records itself. A source that hears your track through a send
  refuses the take and says `T2 FEEDS T1 - SEND OFF`. Focus track 2, pick T1, and K2
  twice: track 2 now holds track 1's sound, and UNDO brings back what it held before.
  This also commits a heavy voice: copy a CLOUD track onto another track in PLAY, then
  turn the CLOUD track OFF. JITTER, which was here, is on VOICE (GRAIN, K1+E2) and in
  PARAMS.

## Samples

- Load: on an empty TAKE, K3 is LOAD: norns's file browser opens on `dust/audio`, and the
  file goes to the track in focus (not yet tried on the device). PARAMS > take - record >
  load sample (and each track's `load file` in its own group) does the same. It reads WAV files of 8, 16, 24 or 32 bits. A file at any sample rate
  loads in tune.
- Export: PARAMS > take - record > export take (wav) writes the take to `dust/audio` as a
  stereo WAV of 24 bits.
- Print: PARAMS > take - record > print mix -> take records the output and loads that
  recording as the take. The recording also stays on the card.

## Notes, beat repeat and other gear

A MIDI keyboard or a USB typing keyboard plays the take at pitch. The letters are the keys,
Z and X change the octave, and the space bar stops and starts everything. The settings are
in PARAMS > keys.

PARAMS > beat repeat is a stutter on the clock. Hold `beat repeat`, and the engine loops
the last division of what you hear until you let go. `repeat length` runs from a half note
to a 32nd.

### Autosample

PARAMS > take - autosample turns other gear into a multisample. four plays every note of
a range out of a MIDI port, records what comes back on the line input into one new take on
the focused track, and cuts each note on its own attack. Then it saves the notes to the
card. A MIDI keyboard plays the take polyphonically: each key plays the nearest sampled
note, retuned by the difference.

1. Connect a norns MIDI port to the gear's MIDI in. The port is any device in SYSTEM >
   DEVICES > MIDI: a synth on USB, or a USB MIDI interface with DIN or TRS jacks.
2. Connect the gear's audio out to four's line input.
3. Pick the track on TRACKS. The pass replaces that track's take.
4. In PARAMS > take - autosample, set `instrument name` if you want one (K3 on
   it opens norns's text entry: pick each letter with the encoders and K3, then OK). With
   no name the passes are called AUTO-001, AUTO-002
   and so on.
5. Set `midi port`, `midi channel`, `lowest note`, `highest note` and `sample every
   (semitones)` (1 samples every note, 3 every minor third).
6. Set `next note after`. TIME holds each note for `note length` and records
   `release time` after it. DECAY holds each note for `note length` and waits until the
   level falls under `decay: quiet under`, at most `release time`.
7. Press `start / stop`. Press it again to stop the pass.

The pass shows on TAKE. Pressed in PARAMS, `start / stop` leaves the menu for TAKE.

- While it runs, the title row reads the note that plays (`AUTO 6/25 F3`), and the line
  under it grows to the right as the pass goes on. The two thin lines at the bottom are
  the input level. If a note brings no level, the row says so at the next note
  (`- NO SOUND` while nothing has come back yet, `- 2 SILENT` after that), so you can
  stop a pass that records nothing.
- When the last note ends, four finds each note's attack (a few seconds), and then saves.
  The row reads `SAVING AUTO-001` with the same line, then `SAVED 25 NOTES`. The log
  (maiden) names the folder.
- At rest the title row says where the take is. `MEM ONLY` (bright): the take is in the
  track's memory alone, and a restart loses it. `DISK AUTO-001` (dim): its files are on
  the card, in that folder.

The files are in `dust/audio/four/<name>/`:

- `<name>_060_C4.wav` and so on: one stereo file for each note that sounded, named by its
  MIDI note number and its note name. A silent note gets no file.
- `<name>.wav`: the whole take.
- `<name>.four`: the notes and the cuts, as text. When you load `<name>.wav` into a track
  (see LOAD below), four reads this file and the keyboard plays the multisample again.

A folder is never written into twice. A second pass with the name JUNO goes to JUNO-002.

`save to disk` OFF keeps the pass in memory only. `bit depth (save, export)` is 16, 24 or
32 float, and `export take (wav)` uses it too. The engine hands the take to the script at
24 bits. So 24 is exact, 16 keeps the top 16 bits of each sample (no dither), and a 32 float file holds the
same 24 bits in a float format: it is for a sampler that wants float files, not for more
depth.

What the pass can say:

| TAKE says | It means |
|---|---|
| `AUTO: INPUT IS OFF` | PARAMS > LEVELS > input is at the bottom. Turn it up. |
| `AUTO: NO MIDI ON PORT 1` | Nothing is on that port in SYSTEM > DEVICES > MIDI. |
| `AUTO: 70 S, TOO LONG` | The range does not fit in the track's 60 seconds. Fewer notes, a larger step or shorter notes. |
| `AUTO: STOP IS ON`, `AUTO: REC IS ON` | Start the sound (K1+K2), or stop the take that records. |
| `AUTO: STILL SAVING` | The last pass is still being written. Wait for `SAVED`. |
| `AUTO: NOTHING CAME BACK` | Every note was silent: the MIDI or the audio is not connected. Nothing is saved. |
| `SAVED 23 NOTES, 2 SILENT` | Two notes brought no sound (out of the gear's range?). |
| `AUTO 6/25 F3 - NO SOUND` | During the pass: no note so far rose over the input's own noise. |

What counts as sound is measured for each pass. Before the first note, four listens to
the input for 0.2 seconds. A note counts when it rises 12 dB over that noise, and a quiet
instrument on a clean input counts down to about -66 dB. Only a note that counts gets a
file. Keep the gear silent when you press `start / stop`.
| `AUTO: 9 OF 25 FIT` | DECAY only: the track was full, and the pass kept the notes that fit. |
| `AUTO: SAVE FAILED`, `AUTO: NOT SAVED` | The files were not written (the log says why). The take is still in the track: `export take (wav)` or a PSET save keeps it. |

A track holds 60 seconds. With TIME, a range that does not fit is refused. With DECAY,
the pass ends when the track is full. For the pass, overdub, resample and start on sound
go to 0, and they come back after. The pass turns `pad input` on. PADS shows the notes,
and the slices also ride the PSET with the take. AUTOSAMPLE has not yet run with real
gear.

LOAD: on an empty TAKE, K3 opens norns's file browser. On a TAKE that holds material,
hold K1 and turn E3 (SRC) to the right, one step past MIX. It reads FILE. Let go of K1,
and the browser opens. The file replaces the take, and K3 held (UNDO) brings the old take
back. The browser opens in the folder of the last file the track loaded, or else in
`dust/audio/four`, where the passes are. Pick `../` with K3 to go up to `dust/audio`. K2
closes the browser and loads nothing.

PARAMS > mixer faders makes eight faders of a MIDI controller the mixer (not yet tried with
a controller). `fader channel` is OFF at first. Set it to the controller's channel and `first fader cc` to the CC of its first fader.
The eight faders in a row are then: track 1 to 4 levels, the delay's WET, the reverb's
WET, eng <> tape and the master out. A fader takes its knob over only when it reaches or
passes the knob's value, so nothing jumps (pickup). After a scene or a hand moves the
knob, the fader picks it up again the same way.

PARAMS > throws holds every throw a key makes, so a MIDI button reaches it from any page:
`open t1` to `open t4` (FILTER K2 on that track), `delay inf`, `delay kill`, `reverb
wash`, `reverb bloom`, `mix engine`, `mix tape`, `heal` and `dry` (K1+K3). Each reads 1
while its throw holds, and the key's word lights for a MIDI press as for a key. A button
that sends 127 while held and 0 at the release rides the throw and comes back; to latch
one, tap its key. A throw engaged from another page says its name, and its name and OFF
when it lets go. A scene recall, a fade or DRY forgets a throw, and its param goes to 0.
No throw is saved in a PSET.

PARAMS > modulation out sends the scene morph, the input envelope or a modulator's wave to
other gear. It goes out as a MIDI CC, and as 0 to 5 volts on crow output 1.

## Saving

PARAMS > PSET saves the whole session: the parameters, the MIDI map, the four takes, the
tape, the scenes, the motion loop and the slices.

## Grid

Rows one and two are scenes and transport. Rows seven and eight are a piano octave. The
middle rows follow the page: loop spans, slice pads or the morph bar. On a Launchpad Mini
MK3 the colours have meanings: red records, green plays, white is the cursor and purple
erases. `lib/mgrid.lua` has the details.

An Exquis (Intuitive Instruments) works alone or beside a grid, over USB. This driver is
written from the maker's specification. It ran once on a norns, where the pads answered;
its buttons and encoders 2 to 4 are not yet tested. The push of encoder 4
changes between two modes. In PADS, the pads show grid rows one to six. Each row of eight zigzags along two rows of
hexagons from the left edge. The scenes are at the top and the transport row is at the
bottom. In KEYS, the pads are the Exquis's own keyboard and play four's notes. Encoders 1
to 3 are E1 to E3 and their pushes are K1 to K3. Encoder 4 picks the track. Record
records the take and Loop records the tape. Clips is DRY and Play/Stop is STOP. Undo and
Redo step the page. Down and Up step the scene slot.

## Visuals

`lib/mosc.lua` sends the state of the instrument as OSC. `visuals/` holds a bridge that
feeds it to Hydra in a browser: see [visuals/README.md](../visuals/README.md). The visuals
ran with mangler, four's predecessor, and are not yet tested with four.

The same bridge serves a control page: open `http://127.0.0.1:8080/control` on the
computer that runs it. It shows the four tracks (mode, level, sends), the take and its
source, the motion loop, the scenes and the mixer, live, and every fader and button there
plays the norns. The norns must send to that computer (PARAMS > visuals out (osc), `osc
out` on). The page can move only the mixer, the modes, the transports and the scenes,
never a file or a buffer.

## Signal flow

![Signal flow](signal-flow.svg)

softcut runs the tape on its own core. One SuperCollider engine, `lib/Engine_Four.sc`,
does the recording, the voices and the effects. Only what you hear costs CPU: a track that
is off, an effect at zero and a reverb at zero do not run.

## Troubleshooting

1. Every script hangs on LOADING. A second engine class is under `dust/code`. Deploy again
   with `rsync --delete`. The errors are in maiden's SC tab, not in matron.
2. An engine edit changes nothing. You did not do SYSTEM > RESTART, or the count is not
   `count: 211`.
3. A dry take has reverb on it. Look at the system reverb in PARAMS and at the delay and
   reverb levels. A tap of K1 plus K3 turns all effects off.
4. The delay or the reverb is silent. No track sends to it, and the page says `NO SEND`.
   On that page hold K3 and turn E2 up. Or on TRACKS, hold K1 and open the send D or R.
5. Some reverb parameters do nothing. The room reads only decay, damp and size.
6. A loop plays that is not the take. It is the tape. MASTER shows which deck you hear. Erase
   the tape on TAPE with K1 plus K3.
7. The tape records nothing, and TAPE says `NO SOUND`. Its source is silent. At `WET`
   it records what four plays, and at `DRY` the line input alone. On TAPE, hold K1
   and turn E3.
8. The screen is black or frozen after the load. A Lua error is inside the redraw. Scroll
   maiden below the ok line for the traceback.
9. WARP, PV and CLOUD sound plain, and the SuperCollider tab says
   `four: FourStretch absent`. Do SYSTEM > RESTART. If the plugin is still absent, see
   [ugen/README.md](../ugen/README.md).
10. The sound drops out. SuperCollider is over its share of the processor. Set the tracks
    you do not use to OFF: a CLOUD track keeps working in silence.

## Roadmap

The plan for the effects is [doc/dev/space-plan.md](dev/space-plan.md). The room reverb, the
bucket brigade delay and the sends are built. Planned next:

- Knobs for the delay's AGE (noise) and TONE, and for the room's COLOR.
- The room's first reflections, and SIZE that moves while the room plays.
- CHORUS and ECHO on the bucket brigade, RESON as a string, WOBBLE as a tape model.
- A screen with fixed rules: geometry only, four levels of grey, and motion only where
  there is sound.

## For developers

To work from a clone, copy the script to the norns:

```sh
rsync -av --delete --exclude='.git' --exclude='.claude' ./ we@norns.local:~/dust/code/four/
```

Then do SYSTEM > RESTART on the norns, and pick four in SELECT. Three rules:

1. Keep `--delete`. A second copy of `Engine_Four.sc` under `dust/code` hangs every norns
   script on LOADING.
2. If the engine file changes, do SYSTEM > RESTART. A Lua change needs only a script
   reload.
3. After a restart, maiden prints the engine's command count. It must read `count: 211`.
   A different number means that an old engine still runs.

The documents:

- [doc/README.md](README.md): every document, for players and for developers.

- [.claude/CLAUDE.md](../.claude/CLAUDE.md): the status on the device, the hard rules, the lessons, and which
  documents are current.
- [doc/dev/plan.md](dev/plan.md): the next work.
- [doc/dev/changelog.md](dev/changelog.md): every change, oldest first.
- [doc/dev/device-gate.md](dev/device-gate.md): the walkthrough on the device.
- [doc/dev/engine-map.md](dev/engine-map.md): why the engine has its shape. It was written for
  the engine of mangler, four's one-track predecessor.
- [doc/dev/norns-platform.md](dev/norns-platform.md): costs, budgets and platform traps.
- `lua test/check.lua` runs every check. `python3 test/uisim/gallery.py` rebuilds the
  pictures of this page from the real redraw code, with no hardware.
- `dist/four_single.lua` is a generated single file. Edit the modules in `lib/`.
