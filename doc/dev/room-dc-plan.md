# four: the room holds DC at short decays (plan of 2026-11-28)

STATE: a plan, written 2026-11-28. Recommendation A is built (the eighty-seventh change),
on the norns since 2026-11-28 at `count: 199`, not heard. The fix below ran on a copy of
`ugen/four_core.h` outside the repo, with the whole of `test_core.cpp`. It answers
question 10 of doc/dev/plan.md and the open item of the eighty-sixth change. Read
CLAUDE.md first.

## 1. The fault, reproduced

At DECAY 0.1 s and DAMP 1 the pole of each of the room's 8 loss filters is exactly 1.
A filter with its pole at 1 is an integrator: it keeps its last output for good. The
room's output is what goes into its lines, so the held values show there as a constant.

The run uses `Room` alone, in blocks of 64 samples, as `FourRoom_next` does. A knob
that moved calls `setDecay` before its block. Noise at 0.1 rms plays. The knobs go in
20 ms from decay 4 s and colour 0.7 to the place. The noise stops 2 s later. The table
gives the largest sample of both sides in a window of 0.1 s, at four times after the
stop.

| Place | 0.2 s | 1 s | 3 s | 9 s |
|---|---|---|---|---|
| size 0.005, decay 0.10 s, colour 0.15 | 4.5e-3 | 4.5e-3 | 4.5e-3 | 4.5e-3 |
| size 0.005, decay 0.20 s, colour 0.15 | 2.6e-3 | 2.4e-3 | 2.1e-3 | 1.6e-3 |
| size 0.005, decay 0.30 s, colour 0.15 | 3.6e-4 | 2.5e-4 | 1.1e-4 | 3.9e-5 |
| size 0.005, decay 0.45 s, colour 0.15 | 9.7e-5 | 9.5e-9 | 6.0e-15 | 3.5e-22 |
| size 0.0105, decay 0.30 s, colour 0.15 | 7.7e-4 | 7.2e-4 | 6.2e-4 | 4.7e-4 |
| size 0.0025, decay 0.14 s, colour 0.15 | 3.2e-3 | 3.3e-3 | 3.3e-3 | 3.0e-3 |
| size 0.005, decay 2 s, colour 0.745 (the default) | 7.8e-2 | 2.8e-3 | 1.5e-6 | 9.9e-16 |

- 4.5e-3 is -47 dBFS, 27 dB under the noise that left it. The review read 2.9e-3. The
  filters keep the value that they had at the moment the knobs landed. So it differs
  from run to run.
- It needs a fast move. The engine's glide is 20 ms for a hand, a key or a preset
  (`glideLaw`). A glide of 1 s left 7.6e-5, and a glide of 5 s left nothing. A room that
  starts at the corner holds nothing.
- Nothing after the room removes DC. The `LeakDC` of `\four_reverb` is at its input. The
  return goes to the output, to the tape, into a take (the regen and resample tap) and
  into a relayed track.
- The fault is wider than the review's one place: see the map in section 2.
- Nobody measured it on the device. The offset itself cannot be heard. It is printed
  into what four records.

## 2. The cause

`Room::setDecay` gives each line of `m` samples a first-order shelf:

```
G = 10^(-3 m / (fs decay))        the gain at 0 Hz, for one pass of the line
R = G^(1/colour - 1)              the gain at the top against the gain at 0 Hz
q = tan(pi 4000 / fs) sqrt(R)     0.268 sqrt(R) at 48 kHz
pole = (1 - q) / (1 + q)          a1 = -pole
b0 = G (R + q) / (1 + q)          b1 = G (q - R) / (1 + q)
```

The pole sits at 4 kHz times sqrt(R). So when R goes to 0, the pole goes to 0 Hz. And
R is a power of a power. At decay 0.1 s and colour 0.15, at the default size:

| Line | G | R | q | 1 + a1 | The pole's own 60 dB time, exact |
|---|---|---|---|---|---|
| shortest (4801 samples) | 10^-3.0 | 10^-17.0 | 8.4e-10 | 1.7e-9 | 85,000 s |
| longest (8803 samples) | 10^-5.5 | 10^-31.2 | 6.9e-17 | 1.4e-16 | 1.0e12 s |

Three things follow.

1. The float. Next to 1 a float moves in steps of 6e-8. `1 + a1` is under half a step
   when q is under 1.5e-8, which is R under 3e-15 (the top 145 dB under 0 Hz, in one
   pass). `a1` is then -1.0f. `b0` and `b1` are about G q, near 1e-12, so the filter lets
   nothing in and keeps what it has.
2. The float is not the cause. In exact arithmetic the same pole takes a day to fall
   60 dB on the shortest line. Coefficients in double do not fix it.
3. The design is outside its own assumption. The rule that a loop of `m` samples
   decays at its filter's gain needs a filter whose own memory is short against `m`.
   Here the filter remembers for hours. The decay that the knob shows is the loop's.
   The pole's time is a second decay, and nothing in `setDecay` bounds it.

Next to the places with `a1 == -1.0f`, the rounded `a1` is one or two steps from -1.
The filter's gain at 0 Hz is then up to 4 dB from the design (size 0.0105, decay 0.1 s,
damp 0.7). G is under -100 dB there, so the loop cannot grow.

What the engine can send:

- `rev_decay`: 0.1 to 30 s (four.lua). `FourRoom_next` clips it to 0.05 to 60 s.
- `rev_damp`: 0 to 1. `\four_reverb` sends colour = 1 - 0.85 damp, so 1 down to 0.15.
  `setDecay` allows colour down to 0.05.
- `rev_size`: 0.5 to 5, which is a size of 0.0025 to 0.0105 (from 2.1 up the clip
  holds). The size scales the late lines: 65 to 119 ms, 100 to 183 ms at the default,
  177 to 325 ms. Longer lines make G and R smaller, so a larger room is worse.

The map, over the engine's whole range (25 decays from 0.1 to 30 s, damp in steps of
0.05). `#`: at least one line has its pole at 1. `+`: a pole is under 1 but takes longer
than the decay to fall 60 dB. Every row from 0.85 s up is clean at all three sizes.

```
size 0.0025 (rev_size 0.5)
  decay   damp 0.0  .  .  .  .  0.5  .  .  .  .  1.0
   0.10 s      . . . . . . . . . . . . . . + + + + + # #
   0.13 s      . . . . . . . . . . . . . . . . + + + + #
   0.16 s      . . . . . . . . . . . . . . . . . + + + +
   0.20 s      . . . . . . . . . . . . . . . . . . . + +
   0.26 s      . . . . . . . . . . . . . . . . . . . . +
   0.33 s      . . . . . . . . . . . . . . . . . . . . +
   0.42 s      . . . . . . . . . . . . . . . . . . . . .
size 0.0050 (rev_size 1.0, the default)
   0.10 s      . . . . . . . . . . . . + + + + + + # # #
   0.13 s      . . . . . . . . . . . . . + + + + + + # #
   0.16 s      . . . . . . . . . . . . . . . + + + + + #
   0.20 s      . . . . . . . . . . . . . . . . . + + + #
   0.26 s      . . . . . . . . . . . . . . . . . . + + +
   0.33 s      . . . . . . . . . . . . . . . . . . . + +
   0.42 s      . . . . . . . . . . . . . . . . . . . . +
   0.53 s      . . . . . . . . . . . . . . . . . . . . .
size 0.0105 (rev_size 2.1 and up)
   0.10 s      . . . . . . . . . + + + + + + # # # # # #
   0.13 s      . . . . . . . . . . + + + + + + # # # # #
   0.16 s      . . . . . . . . . . . . + + + + + # # # #
   0.20 s      . . . . . . . . . . . . . + + + + + # # #
   0.26 s      . . . . . . . . . . . . . . . + + + + # #
   0.33 s      . . . . . . . . . . . . . . . . + + + + #
   0.42 s      . . . . . . . . . . . . . . . . . . + + +
   0.53 s      . . . . . . . . . . . . . . . . . . . + +
   0.67 s      . . . . . . . . . . . . . . . . . . . . +
   0.85 s      . . . . . . . . . . . . . . . . . . . . .
```

Of 525 places a size: 3, 7 and 21 with a pole at 1, and 17, 26 and 36 more with a slow
pole.

## 3. What others do

This is not a survey. Each point is one that bears on this filter.

- Jot's own filter has the same limit. Smith gives Jot's one-pole as
  `p = (R0^M - Rpi^M) / (R0^M + Rpi^M)`, which is (1 - R) / (1 + R) in the terms above
  [1]. It reaches 1 with R, where four's shelf reaches it with sqrt(R). Jot's shorter
  formula, `p = (ln 10 / 4) log10(g) (1 - 1/alpha^2)` [2], gives p = 75 at four's
  corner (my arithmetic). It is a law for mild damping.
- The theory names the condition for the design. Schlecht and Habets: the filter "is
  commonly idealized in having zero-phase", and "in many designs the attenuation
  filter delay is small compared to the delay m and can be neglected" [3]. That is
  point 3 of section 2. They also show that a shelf's dB follow its gain setting "for
  absolute gains up to 10 dB" and less well beyond. At the default size four asks one
  first-order shelf for up to 620 dB.
- Shipped reverbs bound the pole with the knob's range, not with arithmetic.
  Dattorro's damping knob is the pole itself. Its range is 0.0 to 0.9999999. He notes
  that in use the pole is "relatively far from the unit circle" [4]. zita-rev1
  solves its pole from a T60 ratio, as four does, and Smith writes that "the GUI must
  limit" its decay times [5]. The Faust version allows 1 to 8 s [6]. With zita's
  longest line (257 ms) [7] its pole is at most 0.967 (my arithmetic): 60 dB in 4 ms.
- The design this room follows (Signalsmith: Hadamard diffusion, a Householder loop)
  names shelves for the decay with an example of -1.5 dB, and says nothing on DC or on
  strong damping [8].
- On DC inside feedback reverbs I found no text by Valhalla or Signalsmith.

So: keep the pole away from 1 by rule. Nobody solves this with more bits.

## 4. The candidates

The room costs about 250 float operations a sample (counted in `tick`) and 1.55% of a
norns core in `bench_core`. The costs below are counts against that, not timings.
"Change" is the largest difference of the click response from today's, over the
engine's range at three sizes, as energy against the response's own.

| | What changes | The sound | Cost | Risk |
|---|---|---|---|---|
| A. A floor under q in `setDecay`, tied to the decay: the pole falls 60 dB in `decay` seconds or sooner | 3 lines of `setDecay` | Only where a line meets the floor (section 5): -63 dB at most. The same samples from 0.83 s up | 0 a sample. One `pow` more in `setDecay` (99 to 112 ns on the Mac) | Low. `process` and `tick` share the coefficients |
| B. The same floor at a fixed frequency | 3 lines | 10 Hz: -59 dB. 2 Hz: -70 dB, and the pole then holds for 0.55 s | 0 a sample | Low. One more number without a reason |
| C. A floor under the colour, the same for all lines | `setDecay` | -47 dB. DAMP stops acting above a point that moves with DECAY | 0 a sample | Low. A dead zone on a knob |
| D. `a1` and the filter's state in double | `Room`, `tick`, `chunk` | None | About 16 conversions a sample more, near 0.1 point | Does not fix it: the pole holds for a day (section 2) |
| E. A DC blocker after the room, in the UGen or as `LeakDC` in `\four_reverb` | 6 operations a sample, or 2 UGens and a RESTART | A high-pass at 3.8 Hz on every reverb sound | Near 0.04 point in the UGen. Two UGens in the def (21 today, `check_dsp` holds the count) | Hides it. The lines still hold the offset. A turn of the knobs away lets it out |
| F. A DC blocker in each line | `tick` and `chunk` | Everywhere: the low end decays faster at every setting | 24 operations a sample, near 0.15 point | The T60 tests at 0 Hz change. `process` must be proved again |
| G. A shorter knob range, or a gentler damp law in the SynthDef | four.lua or `\four_reverb` | Presets with a short decay change | 0, or control-rate UGens and a RESTART | The UGen stays open to the fault. A range changes what a stored value means |

A and B are the same mechanism. A is the one whose constant has a reason, and its reach
shrinks as the decay grows, where the tail can be heard. C keeps the 8 lines on one
shelf shape, but they do not decay at one rate there today either (section 7).

## 5. The recommendation: A

The rule: the loss filter's pole stays inside the circle on which the room's 0 Hz decay
lies, `10^(-3 / (fs decay))`. What the filter remembers then falls 60 dB in `decay`
seconds or sooner, at every knob place. The gain at 0 Hz stays G and the gain at the
top stays G R. A line at the floor has its shelf's middle above 4 kHz.

The change to `Room::setDecay` in ugen/four_core.h, as prototyped:

```cpp
        const double t = std::tan(3.14159265358979323846 * cross / fs);
        const double pmax = decay > 0 ? std::pow(10.0, -3.0 / (fs * decay)) : 0.0;
        const double qmin = (1.0 - pmax) / (1.0 + pmax);
        for (int c = 0; c < CH; c++) {
            if (!(decay > 0)) { b0[c] = 1.f; b1[c] = 0.f; a1[c] = 0.f; continue; }
            const double lg = -3.0 * llen[c] / (fs * decay);     // log10 of the gain at 0 Hz
            const double G = std::pow(10.0, lg), R = std::pow(10.0, lg / colour - lg);
            double q = t * std::sqrt(R);
            if (q < qmin) q = qmin;
            const double n = 1.0 / (1.0 + q);
            b0[c] = (float)(G * (R + q) * n); b1[c] = (float)(G * (q - R) * n); a1[c] = (float)((q - 1.0) * n);
        }
```

And one reader for the test, beside `designT60`:

```cpp
    // the seconds the pole of line c takes to fall 60 dB (1e9: it never does)
    double poleT60(int c) const {
        const double p = -(double)a1[c];
        return p >= 1 ? 1e9 : p <= 0 ? 0 : -3.0 / (fs * std::log10(p));
    }
```

What the prototype shows (the Mac, clang, `-O2`):

- The offset is gone. The run of section 1 with the floor:

| Place | 0.2 s | 1 s | 3 s |
|---|---|---|---|
| size 0.005, decay 0.10 s, colour 0.15 | 2.2e-8 | 1.4e-22 | 1.4e-22 |
| size 0.005, decay 0.20 s, colour 0.15 | 4.7e-6 | 5.7e-16 | 2.8e-22 |
| size 0.005, decay 0.30 s, colour 0.15 | 2.1e-5 | 5.5e-11 | 4.1e-22 |
| size 0.005, decay 0.45 s, colour 0.15 | 9.7e-5 | 2.0e-9 | 4.1e-18 |
| size 0.0105, decay 0.30 s, colour 0.15 | 1.4e-5 | 6.7e-12 | 4.2e-22 |
| size 0.0025, decay 0.14 s, colour 0.15 | 1.2e-7 | 3.8e-19 | 1.9e-22 |
| size 0.005, decay 2 s, colour 0.745 | 7.8e-2 | 2.8e-3 | 1.5e-6 |

- The map of section 2 is clean: 0 places with a pole at 1 and 0 with a slow pole.
- `test_core` prints `all passed`: its 138 rows of today and the 7 new ones, also at
  `-O3` and with `-DFOUR_NO_NEON`. The T60 rows print the same values as today.
  `process()` against `tick()`: 0 samples differ, also at the corner with the knobs
  moving.
- The sound. Click responses of 3 s, today's against the floor's, at 819 places (decay
  0.1 to 1.2 s, damp 0.4 to 1, three sizes). 621 are the same samples. The largest
  change is -62.7 dB (size 0.0025, decay 0.21 s, damp 1). By octave: -40 dB at 31.5 Hz,
  -42 dB at 63 Hz and -60 dB at 125 Hz. From 250 Hz up it is under -63 dB. No sample
  changes from 0.83 s up at any size, or from 0.5 s up at the default size.
- Why so little: a line meets the floor only where one pass of it already loses 45 dB
  or more at 100 Hz and 65 dB or more at 1 kHz. The room is its diffusion there, and
  the floor changes returns that lie far under it.

The steps:

1. ugen/four_core.h: the floor in `Room::setDecay`, with a comment that says why, and
   `Room::poleT60`. The comment above `setDecay` says "its middle at `cross` for any
   R": add the exception.
2. ugen/test_core.cpp: the block of section 6, in THE ROOM after the chunk rule's rows.
3. On the Mac: the proof (`clang++ -O2 -std=c++17 -Iugen/vendor/eurorack`), then
   `ugen/build_mac.sh` and `test/dsp/check_dsp.sh` with `FOUR_PLUGIN_DIR`. Every row
   must read as today: the probes run at decays of 0.8 s and more.
4. One probe job more in test/dsp/review/probe4.scd, with its row in `check_dsp.py`.
   The job plays noise into `\four_reverb` at `rev_decay` 4 and `rev_damp` 0.35. Then
   it sets them to 0.1 and 1. It stops the noise 2 s later and reads the mean of the
   next second. By the core's numbers that mean is near 0.004 today, for noise at 0.1
   rms. It must be under 1e-6. This is the only test of the path through the UGen and
   the def. Render it with the norns's scsynth too (`test/device/norns_nrt.sh`).
5. On the norns: deploy, `ugen/build_norns.sh` (it runs the proof with g++ and NEON),
   the binary back into `ignore/plugins/`, RESTART, then `four: FourStretch on` and
   `count: 199`. No `.sc` file changes, so the count cannot move. Keep the plugin of
   today in `~/fourstretch-backup/`.
6. The documents: the change log, the status table of CLAUDE.md, items 5 and 10 of
   doc/dev/plan.md, a line in ugen/README.md, and the state line of this file.

No param is added, renamed or re-ranged. No Lua changes.

To measure on the norns:

- `build_norns.sh` prints `all passed`.
- `measure.py budget`: the reverb adds 2.6 points today and the supported set reads
  48.5%. Both must stay inside the run's own spread. The work a sample is the same.
- The fault itself, which has no device number yet. Track 2 plays noise or a tone into
  the reverb (`fx_rev` 1, `rev_mix` up). Set `rev_decay` 4 and `rev_damp` 0.35, then
  `rev_decay` 0.1 and `rev_damp` 1, then stop the track. Record 2 s with
  `Norns.record` and read the mean. Do it with today's plugin first: the capture is 16
  bit, and 0.0045 at a full return is 147 steps. With the new plugin the mean must be
  the capture's own (read it once with `rev_mix` 0).

To listen for:

- Nothing, at any setting in use. From 0.83 s up the samples are the same.
- DECAY 0.2 to 0.5 s with DAMP at 1, at SIZE 0.5 and at 2 or more: a short, dark room.
  Against today's plugin it must sound the same. If the low end of that short room
  sounds longer or boomier, say so: that is where the -40 dB at 31.5 Hz lies.
- DECAY at 0.1 s and DAMP at 1 under a loud sound, then stop the sound. Expect no
  change by ear: today's offset is under hearing. The recording above shows it.

## 6. The tests

In THE ROOM of ugen/test_core.cpp. Each row with what it prints on a pass, and the
change that must make it fail. All four changes were made to the prototype and failed
as listed.

| Row | Prints | Fails with |
|---|---|---|
| `the loss filter, every knob place: lines with a pole at 1` (3 rates, 3 sizes, decay 0.05 to 60 s, colour 0.05 to 1) | 0.00 | The floor removed: 3143 |
| `...and the pole's own 60 dB time against the decay, at most` (under 1.001) | 1.00 | The floor removed: 2e10. The floor 4 times looser: 4.01 |
| `...and from 1 s up no line is at the floor: T60 at 4 kHz, largest error` (colour 0.15 to 1, under 1e-4) | 0.00 | A fixed floor at 50 Hz: 0.28 |
| `decay 0.1 s, colour 0.15: designed T60 at 0 Hz, largest error` (under 0.01) | 0.00 | `a1` clipped and q left alone: 0.70. The floor removed: 0.62 |
| `into decay 0.1 s, colour 0.15, then silence: what is left after 1 s, dB` (under 1e-9) | -300.00 | The floor removed: -49.58 |
| `...and into decay 0.3 s, dB` | -204.50 | The floor removed: -64.54. The floor 4 times looser: -135.88 |
| `process() against tick() at decay 0.1 s, colour 0.15: samples that differ` (two sizes, knobs moving) | 0.00 | A guard: it passes today too |

The third row is the fence on the other side: a floor that reaches into normal settings
moves the shelf's middle, and the row reads it. The block as prototyped:

```cpp
        // 6. the loss filter's pole. A short decay with a dark colour asks
        // for a pole at 1 (as a float it WAS 1 on all 8 lines at 0.1 s and
        // colour 0.15), and a filter with its pole at 1 holds its last output
        // for good. Every place the UGen can send: 3 rates, 3 sizes, decay
        // 0.05 to 60 s, colour 0.05 to 1.
        {
            double worst = 0, reach = 0; long atOne = 0;
            for (double fs : {44100.0, 48000.0, 96000.0})
                for (double size : {0.002, 0.005, 0.0105}) {
                    rb.init(mem2.data(), fs, size);
                    for (int di = 0; di <= 40; di++)
                        for (int ci = 0; ci <= 19; ci++) {
                            const float decay = (float)(0.05 * std::pow(1200.0, di / 40.0)), colour = 0.05f + 0.05f * ci;
                            rb.setDecay(decay, colour);
                            for (int c = 0; c < Room::CH; c++) {
                                if (!(rb.a1[c] > -1.f)) atOne++;
                                const double ratio = rb.poleT60(c) / decay;
                                worst = std::fmax(worst, ratio);
                                // from 1 s up, in the engine's range (colour 0.15 to 1), no line
                                // is at the floor: its middle is at 4 kHz, where the loss in dB
                                // is the mean of the loss at 0 Hz and at the top
                                if (decay >= 1.f && ci >= 2) {
                                    const double want = 2.0 / (1.0 / decay + 1.0 / ((double)colour * decay));
                                    reach = std::fmax(reach, std::fabs(rb.designT60(c, 4000) / want - 1));
                                }
                            }
                        }
                }
            expect(atOne == 0, "the loss filter, every knob place: lines with a pole at 1", (double)atOne);
            expect(worst < 1.001, "...and the pole's own 60 dB time against the decay, at most", worst);
            expect(reach < 1e-4, "...and from 1 s up no line is at the floor: T60 at 4 kHz, largest error", reach);
            // the floor moves the pole and nothing else: the gain at 0 Hz is the decay's
            rb.init(mem2.data(), 48000, 0.005); rb.setDecay(0.1f, 0.15f);
            double e0 = 0;
            for (int c = 0; c < Room::CH; c++) e0 = std::fmax(e0, std::fabs(rb.designT60(c, 0.001) / 0.1 - 1));
            expect(e0 < 0.01, "decay 0.1 s, colour 0.15: designed T60 at 0 Hz, largest error", e0);
            // the fault as it was found: noise at 0.1, the knobs go from 4 s and
            // colour 0.7 to the corner in 20 ms (15 blocks, as the engine's glide
            // moves them), the noise stops 2 s later. One second after that the
            // room must be silent. It held 0.0045 for good.
            auto left = [&](double d1, double c1) {
                rb.init(mem2.data(), 48000, 0.005);
                std::mt19937 r2(3); std::normal_distribution<float> n2(0, 0.1f);
                float iL[64], iR[64], pL[64], pR[64], peak = 0;
                for (long b = 0; b < 48000 * 6 / 64; b++) {
                    const double t = b * 64 / 48000.0;
                    double u = (t - 1.0) / 0.02; u = u < 0 ? 0 : u > 1 ? 1 : u;
                    rb.setDecay((float)(4.0 + (d1 - 4.0) * u), (float)(0.7 + (c1 - 0.7) * u));
                    for (int i = 0; i < 64; i++) { iL[i] = t < 3 ? n2(r2) : 0.f; iR[i] = t < 3 ? n2(r2) : 0.f; }
                    rb.process(iL, iR, pL, pR, 64);
                    if (t >= 4) for (int i = 0; i < 64; i++) peak = std::max(peak, std::max(std::fabs(pL[i]), std::fabs(pR[i])));
                }
                return (double)peak;
            };
            const double h1 = left(0.1, 0.15), h3 = left(0.3, 0.15);
            expect(h1 < 1e-9, "into decay 0.1 s, colour 0.15, then silence: what is left after 1 s, dB", db(h1));
            expect(h3 < 1e-9, "...and into decay 0.3 s, dB", db(h3));
            // and process() is tick() there too, with the knobs moving
            diff = same(48000, 0.005, 0.1, 0.15, 48000 * 2, noise, true);
            diff += same(48000, 0.0105, 0.1, 0.15, 48000 * 2, noise, true);
            expect(diff == 0, "process() against tick() at decay 0.1 s, colour 0.15: samples that differ", (double)diff);
        }
```

## 7. Not verified, and found on the way

- Nothing ran on the norns: not the build with g++ for 32-bit ARM, not the cost, not
  the fault through scsynth. The numbers above are the core's, on the Mac.
- The costs of candidates D, E and F are operation counts.
- Nobody listened. "-63 dB" is a number, not a judgement.
- Not read, behind paywalls: Jot and Chaigne (1991), Jot (1992), Jot (2015) and
  "Fifty years of artificial reverberation" (2012). Jot's filter is cited from Smith.
- At DAMP 1 the 8 lines do not decay at one rate today, far from the fault. At decay
  1 s the designed T60 of the lines runs from 0.46 to 0.71 s at 500 Hz. The proof reads
  this only at colour 0.5 (under 1%). [3] says the same of its own shelves beyond
  10 dB. This plan does not change it.
- The design value of T60 changes where the floor acts. At decay 0.2 s and damp 1 it
  goes from 0.06 to 0.07 s to 0.11 to 0.14 s at 100 Hz, nearer to what the knob says.
  With the floor one pass of the shortest line still loses 55 dB there, which is why
  the response moves by so little.

## Sources

1. J. O. Smith, Physical Audio Signal Processing, "First-Order Delay-Filter Design".
   https://ccrma.stanford.edu/~jos/pasp/First_Order_Delay_Filter_Design.html
2. The same, "Orthogonalized First-Order Delay-Filter Design" (it cites Jot and
   Chaigne, 1991).
   https://ccrma.stanford.edu/~jos/pasp/Orthogonalized_First_Order_Delay_Filter_Design.html
3. S. J. Schlecht and E. A. P. Habets, "Accurate reverberation time control in
   feedback delay networks", DAFx-17, sections 2.1 to 2.3.
   https://dafx.de/paper-archive/2017/papers/DAFx17_paper_11.pdf
4. J. Dattorro, "Effect design, part 1: reverberator and other filters", JAES 45 (9),
   1997, table 1 and section 1.3.5. https://ccrma.stanford.edu/~dattorro/EffectDesignPart1.pdf
5. J. O. Smith, the same book, "Zita-Rev1 Delay-Line Filters".
   https://ccrma.stanford.edu/~jos/pasp/Zita_Rev1_Delay_Line_Filters.html
6. Faust libraries, reverbs.lib, `zita_rev_fdn` and the `zita_rev1_stereo` demo.
   https://github.com/grame-cncm/faustlibraries/blob/master/reverbs.lib
7. F. Adriaensen, zita-rev1, reverb.cc (`Filt1::set_params`, the delay lengths).
   https://github.com/royvegard/zita-rev1/blob/master/source/reverb.cc
8. G. Luff (Signalsmith Audio), "Let's write a reverb", 2021.
   https://signalsmith-audio.co.uk/writing/2021/lets-write-a-reverb/
