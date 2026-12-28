-- mscenes: scenes, scene morphing, and the safe-state snapshot — the
-- "remember this / go back to that" layer.
--
-- three features, one data model:
--   SCENES   8 slots, each a flat map { param_id = value } captured from the
--            live params. recall writes them back through params:set, so the
--            engine, the tape and the display all follow for free — a scene
--            is not a second source of truth, it's a photograph of the one
--            that exists.
--   MORPH    a crossfade between two ends, over the subset of params that
--            can be interpolated. B is a stored slot (scene_slot). A is the
--            sound you have now (LIVE, the default) or another stored slot
--            (scene_slot_a). one knob (scene_morph_amt) moves the whole
--            instrument along that line, both ways.
--   SAFE     one "last known good" snapshot + an instant restore. capture it
--            before you do something reckless (see the chaos throw below);
--            restore drops you straight back on your feet.
--
-- NOTHING here stores audio. scenes are control state only: a recall does not
-- bring back the take you have since overdubbed (that's what PSETs + the tape
-- wav are for, see mtape). that's also what makes it cheap — 8 slots is ~600
-- numbers, and a recall is ~80 params:set calls.
--
-- WHAT IS AND ISN'T IN A SCENE — the lists are right below and they are
-- deliberate. in: everything that shapes the sound of the take (window,
-- grain/clouds, stretch, tape loop, filter, delay, reverb, shimmer, voices).
-- out: the hardware/config layer (midi channel, keys, root note), the SYSTEM
-- levels (in/out/monitor/hp), the capture transports (rec, tape_rec), the
-- master STOP, the motion transport, and the UI selectors (slice cursor).
-- a scene changes how it sounds, never how it's plumbed or whether it's
-- running.
--
-- THE MORPH IS FRAME-COALESCED. scene_morph_amt's action only marks the sweep
-- dirty; M.tick() applies it at most once per redraw frame (the existing 15fps
-- clock — no new process, same modulation grid the gesture looper runs on).
-- a fast CC sweep would otherwise fire ~40 params x 128 CC steps at the engine
-- in a second; this caps it at 15 passes/s, and the per-param deadband below
-- drops the ones that aren't actually moving.

local floor, abs, min, max = math.floor, math.abs, math.min, math.max

local C            -- shared ctx, bound at init
local pget, clamp

local NUM_SLOTS = 8

-- ===========================================================================
-- the curated param lists
-- ===========================================================================
-- SCENE_RECALL_IDS is built from three ORDERED blocks, and recall/restore
-- walk it in order, so a scene lands in the order the engine wants it:
--
--   1 TIMBRE  the continuous voice: source blend, window, grain/clouds,
--             stretch shape, tape loop, voices
--   2 SPACE   the wet path: filter, drive, delay, reverb, shimmer
--   3 SWITCH  the discrete mode/type switches — LAST, on purpose: `mode`
--             respawns the SC voice, so switching it after everything else
--             means the new voice is BORN with the scene's params instead of
--             being born wrong and then jumped to them.
--
-- add a new mangle param to the right block and it joins scenes, morphs and
-- the safe snapshot at once (MOTION_IDS in mmotion is the same idea for the
-- gesture looper — the two lists are siblings, kept separate on purpose).

local TIMBRE_IDS = {
  -- source blend. NOT out_level: a scene must never rewrite your stage
  -- volume. (the safe snapshot does take it — see SAFE_EXTRA_IDS.)
  "mix", "sc_level", "cut_level",
  -- playback path + the output->buffer writers. resample only bites on
  -- the next armed take; regen and erode quietly rewrite the buffer, which
  -- is exactly why a scene should be able to pull them back to 0. wear is
  -- just a tone control and morphs freely. (orbit_* stays OUT of every
  -- list: it is a transport, like motion_*.)
  "dry_wet", "resample", "regen", "erode", "wear",
  -- window / scan
  "pos_start", "pos_end", "scan", "pos_jitter",
  -- grain + clouds (the granular character)
  "size", "density", "pitch", "spread", "pan", "grain_level",
  "grain_jitter", "grain_pitch_spread",
  "grain_rev", "grain_amp",   -- the grain randoms (the 108th change)
  "clouds_pos", "clouds_tex", "clouds_fb", "clouds_lofi",
  -- stretch shape (mode itself is a SWITCH, below)
  "warp_window", "warp_overlaps", "warp_rand",
  -- tape deck (loop bounds ride along, so a scene = a loop region too).
  -- cut_source is the record-SOURCE blend (dry..wet print) — continuous and
  -- slew-safe, so it morphs; it selects what WOULD be written, never writes.
  "tape_rate", "loop_start", "loop_end", "tape_pre", "tape_fade", "cut_source",
  -- polyphonic pad voices
  "voices", "voice_atk", "voice_rel", "pad_level",
  -- track 2 (four): the same knobs as track 1, so a scene keeps both
  "t2_level", "t2_pos_start", "t2_pos_end", "t2_scan", "t2_pitch", "t2_pan",
  "t2_pos_jitter", "t2_size", "t2_density", "t2_spread", "t2_grain_jitter",
  "t2_grain_pitch_spread", "t2_clouds_pos", "t2_clouds_tex", "t2_clouds_fb",
  "t2_clouds_lofi", "t2_warp_window", "t2_warp_overlaps", "t2_warp_rand",
  "t2_cutoff", "t2_resonance", "t2_grain_rev", "t2_grain_amp",
  -- NB: seq_slice (the PADS edit cursor) is deliberately NOT captured — it's a
  -- UI selector like scene_slot / motion_lane, not sound; a scene shouldn't
  -- move your cursor, and a morph must never lerp it across slices.
}

local SPACE_IDS = {
  "cutoff", "resonance", "drive",
  "delay_time", "delay_fb", "delay_mix", "dly_rev",
  "rev_decay", "rev_damp", "rev_size", "rev_early", "rev_moddepth",
  "rev_modfreq", "rev_low", "rev_mid", "rev_high", "rev_lowcut",
  "rev_highcut", "rev_mix",
  "shimmer", "shimmer_pitch", "shimmer_tone",
  -- COLOR and SPACE (four): each track's drive and crush, and its sends
  -- into the delay and the reverb
  "crush", "fx_dly", "fx_rev",
  "t2_drive", "t2_crush", "t2_fx_dly", "t2_fx_rev",
  "t3_drive", "t3_crush", "t3_fx_dly", "t3_fx_rev",
  "t4_drive", "t4_crush", "t4_fx_dly", "t4_fx_rev",
  -- THE EFFECT (four): each track's two effect knobs
  "effect_amt", "effect_rate", "t2_effect_amt", "t2_effect_rate",
  "t3_effect_amt", "t3_effect_rate", "t4_effect_amt", "t4_effect_rate",
  -- the second effect slot
  "effect2_amt", "effect2_rate", "t2_effect2_amt", "t2_effect2_rate",
  "t3_effect2_amt", "t3_effect2_rate", "t4_effect2_amt", "t4_effect2_rate",
}

local SWITCH_IDS = {
  "filt_type", "clouds_mode", "grain_shape", "grain_scale",
  "delay_sync",   -- a scene remembers whether the delay follows the clock
  "live_sync", "t2_live_sync",   -- ...and whether LIVE's delay does (the 109th change)
  "win_beats",    -- ...and whether the window's length does
  "freeze", "pv_freeze", "tape_freeze", "pad_input",
  "tape_reverse",   -- tape direction is a LATCHING state under the punch law
  "vis_look",   -- the look the visuals show: a scene can bring its own
  "t2_filt_type", "t2_clouds_mode", "t2_grain_shape", "t2_grain_scale", "t2_pv_freeze",
  -- THE EFFECT (four): which effect each track's slot holds
  "effect", "t2_effect", "t3_effect", "t4_effect",
  "effect2", "t2_effect2", "t3_effect2", "t4_effect2",
  "t2_mode",   -- respawns track 2's voice
  "mode",   -- last of the last: this one respawns the voice
}

-- `tape_reverse` IS captured/recalled. The punch law makes TAPE K3 a LATCHING
-- toggle (a tap holds tape_reverse=1 until tapped again), so it is a real state —
-- and the direction lives ONLY here: Mtape.update_tape_rate does
-- `tape_rate * (tape_reverse==1 and -1 or 1)` with tape_rate kept positive, so a
-- backwards scene is NOT stored in tape_rate. It is in MORPH_EXCLUDE, though: a
-- morph must not flip the tape mid-sweep (a hard event, like a freeze).

local function append(dst, src)
  for i = 1, #src do dst[#dst + 1] = src[i] end
end

-- four: tracks 3 and 4 are classified exactly like track 2. Their ids
-- are track 2's with the number changed, appended (TIMBRE) or put beside
-- track 2's (SWITCH, so `mode` stays last of the last).
local function more_tracks(list)
  local out = {}
  for i = 1, #list do
    local id = list[i]
    out[#out + 1] = id
    local rest = id:match("^t2_(.+)$")
    if rest then
      out[#out + 1] = "t3_" .. rest
      out[#out + 1] = "t4_" .. rest
    end
  end
  return out
end
TIMBRE_IDS = more_tracks(TIMBRE_IDS)
SWITCH_IDS = more_tracks(SWITCH_IDS)
-- the sends are sound (what feeds what), so a scene keeps them and a morph
-- crosses them smoothly
for from = 1, 4 do
  for to = 1, 4 do
    if from ~= to then SPACE_IDS[#SPACE_IDS + 1] = "send_" .. from .. "_" .. to end
  end
end

local SCENE_RECALL_IDS = {}
append(SCENE_RECALL_IDS, TIMBRE_IDS)
append(SCENE_RECALL_IDS, SPACE_IDS)
append(SCENE_RECALL_IDS, SWITCH_IDS)

-- MORPH-SAFE = recall MINUS these. the rule, in one line: a morph never
-- flips a hold, never re-routes your notes, never writes the buffer, and
-- never changes the voice structure.
--   freeze / pv_freeze / tape_freeze  holds. crossing 0.5 mid-sweep is a
--     hard event, not a texture — recall the scene if you want the hold.
--   pad_input  note ROUTING. flipping it mid-sweep re-points the keyboard
--     and releases sounding pad voices.
--   resample / regen  the buffer writers. a sweep must stay undo-able, and
--     audio already committed to the buffer is not.
--   voices  the poly CAP. lerping it crosses integers, and every crossing
--     re-caps the engine's allocator — which steals (cuts) held pad notes
--     mid-sweep. structure, not texture: a recall sets it, a morph doesn't.
-- consequence, worth knowing: morph at amt=1 is NOT the same as recall(B) —
-- it moves the morph-safe subset only. sweep to 1, then K2 RCL to land the
-- rest. (the SCENE page says so: see M.unlanded + the "K2 TO LAND THE REST" cue.)
local MORPH_EXCLUDE = {
  freeze = true, pv_freeze = true, tape_freeze = true,
  pad_input = true, resample = true, regen = true, erode = true,
  voices = true,
  -- mode respawns the SC voice: crossing 0.5 mid-sweep is a click + a voice
  -- born with half-morphed params, not a texture. tape_reverse flips playback
  -- direction: also a hard event, not something to cross gradually. recall
  -- carries both; a morph leaves them (sweep to 1, then K2 RCL to land).
  mode = true, tape_reverse = true,
  -- track 2's mode and hold, for the same reasons as track 1's
  t2_mode = true, t2_pv_freeze = true,
  t3_mode = true, t3_pv_freeze = true, t4_mode = true, t4_pv_freeze = true,
  -- the window lock switching mid-sweep re-cuts the window in one frame
  win_beats = true,
  -- a look is a choice, not a texture: it changes at a recall, never mid-sweep
  vis_look = true,
  -- Clouds goes silent for a moment at a mode change: a recall lands it
  clouds_mode = true, t2_clouds_mode = true, t3_clouds_mode = true,
  t4_clouds_mode = true,
}

-- the two complementary halves of the recall list: what a morph carries, and
-- what it deliberately leaves behind (the latter drives the page's cue).
local SCENE_MORPH_IDS = {}
local MORPH_SKIPPED_IDS = {}
for i = 1, #SCENE_RECALL_IDS do
  local id = SCENE_RECALL_IDS[i]
  if MORPH_EXCLUDE[id] then
    MORPH_SKIPPED_IDS[#MORPH_SKIPPED_IDS + 1] = id
  else
    SCENE_MORPH_IDS[#SCENE_MORPH_IDS + 1] = id
  end
end

-- the safe snapshot is the recall set PLUS the master out: if a throw (or a
-- fat finger) moved your level, the rescue should bring that back too. it
-- still refuses the SYSTEM levels, the transports and stop_all — a restore
-- must never unmute you, re-arm a recording, or undo a STOP you're leaning on.
local SAFE_EXTRA_IDS = { "out_level" }
local SAFE_SNAPSHOT_IDS = {}
append(SAFE_SNAPSHOT_IDS, SAFE_EXTRA_IDS)
append(SAFE_SNAPSHOT_IDS, SCENE_RECALL_IDS)

-- NEVER capture the scene_* params themselves. scene_morph_amt's action
-- re-fires the morph, so a snapshot that restored it would immediately
-- overwrite everything it just restored. (they're also UI selectors — not
-- sound.) this is a note to whoever adds the next param to the lists above.

-- WHAT A SCENE DELIBERATELY LEAVES OUT — the other half of the recall list.
-- membership is TOTAL: test/test_control.lua asserts every param in the
-- paramset is in SCENE_RECALL_IDS or here, never neither and never both, so
-- a NEW param cannot silently miss the decision (the defect that recurred:
-- purity, FINE_IDS, RATE_IDS and these lists each missed a new param).
-- adding a param now FAILS the harness until it is placed on one side.
local SCENE_EXCLUDE = {
  -- the master + STOP: a scene must never rewrite stage volume or unmute
  -- (out_level is the ONE of these the safe snapshot takes — SAFE_EXTRA_IDS)
  "out_level", "stop_all",
  "mute_1", "mute_2", "mute_3", "mute_4",   -- a hand on the mixer, like STOP
  -- capture transports + write plumbing: a scene changes how it sounds,
  -- never whether or what it is recording
  "rec", "tape_rec", "rec_level", "pre_level", "clear_rec", "sample_file",
  "t2_file", "t3_file", "t4_file",   -- four: each track's own material
  "rec_wait", "rec_thresh", "rec_end", "rec_source", "rec_align", "rec_sync",
  -- GRAIN's source is a view of the mode, which a scene recalls
  "grain_src", "t2_grain_src", "t3_grain_src", "t4_grain_src",
  "loop_sync",
  "take_undo", "undo_keep",
  "export_take", "take_tighten", "print_take", "print_len",
  "pad_chop", "pad_even",
  -- the autosampler: a pass that records, and how it plays the outboard
  "as_go", "as_port", "as_ch", "as_low", "as_high", "as_step", "as_vel",
  "as_hold", "as_wait", "as_tail", "as_floor",
  "as_name", "as_save", "as_bits",
  -- UI cursors + the per-pad lock EDITORS (the locks themselves ride the
  -- padlock pset, not scenes)
  "seq_slice", "pad_voice", "pad_pitch",
  "track_sel",   -- four: which track VOICE and FILTER address
  "route_sel",   -- four: the ROUTE grid's cursor
  -- config / keys
  "keys_enable", "midi_channel", "fader_ch", "fader_cc", "root_note", "kb_octave", "pitch_quant",
  -- the other machines' transports, and scene's own params (NEVER capture
  -- scene_*: scene_morph_amt's action re-fires the morph)
  "motion_rec", "motion_play", "motion_lane", "motion_depth", "motion_len",
  "motion_bars", "mod_focus",
  "orbit_on", "orbit_rate", "orbit_reach",
  -- the sequencer is a machine like the orbit: its run, and the pattern it
  -- generates, are left where they are by a scene
  "step_run", "step_div", "step_len", "step_fill", "step_order",
  "step_chance", "step_gate",
  -- the beat repeat: a hold you play, not a sound a scene keeps
  "beat_repeat", "repeat_div",
  -- the throws (the 104th change): a hold you play, and the param is only a
  -- view of its snapshot
  "throw_open_1", "throw_open_2", "throw_open_3", "throw_open_4",
  "throw_inf", "throw_kill", "throw_wash", "throw_bloom", "throw_eng",
  "throw_tape", "throw_heal", "throw_dry",
  -- the modulation out: routing to other gear, not sound
  "out_src", "out_midi", "out_ch", "out_cc", "out_crow",
  -- the visuals link: routing to a computer, not sound
  "osc_on", "osc_host", "osc_port", "vis_flash", "vis_midi",
  -- the modulators: machines too. A scene moves the knobs they ride on
  "lfo1_target", "lfo1_shape", "lfo1_period", "lfo1_rate", "lfo1_depth",
  "lfo2_target", "lfo2_shape", "lfo2_period", "lfo2_rate", "lfo2_depth",
  "lfo3_target", "lfo3_shape", "lfo3_period", "lfo3_rate", "lfo3_depth",
  "lfo4_target", "lfo4_shape", "lfo4_period", "lfo4_rate", "lfo4_depth",
  "lfo1_track", "lfo2_track", "lfo3_track", "lfo4_track",
  "lfo1_src", "lfo1_rise", "lfo1_fall", "lfo2_src", "lfo2_rise", "lfo2_fall",
  "lfo3_src", "lfo3_rise", "lfo3_fall", "lfo4_src", "lfo4_rise", "lfo4_fall",
  "scene_slot", "scene_slot_a", "scene_morph_amt", "scene_recall_mode", "scene_scope",
  "scene_glide",
  "scene_capture",
  "scene_recall", "scene_next", "scene_clear", "scene_safe_capture",
  "scene_safe_restore", "chaos_throw",
  -- the chain (the 106th change): how the bank walks, not a sound
  "scene_rule", "scene_chance", "scene_hold", "scene_pc",
  -- copy a track (the 107th change): a gesture, not a sound
  "copy_from", "copy_track",
}
-- modulators 5 to 8 (the 118th change), machines like the first four
for i = 5, 8 do
  for _, w in ipairs({ "target", "shape", "period", "rate", "depth", "track", "src", "rise", "fall" }) do
    SCENE_EXCLUDE[#SCENE_EXCLUDE + 1] = "lfo" .. i .. "_" .. w
  end
end

-- ===========================================================================
-- module state
-- ===========================================================================

local M = {
  slots = {},         -- slots[1..8] = { id = value } (nil = empty)
  safe = nil,         -- the safe snapshot, same shape
  pending = nil,      -- slot waiting on a quantized recall (nil = none)
  chaos_live = false, -- a chaos throw is currently held
  -- exposed for the harness's classification checks
  SCENE_RECALL_IDS = SCENE_RECALL_IDS,
  SCENE_EXCLUDE = SCENE_EXCLUDE,
  SCENE_MORPH_IDS = SCENE_MORPH_IDS,   -- what a fade moves (test/device/session.py)
}

local dirty = false      -- a morph is pending for the next tick
local morphing = false   -- re-entry guard (a param action must never recurse)
local last_sent = {}     -- morph: the last value/norm we pushed, per param
local pending_clock      -- the quantized-recall coroutine (nil = none)

-- THE MORPH'S A END. B is the selected slot. A is chosen by scene_slot_a:
-- 0 is LIVE, the sound you were making when the fade left 0, and 1..8 is a
-- stored slot. Both are taken on the rising edge out of 0 and dropped when
-- you come home to 0 (or when something else moves the instrument, see
-- invalidate):
--   morph_from  the live snapshot at that edge. Every fade has one: it is
--               the A end when A is LIVE, and the fallback for any id the
--               A slot (or B) does not carry.
--   morph_a     the A slot's table, LATCHED at that edge (nil = LIVE).
--               Changing scene_slot_a mid-fade does not move it: the fade
--               keeps the A it left from until it comes home, so it never
--               jumps, and 0 always lands on a stored sound. The new A
--               takes over at the next departure.
--
-- A = LIVE is the default, and it is the morph as it always was: "from HERE
-- to that slot" makes ONE stored scene immediately useful (capture, mangle,
-- slide back). A = a slot is the two-scene crossfader: E3 at 0 is A, at 1
-- is B, and a recorded sweep replays between two fixed sounds.
local morph_from = nil
local morph_a = nil
local morph_a_n = 0      -- the latched A's number, for the screen (0 = LIVE)
local morph_b_n = 0      -- the B the fade last aimed at (a clear refuses it)
-- A HAND KEEPS WHAT IT MOVES DURING A FADE (C7 of doc/dev/signature-workflow.md).
-- fade_val holds the value the fade last wrote for each id. A param that no
-- longer holds it (or, before the first write, no longer holds the origin)
-- was moved by something else: a hand, MIDI, a motion lane, the rec stop.
-- It LEFT the fade (`left`): the fade skips it until it comes home, and home
-- leaves it where it was put. Capture by polling, never by wrapping `set`.
local fade_val = {}
local left = {}

local QUANT_BEATS = { 0, 1, 4 }   -- scene_recall_mode: NOW / BEAT / BAR
local GLIDE_MODE = 4              -- ...and GLIDE (scene_glide beats, then land)

-- ===========================================================================
-- param plumbing
-- ===========================================================================

local function lookup(id)
  return params.lookup[id] and params:lookup_param(id) or nil
end

local function slot_idx(slot)
  return clamp(floor((slot or pget("scene_slot", 1)) + 0.5), 1, NUM_SLOTS)
end

-- EVERY write in this module goes through here.
-- 1) params stay the single source of truth — we set the same ids the
--    encoders, keys and MIDI CCs set, and their actions do the engine work.
-- 2) the gesture looper is told the value came from US. mmotion captures by
--    polling for changes, so without this a scene jump or a morph sweep would
--    look exactly like forty hands on forty knobs and punch a lane for each.
--    scenes and motion stay orthogonal drivers: motion records the MORPH KNOB
--    (scene_morph_amt is in MOTION_IDS) and replays that — one lane, not forty.
local function pset(id, v)
  params:set(id, v)
  local mo = C.motion
  -- account for the RESOLVED value: a control quantizes what you hand it
  if mo and mo.account then mo.account(id) end
end

-- the morph's "already sent" memory is only valid while nothing else moves
-- the instrument, and its origin only while the sweep is the thing driving
-- the sound. reset_morph drops both, so the next amount move departs from
-- wherever we are by then. A capture or a clear needs only this: it changes
-- what a slot holds, and moves no param.
local function reset_morph()
  for k in pairs(last_sent) do last_sent[k] = nil end
  for k in pairs(fade_val) do fade_val[k] = nil end
  for k in pairs(left) do left[k] = nil end
  M.engaged = false
  morph_from = nil
  morph_a, morph_a_n, morph_b_n = nil, 0, 0
end

-- the INSTRUMENT moved (a recall, a restore, a chaos throw, a pset load):
-- reset the morph, and forget the key throws too. OPEN / WASH / INF / HEAL
-- each cache the values they displaced, to put back on un-latch; whatever
-- just moved the instrument moved those params as well, so un-latching would
-- write pre-recall values over the recall. A capture must NOT do this: it
-- moves nothing, and latch-OPEN, capture, un-latch is how a variant is built.
function M.invalidate()
  reset_morph()
  if C and C.throws_forget then C.throws_forget() end
end

-- ===========================================================================
-- feedback — every action says what it did, on screen AND in maiden
-- ===========================================================================
-- a scene action is far too easy to miss. capture moves ONE 13px box; recall
-- of the slot you just captured re-applies the sound you are ALREADY making,
-- so it is inaudible by definition; recall of an empty slot did nothing at all
-- and said nothing about it. that combination reads exactly like "the keys do
-- nothing, there's no sound" — which is what it was reported as, on a page
-- whose code was firing correctly the whole time. a performance page that
-- can't prove it worked is broken, whatever the code does.
--
-- so: one call, two audiences. `msg` is a chip on the page for ~1s; the detail
-- goes to maiden, where you can read the whole story after the fact (the
-- codebase already leans on bring-up prints for exactly this reason).
-- the "- SAME" variants are the important ones: they mean the action landed
-- and NOTHING moved, which is precisely why you can't hear anything.

local function say(msg, detail, slot)
  M.msg, M.msg_at, M.msg_slot = msg, C.frame, slot
  print("four: " .. (detail or msg))
end

local function say_recall(slot, n, moved)
  M.plays = slot   -- SCENE rings the scene that plays (the 103rd change)
  if moved == 0 then
    say("RECALL " .. slot .. " - SAME",
      "scene " .. slot .. " recalled — " .. n .. " params set, NONE moved: the"
      .. " instrument already sounds like this scene, which is why nothing"
      .. " changed. capture a DIFFERENT sound to another slot to hear a recall.",
      slot)
  else
    say("RECALL " .. slot,
      "scene " .. slot .. " recalled — " .. moved .. " of " .. n
      .. " params moved", slot)
  end
end

local function snapshot_ids(ids)
  local t, n = {}, 0
  for i = 1, #ids do
    local id = ids[i]
    if params.lookup[id] then
      t[id] = params:get(id)
      n = n + 1
    end
  end
  return t, n
end

-- region edges: two params that only mean something as a PAIR. setting them
-- one at a time means the consumer reads ONE new edge against ONE old one for
-- an instant — softcut can render up to a block of a region that is neither
-- the old nor the new one (and update_tape_loop's `hi-lo < 0.1` floor turns a
-- crossed pair into a 100ms loop, which jumps the head audibly). so: move the
-- edge that widens the region FIRST, and every intermediate contains a real
-- region instead of a bogus one. `start` key -> `end` key.
local EDGE_PAIRS = { pos_start = "pos_end", loop_start = "loop_end",
                     t2_pos_start = "t2_pos_end", t3_pos_start = "t3_pos_end",
                     t4_pos_start = "t4_pos_end" }
M.EDGE_PAIRS = EDGE_PAIRS   -- the harness asserts every _start/_end pair joins

-- A STORED window is clamped to the material before it is applied. Scenes
-- capture pos_start/pos_end verbatim, but the take may be shorter by the time
-- the scene comes back. The classic trap: capture a scene before recording
-- (window = the whole 60s buffer), record a 4s phrase (the rec-stop snaps the
-- window to it), recall the scene, and the window reopens over ~56 seconds of
-- nothing, so what you were listening to comes around once a minute. Beyond
-- C.take_len (the content high-water mark, from frame 0) there is silence BY
-- DEFINITION, so clamping a stored edge into it can only remove silence,
-- never sound. Only STORED values pass through here: a recall, a safe
-- restore, a morph target. Live values stay exact, so the encoder can still
-- open the window wherever it likes, and a sweep coming home restores the
-- origin verbatim (morph_from bypasses this).
--
-- The TAPE has the same trap: capture a scene while the tape is empty
-- (its loop 0..1), record a 4s pass (the loop closes around it), recall, and
-- the loop reopened over 60 seconds of nothing. A deck's material does not
-- start at 0, so the tape clamps to the EXTENT that was written (C.material:
-- lo, hi in the deck's own 0..1), and only when the stored loop is more than
-- TWICE the material and overlaps it. A loop's LENGTH is musical,
-- so a loop that is merely a little longer than what was
-- played into it is left alone; and a stored loop entirely elsewhere points
-- at something we cannot know about, and stays exactly as stored.
-- each track's window, by its track (C10 of doc/dev/signature-workflow.md): a
-- track's window is clamped against that track's own take (C.take_of)
local WINDOW_IDS = { pos_start = 1, pos_end = 1,
  t2_pos_start = 2, t2_pos_end = 2, t3_pos_start = 3, t3_pos_end = 3,
  t4_pos_start = 4, t4_pos_end = 4 }
local EXTENT_OF = {
  loop_start = "tape", loop_end = "tape",
}
-- the same pairs, both ways round (shared with motion replay)
local PARTNER = {}
for a, b in pairs(EDGE_PAIRS) do PARTNER[a], PARTNER[b] = b, a end
M.PARTNER = PARTNER

local function clamp_stored(id, v, tbl)
  if v == nil then return v end
  local tr = WINDOW_IDS[id]
  if tr then
    local any, tl
    if C and C.take_of then any, tl = C.take_of(tr)
    elseif C then any, tl = C.wave_any, C.take_len end
    tl = (any and tl) or 0
    if tl <= 0.002 or tl >= 0.999 then return v end   -- no/full material: exact
    local cap = EDGE_PAIRS[id] == nil and tl or (tl - 0.002)
    return v < cap and v or cap
  end
  local key = EXTENT_OF[id]
  if not (key and tbl and C and C.material) then return v end
  local mlo, mhi = C.material(key)
  if not mlo then return v end                      -- nothing known: exact
  local is_start = EDGE_PAIRS[id] ~= nil
  local s, e = v, tbl[PARTNER[id]]
  if not is_start then s, e = e, v end
  if s == nil or e == nil or s > e then return v end
  if not (s < mhi and e > mlo) then return v end    -- elsewhere: exact
  if e - s < 2 * (mhi - mlo) then return v end       -- near the material: exact
  local ns, ne = max(s, mlo), min(e, mhi)
  if ne - ns < 0.002 then return v end
  return is_start and ns or ne
end

-- set one param and report whether the value actually MOVED. the count of
-- moved params is what tells a performer why a recall was silent: 0 moved
-- means the scene and the live sound are already the same.
local function set_moved(id, v)
  local before = params:get(id)
  pset(id, v)
  return params:get(id) ~= before and 1 or 0
end

-- apply a stored table, walking `ids` IN ORDER (timbre -> space -> switches;
-- see the list comment). params missing from the table are skipped, so a
-- scene captured by an older version still recalls what it does know.
-- returns: how many params were set, how many of them actually changed.
local function apply(tbl, ids)
  if not tbl then return 0, 0 end
  local n, moved = 0, 0
  local done                      -- edge partners already set (nil until needed)
  for i = 1, #ids do
    local id = ids[i]
    local v = clamp_stored(id, tbl[id], tbl)
    if v ~= nil and params.lookup[id] and not (done and done[id]) then
      local partner = EDGE_PAIRS[id]
      local pv = partner and clamp_stored(partner, tbl[partner], tbl)
      if pv ~= nil and params.lookup[partner] then
        -- outward edge first: if the new start moves LEFT it's the widening
        -- one, else the new end is
        if v < params:get(id) then
          moved = moved + set_moved(id, v) + set_moved(partner, pv)
        else
          moved = moved + set_moved(partner, pv) + set_moved(id, v)
        end
        done = done or {}
        done[partner] = true
        n = n + 2
      else
        moved = moved + set_moved(id, v)
        n = n + 1
      end
    end
  end
  M.invalidate()
  return n, moved
end

-- a recall still on its way (queued for a beat, or gliding) is forgotten by
-- anything that lands something else: another recall, the way back, a load
local function cancel_pending()
  if pending_clock then clock.cancel(pending_clock) end
  pending_clock, M.pending = nil, nil
  M.glide = nil
end

-- A scene LANDED (a recall, the way back): it IS the new LIVE. ONE place does
-- what every landing needs, because each landing path used to remember a
-- different subset of it:
--   the morph amount goes home. apply() has already dropped the sweep's
--     origin, so writing 0 moves nothing; left up, the rail lied and merely
--     selecting another slot at rest jumped the sound toward it.
--   a held chaos throw ENDS. its release restores ◄, and a recall made
--     mid-hold has just re-marked ◄ with the chaos state, so releasing the
--     footswitch would drag you back onto the madness over the scene you chose.
local function land(tbl, ids)
  local n, moved = apply(tbl, ids)
  M.chaos_live = false
  if pget("scene_morph_amt", 0) > 0 then pset("scene_morph_amt", 0) end
  return n, moved
end

-- the orbit's state (declared here: capture reads it)
local orbit = { on = false, live = false, leg_start = 0, leg_len = 1,
                wrote = nil, hand_at = nil }

-- ===========================================================================
-- SCENES THAT CHAIN (the 106th change, doc/dev/s4-build-plan.md section 5)
-- ===========================================================================
-- A scene lands and `scene_rule` is not STAY: one clock coroutine counts
-- `scene_bars` bar lines and draws once (`scene_chance`). On a yes it picks
-- the next scene (NEXT: the next filled slot, RANDOM: another filled slot,
-- SAME: the one that plays, so the knobs a hand moved go back) and lands it
-- at once: it is on the bar already. In GLIDE the glide starts on the bar. On
-- a no it counts again. One rule for the whole bank (CHOICE 5). At STAY
-- nothing draws math.random. M.chain = { slot, left } is for the page.
local RULE_STAY, RULE_NEXT, RULE_RANDOM, RULE_SAME = 1, 2, 3, 4
local chain_clock     -- the one chain coroutine (nil = none)
local chain_arm       -- defined below: it lands through say_recall
local chain_filled = {}
local function chain_cancel()
  if chain_clock then clock.cancel(chain_clock) end
  chain_clock, M.chain = nil, nil
end
-- the slot the rule picks after `from`, or nil
local function chain_pick(rule, from)
  if rule == RULE_SAME then return M.slots[from] and from or nil end
  if rule == RULE_NEXT then
    for i = 1, NUM_SLOTS do
      local s = ((from - 1 + i) % NUM_SLOTS) + 1
      if M.slots[s] then return s end
    end
    return nil
  end
  local filled = chain_filled
  for k = #filled, 1, -1 do filled[k] = nil end
  for s = 1, NUM_SLOTS do
    if M.slots[s] and s ~= from then filled[#filled + 1] = s end
  end
  if #filled == 0 then return M.slots[from] and from or nil end
  return filled[math.random(#filled)]
end
local capture_free   -- defined below capture, which it calls

-- ===========================================================================
-- scenes — capture / recall / clear
-- ===========================================================================

-- capture the live state of SCENE_RECALL_IDS into a slot (default: the
-- selected one). overwrites without ceremony — like every other throw in this
-- instrument, the key does the thing.
-- slot 0 is the ◄ cell — the way back. capturing into it marks the
-- safe state, recalling it restores, clearing it forgets. the bank proper
-- stays 1..8; every ◄ caller branches here BEFORE slot_idx clamps.
local function is_back(slot)
  return floor((slot or pget("scene_slot", 1)) + 0.5) < 1
end

function M.capture(slot)
  if is_back(slot) then return M.safe_capture() end
  -- while the orbit runs it keeps re-aiming the selector, so a no-slot
  -- capture (SCENE K3, the scene_capture param) would land in whatever
  -- slot the wander just targeted and overwrite a scene it navigates by.
  -- redirect to the first empty slot; an EXPLICIT slot stays explicit.
  if slot == nil and orbit.on then return capture_free() end
  slot = slot_idx(slot)
  -- capture SCOPE (Octatrack-style): ALL = the whole mangle; FX = just the
  -- wet path (SPACE_IDS: filter, drive, delay, reverb, shimmer), so a slot
  -- becomes an effects preset that recalls and morphs OVER whatever material
  -- and voice you have at the time. apply() skips ids a slot does not carry,
  -- so partial slots were always legal; this makes them a supported gesture.
  local fx_only = floor(pget("scene_scope", 1) + 0.5) == 2
  local t, n = snapshot_ids(fx_only and SPACE_IDS or SCENE_RECALL_IDS)
  M.slots[slot] = t
  M.plays = slot   -- what is captured is what plays
  reset_morph()    -- the target's contents may have just changed under a sweep
  say("SAVED " .. slot .. (fx_only and " FX" or ""),
    "scene " .. slot .. " captured — " .. n .. (fx_only
      and " params (FX only: filter, drive, delay, reverb, shimmer)"
      or " params (the whole mangle: window, grain, stretch, tape loop,"
      .. " filter, FX, voices)"), slot)
  return true
end

-- recall a slot. scene_recall_mode decides when it lands (NOW / next BEAT /
-- next BAR). a queued recall replaces any other queued recall — last press
-- wins.
function M.recall(slot)
  if is_back(slot) then return M.safe_restore() end
  slot = slot_idx(slot)
  local scene = M.slots[slot]
  if not scene then
    -- an empty slot used to be a silent no-op, which reads as a dead key
    say("SLOT " .. slot .. " EMPTY",
      "scene " .. slot .. " is empty — nothing to recall. K3 (CAP) stores the"
      .. " current sound into it first.", slot)
    return false
  end
  local mode = floor(pget("scene_recall_mode", 1) + 0.5)
  local beats = QUANT_BEATS[mode] or 0
  cancel_pending()
  if mode == GLIDE_MODE then
    -- GLIDE: the morph sweeps there over scene_glide beats, then the scene
    -- LANDS (the holds, routing and writers a morph never moves included).
    -- An Octatrack-style crossfade instead of a jump. ◄ marks where it began.
    local b = pget("scene_glide", 4)
    if floor(pget("scene_slot", 1) + 0.5) ~= slot then pset("scene_slot", slot) end
    M.auto_safe()
    -- a held chaos throw ends HERE, as land() ends it for the other modes:
    -- ◄ now holds the chaos state, and the footswitch's release would restore
    -- it over the scene this glide is heading for
    M.chaos_live = false
    M.glide = { slot = slot, from = C.frame, a0 = pget("scene_morph_amt", 0),
      frames = math.max(1, floor(b * 60 / (C.tempo and C.tempo() or 120)
        * (C.FPS or 15) + 0.5)) }
    say("GLIDE " .. slot, "scene " .. slot .. " gliding in over " .. b
      .. " beats, then it lands", slot)
    return true
  end
  if beats > 0 then
    M.pending = slot
    say("QUEUED " .. slot,
      "scene " .. slot .. " queued — lands on the next "
      .. (beats > 1 and "bar" or "beat"), slot)
    -- ONE coroutine, always cancelled on replace / restore / cleanup (the
    -- norns clock-race gotcha: a timer resuming a dead thread wedges clock)
    pending_clock = clock.run(function()
      clock.sync(beats)
      pending_clock, M.pending = nil, nil
      M.auto_safe()   -- ◄ = where you just were, even for a queued landing
      say_recall(slot, land(M.slots[slot], SCENE_RECALL_IDS))
      chain_arm(slot)
    end)
    return true
  end
  -- every commit auto-captures the pre-state into the ◄ cell — an
  -- undo that never needed arming. (quiet: the recall is the news here.)
  M.auto_safe()
  say_recall(slot, land(scene, SCENE_RECALL_IDS))
  chain_arm(slot)
  return true
end

-- the chain's count and its landing. The coroutine drops its own handle
-- before it lands, so the new arm never cancels the thread that runs it.
chain_arm = function(slot)
  chain_cancel()
  local rule = floor(pget("scene_rule", 1) + 0.5)
  if rule == RULE_STAY or orbit.on or not M.slots[slot] then return end
  local ch = { slot = slot, left = 0 }
  M.chain = ch
  chain_clock = clock.run(function()
    while true do
      local hold = math.max(1, floor(pget("scene_hold", 4) + 0.5))
      ch.left = hold
      for b = 1, hold do
        clock.sync(4)
        ch.left = hold - b
      end
      local r = floor(pget("scene_rule", 1) + 0.5)
      if r ~= RULE_STAY and math.random() * 100 < pget("scene_chance", 100) then
        local s = chain_pick(r, ch.slot)
        if s then
          chain_clock, M.chain = nil, nil
          if floor(pget("scene_slot", 1) + 0.5) ~= s then pset("scene_slot", s) end
          if floor(pget("scene_recall_mode", 1) + 0.5) == GLIDE_MODE then
            M.recall(s)            -- the glide starts on the bar and arms at its landing
          else
            cancel_pending()       -- a queued hand recall is overtaken by this landing
            M.auto_safe()
            say_recall(s, land(M.slots[s], SCENE_RECALL_IDS))
            chain_arm(s)
          end
          return
        end
      end
    end
  end)
end
-- the rule's action: STAY stops the chain, another rule arms it on the scene
-- that plays (when none runs yet)
function M.chain_rule()
  if floor(pget("scene_rule", 1) + 0.5) == RULE_STAY then
    chain_cancel()
  elseif not M.chain and M.plays then
    chain_arm(M.plays)
  end
end

-- advance to the NEXT FILLED slot (cycling, skipping empties) and recall it —
-- the stomp-through-a-set gesture (scene_next, MIDI-map a footswitch). moves
-- the ONE selector so the page/grid/morph all follow, then recalls through
-- the normal path (BEAT/BAR quantize and auto-safe both apply).
function M.next()
  -- from the ◄ cell the next slot is 1 (slot_idx would clamp ◄ to 1 and
  -- start the search at 2)
  local start = is_back() and 0 or slot_idx()
  for i = 1, NUM_SLOTS do
    local s = ((start - 1 + i) % NUM_SLOTS) + 1
    if M.slots[s] then
      params:set("scene_slot", s)
      return M.recall(s)
    end
  end
  say("NO SCENES", "no filled slots to advance to — CAP stores one first")
  return false
end

-- capture into the first EMPTY slot (the orbit's CAP: bottling a found
-- sound must never overwrite a scene the wander is navigating by)
capture_free = function()
  for s = 1, NUM_SLOTS do
    if not M.slots[s] then return M.capture(s) end
  end
  say("BANK FULL",
    "all 8 slots hold scenes — clear one to keep the orbit's find")
  return false
end

function M.clear(slot)
  if is_back(slot) then
    local had = M.safe ~= nil
    M.safe = nil
    say(had and "CLEARED <" or "< EMPTY",
      had and "the ◄ way-back state was cleared"
      or "the ◄ cell was already empty")
    return true
  end
  -- the orbit re-aims the selector every leg, so a no-slot clear (the
  -- scene_clear footswitch) would erase whatever the wander picked. The key
  -- path passes the slot it pressed on; an unaddressed clear refuses.
  if slot == nil and orbit.on then
    say("ORBIT RUNNING", "the orbit is moving the selector — stop it (orbit run)"
      .. " before clearing a slot from the footswitch")
    return false
  end
  slot = slot_idx(slot)
  -- an engaged fade departed from its A slot and aims at its B: clearing
  -- either strands the way home (C9 of doc/dev/signature-workflow.md)
  if morph_from and (slot == morph_a_n or slot == morph_b_n) then
    say("FADE ON " .. slot .. ": HOME FIRST", "scene " .. slot .. " is an end of the"
      .. " fade that is up: bring the fade home (K1+E3 to 0), then clear it", slot)
    return false
  end
  local had = M.slots[slot] ~= nil
  M.slots[slot] = nil   -- in place: the grid and the page read this table
  if M.plays == slot then M.plays = nil end
  if M.chain and M.chain.slot == slot then chain_cancel() end
  if M.pending == slot or (M.glide and M.glide.slot == slot) then
    cancel_pending()
  end
  reset_morph()
  say(had and ("CLEARED " .. slot) or ("SLOT " .. slot .. " EMPTY"),
    had and ("scene " .. slot .. " cleared") or
    ("scene " .. slot .. " was already empty"), slot)
  return true
end

-- ===========================================================================
-- morph: a crossfade from A (LIVE or a slot) to B (a slot), one knob
-- ===========================================================================
-- continuous params interpolate in the controlspec's OWN (warped) space
-- (ctx.warped_lerp): cutoff 20 -> 20000 is exponential, so a raw lerp would
-- sit at "nearly open" for the whole second half of the sweep.
-- numbers (voices, warp_overlaps) lerp and land on integers; options and
-- binaries can't be half-switched, so they flip at the midpoint (amt >= 0.5).

-- An option or a binary crosses ONCE (C8 of the plan): it goes to B above
-- 0.55 and back to A below 0.45. Between the two it keeps `last`, what the
-- fade last wrote, so a fade rocked about the middle does not switch an
-- effect or a filter type on and off. The ends are exact.
local BAND_LO, BAND_HI = 0.45, 0.55
local function band(va, vb, amt, last)
  if amt >= BAND_HI then return vb end
  if amt <= BAND_LO then return va end
  if last == va or last == vb then return last end
  return amt < 0.5 and va or vb
end

local function morph_value(id, va, vb, amt, last)
  local p = lookup(id)
  if not p then return nil end
  local cs = p.controlspec
  if cs then
    -- the normalized target doubles as the deadband key below: if a param is
    -- identical in A and B, tn never moves and it never gets sent at all
    return C.warped_lerp(cs, va, vb, amt)
  end
  if p.count then                                  -- option: midpoint band
    return band(va, vb, amt, last)
  end
  if p.min and p.max then                          -- number: lerp -> integer
    return clamp(floor(va + (vb - va) * amt + 0.5), p.min, p.max)
  end
  return band(va, vb, amt, last)                   -- binary / unknown
end

-- normalized deadband: a param must move at least this much (of its full
-- range) before we re-send it. kills duplicate engine commands on a sweep
-- without being coarse enough to see or hear.
local MORPH_EPS = 1 / 400

-- the sweep in progress, read by emit(). Module state rather than a closure
-- per call: the morph runs every frame while a sweep or the orbit moves, and
-- this is the hot path that is meant to allocate nothing.
local sw_amt, sw_force = 0, false
local pair_done = {}       -- edge partners already written this pass (reused)

-- the A end of one id: the latched A slot's stored value (clamped to the
-- material like every stored value), or the live origin when A is LIVE or
-- the A slot does not carry it (an FX-only slot). nil = no such param.
local function end_a(id)
  local live = morph_from[id]
  if live == nil then return nil end
  local A = morph_a
  if A and A[id] ~= nil then return clamp_stored(id, A[id], A) end
  return live
end

-- one param's step of the sweep. `va` comes from end_a; `vb` is B's stored
-- value, already clamped to the material (clamp_stored).
--   va nil              the origin never had it (an older capture): skip.
--   vb nil              B does not carry it (an FX-only slot, a partial
--                       preset slot). Its B end is the live origin, as it is
--                       for a param an Octatrack scene does not lock. With A
--                       LIVE that line runs from the origin to itself: an id
--                       this sweep already moved under an earlier aim goes
--                       home, any other is skipped.
--   va == vb == origin  the Octatrack rule: a param both ends leave where
--                       the sound had it is not the morph's to move, so a
--                       hand riding it stays live, even through the forced
--                       ends. An id this sweep already displaced (last_sent)
--                       still tracks the line. Two SLOTS that agree on a
--                       value the live sound does not have do move it: the
--                       fader is between those two scenes.
-- has `id` left the fade (C7)? It has when it no longer holds what the fade
-- last wrote, or the origin before the fade wrote it.
local function gone(id)
  if left[id] then return true end
  local ref = fade_val[id]
  if ref == nil then ref = morph_from[id] end
  if ref ~= nil and params.lookup[id] and params:get(id) ~= ref then
    left[id] = true
    return true
  end
  return false
end
M.left = left   -- the harness reads it

local function emit(id, va, vb)
  if va == nil or not params.lookup[id] then return end
  if gone(id) then return end
  local live = morph_from[id]
  if vb == nil then vb = live end
  if va == vb and vb == live and last_sent[id] == nil then return end
  local v, tn = morph_value(id, va, vb, sw_amt, last_sent[id])
  if v == nil then return end
  local key = tn or v          -- continuous: compare norms; discrete: values
  local last = last_sent[id]
  local fire = sw_force or last == nil
    or (tn and abs(tn - last) >= MORPH_EPS)
    or (not tn and v ~= last)
  if fire then
    pset(id, v)
    last_sent[id] = key
    fade_val[id] = params:get(id)   -- the resolved value: a control quantizes
  end
end

-- the A slot the NEXT fade latches when it leaves 0 (0 = LIVE): the selected
-- scene_slot_a when it holds a scene, LIVE when that slot is empty. And LIVE
-- whenever a machine, not the fader, takes the amount out of 0:
--   the orbit   every leg parks and departs again, so an A slot would pull
--               the sound back to A at the start of each leg. The wander
--               always departs from the sound the last leg found.
--   K2          a PEEK borrows B from the sound you have, and its release
--               comes back to it; a GLIDE recall crossfades from the sound
--               you have into B. K2 works as it always did. (Started while
--               a fade is engaged, both continue that fade instead.)
local function a_next()
  if orbit.on or C.peek_on or C.peek_back or M.glide then return 0 end
  local n = clamp(floor(pget("scene_slot_a", 0) + 0.5), 0, NUM_SLOTS)
  if n >= 1 and M.slots[n] then return n end
  return 0
end

-- the A end the SCENE rail names (0 = LIVE): the latched one while a fade is
-- engaged, else the one the next departure would latch
function M.a_end()
  if morph_from then return morph_a_n end
  return a_next()
end

-- morph `amt` (0..1) of the way from A toward `slot` (B).
--   amt 0   A: the sound you had when you started sweeping (A = LIVE), or
--           the A slot's stored sound (exactly, for the morph-safe subset)
--   amt 1   B's stored sound (exactly, for the morph-safe subset)
-- returns false when the slot is empty, or when there's nothing to do (parked
-- at 0 with no sweep in progress — at rest the sound is just the sound).
-- With A = a slot, the first move out of 0 brings A in at once: at rest the
-- sound is whatever you play, and A is where the fader's line starts.
function M.morph(slot, amt)
  if morphing then return false end    -- a param action can never recurse in
  amt = clamp(amt or 0, 0, 1)
  local B = (not is_back(slot)) and M.slots[slot_idx(slot)] or nil
  if not B then
    -- ◄ / an empty slot can't be swept TOWARD — but a sweep already engaged
    -- must still come HOME: re-aim the selector at a dead target mid-sweep
    -- and turning the knob to 0 restores the A end of everything this sweep
    -- displaced (exactly the ids in last_sent). without this the sweep was
    -- stranded: neither able to move nor to land home.
    if not (amt <= 0 and morph_from) then return false end
    morphing = true
    -- walk the morph list IN ORDER (like every other writer here), restoring
    -- only the ids this sweep displaced (the last_sent filter). the region
    -- pairs go WIDENING EDGE FIRST — the same rule apply() and the sweep
    -- follow: restored in bare list order a pair can cross for one write,
    -- and a crossed pair hits the 100ms loop floor and jumps the head.
    local function back(k)
      if last_sent[k] ~= nil and params.lookup[k] and not gone(k) then
        local v = end_a(k)
        if v ~= nil then pset(k, v) end
      end
    end
    local rdone
    for i = 1, #SCENE_MORPH_IDS do
      local id = SCENE_MORPH_IDS[i]
      if not (rdone and rdone[id]) then
        local partner = EDGE_PAIRS[id]
        local va = partner and params.lookup[id] and params.lookup[partner]
          and end_a(id) or nil
        if va and end_a(partner) ~= nil then
          -- a pair moves together or not at all: one edge left, both stay
          if gone(id) or gone(partner) then
            left[id], left[partner] = true, true
          elseif va < params:get(id) then back(id); back(partner)
          else back(partner); back(id) end
          rdone = rdone or {}
          rdone[partner] = true
        else
          back(id)
        end
      end
    end
    morphing = false
    M.invalidate()   -- forget the sweep: we are home
    return true
  end
  if amt <= 0 and not morph_from then return false end
  if not morph_from then
    -- rising edge out of 0: where we are RIGHT NOW is the live origin, and
    -- the A end is latched here too, both held until the fade comes home
    morph_from = snapshot_ids(SCENE_MORPH_IDS)
    morph_a_n = a_next()
    morph_a = morph_a_n >= 1 and M.slots[morph_a_n] or nil
  end
  morph_b_n = slot_idx(slot)
  -- at the ends, land EXACTLY on the stored values (no deadband rounding)
  sw_amt, sw_force = amt, amt <= 0 or amt >= 1
  morphing = true
  local ids = SCENE_MORPH_IDS
  for k in pairs(pair_done) do pair_done[k] = nil end
  for i = 1, #ids do
    local id = ids[i]
    if not pair_done[id] then
      local partner = EDGE_PAIRS[id]
      local va = end_a(id)
      local vb = clamp_stored(id, B[id], B)   -- a stored loop aims at material
      if partner and params.lookup[partner] and va ~= nil
          and morph_from[partner] ~= nil and (gone(id) or gone(partner)) then
        -- a pair moves together or not at all: one edge left, both stay
        left[id], left[partner] = true, true
        pair_done[partner] = true
      elseif partner and params.lookup[partner] and va ~= nil
          and morph_from[partner] ~= nil then
        -- a REGION's two edges move together, and the WIDENING one goes first —
        -- the same rule apply() follows, and for the same reason: written in
        -- list order a sweep can momentarily cross the pair, and a crossed pair
        -- hits the 100ms minimum-length floor, which jumps the softcut head.
        -- The morph runs this 15 times a second, so it meets the hazard far
        -- more often than a recall does.
        local pa, pb = end_a(partner), clamp_stored(partner, B[partner], B)
        local nv = morph_value(id, va, vb == nil and morph_from[id] or vb, amt)
        if nv ~= nil and nv < params:get(id) then
          emit(id, va, vb); emit(partner, pa, pb)
        else
          emit(partner, pa, pb); emit(id, va, vb)
        end
        pair_done[partner] = true
      else
        emit(id, va, vb)
      end
    end
  end
  morphing = false
  M.engaged = amt > 0   -- the morph is what's driving the sound... unless home
  if amt <= 0 then
    -- home again, on A: exactly where you started (A = LIVE), or the A
    -- slot's sound. forget both ends so the NEXT sweep departs from wherever
    -- you are by then with the A selected by then, and forget what we sent
    -- so it re-asserts from scratch.
    morph_from = nil
    morph_a, morph_a_n, morph_b_n = nil, 0, 0
    for k in pairs(last_sent) do last_sent[k] = nil end
    for k in pairs(fade_val) do fade_val[k] = nil end
    for k in pairs(left) do left[k] = nil end
  end
  return true
end

-- does this slot hold state a MORPH can't carry? (the MORPH_SKIPPED_IDS —
-- holds, routing, buffer writers, the voice cap.) true = the sweep has
-- arrived but those are still sitting where you left them, and only a K2
-- recall lands them. drives the SCENE page's "K2 TO LAND THE REST" cue, which
-- exists so `morph(1) ~= recall(B)` is visible instead of mysterious. The ◄
-- cell is never "unlanded": K2 there is the way back, not a landing.
function M.unlanded(slot)
  if is_back(slot) then return false end
  local scene = M.slots[slot_idx(slot)]
  if not scene then return false end
  for i = 1, #MORPH_SKIPPED_IDS do
    local id = MORPH_SKIPPED_IDS[i]
    local v = scene[id]
    if v ~= nil and params.lookup[id]
        and abs(params:get(id) - v) > 1e-6 then
      return true
    end
  end
  return false
end

-- scene_morph_amt's action calls this: mark the sweep dirty and let the next
-- frame do the work (see the coalescing note at the top).
function M.touch()
  dirty = true
end

-- ===========================================================================
-- orbit: the instrument wanders the scene bank by itself
-- ===========================================================================
-- one leg at a time: pick a filled slot, ramp the morph partway toward it
-- (orbit_reach) over orbit_drift seconds, park there, pick another. parking
-- means dropping the sweep origin without applying anything, so the next leg
-- departs from the in-between sound the last one found. everything goes
-- through the same scene_slot and scene_morph_amt params a hand would use:
-- the SCENE page shows the wander live, and CAP bottles any moment of it.
-- with one filled slot each leg halves the remaining distance toward it;
-- with none the orbit idles. math.random stays out of the draw path.
-- While it runs, the A end is LIVE whatever scene_slot_a says (a_next): a
-- leg departs from the sound the last one found, never from a fixed A.
-- Its drift and reach live in PARAMS (orbit), its run switch on the grid.

-- (`orbit` itself is declared above capture, which reads it)

-- parking moves no param: it only drops the sweep's origin, so the next leg
-- departs from wherever this one left the sound. It must not forget the key
-- throws (it is not the instrument moving), and it writes the morph amount
-- home silently (with no origin, 0 sends nothing).
local function orbit_park()
  reset_morph()
  pset("scene_morph_amt", 0)
end

local orbit_filled = {}   -- reused: the orbit looks for a target every leg
local function orbit_new_leg()
  local filled, cur = orbit_filled, slot_idx()
  for k = #filled, 1, -1 do filled[k] = nil end
  for s = 1, NUM_SLOTS do
    if M.slots[s] and s ~= cur then filled[#filled + 1] = s end
  end
  if #filled == 0 and not M.slots[cur] then return false end
  local target = #filled > 0 and filled[math.random(#filled)] or cur
  pset("scene_slot", target)
  orbit.leg_start = C.frame
  orbit.leg_len = math.max(2, math.floor(pget("orbit_rate", 12) * (C.FPS or 15)))
  return true
end

function M.orbit_set(on)
  orbit.on = on
  if on then chain_cancel() end   -- the orbit and the chain do not walk together
  orbit.wrote, orbit.hand_at = nil, nil
  orbit_park()                 -- depart from (or stop on) wherever we stand
  orbit.live = on and orbit_new_leg()
end

-- the orbit YIELDS to anything else that moves the morph amount: a hand on
-- K1+E1 or a MIDI fader, the RCL peek, a glide, a landing. It watches for a
-- value it did not write, stands still while that keeps happening, and two
-- seconds after it stops parks where the other hand left the sound and
-- starts a fresh leg from there.
local ORBIT_YIELD = 2          -- seconds of quiet before the wander resumes

-- `live` = a leg is actually running. With no filled slot to aim at there is
-- no leg: the orbit looks for a target each frame and touches nothing.
local function orbit_tick()
  if not orbit.on then return end
  local amt = pget("scene_morph_amt", 0)
  -- a held RCL peek parks the amount at 1 and stops moving it, but its
  -- release still needs the sweep's origin to go home: until it is home, the
  -- peek is a hand on the morph even while the value stands still
  if (orbit.wrote ~= nil and abs(amt - orbit.wrote) > 1e-9)
      or C.peek_on or C.peek_back then
    orbit.hand_at = C.frame
  end
  orbit.wrote = amt
  if orbit.hand_at then
    if C.frame - orbit.hand_at < ORBIT_YIELD * (C.FPS or 15) then return end
    orbit.hand_at = nil
    orbit_park()
    orbit.wrote = pget("scene_morph_amt", 0)
    orbit.live = false
  end
  local t = (C.frame - orbit.leg_start) / orbit.leg_len
  if t >= 1 or not orbit.live then
    if orbit.live then orbit_park() end
    orbit.live = orbit_new_leg()
    orbit.wrote = pget("scene_morph_amt", 0)
    if not orbit.live then return end
    t = 0
  end
  pset("scene_morph_amt", pget("orbit_reach", 0.5) * t)
  orbit.wrote = pget("scene_morph_amt", 0)
end

-- a GLIDE in progress: ramp the morph from where it stood to 1 over its
-- frames, then land the scene. A hand on the morph or the selector mid-glide
-- wins: the glide stops and the sound stays where the hand put it.
local function glide_tick()
  local g = M.glide
  if not g then return end
  if floor(pget("scene_slot", 1) + 0.5) ~= g.slot
      or (g.wrote ~= nil and abs(pget("scene_morph_amt", 0) - g.wrote) > 1e-9) then
    M.glide = nil
    say("GLIDE STOPPED", "the glide to scene " .. g.slot .. " stopped: the morph"
      .. " or the selected slot was moved by hand", g.slot)
    return
  end
  local t = (C.frame - g.from) / g.frames
  if t >= 1 then
    M.glide = nil
    say_recall(g.slot, land(M.slots[g.slot], SCENE_RECALL_IDS))
    chain_arm(g.slot)
    return
  end
  pset("scene_morph_amt", g.a0 + (1 - g.a0) * t)
  g.wrote = pget("scene_morph_amt", 0)
end

-- one per redraw frame, from the existing 15fps clock in four.lua.
-- the target (B) is simply the SELECTED slot, the same one K2 recalls and
-- K3 captures into. one selector, three jobs. The A end is scene_slot_a,
-- read once, when the fade leaves 0 (a_next).
function M.tick()
  glide_tick()                 -- a glide moves the morph before the orbit looks
  orbit_tick()                 -- may set the morph params, marking dirty
  if not dirty then return end
  dirty = false
  M.morph(pget("scene_slot", 1), pget("scene_morph_amt", 0))
end

-- ===========================================================================
-- COPY A TRACK (the 107th change, doc/dev/s4-build-plan.md section 6)
-- ===========================================================================
-- Every knob of a track that a scene holds goes onto the same knob of
-- another track, in the lists' order (so the voice changes last). Left out:
-- the window (it belongs to the take), the hold (LIVE's lock), and the mute,
-- the file and the sends between tracks (not `t2_` ids of the lists). The
-- copy marks the way back first, so the < cell or scene_safe_restore undoes
-- it. M.TRACK_KNOBS is the rest of each `t2_` id, built once.
local COPY_SKIP = { pos_start = true, pos_end = true, pv_freeze = true }
M.TRACK_KNOBS = {}
for i = 1, #SCENE_RECALL_IDS do
  local rest = SCENE_RECALL_IDS[i]:match("^t2_(.+)$")
  if rest and not COPY_SKIP[rest] then M.TRACK_KNOBS[#M.TRACK_KNOBS + 1] = rest end
end
M.COPY_SKIP = COPY_SKIP
-- track n's id for the rest of a `t2_` id (track 1's level is grain_level)
function M.track_id(n, rest)
  if n == 1 then return rest == "level" and "grain_level" or rest end
  return "t" .. n .. "_" .. rest
end
local copy_tbl = {}
function M.copy_track(a, b)
  if a == b then return false end
  for k in pairs(copy_tbl) do copy_tbl[k] = nil end
  for i = 1, #M.TRACK_KNOBS do
    local rest = M.TRACK_KNOBS[i]
    local src, dst = M.track_id(a, rest), M.track_id(b, rest)
    if params.lookup[src] and params.lookup[dst] then copy_tbl[dst] = params:get(src) end
  end
  M.auto_safe()
  local _, moved = apply(copy_tbl, SCENE_RECALL_IDS)
  return moved
end

-- ===========================================================================
-- safe snapshot — the undo for live experimentation
-- ===========================================================================

function M.safe_capture()
  local t, n = snapshot_ids(SAFE_SNAPSHOT_IDS)
  M.safe = t
  say("MARKED <",
    "way-back state marked — " .. n .. " params. select the ◄ cell and K2"
    .. " brings this exact sound back.")
  return true
end

-- the quiet version: every commit recall / chaos throw parks the pre-state
-- in ◄ without stealing the headline from the action itself
function M.auto_safe()
  M.safe = snapshot_ids(SAFE_SNAPSHOT_IDS)
end

-- back to the last known good state, now. control state only: it does not
-- touch the buffer, the tape audio, or held voices — this is an undo for
-- knobs, not a panic mute (K1+K2 STOP is the mute, and it stays yours).
function M.safe_restore()
  if not M.safe then
    say("NO SAFE STATE",
      "no safe state marked yet — select the ◄ cell and K3 (CAP) marks one;"
      .. " every recall and every chaos throw also marks it for you")
    return false
  end
  cancel_pending()   -- a queued recall must not undo the rescue a beat later
  chain_cancel()     -- ...and a rescue stops the chain
  local n, moved = land(M.safe, SAFE_SNAPSHOT_IDS)
  say(moved == 0 and "UNDO - SAME" or "UNDO",
    "safe state restored — " .. moved .. " of " .. n .. " params moved")
  return true
end

-- ===========================================================================
-- chaos throw — hold for madness, release for safety
-- ===========================================================================
-- chaos_throw is a MOMENTARY param: press throws, release restores the safe
-- snapshot. map it to a footswitch or hit the grid pad. the throw is bounded
-- per-param in NORMALIZED space, so it lands somewhere wild but never
-- somewhere silent, and (like the morph) it never touches rec/resample/regen
-- or the levels — everything it does is undo-able, which is the whole point.
-- math.random lives here and nowhere near the draw path: the seeded render
-- suite never calls it, so the pages' RNG stream is untouched.

local CHAOS = {
  { "pos_jitter", 0.35, 1.00 },
  { "density", 0.55, 1.00 },
  { "size", 0.00, 0.45 },
  { "grain_jitter", 0.30, 1.00 },
  { "grain_pitch_spread", 0.20, 0.90 },
  { "clouds_tex", 0.00, 1.00 },
  { "clouds_fb", 0.20, 0.70 },
  { "resonance", 0.40, 0.95 },
  { "drive", 0.20, 0.80 },
  { "delay_fb", 0.50, 0.95 },
  { "delay_mix", 0.30, 0.90 },
  { "rev_mix", 0.30, 0.90 },
  { "shimmer", 0.20, 0.90 },
  { "warp_rand", 0.30, 1.00 },
}
M.CHAOS = CHAOS   -- exposed so the harness can flag an entry for a dead param

-- scan is bipolar — normalized 0.5 is STOPPED. throw it to one side or the
-- other so chaos always keeps moving.
local SCAN_FWD = { 0.62, 0.95 }
local SCAN_REV = { 0.05, 0.38 }

local function set_norm(id, n)
  local p = lookup(id)
  if p and p.controlspec then pset(id, p.controlspec:map(clamp(n, 0, 1))) end
end

local function throw(id, lo, hi)
  set_norm(id, lo + math.random() * (hi - lo))
end

function M.chaos()
  -- never strand the performer: the throw parks where-you-were in ◄, so the
  -- release always has somewhere to land (and ◄ is always the LAST ground)
  M.auto_safe()
  for i = 1, #CHAOS do
    local c = CHAOS[i]
    throw(c[1], c[2], c[3])
  end
  local s = math.random() < 0.5 and SCAN_REV or SCAN_FWD
  throw("scan", s[1], s[2])
  M.invalidate()
  M.chaos_live = true
  say("CHAOS", "chaos thrown — release to land back on the safe state")
  return true
end

-- the release edge. it only acts when a throw is actually live, so a stray 0
-- (params:bang at init, a pset read) can never restore out of nowhere.
function M.chaos_release()
  if not M.chaos_live then return false end
  M.chaos_live = false
  return M.safe_restore()
end

-- ===========================================================================
-- persistence — rides along with the PSET
-- ===========================================================================
-- the scene bank + the safe snapshot save as a plain lua table next to the
-- pset, in the same data/ folder the tape audio uses. four.lua's
-- action_write/read/delete call BOTH modules (mtape does the audio, we do
-- the state) — that hook is shared, never replaced.

local function path_for(number)
  return norns.state.data .. "scenes-" .. number .. ".lua"
end

function M.pset_write(number)
  local ok, err = pcall(tab.save,
    { v = 1, slots = M.slots, safe = M.safe }, path_for(number))
  if not ok then print("four: scene save failed — " .. tostring(err)) end
end

function M.pset_read(number)
  -- a pset LOAD is authoritative: params:read() has just restored the VALUES
  -- the sound actually had — and in doing so re-set scene_morph_amt, which
  -- fired touch() and armed a sweep. drop it. re-deriving the morph here would
  -- overwrite any param the performer hand-tweaked AFTER their last morph move
  -- and saved, one frame after the load, silently. the morph re-engages on the
  -- next move of the knob. (this runs from action_read, i.e. after the values.)
  dirty = false
  chain_cancel()
  -- a LOAD is authoritative: cancel any queued (BEAT/BAR) recall FIRST, before
  -- any early return — otherwise a coroutine armed just before the load survives
  -- and fires an old slot over the freshly loaded session a beat later.
  cancel_pending()
  -- the load is authoritative even when NO scene file follows: a morph_from /
  -- last_sent left engaged would re-derive the morph from the PRE-load sound
  -- on the next knob move. (covers every path below, including the early
  -- returns — nothing after this touches the morph state again.)
  M.invalidate()
  local path = path_for(number)
  -- no scene file (a pset from before scenes existed): leave the bank alone,
  -- exactly like mtape leaves the tape audio alone when there's no wav
  if not util.file_exists(path) then return end
  local ok, t = pcall(tab.load, path)
  if not (ok and type(t) == "table" and type(t.slots) == "table") then
    print("four: scene file unreadable — " .. tostring(t))
    return
  end
  for i = 1, NUM_SLOTS do
    M.slots[i] = type(t.slots[i]) == "table" and t.slots[i] or nil
  end
  -- CLEAR safe when the loaded pset has none, like the slots — otherwise the
  -- previous session's ◄/safe-state bleeds into this one and its recall jumps
  -- the instrument to a sound this session never captured.
  M.safe = type(t.safe) == "table" and t.safe or nil
end

function M.pset_delete(number)
  os.remove(path_for(number))
end

-- ===========================================================================
-- lifecycle
-- ===========================================================================

function M.init(ctx)
  C = ctx
  pget, clamp = ctx.pget, ctx.clamp
  ctx.scene = M          -- the module, like ctx.motion. its bank is M.slots,
                         -- mutated in place and never reassigned
end

function M.cleanup()
  cancel_pending()
  chain_cancel()
end

return M
