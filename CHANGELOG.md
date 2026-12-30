# Changelog

What changed in each release of four. The change by change development log is in
[doc/dev/changelog.md](doc/dev/changelog.md).

## Unreleased

### Fixed

- A PSET now keeps the clock lock of each track. Before, only track 1 came back locked
  after a load, and the other tracks drifted.

## v0.2.0-beta (2026-12-28)

After the update, do SYSTEM > RESTART. If four's screen then says `PLUGIN INSTALLED`, do
one more restart.

### New

- GRAIN can read the line input live, with no take (the source LIVE on the picker), with
  feedback and a delay in beats.
- Three new effects: PITCH, SHIFT (frequency shifter) and VOWEL. Each slot now has nine
  types.
- AUTOSAMPLE plays other MIDI gear note by note and turns it into a multisample. Each pass
  is saved to disk, with a choice of bit depth.
- LOAD: on an empty TAKE, K3 opens the norns file browser and loads a WAV file into the
  track.
- The clock: the tempo is on SCENE, and four follows the norns clock source, MIDI clock
  included. A loop in whole beats keeps its length on a tempo change.
- TRACKS shows each track's level in dB, a meter, MUTE and SOLO.
- K1 + E1 shows the mix of the four tracks from any page.
- Copy a track's settings onto another track.
- Eight modulators (was four), a PRESS shape for aftertouch, and FOLLOW: an envelope can
  follow a track, for example to duck another track.
- Scenes can chain, and MIDI Program Change recalls them.
- A take can record from the input, from a track or from the mix.
- Hold K3 to open a picker for the voice, the filter type and the effect type.
- On DELAY and REVERB, turning WET up starts the focused track sending. Hold K3 to set each
  track's send.
- Three grain randoms: reverse, pitch scale and level.
- Support for an Exquis, a MIDI map for a Korg nanoKONTROL2, and MIDI faders for the mixer.

### Changed

- Every page is redrawn. The screens use words and pictures of each voice and effect.
  MIX is now called MASTER (its params keep their names).
- PADS shows its eight slices as tiles.
- The effects are stronger at the same knob position.
- Lower CPU use: parts that are off cost nothing, and the room reverb costs about half.
- The README and the guide are shorter, and the internal notes moved to doc/dev.

### Fixed

- Changing an effect's type no longer leaves a dip in the sound.
- A new take starts at the start of its track's buffer. A long take no longer becomes a
  60 second loop with silence in it.
- No gap at the loop point in WARP and PV.
- Clearing the tape no longer causes an audio dropout.
- The delay and the reverb stop without a click.
- The room reverb keeps no DC offset at short decays.
- Loading a file no longer freezes the screen.
- A voice change keeps the track's sound and position.

## v0.1.0-beta (2026-11-16)

The first public beta: four stereo tracks and five voices (PLAY, GRAIN, WARP, PV and
CLOUD). Each track has a filter and two effect slots. The tracks share a delay, a reverb
and a tape loop.
