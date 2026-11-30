# Korg nanoKONTROL2 as a controller

The nanoKONTROL2 is the mixer of four. Its eight faders go to four's fader block
(lib/minput.lua), which picks up: a fader moves its knob only after it reaches the knob's
value, so a scene or a preset is never pulled back by a fader left somewhere else. Its knobs
and buttons go through `data/nanokontrol2.pmap`. The controller must be in CC mode with its
factory CCs on MIDI channel 1 (Korg's manual, or the KORG KONTROL Editor, says how).

## Setup

1. Connect the nanoKONTROL2 to a USB port of the norns.
2. In SYSTEM > DEVICES > MIDI, put it on port 1. If it is on another port, change `dev=1`
   in the file to that port.
3. Copy the map to the norns, then load four again:

       scp data/nanokontrol2.pmap we@norns.local:~/dust/data/four/four.pmap

   This replaces any mapping made with MIDI learn. To keep the old file, copy it away first.
4. In PARAMS > mixer faders, set `fader channel` to 1 and `first fader cc` to 0. Save a
   PSET to keep the setting.

## The strips

| Strip | Fader (CC 0 to 7) | Knob (CC 16 to 23) | M button (CC 48 to 51) |
|---|---|---|---|
| 1 to 4 | track 1 to 4 level | track 1 to 4 cutoff | track 1 to 4 mute |
| 5 | delay WET (`delay_mix`) | delay feedback (`delay_fb`) | |
| 6 | reverb WET (`rev_mix`) | reverb decay (`rev_decay`) | |
| 7 | engine and tape (`mix`) | delay into reverb (`dly_rev`) | |
| 8 | master (`out_level`) | the scene fade (`scene_morph_amt`) | |

## Transport

| Button | CC | What it does |
|---|---|---|
| PLAY | 41 | recall the selected scene (`scene_recall`) |
| STOP | 42 | stop all (`stop_all`), press again to start |
| REC | 45 | record on the focused track (`rec`), press again to stop |
| CYCLE | 46 | freeze (`freeze`) |

A press toggles a mute, STOP, REC and CYCLE (norns toggles a binary param when a CC is
above 0 and ignores the release). The S and R buttons, the track and marker buttons, and
the rewind and forward buttons are free.

## Things to know

- The knobs do not pick up: the first turn of a knob sets the cutoff to the knob's place.
  Turn a cutoff knob to where you hear it before you play.
- The button lights do not follow four.
- Nothing here has run with a nanoKONTROL2 yet. Try each control once before a show.
