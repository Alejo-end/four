# A usability review of doc/dev/ui-design.md (2026-11-29)

An Opus review of the redesign, before it was built. It walked five tasks through the
mock-ups: a first session, a mid-set change with one hand, live input into PLAY, the
sends for one track, and an undo. The user said to take the recommended answers, so the
build follows every fix and every recommendation below.

## Findings, worst first, and the fix the build takes

1. Every page: the mix pop changes what K1 means partway through a hold. A turn of E1
   under K1 opens the pop, and the same turn also moves the focus. Fix: the first E1
   detent opens the pop on the current track, later detents change track. E2 rests
   outside DELAY and REVERB.
2. K3 held means five things (picker, OFF, UNDO, KILL, BLOOM). Fix: K3 held on TRACKS is
   the same picker as on VOICE. OFF is in the wheel, and K2 turns a track back on.
3. The pickers print `E2 SIZE E3 DENSITY` while E2 is SRC or SLOT. Fix: print "brings
   SIZE, DENSITY" with no encoder names, or the knob words only after the release.
4. SCENE: after a fade, K2 to land B is STOP while K1 is still down. Fix: keep
   `LET GO OF K1 THEN K2` in the say while K1 is held with the fade above 0.
5. Changing track got harder for one hand (K1+E1 opens the pop). Fix 1 eases it. If it
   is not enough, the pop opens only from the second detent.
6. `IN` means two things (TAKE's source, VOICE's live input). Fix: VOICE's source tag
   is `LIVE`.
7. Live input into PLAY is undefined. Fix: on entry say `LOCKED - K2 OPENS`. When PLAY
   takes over a locked ring, its loop starts at the write flag.
8. EFFECT: after picking slot 2's type, E2 and E3 still move slot 1. Fix: say
   `SLOT 2 RESON - K1 SHAPES` at the release.
9. Greys: HAIR (1) and RAIL (2) will not separate in a dark room. Fix: RAIL is 3, words
   that carry state are 6 or more. Look on the OLED before the effects step.
10. Smaller: `NO SEND - K1+E1` becomes `K1+E1 THEN E2`. A recall says `< BACK`. The pan
   reads `L60` and `R60` in words a player knows (`PAN L60`). The value pop must not
   cover track 4's bar in the mix pop.

## What works well

The chip, tag and quiet-word grammar, and the say in one place. TAKE zooms onto the
take. One `EMPTY - K2 REC` everywhere. K2 is the throw on all four effect pages. The
chain mark, and the sends row on DELAY and REVERB. The picker commits once at the
release, and K1 cancels it. Slot 2's type and the pan get a place. Animations move only
with sound.

## The open decisions of doc/dev/ui-design.md, as taken

1. In the mix pop on DELAY and REVERB, E2 is the track's send. Elsewhere E2 rests.
2. `K1+E3 FADES` shows at rest while B is filled and the fade is at 0, hidden during it.
3. EFFECT keeps K1 for slot 2 (no new param), with the say of finding 8.
4. K3 held on TRACKS is the picker.
5. The reverb as four wide rooms: the designer's choice, the user to look at it.
6. MOTION shows three rows with a title row.
7. The take's picture has 1024 bins. An old PSET's strip is stretched at load.
8. Order: the kit and chrome, then TRACKS and the mix pop, then TAKE and VOICE, then
   the effects and the rest.
