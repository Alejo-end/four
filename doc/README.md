# four: documents

Start with the [README](../README.md).

## For players

| Document | What it covers |
|---|---|
| [manual.md](manual.md) | The full guide: every page, the grid, MIDI, saving and troubleshooting. |
| [controls.md](controls.md) | Every key and encoder on every page. Generated from the code. |
| [octatrack-midi.md](octatrack-midi.md) | An Octatrack as a MIDI controller. |
| [nanokontrol2-midi.md](nanokontrol2-midi.md) | A Korg nanoKONTROL2 as a MIDI controller. |
| [../data/README.md](../data/README.md) | The MIDI maps that ship with four. |
| [../ugen/README.md](../ugen/README.md) | The FourStretch plugin: what is in it, how it installs, how to build it. |
| [../visuals/README.md](../visuals/README.md) | Live visuals in a browser that follow four over OSC. |
| [signal-flow.svg](signal-flow.svg) | The signal flow in one picture. |
| [../CHANGELOG.md](../CHANGELOG.md) | What changed in each release. |

## For developers

[dev/](dev/) holds the working notes: plans, design reviews, the change by change log
([dev/changelog.md](dev/changelog.md)), the device walkthrough and the measurements from
the norns. Many of them describe work in progress or ideas that were dropped. The code is
the reference.

The checks run on a Mac or Linux computer with `lua test/check.lua`. The plugin's own
test is described in [../ugen/README.md](../ugen/README.md).
