# four against the S-4: what to build next (plan of 2026-11-29)

> Status: a plan, built as the 89th to the 109th change (doc/dev/s4-build-plan.md). All of it
> runs on the norns since 2026-11-29, and probes 11 to 14 agree there with the Mac. Nobody
> has heard it yet: the listening gate below still holds. The plan was checked
> against the code of the eighty-eighth change (`count: 199`). The S-4 side comes from its changelog up to OS
> v2.2.0 of 2026-06-03 (https://docs.torsoelectronics.com/s4/changelog/). doc/dev/plan.md stays the
> order of work. Its rule holds here: build no new sound until its steps 1 and 6 are heard.
> The Lua items below (1, 5, 6, 7, 8) can go at any time.

## The result

four already has most of what the S-4 gained in v2.0 and v2.1. It lacks one big thing: a
granulator that plays the sound while it comes in. Every voice of four needs a take first.
The S-4's v2.2.0 is about exactly that (MOSAIC).

four can have it, and at a low cost. The recommended form is a seventh voice, LIVE. It
writes its source into the track's own window and reads grains behind the write head. It
reuses FourGrain, the GRAIN knobs and the REC key. A LIVE track costs about what a GRAIN
track costs, plus half a point of the scsynth thread for the writer.

The top five, in order:

1. The mix from any page (Lua). The user's newest complaint, item 36.
2. LIVE, first version: the voice, DELAY and POSITION, the lock (engine).
3. Three grain randoms for GRAIN and LIVE: reverse, pitch in a scale, level (engine, one
   plugin input).
4. LIVE, second version: feedback, STRETCH, the delay on the clock (engine).
5. FOLLOW: a modulator that follows any track, with a rise and a fall (Lua).

## 1. The S-4's features, and four

"Proof" names the param, the def or the file. `E` is lib/Engine_Four.sc.

### OS v2.2.0 (MOSAIC)

| S-4 feature | four | Proof |
|---|---|---|
| A live granulator | Missing | `\four_grain` reads a recorded take (E). `\four_clouds` plays the take into Clouds |
| Buffer lock | Partial | FRZ (`pv_freeze`) holds a head. There is no live buffer to lock |
| The buffer is saved with the project | Have | A take rides its PSET (`write_take`, `read_take`). Scenes hold no audio (lib/mscenes.lua) |
| SCAN: STRETCH, POSITION, DELAY SYNC, DELAY FREE | Missing | `scan` moves a head inside a take's window. The `look` term in `\four_grain` shifts it 0.25 s during a pass, and does not follow the write head |
| FEEDBACK: grain output into the buffer, or SOS | Partial | `regen` writes the whole output back into the take (`\four_io`). `pre_level` is the overdub. `clouds_fb` is feedback inside Clouds |
| RAND PITCH: detune, or random in a scale | Partial | `grain_pitch_spread`, 0 to 12 semitones, free. `pitch_quant` snaps the knob, not a grain |
| RAND REV | Missing | Planned as `grain_rev` (doc/dev/plan.md, Phase 5, item 7) |
| RAND AMP | Missing | FourGrain has no level input for a grain (ugen/four_core.h, `Grains`) |
| SPRAY modes | Have | `pos_jitter`, `grain_jitter` (regular to Poisson) |
| MOSAIC RUNNING | Not wanted | A voice runs while its track is on. MUTE keeps the head (`mute_1` to `mute_4`) |
| Recordings land on the clock | Have | `rec_sync`, `win_beats`, `loop_sync`, `head_sync` |

### OS v2.1

| S-4 feature | four | Proof |
|---|---|---|
| SEND mode for reverb and delay | Have | They are sends only: `fx_dly`, `fx_rev`, `dly_rev`. The dry sum never ducks (gate row 19.20) |
| SEND mode for every effect | Not wanted | The effect slots are inserts that keep the dry sound whole up to the middle (the forty-fifth change) |
| TAPE XFADE | Have | `tape_fade`. PLAY's seam is a fixed 5 ms fade |
| Scene rule SAME | Missing | `scene_next` is the only chain |
| Clicks at a scene change (open on the S-4) | Measured | Rows 19.12, 19.29, 19.30, 19.33 |
| No DC from the inputs | Have | `LeakDC` at 3.8 Hz on the take's dry arm (`\four_io`) |

### OS v2.0

| S-4 feature | four | Proof |
|---|---|---|
| PERFORM: eight macros | Partial | One macro: the fade between two scenes (`scene_morph_amt`). MIDI faders (`fader_ch`, `fader_cc`). No macro the player builds |
| PERFORM: punch-in effects | Partial | The throws: OPEN, INF, KILL, WASH, BLOOM, DRY (`throw` in four.lua), `beat_repeat`, `chaos_throw`. Most are keys of one page, not params |
| 128 scenes | Partial | 8 slots (`NUM_SLOTS`) |
| Scene CHANCE and RULE | Missing | `scene_recall_mode` (NOW, BEAT, BAR, GLIDE) and the orbit come nearest |
| Program Change recalls a scene | Missing | No handler in the code |
| TEMP: change, then snap back | Have | A held throw returns at its release. `scene_safe_capture`, `scene_safe_restore`. The fade comes home |
| COPY of a scene, a track, a device | Missing | Relay copies the sound of a track (`rec_source`), not its settings |
| DISC: streaming from the disk | Missing | Each track holds 60 s in memory |
| FOLLOW: an envelope follower | Partial | The ENV shape (lib/mlfo.lua). It follows the input only, its rise and fall are fixed, and it runs at 15 frames a second |
| Track launch and mutes | Have | MUTE, SOLO, OFF on TRACKS. `stop_all`. Loops restart on the clock |
| TAPE: loop, overdub, varispeed | Have | The softcut tape: `tape_rate`, `tape_pre`, `tape_reverse` |
| DEFORM crush modes, VAST spread modes, RING decay modes | Partial | Other designs: `drive`, `crush`, RESON, FourBBD, FourRoom, shimmer. One law each |
| POLY from a trigger | Have | The pad voices, the pad sequencer (`step_*`), AUTOSAMPLE |
| USB audio interface | Not wanted | A norns is not one |

### OS v1.x

| S-4 feature | four | Proof |
|---|---|---|
| TAPE STRETCH: pitch apart from tempo | Have, and more | PV, WARP and PLAY from FourStretch, CLOUD, GRAIN |
| MIDI and analog clock, in and out | Have | The norns clock: MIDI, Link, crow. SCENE shows the tempo. Row 21.5 |
| DJ filters in the mix | Partial | A filter on each track (LP, HP, BP). No one-knob filter on the sum |
| Samples of 6 minutes | Missing | 60 s for each track |
| ADSR modulator from MIDI | Missing | PRESS follows key pressure. No envelope from a note |

## 2. Where four is ahead, and how to keep it

- **Clicks are measured, not promised.** The S-4's changelog fixes clicks in eight
  releases, and v2.1.0 still lists clicks at a scene change as open. four records each
  change of state on the device and scores it. The rows: effect types (19.12), a fade
  rocked across its middle (19.29) and the sends leaving (19.30). Also a voice change
  (19.33), a moving knob (19.34), the loop on the clock (21.4) and MUTE (22.2). Keep it: every item below gets its
  click row before it merges. Show it: one table in the README with each row, its number
  and its date. Rows that nobody heard must say so.
- **Five ways to play a take, our own DSP.** PLAY returns the take bit for bit at speed 1.
  PV and WARP leave less than -90 dB (ugen/test_core.cpp). The S-4 has one stretch. Keep
  the proof in every plugin build.
- **A scene is a place to fade to.** The fade keeps what the hand moved (C7), lands in one
  press, and has a way home. The S-4's scenes snap. Keep the fade out of every new option
  that cannot cross smoothly.
- **Gestures loop.** MOTION records any knob as its own lane. The changelog names nothing
  like it.
- **The parts feed each other.** A take can come from a track or from the mix (Relay), and
  tracks send into tracks.
- **It is open.** Every param learns MIDI, the state goes out as OSC, a grid and a
  keyboard are optional, and the code is free.
- **The clock.** v2.2.0 lists unstable incoming MIDI clock as open. Row 21.5 is four's
  test. Run it again before any claim.

Where the S-4 stays ahead: a knob for each value, long samples and 128 scenes. It also
has a delay and a reverb on each track. four shares one of each, because scsynth has one
core.

## 3. The plan, ranked

The budget: the scsynth thread xruns past about 60%. The supported set (four PV at pitch 2,
every effect on) reads 48.6%, so it has about 11 points. The dense set reads 56.0%.

How the grain costs were reckoned (doc/dev/measurements/2026-11-28/): four PV at pitch 2 read
29.4% and all tracks OFF 2.2%, so one PV is 6.8 points. The dense voices (two PV, two GRAIN
at the cap of 48 pairs) read 36.8%. So one full GRAIN cloud is about 10.5 points, or 0.22 a
pair. The engine's own note says 0.17. This plan uses 0.2. A cloud at the default knobs
(density 20, size 0.1 s) holds 2 pairs.

How the count moves: a new drone argument is one command for track 1 and one for each of
tracks 2 to 4. So each new voice knob adds 4. test/test_control.lua, CLAUDE.md and the
ritual change with it.

### 1. The mix from any page (Lua)

- What: step 4 of doc/dev/mix-plan.md. K1 held shows the four level bars, and one encoder
  turns the focused track's level.
- Why: "a bit hard to mix the different tracks" is the newest thing the user said. The S-4
  has a mix view one press away.
- DSP: none. CPU: none. Count: 199.
- Test: a mock-up first, then the uisim renders, test_control and test_screen. On the
  device: row 22.7, by hand.
- Condition: row 22.7 decides. If the faders of the nanoKONTROL2 make the mix easy, this
  item closes with no build.

### 2. LIVE, first version (engine)

- What: a seventh voice. The track writes its source into its own window, round and
  round, and grains read behind the write head. Section 4 has the design.
- Why: a player can bend a sound in the first second of a set, with no take. That is what
  an instrument for external gear promises, and it is the S-4's newest strength.
- DSP: stock UGens for the writer (a Phasor, two BufWr, a gate ramped over 10 ms) and
  FourGrain for the read. No plugin build. Without the plugin: two GrainBuf, as GRAIN.
- CPU: the grains cost what GRAIN's cost. The writer is about 0.3 to 0.5 points (it is
  smaller than the colour synth, which measured 0.6). One LIVE track at the default knobs:
  about 1 point. At 8 pairs: about 2. Cap LIVE at 24 pairs: about 5.5 at the most. Four
  LIVE tracks at the cap take 22 points by this sum, under four PV (27).
- Count: +4 for the scan mode, +4 for the voice's source. About 207. `mode` takes a new
  value and adds nothing.
- Test offline: a new probe in test/dsp/review. A steady tone in, each scan mode, pitch
  0.5, 1 and 2: no break in the output on either channel. A locked buffer is the same
  sample for sample after 10 s. The def's UGen count joins check_dsp.sh. Render the first
  block with test/device/norns_nrt.sh before the RESTART.
- Test on the device: a new stage 23. The delay that a click takes equals the knob within
  one block. A lock holds its level after the input stops. LIVE to PLAY and back keeps the
  place (the method of row 19.33). The cost joins `measure.py budget`. Then ears.

### 3. Three grain randoms (engine, one plugin input)

- What: `grain_rev`, the chance that a grain plays backwards. `grain_scale`, a random
  pitch that lands on a scale (octaves, fifths, a minor chord) in place of free detune.
  `grain_amp`, a random level for each grain.
- Why: they turn a steady cloud into a moving one with one knob each. GRAIN and LIVE both
  get them.
- DSP: reverse needs no plugin work. FourGrain and GrainBuf both read with a negative
  rate. The engine flips the sign on a coin and starts the grain at its other end. The
  scale is a `DegreeToKey` on a small buffer. The level needs one more input on FourGrain,
  so a plugin build on the norns. Without the plugin `grain_amp` does nothing.
- CPU: about 3 audio-rate UGens for each. Under 0.1 points a track in all. Count the def
  with probe7 before and after.
- Count: +12. Build them one at a time, reverse first. Each is its own RESTART.
- Test offline: with `grain_rev` 1 a rising sweep comes out falling. With a scale of
  octaves the spectrum of a tone holds only octaves. The level law still holds the mean
  level within 1 dB (row 19.11's method).
- Test on the device: rows in stage 23, and the dense set of row 19.27.

### 4. LIVE, second version (engine)

- What: feedback (the track's own output goes back into its buffer), the STRETCH scan,
  and the delay in beats.
- Why: feedback is where a live granulator starts to grow by itself. STRETCH is the
  half-speed echo of what was just played.
- DSP: stock. Feedback reads the track's out bus one block late (`InFeedback`), through a
  DC blocker and FourTanh, as `regen` does. STRETCH is a second Phasor for the read head.
  The beats are Lua: it sends seconds.
- CPU: about 0.3 points for a track with feedback up. If the feedback path is a synth of its own, it costs nothing at 0.
- Count: 0 if feedback reuses `clouds_fb` (its name in PARAMS is already "grain
  feedback") and STRETCH reuses `scan`. Else +8.
- Test offline: feedback at its top for 2 minutes stays under the limiter and holds no DC.
  STRETCH at 0.5 has no break where the read head jumps back to the write head.
- Test on the device: the same two as rows of stage 23, with a recording.

### 5. FOLLOW from any track (Lua)

- What: the ENV shape gets a source (`lfo<i>_src`: IN, T1 to T4) and a rise and a fall.
- Why: one track can duck another. That helps the mix (item 36) and is the S-4's FOLLOW.
- DSP: none new. `\four_meter` already sends each track's level. It runs only while TRACKS
  shows it (the eighty-second change), so it must also run while a modulator follows a
  track.
- CPU: 0.27 points (the meters, measured). Count: 199.
- Limit: a modulator moves 15 times a second. The glide of the fifty-third change smooths
  it, so a duck is soft and about 70 ms late. A fast duck needs a follower on the server,
  which is another change.
- Test: test_control with a stub level. On the device: a kick on track 1 ducks track 2 by
  the set depth, read from a recording.

### 6. Every throw is a param (Lua)

- What: OPEN, INF, KILL, WASH and BLOOM become momentary params, as `chaos_throw` and
  `beat_repeat` are.
- Why: a button of a MIDI controller then punches an effect in from any page. That is the
  S-4's PERFORM buttons, and it is invariant 4.
- CPU: none. Count: 199. Each new param is classified (out of scenes and motion).
- Test: test_control: a press and a release from another page restore the value.

### 7. Scenes that chain (Lua)

- What: `scene_rule` (STAY, NEXT, RANDOM, SAME) and `scene_chance`. When a recall lands
  on its beat or bar, the rule picks the next scene. A Program Change recalls a slot.
- Why: a set can step through its scenes by itself. The S-4 has it.
- CPU: none. Count: 199.
- Test: test_control with the clock stub. Row 19.33's method for a recall that swaps
  voices.
- Not in it: more than 8 slots. That changes the PSET format (decision 6).

### 8. Copy a track (Lua)

- What: on TRACKS, copy the focused track's settings to another track.
- Why: four tracks with four sets of knobs. The S-4 has COPY.
- CPU: none. Count: 199. Test: test_control. UNDO must bring the old settings back.

### 9. Grains as a third send (engine, only on a yes)

- What: one shared live granulator beside the delay and the reverb.
- Cost: paid once, 2 to 6 points. Count: about +14 (four sends and the knobs). It needs a
  place on the screen, and the user wants fewer pages.
- If LIVE as a voice proves too narrow, build it (decision 2). If not, leave it.

## 4. LIVE: the design

### Can four do it?

Yes. The parts exist. `\four_dub` already writes at a track's place and loops inside its
window. FourGrain already reads any place of a buffer, forwards or backwards, and wraps.
Relay already picks a source: IN, a track or the mix.

### Three forms, compared

| Form | Cost | Knobs | Verdict |
|---|---|---|---|
| A voice (LIVE) | A GRAIN track plus the writer, about 0.5 points | The GRAIN face as it is | Build this |
| An effect slot type | The same, on top of a full voice. PV with it: about 9 points a track | A slot has two knobs. LIVE needs six | No |
| A shared send | Once, 2 to 6 points | A new page or a K1 layer | Later, on a yes |

### The voice

- The buffer is the track's own, and the window is the ring. `win_beats` already makes a
  window whole beats, so the ring can be one bar long.
- The lock is the REC key. On an empty track LIVE starts open. On a track with a take it
  starts locked, and it then plays the take as GRAIN does, so nothing is lost. K2 opens
  the buffer (with the UNDO copy, as a new take) and K2 locks it again.
- A locked buffer is a take. Change the voice to PLAY, PV or WARP and the moment plays on,
  from the same place (the fifty-first change). The S-4 cannot hand its granulator's
  buffer to its stretch.
- The knobs are GRAIN's: size, density, pitch, spread, jitter. Every modulator, scene and
  motion lane that names them already works.

### The scan modes

| Mode | The read head | Built from |
|---|---|---|
| DELAY FREE | A set time behind the write head | The write phase less `clouds_pos` (already named "grain position") |
| DELAY SYNC | The same, in beats | Lua sends the seconds |
| POSITION | A fixed place in the ring | The place alone |
| STRETCH | Slower than the write head. After it has fallen a ring behind, it jumps back to it | A second Phasor at the rate `scan` |

### What can go wrong, and the rule for each

- A grain that reads faster than 1 runs into the write head and clicks. The least delay
  is the grain's length times (pitch less 1), plus one block. A reversed grain needs room
  the other way. The clamp is a few operators at audio rate. If probe7 shows that it
  costs, FourGrain takes the write head as an input and clamps in C++.
- The newest and the oldest sample meet at the write head. No grain can be allowed across that place.
  The same clamp covers it.
- A writer that is parked still writes (CLAUDE.md, the lessons). The lock ramps the gate
  over 10 ms and then pauses the write.
- The first block decides where a head starts, and the two scsynths differ. Use `Trig.kr`
  for the first place, and render on the norns's scsynth before the RESTART.
- Feedback grows. It passes a DC blocker and a soft clip, and the record limiter stays.

### A cheaper first listen

CLOUD is Clouds, and Clouds is a live granulator inside: it has a short buffer of its own,
a freeze and a feedback. Today four plays the take into it. One option that plays the
track's source into it gives a rough LIVE in one small engine change (+4). A CLOUD track
costs about 4.4 points. It has no scan modes, no reverse and a buffer of a second or so.
Its one use is a first listen, to decide on the build (decision 3).

## 5. Open decisions

The user answered on 2026-11-29: "go with the recommended". So: 1 yes, LIVE as a voice
first. 2 a voice is enough for now. 3 build LIVE straight away, no CLOUD first listen.
4 the track's own window. 5 LIVE. 6 eight slots. 7 waits for row 22.7 with the
nanoKONTROL2's faders (item 1 may close with no build). 8 60 s. 9 decided after LIVE is
measured on the device. 10 yes, the Lua items may start.

What the eighty-ninth change did differently from section 4: it adds no command (the
count stays 199). The delay is `clouds_pos` ("grain position"), the lock is `pv_freeze`,
and `scan` is the read's speed against the write head, so DELAY (scan 1), POSITION
(scan 0) and STRETCH (between) are one knob. The source is the line input only. The cap
is 24 pairs.

The questions as they were:

1. LIVE as a voice first: yes or no?
2. If yes, is a voice enough, or do you want one shared granulator that every track sends
   into (item 9)?
3. Hear the rough version through CLOUD first, or build LIVE straight away?
4. The buffer: the track's own window (a lock gives a take, and an open LIVE writes over
   the take after an UNDO copy), or a ring of its own that never touches the take?
5. The word on the screen. MOSAIC is Torso's name. LIVE is this plan's working word.
6. Scenes: are 8 slots enough with rules and chance, or do you want more? More changes
   the PSET format.
7. The mix (item 1): which encoder turns the level in the K1 view? doc/dev/mix-plan.md leaves
   it open.
8. Long samples: is 60 s for each track enough, or is streaming from the card wanted?
9. The supported set: when LIVE exists, which four voices must play together? Row 19.27
   then decides on that set.
10. Order: the listening of doc/dev/plan.md comes first. Do the Lua items (1, 5, 6, 7, 8)
    start before it, yes or no?
