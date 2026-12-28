# lines post draft (Library, tag: norns)

Title: four: a live sampler with time stretch

---

[demo video embed]

four records what you play onto four stereo tracks. Each take loops, and you reshape it while it plays.

Each track holds up to 60 seconds and plays it through one of five voices. They are PLAY (varispeed), GRAIN, WARP, PV and CLOUD. WARP is a time stretch at the same pitch. PV is a phase vocoder that can hold one moment as a drone. CLOUD is Mutable Instruments Clouds. GRAIN can also read the live input. Then a diode ladder filter, drive and crush, two effect slots and sends to a shared delay and reverb.

A tape loop runs under the tracks, with slice pads. There are eight scenes with a crossfader, a motion recorder for knob moves, eight modulators and AUTOSAMPLE for other MIDI gear.

Everything works from the three keys and three encoders. The website shows every page on four's real screen:
https://alejo-end.github.io/four-site/

### Requirements

- norns or norns shield with current software
- a line-level sound at the input
- optional: grid or Launchpad Mini MK3, MIDI controller, crow

Built and measured on a norns shield with a Raspberry Pi 4. A CM3+ norns has a slower processor: use fewer heavy tracks and set unused tracks to OFF. Reports from CM3+ owners are welcome.

### Documentation

Full guide: https://github.com/Alejo-end/four/blob/main/doc/manual.md
Every key and knob: https://github.com/Alejo-end/four/blob/main/doc/controls.md

### LLM disclosure

four was made with help from Claude, an AI coding assistant. It wrote and reviewed much of the Lua, SuperCollider and C++ code, the tests and the documentation under my direction. The design, the sound choices and the testing on a real norns shield are mine. Commits it co-wrote carry a Co-authored-by line in the git history.

### Download

```
;install https://github.com/Alejo-end/four
```

Then SYSTEM > RESTART. The restart also installs four's SuperCollider plugin.

This is a public beta. Bugs and ideas are welcome here or as GitHub issues:
https://github.com/Alejo-end/four/issues

For shieldXL owners there is a printable case:
https://github.com/Alejo-end/shieldxl-case
