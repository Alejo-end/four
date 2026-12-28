# four

A live sampler for [norns](https://monome.org/docs/norns/). Record any line-level sound
onto four stereo tracks, then loop, stretch, grain and filter the takes while you play.

![four on a norns shieldXL in its black case](doc/four-on-device.png)

*four on a norns shieldXL with a Raspberry Pi 4, in the
[shieldXL snug case](https://github.com/Alejo-end/shieldxl-case) printed in black PETG.*

The website shows every page on four's real screen:
[alejo-end.github.io/four-site](https://alejo-end.github.io/four-site/).

## Install

In maiden, type:

```
;install https://github.com/Alejo-end/four
```

Then do SYSTEM > RESTART and select four. The restart also installs four's SuperCollider
plugin. There is nothing to build.

## Requirements

- A norns or a norns shield with current software (built on norns release 260102).
- A line-level sound at the norns input.
- Optional: a monome grid or a Launchpad Mini MK3. Other Launchpad and APC models work
  through [midigrid](https://github.com/jaggednz/midigrid).
- Optional: a MIDI controller, a USB typing keyboard or a crow.

## Quick start

1. On TAKE, press K2, play something, and press K2 again. The take loops.
2. Turn E2 and E3 to set the start and the end of the loop.
3. Turn E1 to VOICE. Press K3 to step through the voices.
4. Turn E1 to FILTER and EFFECT, and turn the knobs up.
5. On DELAY or REVERB, turn E2 (WET) up. The track in focus starts to send.
6. Hold K1 and turn E1 two steps to select track 2. Record a second take.
7. On SCENE, press K3 to keep the sound. Change things, then hold K1 and turn E3 to fade
   back.

On every page, K1 + K2 stops and starts everything, and a tap of K1 + K3 turns all
effects off.

## Features

- Four stereo tracks, each with a take of up to 60 seconds.
- Five voices per track: PLAY (varispeed), GRAIN, WARP and PV (time stretch at the same
  pitch) and CLOUD (Mutable Instruments Clouds). GRAIN can also read the live input.
- A diode ladder filter, drive and crush, and two effect slots with nine effect types.
- Sends to a shared bucket brigade delay and a room reverb.
- A tape loop under the tracks, with eight slice pads and a step sequencer.
- Eight scenes with a crossfader, a motion recorder for knob moves and eight modulators.
- AUTOSAMPLE: turns other MIDI gear into a multisample.
- Every parameter maps to MIDI. Grid optional.

Part of the sound comes from four's own plugin, FourStretch (C++ for SuperCollider). The
repository ships it built for norns, and it installs on the first restart. See
[ugen/README.md](ugen/README.md).

## Documentation

- [The full guide](doc/manual.md): every page, the grid, MIDI, saving and troubleshooting.
- [Every key and knob](doc/controls.md), generated from the code.
- [All documents](doc/README.md).

## Known limits

- Built and measured on a norns shield with a Raspberry Pi 4 (32-bit norns system). A
  CM3+ norns has a slower processor: use fewer heavy tracks and set unused tracks to OFF.
- SuperCollider runs on one processor core, and the sound drops out above about 60 %
  load. Four CLOUD tracks use about 30 % on a Pi 4. The header shows `CPU` near the limit.
- A track set to OFF costs nothing. A CLOUD track keeps working in silence, so set unused
  tracks to OFF (on TRACKS, hold K3 and turn E3).
- If the plugin does not load, four plays stock versions of its voices and effects.
- CHORUS and FLANGE dip briefly on a steady tone. This is how the effects work.

Please report problems as [GitHub issues](https://github.com/Alejo-end/four/issues), with
the lines that start with `four:` from maiden's SuperCollider tab.

## Links

- Website: [alejo-end.github.io/four-site](https://alejo-end.github.io/four-site/)
- lines thread: TODO
- [Changelog](CHANGELOG.md)
- [License](LICENSE)

## License and credits

four is free software under the [GNU General Public License v3](LICENSE).

CLOUD is Mutable Instruments Clouds by Emilie Gillet (MIT license), as ported to
SuperCollider by Volker Böhm in mi-UGens (GPL v3). The copied code and its notices are in
[ugen/vendor](ugen/vendor/README.md).

The case in the picture is a rework of the
[shieldXL case by loopmasta](https://github.com/loopmasta/shieldXL-case), under the GNU
General Public License v3.
