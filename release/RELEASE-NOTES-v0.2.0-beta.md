four is a live sampler for norns. Record any line-level sound onto four stereo tracks, then loop, stretch, grain and filter the takes while you play.

This is the second public beta.

## Install

In maiden, type:

```
;install https://github.com/Alejo-end/four
```

Then do SYSTEM > RESTART and select four. The restart also installs four's plugin. There is nothing to build.

Website: https://alejo-end.github.io/four-site/

## Highlights

- GRAIN on the live input, with no take needed.
- New effects: PITCH, SHIFT and VOWEL.
- AUTOSAMPLE turns other MIDI gear into a multisample.
- LOAD a WAV file into a track.
- Clock sync, track meters, MUTE and SOLO, eight modulators and scene chains.
- Every page redrawn, and lower CPU use.

The full list is in [CHANGELOG.md](https://github.com/Alejo-end/four/blob/main/CHANGELOG.md).

## Upgrade from 0.1.0-beta

In maiden, update four (or run the install line again), then do SYSTEM > RESTART. If four's screen says `PLUGIN INSTALLED`, restart once more. The page MIX is now called MASTER. Its params keep their names.

## Known issues

- Built and measured on a norns shield with a Raspberry Pi 4. A CM3+ norns has a slower processor: use fewer heavy tracks and set unused tracks to OFF.
- The sound drops out above about 60 % CPU. The header shows `CPU` near the limit.
- CHORUS and FLANGE dip briefly on a steady tone.

Please report problems as GitHub issues, with the lines that start with `four:` from maiden's SuperCollider tab.
