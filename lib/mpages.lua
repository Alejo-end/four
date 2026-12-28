-- mpages: the screen — the wave/twave display models, every page body, the
-- header, the footer, and the redraw composition.
--   header y0..8   the page title (1x), the purity mark, the write/hold flags,
--                  the page dots top-right
--   body   y11..53 one dominant object per page, drawn from real state
--   footer y56..63 four quiet words: K2 K3 | E2 E3. a turning knob brightens
--                  its word and swells its value in a framed 2x box just above
--                  the footer, bottom right, for ~1.2s
-- The strips are painted from files through lib/mwav.lua (lua cannot read an
-- SC or softcut buffer); this module owns the strips, mwav reads the files.

local floor, sin, cos = math.floor, math.sin, math.cos
local abs, sqrt, min, max = math.abs, math.sqrt, math.min, math.max
local log, exp, PI = math.log, math.exp, math.pi

local C     -- shared ctx, bound at init
local U     -- THE KIT (lib/mui.lua), handed in as ctx.ui
local W     -- lib/mwav (the file reader), handed in through ctx.wav
local pget, clamp, window_bounds, FPS, PAGES
local ptext, ptext_c, ptext_r, chip, text_w
local amp_in, amp_out

-- waveform display: 1024 amplitude bins over the buffer (128 before the
-- ninety-fifth change: TAKE zooms onto the take), filled as the write
-- head passes; pre_level decides how much of the old picture survives overdub
-- (four) one strip per track, its own material; `wave` is the focused
-- track's, swapped by M.focus_wave
local waves = {}
for n = 1, 4 do
  waves[n] = {}
  for i = 1, 1024 do waves[n][i] = 0 end   -- (DECK_BINS: TAKE zooms onto the take)
end
local wave = waves[1]
local wave_bin = 0

-- same idea for the tape loop: bins indexed by the tape head while recording
-- A loop deck (the tape) keeps a FINER picture than the
-- take: 1024 bins over their 60s, 59ms each. A deck page zooms onto the loop,
-- and a 4s loop was 8 bins of the old 128: it never looked recorded.
local DECK_BINS = 1024
local twave = {}
for i = 1, DECK_BINS do twave[i] = 0 end
local twave_bin = 0

-- paint amplitude into display bins between the last-seen head position and
-- the current one, walking the SHORTER way around the (circular) buffer —
-- so bins skipped between frames at high rates get filled, wrap-around is
-- seamless, and reverse playback paints in the right direction. entering a
-- fresh bin, previous content survives by `pre` (the overdub picture).
-- A JUMP is not a walk: no head travels more than a bin per frame (the
-- fastest, a deck at 4x, moves about 0.6), so a gap of several bins is a
-- loop wrapping round or a pass re-armed somewhere else. Walking it painted
-- the whole loop with one moment's level (every seam of a DUB loop drew a
-- solid block). Only the landing bin is painted.
-- JUMP_BINS is for a strip of 128 bins; a finer strip scales it, so a jump
-- is the same stretch of time on every strip.
local JUMP_BINS = 3
local function paint_bins(bins, last, bin, amp, pre)
  if last == 0 or last == bin then
    bins[bin] = max(bins[bin], amp)
    return bin
  end
  local n = #bins
  local jump = JUMP_BINS * n / 128
  local fwd = (bin - last) % n
  local bwd = (last - bin) % n
  if fwd > jump and bwd > jump then
    bins[bin] = max(bins[bin] * pre, amp)
    return bin
  end
  local step = (fwd <= bwd) and 1 or -1
  local b = last
  repeat
    b = ((b - 1 + step) % n) + 1
    bins[b] = max(bins[b] * pre, amp)
  until b == bin
  return bin
end
local M = {}
M.paint_bins = paint_bins   -- a deck paints its own picture (lib/mdeck.lua)

-- track the buffer's contents as the write head passes over it. STOP holds
-- the record head (an arm under STOP waits for START), so it holds the
-- picture too: painting the live input over a head that writes nothing set
-- wave_any over an empty buffer, and the next PSET save wrote 60s of silence.
function M.update_wave()
  if pget("rec", 0) == 1 and pget("freeze", 0) == 0
      and pget("stop_all", 0) == 0 then
    local bin = floor(clamp(C.rec_phase, 0, 0.999) * #wave) + 1
    if C.rec_amp > 0.01 then C.wave_any = true end
    wave_bin = paint_bins(wave, wave_bin, bin, C.rec_amp, pget("pre_level", 0))
  end
  M.TK.watch()
end

-- track the tape loop's contents as the head records (input amplitude,
-- since softcut exposes no per-voice output meter); tape_pre sets survival
function M.update_tape_wave()
  if pget("tape_rec", 0) == 1 and pget("tape_freeze", 0) == 0
      and pget("stop_all", 0) == 0 then
    local bin = floor(clamp(C.tape_phase, 0, 0.999) * DECK_BINS) + 1
    -- meter what softcut actually records (C.cut_rec_amp — the ADC tap, the
    -- engine output, or the blend): a WET print otherwise painted nothing
    -- and left twave_any false over audible tape
    local a = C.cut_rec_amp()
    if a > 0.01 then
      C.twave_any = true
      C.tape_heard, C.tape_quiet = true, 0
    else
      -- silence at the source: TAPE says so after a second of it
      C.tape_quiet = (C.tape_quiet or 0) + 1
    end
    twave_bin = paint_bins(twave, twave_bin, bin, a, pget("tape_pre", 0))
  else
    C.tape_quiet = 0
  end
end

-- wipe ANY strip, cancelling its own queued repaint
function M.clear_bins(bins)
  W.cancel_fill(bins)
  for i = 1, #bins do bins[i] = 0 end
end

-- wipe the tape picture (the CLR gesture starts the loop over)
function M.clear_twave()
  M.clear_bins(twave)
  twave_bin = 0
  C.twave_any = false
end

-- wipe the engine's picture (the engine `clear` command): the buffer is gone, so the strip
-- must go with it — every page that draws the take goes back to inviting one.
-- the focus moved to track n: its strip becomes the one TAKE draws and the
-- record head paints
function M.focus_wave(n)
  wave = waves[n] or waves[1]
  wave_bin = 0
end
-- track n's strip, for a restore that lands while another track is focused
function M.track_wave(n) return waves[n] end

function M.clear_wave()
  M.clear_bins(wave)  -- stops an in-flight TAKE fill first
  wave_bin = 0
  C.wave_any = false
end

-- the TAKE's preview: clear the strip FIRST, so an unsupported-format /
-- unreadable early return leaves a flat strip instead of the previous take's
-- waveform; a 24-bit drop-in draws + windows correctly via the shared decoder
-- (the bug this once had for everything except 16-bit).
function M.load_wave(path, buf_secs)
  for i = 1, #wave do wave[i] = 0 end
  wave_bin = 0
  local dur = W.queue_fill(path, wave, buf_secs)
  if dur ~= nil then C.wave_any = dur > 0 end
  return dur
end

-- fill an ARBITRARY strip from a wav: a track's strip or the tape's, when a
-- pset restores its audio (lua cannot read the
-- softcut buffer, but the wav it was restored FROM is right there; without
-- this a restored loop played audibly under a blank picture).
function M.fill_wave_bins(path, bins, secs)
  -- a strip that is still empty becomes a 128-bin one
  for i = 1, (#bins > 0 and #bins or 128) do bins[i] = 0 end
  return W.queue_fill(path, bins, secs)
end

-- repaint the TAKE's strip from a dump of the buffer, leaving the window and
-- wave_any alone: the material is the same take, changed in place by regen
-- or erosion
function M.repaint_wave(path)
  wave_bin = 0
  return M.fill_wave_bins(path, wave, C.BUF_SECS)
end

-- the tape strip's version of the same (mpages owns twave)
function M.repaint_twave(path, secs)
  twave_bin = 0
  return M.fill_wave_bins(path, twave, secs)
end

-- deterministic dither, same trick as the mockups
local function hash(x, y, sd)
  local f = sin(x * 12.9898 + y * 78.233 + sd * 37.719) * 43758.5453
  return f - floor(f)
end

-- a waveform LANE: the 128 bins of `bins` stretched across columns x0..x1 as
-- vertical strokes around the centre row ym. The height law is the one every
-- strip shares: sqrt so quiet material still reads, times `k`, clamped to
-- [hmin, hmax]. `lo`/`span` (default the whole strip) zoom it onto a part of
-- the bins, which is how PADS draws only the window. The caller sets the level.
local function wave_lane(bins, x0, x1, ym, k, hmin, hmax, lo, span)
  lo, span = lo or 0, span or 1
  local n = #bins
  local w = x1 - x0
  local per = span * (n - 1) / w        -- bins for each column
  for x = x0, x1 do
    local i0 = floor((lo + (x - x0) / w * span) * (n - 1)) + 1
    local a = bins[i0] or 0
    -- a column that covers several bins shows the loudest of them, or a
    -- short hit between two columns would not draw
    if per > 1 then
      for i = i0 + 1, min(n, floor(i0 + per)) do
        local b = bins[i]
        if b > a then a = b end
      end
    end
    if a > 0.002 then
      local h = clamp(sqrt(min(a * 2, 1)) * k, hmin, hmax)
      screen.move(x, ym - h)
      screen.line(x, ym + h)
    end
  end
  screen.stroke()
end

-- WHAT A DECK STRIP SHOWS. A deck is 60s long and a loop is a few seconds of
-- it, so a strip of the whole deck drew a loop as a sliver. The strip shows:
--   the LOOP, when one is set (its two ends are the strip's two ends);
--   else the MATERIAL (a first pass that is still open: from where it began,
--   8s at least, so the pass fills the strip from the left as it records);
--   else the whole deck.
-- Returns lo and span (0..1 of the deck).
local function deck_view(ls, le, mat_lo, mat_hi, len)
  local lo, hi = min(ls, le), max(ls, le)
  if hi - lo < 0.999 then return lo, max(hi - lo, 0.0001) end
  if mat_lo and mat_hi then
    local span = max(mat_hi - mat_lo, 8 / len)
    if mat_lo + span > 1 then span = 1 - mat_lo end
    return mat_lo, max(span, 0.0001)
  end
  return 0, 1
end


-- the head on a zoomed strip, or nil when it is outside the strip
local function view_x(ph, x0, x1, lo, span)
  local t = (ph - lo) / span
  if t < 0 or t > 1 then return nil end
  return x0 + floor(t * (x1 - x0))
end


-- footer words per param id: the owning page's own vocabulary — these are
-- also the MOTION lane names, so a lane says what its page says
local SHORT = {
  mix = "MIX", out_level = "OUT",
  input_level = "IN", monitor_level = "MON",
  dry_wet = "D/W",
  pos_start = "ST", pos_end = "EN", pos_jitter = "JIT",
  ["@win_move"] = "MOV",
  ["@rec_src"] = "SRC", rec_source = "SRC",
  ["@tempo"] = "BPM", clock_tempo = "BPM",
  scan = "SPEED", pitch = "PITCH",
  size = "SIZE", spread = "SPRD", density = "DENS", grain_level = "GRN",
  grain_jitter = "GJIT", grain_pitch_spread = "DTUN",
  grain_rev = "REV", grain_scale = "SCALE", grain_amp = "GAMP",
  clouds_pos = "POS", clouds_tex = "TEX", clouds_fb = "FB", clouds_lofi = "LOFI",
  warp_window = "WIN", warp_rand = "RAND",
  tape_rate = "RATE", tape_pre = "PRE", loop_start = "STRT", loop_end = "LOOP",
  cut_source = "SRC",
  cutoff = "CUT", resonance = "RES", drive = "DRV",
  delay_mix = "ECHO", delay_time = "TIME", delay_fb = "FDBK", dly_rev = "D>REV",
  delay_sync = "SYNC",
  rev_size = "SIZE", rev_mix = "VERB",
  rev_decay = "DECAY", rev_damp = "DMP", rev_early = "DIFF",
  rev_moddepth = "MOD", rev_modfreq = "MRAT", rev_low = "LOW",
  rev_mid = "MID", rev_high = "HIGH", rev_lowcut = "LCUT", rev_highcut = "HCUT",
  shimmer = "SHMR", shimmer_pitch = "OCT", shimmer_tone = "AIR",
  voice_atk = "ATK", voice_rel = "REL",
  motion_lane = "LANE", motion_depth = "DPT", motion_len = "LEN", motion_bars = "PASS",
  ["@mo_sel"] = "LANE", mod_focus = "LANE",
  lfo1_depth = "DPT", lfo1_period = "PER", lfo1_target = "TGT",
  lfo2_depth = "DPT", lfo2_period = "PER", lfo2_target = "TGT",
  lfo3_depth = "DPT", lfo3_period = "PER", lfo3_target = "TGT",
  lfo4_depth = "DPT", lfo4_period = "PER", lfo4_target = "TGT",
  -- COLOR and SPACE (four): the crush, and each track's FX sends
  crush = "CRSH", fx_dly = "1>DLY", fx_rev = "1>REV",
  -- THE EFFECT (four): the slot's type and its two knobs
  effect = "EFFECT", effect_amt = "AMOUNT", effect_rate = "RATE",
  effect2 = "FX 2", effect2_amt = "AMT 2", effect2_rate = "RATE 2",
  seq_slice = "SLICE", pad_pitch = "PTCH", pad_voice = "TYPE",
  pad_level = "PLVL",
  -- the crossfader's two ends (SCENE E2 and K1+E2): they read B·4 and A·3
  scene_slot = "B", scene_slot_a = "A", scene_morph_amt = "MRF",
  orbit_rate = "DRFT", orbit_reach = "RCH", erode = "ERO", wear = "WEAR",
  -- nicer MOTION lane labels for params that aren't footer encoders (safe:
  -- SHORT is only read for the current page's enc ids + MOTION lane names)
  mode = "MODE", filt_type = "FILT", pan = "PAN", freeze = "FRZ",
  pv_freeze = "PVFZ", tape_freeze = "TFRZ", tape_reverse = "TREV",
  clouds_mode = "CMOD",
  -- track 2 (four): the track 1 word after "T2"
  t2_level = "T2 LV", t2_pos_start = "T2 ST", t2_pos_end = "T2 EN",
  t2_scan = "T2 SPD", t2_pitch = "T2 PTCH", t2_pan = "T2 PAN",
  t2_pos_jitter = "T2 JIT", t2_size = "T2 SIZE", t2_density = "T2 DENS",
  t2_spread = "T2 SPRD", t2_grain_jitter = "T2 GJIT",
  t2_grain_pitch_spread = "T2 DTUN", t2_clouds_pos = "T2 POS",
  t2_grain_rev = "T2 REV", t2_grain_scale = "T2 SCL", t2_grain_amp = "T2 GAMP",
  t2_clouds_tex = "T2 TEX", t2_clouds_fb = "T2 FB", t2_clouds_lofi = "T2 LOFI",
  t2_clouds_mode = "T2 CMOD", t2_mode = "T2 MODE", t2_warp_window = "T2 WIN",
  t2_warp_rand = "T2 RAND", t2_pv_freeze = "T2 PVFZ", t2_cutoff = "T2 CUT",
  t2_resonance = "T2 RES", t2_filt_type = "T2 FILT",
  t2_drive = "T2 DRV", t2_crush = "T2 CRSH",
  t2_fx_dly = "2>DLY", t2_fx_rev = "2>REV",
  t2_effect = "T2 FX", t2_effect_amt = "T2 AMT", t2_effect_rate = "T2 RATE",
  t2_effect2 = "T2 FX2", t2_effect2_amt = "T2 AMT2", t2_effect2_rate = "T2 RT2",
  -- the ROUTE page: its cursor and the selected send's amount
  route_sel = "SEND", ["@route_amt"] = "AMT",
  track_sel = "TRACK", ["@route_to"] = "TO", ["@trk_level"] = "LEVEL",
  ["@trk_pan"] = "PAN", ["@pop_send"] = "SEND", ["@pick"] = "VOICE", ["@pick_src"] = "SRC",
  ["@pick_type"] = "TYPE", ["@pick_slot"] = "SLOT", ["@pick_track"] = "TRACK",
}
-- tracks 3 and 4 (four): track 2's words with the number changed, and the
-- sends as "2>3" (from track 2 into track 3). Built once, at load.
do
  local add = {}
  for k, v in pairs(SHORT) do
    local rest = k:match("^t2_(.+)$")
    if rest then
      add["t3_" .. rest] = "T3" .. v:sub(3)
      add["t4_" .. rest] = "T4" .. v:sub(3)
    end
  end
  for from = 1, 4 do
    for to = 1, 4 do
      if from ~= to then add["send_" .. from .. "_" .. to] = from .. ">" .. to end
    end
    if from > 1 then
      add["t" .. from .. "_fx_dly"] = from .. ">DLY"
      add["t" .. from .. "_fx_rev"] = from .. ">REV"
    end
  end
  for k, v in pairs(add) do SHORT[k] = v end
end

-- the FULL word for a footer encoder label, shown at REST (you read "START",
-- not "ST"). Only the words that DIFFER from SHORT live here; label_for falls
-- back to SHORT for the rest. A full word that would collide with the key
-- words falls back to SHORT too (flabel_r).
local FULL = {
  input_level = "INPUT", monitor_level = "MONITOR",
  dry_wet = "DRY/WET",
  pos_start = "START", pos_end = "END", pos_jitter = "JITTER",
  ["@win_move"] = "MOVE",
  ["@rec_src"] = "SOURCE", rec_source = "SOURCE",
  ["@tempo"] = "TEMPO", clock_tempo = "TEMPO",
  density = "DENSITY", grain_pitch_spread = "DETUNE", clouds_fb = "FEED",
  warp_window = "WIN", warp_rand = "RANDOM",   -- (WIN: WINDOW met K3's VOICE)
  cut_source = "SOURCE",
  cutoff = "CUTOFF", resonance = "RESO", drive = "DRIVE",
  delay_fb = "FEEDBACK",
  delay_mix = "WET", rev_mix = "WET",
  rev_damp = "DAMP",
  voice_rel = "RELEASE",
  motion_depth = "DEPTH", motion_len = "LENGTH", motion_bars = "PASS",
  lfo1_depth = "DEPTH", lfo1_period = "PERIOD", lfo1_target = "TARGET",
  lfo2_depth = "DEPTH", lfo2_period = "PERIOD", lfo2_target = "TARGET",
  lfo3_depth = "DEPTH", lfo3_period = "PERIOD", lfo3_target = "TARGET",
  lfo4_depth = "DEPTH", lfo4_period = "PERIOD", lfo4_target = "TARGET",
  crush = "CRUSH",
  pad_pitch = "PITCH", pad_voice = "VOICE",
  scene_morph_amt = "FADE",
  orbit_rate = "DRIFT", orbit_reach = "REACH", erode = "ERODE",
}

-- normalized 0..1 of a value for a param: controlspec unmap, option index,
-- or number range. plots the MOTION lanes' events at their captured heights.
-- pnorm takes the param OBJECT, so a caller plotting many values of one
-- param (a MOTION lane) looks it up once, not once per event.
local function pnorm(p, v)
  if not p then return 0 end
  if p.controlspec then return clamp(p.controlspec:unmap(v), 0, 1)
  elseif p.count then return p.count > 1 and (v - 1) / (p.count - 1) or 0
  elseif p.min and p.max and p.max > p.min then return (v - p.min) / (p.max - p.min) end
  return clamp(v, 0, 1)
end
local function lookup_p(id)
  return params.lookup[id] and params:lookup_param(id) or nil
end
local function value_norm(id, v) return pnorm(lookup_p(id), v) end

-- footer value text for a param: compact, ALL-CAPS abbreviations. a few
-- ids get hand-tuned units (cutoff kHz, pitch semitones, rates x, times);
-- a plain 0..1 linear control reads as a percentage; everything else falls
-- back to the norns string.
local RATE_IDS = { scan = true, tape_rate = true,
                   t2_scan = true, t2_pitch = true,
                   t3_scan = true, t3_pitch = true,
                   t4_scan = true, t4_pitch = true }
-- the modulators' params, for their footer values: LFO_OF[id] = { i, word }
local LFO_OF, LFO_NAME = {}, {}
for i = 1, 8 do
  LFO_NAME[i + 1] = "LFO" .. i
  for _, w in ipairs({ "target", "depth" }) do
    LFO_OF["lfo" .. i .. "_" .. w] = { i, w }
  end
  -- (the 118th change: eight modulators, and an ENV's SOURCE on K1+E2)
  local p = "lfo" .. i .. "_"
  SHORT[p .. "depth"], SHORT[p .. "period"], SHORT[p .. "target"] = "DPT", "PER", "TGT"
  FULL[p .. "depth"], FULL[p .. "period"], FULL[p .. "target"] = "DEPTH", "PERIOD", "TARGET"
  SHORT[p .. "src"], FULL[p .. "src"] = "SRC", "SOURCE"
end
SHORT["@pick_shape"], SHORT["@pick_rule"], SHORT["@pick_track"] = "SHAPE", "RULE", "TRACK"
local T2_KEY = {}
for k in pairs(SHORT) do
  local b = k:match("^t%d_(.+)$")
  if b then T2_KEY[k] = b end
end
-- each track's effect type id, by its rate id (RATE reads in the type's unit)
local FX_TYPE_OF = { effect_rate = "effect", t2_effect_rate = "t2_effect",
  t3_effect_rate = "t3_effect", t4_effect_rate = "t4_effect",
  effect2_rate = "effect2", t2_effect2_rate = "t2_effect2",
  t3_effect2_rate = "t3_effect2", t4_effect2_rate = "t4_effect2" }
local NOTE_NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
-- the scene slots' words, built once: the footer and the SCENE rail read
-- them every frame (the redraw allocates nothing). [n] the number, a[n] the
-- rail's A label ("A LIVE" at 0), b[n] its B label. One local: the chunk is
-- near Lua's 200 locals.
local SLOT_STR = { a = { [0] = "A LIVE" }, b = {} }
for i = 1, 8 do
  SLOT_STR[i] = tostring(i)
  SLOT_STR.a[i] = "A " .. i
  SLOT_STR.b[i] = i .. " B"
end
local function fmt_value(id)
  -- past the last source the wheel reads FILE (the 138th change)
  if id == "@rec_src" and C.src_file then return M.TK.FILE end
  -- compound encoder targets ("@") read as their anchor param
  if id and C.enc_target then id = C.enc_target(id) end
  -- the tempo is the clock's, a param of the norns (none offscreen)
  if id == "clock_tempo" and C.tempo then return tostring(floor(C.tempo() + 0.5)) end
  if not (id and params.lookup[id]) then return "--" end
  -- a track 2 id reads in its track 1 format (four)
  local key = T2_KEY[id] or id
  if id == C.LEVEL_ID[1] or id == C.LEVEL_ID[2] or id == C.LEVEL_ID[3]
      or id == C.LEVEL_ID[4] then               -- a track's level, in dB
    local v = params:get(id)
    if v <= 0 then return "SILENT" end
    local db = C.level_db(v)
    if math.abs(db) < 0.05 then db = 0 end
    return string.format(db > 0 and "+%.1fDB" or "%.1fDB", db)
  end
  if key == "pan" then return U.panv(params:get(id)) end
  if key == "route_sel" then                    -- the cell: from > to
    local r = C.route_cur and C.route_cur()
    return r and SHORT[r.id] or "-"
  end
  if key == "seq_slice" then
    return tostring(floor(params:get(id) + 0.5) + 1)   -- slices read 1..8
  end
  if key == "scene_slot" then
    local v = floor(params:get(id) + 0.5)
    return v < 1 and "<" or SLOT_STR[v] or "?"         -- 0 = the ◄ cell
  end
  if key == "scene_slot_a" then
    local v = floor(params:get(id) + 0.5)
    return v < 1 and "LIVE" or SLOT_STR[v] or "?"      -- 0 = the live sound
  end
  if key == "motion_lane" then
    -- show the SELECTED lane's param name (or "-" when none picked)
    local ids = C.motion and C.motion.lane_ids
    local n = ids and #ids or 0
    local sel = clamp(floor(params:get(id) + 0.5), 0, n)
    if n == 0 or sel == 0 then return "-" end
    return SHORT[ids[sel]] or string.upper(ids[sel])
  end
  if key == "pos_start" or key == "pos_end" then
    -- the window's edges in seconds of the buffer, not a percentage
    return string.format("%.2fS", params:get(id) * (C.BUF_SECS or 60))
  end
  if key == "mod_focus" then
    return LFO_NAME[floor(params:get(id) + 0.5)] or "LANES"
  end
  if LFO_OF[key] then
    local i, w = LFO_OF[key][1], LFO_OF[key][2]
    if w == "target" then
      -- the knob it moves, on its track: "CUT", "T2 CUT", or "--" when
      -- that track has no such knob
      local L = C.lfo
      if not (L and L.TARGETS[floor(params:get(id) + 0.5) - 1]) then return "OFF" end
      local t = L.target_of(i)
      return t and (SHORT[t] or string.upper(t)) or "--"
    end
    if w == "depth" then
      return string.format("%+d%%", floor(params:get(id) * 100 + 0.5))
    end
  end
  if key == "motion_len" then
    local v = params:get(id)
    return v < 0.05 and "AUTO" or string.format("%.1fS", v)
  end
  if key == "cut_source" then                    -- tape source: DRY .. WET blend
    local v = params:get(id)
    if v < 0.02 then return "DRY" end
    if v > 0.98 then return "WET" end
    return floor(v * 100 + 0.5) .. "%"
  end
  if key == "effect_rate" or key == "effect2_rate" then
    -- RATE reads in the unit its effect gives it: a speed, a note, a frequency
    local fx = floor(params:get(FX_TYPE_OF[id]) + 0.5)
    local v = params:get(id)
    if fx == 2 then return string.format("%.1fHZ", 0.1 * 60 ^ v) end
    if fx == 3 then return string.format("%.2fHZ", 0.05 * 100 ^ v) end
    if fx == 5 then
      local m = floor(36 + v * 48 + 0.5)
      return NOTE_NAMES[m % 12 + 1] .. (floor(m / 12) - 1)
    end
    if fx == 6 then
      local hz = 20 * 200 ^ v
      return hz >= 1000 and string.format("%.1fKHZ", hz / 1000)
        or string.format("%dHZ", floor(hz + 0.5))
    end
    if fx == 7 then                     -- ECHO: its time
      local t = 0.03 * 40 ^ v
      return t >= 1 and string.format("%.2fS", t) or string.format("%dMS", floor(t * 1000 + 0.5))
    end
    if fx == 8 then return M.FX.STEP_W[floor(v * 7 + 0.5) + 1] end   -- PITCH: its step
    if fx == 9 then                     -- SHIFT: its hertz
      local hz = 2 * 500 ^ v
      return hz >= 100 and string.format("%dHZ", floor(hz + 0.5)) or string.format("%.1fHZ", hz)
    end
    if fx == 10 then return M.FX.VOWEL_W[floor(v * 4 + 0.5) + 1] end -- VOWEL: the nearest
    return string.format("%d%%", floor(v * 100 + 0.5))
  end
  if key == "cutoff" then
    local v = params:get(id)
    return v >= 1000 and string.format("%.1fKHZ", v / 1000)
      or string.format("%dHZ", floor(v + 0.5))
  elseif key == "rev_decay" then
    return string.format("%.1fS", params:get(id))
  elseif key == "rev_size" then
    return string.format("%.1f", params:get(id))
  elseif key == "pitch" then
    local st = floor(12 * log(params:get(id)) / log(2) + 0.5)
    return (st >= 0 and "+" or "") .. st .. "ST"
  elseif RATE_IDS[id] then
    return string.format("%+.2fX", params:get(id))
  elseif key == "delay_time" then
    local v = params:get(id)
    return v >= 0.9995 and string.format("%.2fS", v)
      or string.format("%dMS", floor(v * 1000 + 0.5))
  elseif key == "size" then
    local v = params:get(id)
    return v >= 1 and string.format("%.1fS", v)
      or string.format("%dMS", floor(v * 1000 + 0.5))
  elseif key == "density" then
    return tostring(floor(params:get(id) + 0.5))
  end
  local p = params:lookup_param(id)
  local cs = p.controlspec
  if cs and cs.minval and cs.maxval and cs.minval >= 0 and cs.maxval <= 1 then
    return string.format("%d%%", floor(params:get(id) * 100 + 0.5))
  end
  return string.upper(params:string(id))
end

-- is this param the one currently being turned? (brightens its footer word and
-- swells the big value box; the window is armed in the encoder handler, ~1.2s)
local function is_turning(id)
  return id ~= nil and C.flash_id == id and C.frame < C.flash_until
end

-- selector pages are the one exception to numbers-only-while-turning:
-- the selection IS the state, so it reads at rest (SLICE·3, LANE·…)
local SELECTOR_IDS = {
  route_sel = true, track_sel = true, ["@route_to"] = true,
  seq_slice = true, motion_lane = true, scene_slot = true, scene_slot_a = true,
  ["@mo_sel"] = true, ["@rec_src"] = true,
  -- the sends' amount on TRACKS reads in the footer (AMT.40%), so that no
  -- pop covers the column heads on the floor (the ninety-third change)
  ["@route_amt"] = true,
}
M.NO_POP = { ["@route_amt"] = true, ["@pick_row"] = true }   -- (the rows read their own value)

local FY = 58  -- the footer text row (four quiet words)

-- one key word: rest = dim text, engaged (latched or held) = inverted chip.
-- def.lit() is the truth; a punched key reads identical while the finger is
-- down and reverts on release — the whole temporary/latched language.
-- the frame the arc beside the K3 word started on, or nil: the K1+K3
-- eraser, or a key held on a def with a `hold` (TAKE K3 = UNDO). Its word is
-- the arc's, from the frame the tap window can no longer be a tap.
-- past_tap: a press from frame f0 is no longer a tap. Until then a release
-- still fires the tap (SNAP, MODE, TYPE, DRY), so the screen keeps the tap's
-- word: it showed the hold's word, arc and hatch from the second frame, and
-- a release in frames 2 to 4 then did what the screen did not say.
local function past_tap(f0) return C.frame - f0 >= C.TAP_FRAMES end
local function arc_start()
  if C.alt and C.k13_frame and C.page_erase() then
    return C.k13_frame, C.page_erase_label() or "ERASE"
  end
  if not C.hold_frame then return end
  local hf, def = C.hold_frame(3)   -- (an `and` here would keep one value)
  -- (the picker's hold has no arc: its word is a white pill while held)
  if hf and not def.pick then return hf, def.hold_label or "HOLD" end
end
local function fkey_draw(n, x)
  local def = C.key_def(n)
  local lab = def and def.label or "--"
  -- a picker that is open names itself on its key (SHAPE, CHAIN: the 119th
  -- change; VOICE and TYPE read the same either way)
  if def and def.pick and C.pick and C.held[n] then lab = def.hold_label or lab end
  if n == 3 then
    local f0, word = arc_start()
    if f0 and past_tap(f0) then
      ptext(word, x, FY, 1, 15)      -- the tap became the hold
      return text_w(word, 1), word
    end
  end
  local on = false
  if def then
    if def.lit and def.lit() then on = true end
    if C.held[n] and not def.dryerase then on = true end
  end
  local w = text_w(lab, 1)
  -- the pill is white at once on a press or a latch (the result of a hand)
  -- and goes out over three frames (THE FADE, the 121st change)
  local k = U.fade(U.SLOT.KEY + C.page * 4 + n, on, 4, 1)
  if k > 0 then
    local l = U.tween(0, 15, k)
    screen.level(l)
    screen.rect(x - 2, 57, w + 4, 7)   -- 2 px each side of the word, 1 above and below
    screen.fill()
    ptext(lab, x, FY, 1, l >= 8 and 0 or 6)
  else
    ptext(lab, x, FY, 1, 6)
  end
  return w, lab
end

-- one encoder word, right-anchored: WORD· — the FULL word, except on the
-- selector pages, where the SHORT word carries the selection beside it
-- (SLICE·3). A turning knob only brightens its word; its value swells in the
-- big box above the footer (draw_big_value). minx is the key words' right
-- edge: a full word that would cross it drops to the abbreviation, so the
-- row never overlaps.
-- hoisted out of flabel_r so the draw path allocates no per-frame closures
local T2_BASE = {}
for k in pairs(SHORT) do
  local b = k:match("^t%d_(.+)$")
  if b and SHORT[b] then T2_BASE[k] = b end
end
local function label_for(id, full)
  if not id then return "--" end
  -- the picker's row in the hand names itself (the 114th change)
  if id == "@pick_row" then return C.pick_row_word and C.pick_row_word() or "--" end
  id = T2_BASE[id] or id
  if full then return FULL[id] or SHORT[id] or string.upper(id) end
  return SHORT[id] or "--"
end
-- the word the footer shows at rest for an encoder target (test/controls.lua
-- writes it into doc/controls.md): a selector's short word, else the full one
function M.footer_word(id)
  return label_for(id, not (id and SELECTOR_IDS[id]))
end
local function label_total(l, val) return text_w(l, 1) + 3 + (val and text_w(val, 1) or 0) end
local function flabel_r(id, rx, minx)
  local turning = is_turning(id)
  -- the footer layout is ALWAYS the at-rest layout: a turning knob only
  -- brightens its word, never widens or moves it, so the neighbor word
  -- stays exactly where it was. the live value shows in the big readout
  -- box instead (draw_footer). selectors keep their small value at rest.
  local val = id and SELECTOR_IDS[id] and fmt_value(id) or nil
  local full = not val
  local lab = label_for(id, full)
  local lvl = turning and 15 or 6
  local x = rx - label_total(lab, val)
  if full and minx and x < minx then
    -- a full word that would cross the key words drops to SHORT
    lab = label_for(id, false)
    x = rx - label_total(lab, val)
  end
  ptext(lab, x, FY, 1, lvl)
  screen.level(lvl)
  screen.rect(x + text_w(lab, 1) + 1, FY + 2, 1, 1)
  screen.fill()
  if val then ptext(val, x + text_w(lab, 1) + 3, FY, 1, lvl) end
  return x
end

-- the big readout: while a knob turns, its value draws at double size in a
-- framed black box just above the footer, right-anchored. the footer never
-- changes shape; this box carries the number and vanishes with the swell.
local function draw_big_value()
  -- THE VALUE POP: there on the first detent, y 40 to 55. It stays while the
  -- knob turns and leaves in 2 frames: dim, gone.
  local fid = C.flash_id
  if not fid or C.mix_pop or M.NO_POP[fid] then return end
  -- VOICE's values read under its stage, a turned one as a chip (the 134th
  -- change): no pop there, except over the picker
  if PAGES[C.page] == "VOICE" and not C.pick then return end
  if fid ~= C.enc_param(2) and fid ~= C.enc_param(3) then return end
  local left = C.flash_until - C.frame
  if left < 0 then return end
  local v = fmt_value(fid)
  local w = text_w(v, 2) + 8   -- 4 px inside the frame each side, 2 above and below
  local bx = 125 - w       -- the frame's right edge is x 126
  -- it leaves over three frames, down the greys (THE FADE, the 121st change)
  local k = left >= 3 and 4 or left + 1
  U.R(bx, 40, w + 2, 16, 0)
  U.frame(bx, 40, w + 2, 16, U.tween(U.HAIR, U.VAL, k))
  ptext(v, bx + 5, 43, 2, U.tween(U.RAIL, 15, k))
end

-- footer: K2 K3 | E2· E3· — four quiet words that never lie about the keys.
-- M.FOOT keeps the last layout for the tests: `arc` the erase arc's right
-- edge (nil when it is not drawn), `e2` the E2 word's left edge and `k3`
-- the K3 word as drawn.
local FOOT = { arc = nil, e2 = 0, e3 = 0, k3 = nil }
M.FOOT = FOOT
local function draw_footer()
  local x = 2
  if C.alt then                       -- the shift bar: K1 is held
    screen.level(15)
    screen.rect(0, 57, 2, 6)
    screen.fill()
    x = 5
  end
  local w = fkey_draw(2, x)
  x = x + w + 9
  w, FOOT.k3 = fkey_draw(3, x)
  local keys_right = x + w + 4     -- the key words' right edge (labels clear it)
  FOOT.arc = nil
  -- the hold-arc beside the K3 word (the eraser, or TAKE's UNDO). It
  -- belongs to the key words, so the encoder words clear it too: one that
  -- would cross it drops to its short word while the arc draws.
  local f0 = arc_start()
  if f0 then
    local dt = C.frame - f0
    if past_tap(f0) then
      local ax, ay = x + w + 8, FY + 2
      keys_right = ax + 7
      FOOT.arc = ax + 4
      local frac = clamp(dt / C.ERASE_FRAMES, 0, 1)
      -- a ring of eight pips that fills
      for i = 0, 7 do
        local a = -PI / 2 + i * PI / 4
        screen.level((i / 8) < frac and 15 or U.RAIL)
        screen.rect(floor(ax + cos(a) * 3 + 0.5), floor(ay + sin(a) * 3 + 0.5), 1, 1)
        screen.fill()
      end
    end
  end
  local e3x = flabel_r(C.enc_param(3), 126, keys_right)
  FOOT.e3 = e3x
  FOOT.e2 = flabel_r(C.enc_param(2), e3x - 9, keys_right)
  draw_big_value()
end

-- ============================================================================
-- the dominant objects, one per page (doc/dev/redesign.md §6)
-- ============================================================================
-- one object per page, drawn from REAL state, brightness riding audibility.
-- statics first: everything the 15fps hot path needs preallocated.

-- FILTER: log-frequency axis 20Hz..20kHz over 128 columns, rail columns at
-- 100Hz/1k/10k (labeled), the 0dB row, and a reusable response buffer (the
-- curve approximates the engine's DFM1 build, see body_FILTER; the resonance
-- law mirrors Engine_Four.sc, keep them in sync)
local FILT_FREQ, FILT_Y = {}, {}
for x = 0, 127 do
  FILT_FREQ[x + 1] = 20 * (1000 ^ (x / 127))
  FILT_Y[x + 1] = 0
end
local FILT_GRID_X, FILT_GRID_LBL = {}, { "100", "1K", "10K" }
for i, f in ipairs({ 100, 1000, 10000 }) do
  FILT_GRID_X[i] = floor(log(f / 20) / log(1000) * 127 + 0.5)
end
local FILT_TOP, FILT_BOT = 22, 45   -- the stage (the title row is above it)
local FILT_DB_TOP, FILT_DB_RANGE = 18, 48
local FILT_DB0_Y = floor(FILT_TOP
  + FILT_DB_TOP * (FILT_BOT - FILT_TOP) / FILT_DB_RANGE + 0.5)

-- MIX: master/input peak-hold pips (slow decay, static state)
local vu_peak = { 0, 0, 0, 0 }   -- in L, in R, out L, out R
local vu_last_frame = -1

-- PADS: per-pad "a voice is sounding" flags, refilled each frame
local pad_lit = {}

-- four: VOICE and FILTER draw the track they address (C.tid picks the
-- id). tp reads the selected track's value of a track 1 id; the read head
-- and the window follow the track too.
-- each extra track's ids, built once (the redraw path must not allocate)
local TK = {}
for n = 2, 4 do
  local pre = "t" .. n .. "_"
  TK[n] = { mode = pre .. "mode", level = pre .. "level",
    pos_start = pre .. "pos_start", pos_end = pre .. "pos_end",
    pv_freeze = pre .. "pv_freeze" }
end
local function cur_track() return C.tsel and C.tsel() or 1 end
local function on_t2() return cur_track() > 1 end
local function tp(id, d) return pget(C.tid and C.tid(id) or id, d) end
local function track_phase()
  local n = cur_track()
  if n > 1 then return C.play_phases and C.play_phases[n] or 0 end
  return C.play_phase
end
local function track_window_n(n)
  if n < 2 then
    -- track 1's own window (window_bounds is the FOCUSED track's)
    local a, b = pget("pos_start", 0), pget("pos_end", 1)
    local lo, hi = min(a, b), max(a, b)
    return lo, hi, max(hi - lo, 0.001)
  end
  local a, b = pget(TK[n].pos_start, 0), pget(TK[n].pos_end, 1)
  local lo, hi = min(a, b), max(a, b)
  return lo, hi, max(hi - lo, 0.001)
end
local function track_window() return track_window_n(cur_track()) end
-- an extra track is sounding: switched on and its level up
local function track_live(n)
  return pget(TK[n].mode, 1) ~= 1 and pget(TK[n].level, 1) > 0.001
    and C.track_gain(n) > 0
end

-- ============================================================================
-- 1 · TAKE — the material (doc/dev/ui-design.md, 3.1). The stage is the take,
--     not the buffer: the recorded material from its start, 8 s at least,
--     so a first pass fills the stage from the left. Inside the window the
--     wave is at VAL, outside at LAB. The window is two brackets. THE NEEDLE
--     reads, THE FLAG writes (hollow: where the next pass writes). The floor
--     is THE MAP: where that sits in the 60 s. While a pass records the floor
--     is the stereo input meter and the count is at 2x at the bottom right.
--     (Fields of M.TK: this file is at Lua's limit of 200 locals.)
-- ============================================================================
M.TK = { X0 = 2, X1 = 125, MID = 33, HALF = 10, lo = 0, span = 1,
  land = nil, land_from = 1, was_rec = false, SAY = {},
  INTO = { "T1", "T2", "T3", "T4" },
  THEN = { "THEN 2", "THEN 3", "THEN 4", "THEN STOP" } }
-- the buffer fraction f on the stage's x, and back (the view of the last draw)
function M.take_x(f)
  local T = M.TK
  return T.X0 + floor((f - T.lo) / T.span * (T.X1 - T.X0) + 0.5)
end
-- where the material ends in a strip (0..1), the last bin with sound in it
function M.TK.mat_hi(bins)
  for i = #bins, 1, -1 do
    if bins[i] > 0.002 then return i / #bins end
  end
  return 0
end

-- TAKE's title row (2.4): the chip REC while a pass records (a tag while it is
-- armed and waits), the SOURCE of the next take as a tag, then the quiet
-- words: UNDO, DUB, RSMP, REGN, ON SND, the clock's rule, the window lock.
-- The state word is the window's length.
local function take_top_row(frame, rec, armed)
  U.title()
  local n = C.tsel and C.tsel() or 1
  -- (the 113th change) while a pass runs the SOURCE is the chip, white while
  -- it writes: REC is the footer's word, the blinking cell and the flag, and
  -- a second REC here said it twice
  local src = C.SRC_NAMES and C.SRC_NAMES[floor(pget("rec_source", 1) + 0.5)] or "IN"
  if C.src_file then U.t_chip(M.TK.FILE, true)
  elseif rec or armed then U.t_chip(src, rec and not C.rec_waiting)
  else U.t_tag(src, U.LAB + 1) end
  if rec then
    if C.sync_stop then
      U.t_word(C.rec_sync_word() == "BEAT" and "STOP ON BEAT" or "STOP ON BAR", U.HAND)
    elseif pget("rec_end", 1) == 2 then
      U.t_word(M.TK.THEN[n])
    end
  else
    if C.sync_arm then
      U.t_word(C.rec_sync_word() == "BEAT" and "ON BEAT" or "ON BAR", U.VAL)
    elseif pget("rec_wait", 0) == 1 and pget("pre_level", 0) < 0.001 then
      U.t_word("ON SND", armed and U.VAL or U.LAB)
    end
    if not armed then
      if C.undo_ready and C.undo_ready() then U.t_word("UNDO") end
      if pget("pre_level", 0) > 0.001 then U.t_word("DUB") end
      if pget("resample", 0) > 0 then U.t_word("RSMP") end
      if pget("regen", 0) > 0 then U.t_word("REGN") end
      -- an autosample's take (the 138th change): MEM ONLY while it is in the
      -- track's memory alone, DISK and its folder once its files are written
      local w, short, l = C.auto_word()
      if w then
        if U.tx + text_w(w, 1) > 100 then w = short end
        U.t_word(w, l)
      end
    end
  end
  local wb = floor(pget("win_beats", 1) + 0.5)
  if wb > 1 and not rec then U.t_word(C.WIN_BEAT_NAMES[wb]) end
  -- the state word: the window's length at rest. While a pass runs or waits
  -- the count stands there (body_TAKE draws it)
  if not (rec or armed) and C.wave_any then
    local lo, hi = track_window()
    U.t_state(U.secs((hi - lo) * (C.BUF_SECS or 60)))
  end
end

M.TK.EMPTY, M.TK.LOAD, M.TK.WAIT = "EMPTY - K2 REC", "OR K3 LOAD", "WAIT"
M.TK.FILE = "FILE"
-- THE COUNT (the 113th change): where the window's length stands at rest,
-- the seconds of the pass at 2x (1x when the title row's words leave no
-- room), WAIT while it waits for sound, or four pips that fill to the bar
-- line while it waits for the clock
function M.TK.count(frame, rec, armed, wph)
  if C.sync_arm then
    local b = C.beats and (C.beats() % 4) or 0
    for k = 0, 3 do
      local x = 92 + k * 9
      if k < b then U.R(x, 11, 7, 9, k == floor(b) and U.HAND or U.VAL)
      else U.frame(x, 11, 7, 9, U.LAB) end
    end
    return
  end
  -- (an aligned pass loops in its window: its seconds count by the frame)
  local el = C.rec_aligned and (frame - (C.rec_arm_frame or frame)) / FPS
    or ((wph - (C.rec_arm_phase or 0)) % 1) * (C.BUF_SECS or 60)
  local str = C.rec_waiting and M.TK.WAIT or U.secs(el)
  local l = C.rec_waiting and U.VAL or U.HAND
  local tw = text_w(str, 2)
  if U.tx + tw + 2 <= 126 then ptext(str, 126 - tw, 11, 2, l)
  else ptext_r(str, 126, 13, 1, l) end
end
-- THE INPUT on the floor while a pass runs: two 1 px lines under the map,
-- left over right. The rails are HAIR, the clean zone on them (-12 to -3
-- dB, wordless) RAIL, the level VAL. While it waits for sound the
-- threshold is a white tick across both.
M.TK.CLEAN0, M.TK.CLEAN1 = floor(sqrt(10 ^ (-12 / 20)) * 123 + 0.5), floor(sqrt(10 ^ (-3 / 20)) * 123 + 0.5)
function M.TK.meter()
  local T = M.TK
  for k = 0, 1 do
    local y = 52 + k * 2
    local a = sqrt(clamp(amp_in[k + 1], 0, 1))
    U.R(2, y, 124, 1, U.HAIR)
    U.R(2 + T.CLEAN0, y, T.CLEAN1 - T.CLEAN0, 1, U.RAIL)
    if a > 0.005 then U.R(2, y, max(1, floor(a * 123 + 0.5)), 1, U.VAL) end
  end
  if C.rec_waiting then
    U.vl(2 + floor(sqrt(clamp(pget("rec_thresh", 0.02), 0, 1)) * 123 + 0.5), 52, 54, U.HAND)
  end
end
-- a pass that closed lands (2.9): THE SAY reads its length, and the stage
-- zooms onto the take in 3 frames. Called once a frame (M.update_wave).
function M.TK.watch()
  local T = M.TK
  local writing = pget("rec", 0) == 1 and pget("freeze", 0) == 0
    and not C.rec_waiting and not C.sync_arm
  if T.was_rec and pget("rec", 0) == 0 and C.wave_any then
    local lo, hi = track_window()
    local s = floor((hi - lo) * (C.BUF_SECS or 60) * 10 + 0.5)
    U.say(T.SAY[max(0, min(600, s))], false)
    T.land, T.land_from = C.frame, T.span
  end
  T.was_rec = writing
end

local function body_TAKE(frame)
  local T = M.TK
  local rec = pget("rec", 0) == 1 and pget("freeze", 0) == 0
  local armed = not rec and (C.sync_arm or false)
  local secs = C.BUF_SECS or 60
  if not C.wave_any and not rec then
    take_top_row(frame, rec, armed)
    U.hl(2, 125, T.MID, U.HAIR)
    U.invite(T.EMPTY, T.LOAD)
    U.map(nil, nil, nil, nil)
    if armed then T.count(frame, rec, armed, 0) end
    return
  end
  -- the window of the FOCUSED track (four): TAKE 2 edits track 2's
  local lo, hi = track_window()
  local wph = clamp(C.rec_phase, 0, 1)
  -- THE VIEW: from the buffer's start, as far as the material, the window or
  -- the write head reach, 8 s at least
  local mat = T.mat_hi(wave)
  local span = max(mat, hi, 8 / secs)
  if rec then span = max(span, wph + 0.5 / secs) end
  span = min(span, 1)
  -- the landing: the view zooms from where it was in 3 frames
  if T.land then
    local i = frame - T.land
    if i >= 3 or i < 0 then T.land = nil
    else span = T.land_from + (span - T.land_from) * U.ease(3, i + 1) end
  end
  T.lo, T.span = 0, span
  local X0, X1, MID, HALF = T.X0, T.X1, T.MID, T.HALF
  local w = X1 - X0
  local n = #wave
  local wx = M.take_x(wph)
  -- marked for erase: K1+K3 held past the tap window; the hatch fills the
  -- wave from the left in step with the footer's ring
  local hatch = -1
  if C.k13_frame ~= nil and past_tap(C.k13_frame) and not C.k13_fired then
    hatch = X0 + floor(clamp((frame - C.k13_frame) / C.ERASE_FRAMES, 0, 1) * w + 0.5)
  end
  -- the material, one column for each x: the loudest of its bins
  local per = span * n / w
  local cur
  for x = X0, X1 do
    local f0 = (x - X0) / w * span
    local i0 = floor(f0 * n) + 1
    local a = wave[i0] or 0
    for i = i0 + 1, min(n, floor(i0 + per)) do
      if wave[i] > a then a = wave[i] end
    end
    if a > 0.002 then
      local h = clamp(floor(sqrt(min(a * 2, 1)) * HALF + 0.5), 1, HALF)
      local l = (f0 >= lo and f0 <= hi) and U.VAL or U.LAB
      if rec then
        local d = wx - x
        if d >= 0 and d < 10 then l = U.HAND - floor(d / 2) end   -- fresh
      end
      if x <= hatch then
        if cur then screen.fill(); cur = nil end
        -- the hatch: every other pixel on a diagonal
        for y = MID - h, MID + h do
          if (x + y) % 3 == 0 then U.R(x, y, 1, 1, U.LAB) end
        end
      else
        -- one fill for each run of columns at one level
        if l ~= cur then
          if cur then screen.fill() end
          screen.level(l)
          cur = l
        end
        screen.rect(x, MID - h, 1, 2 * h + 1)
      end
    end
  end
  if cur then screen.fill() end
  -- the rest of the stage: a hair line
  local mx = M.take_x(mat)
  if mx < X1 then U.hl(max(X0, mx + 1), X1, MID, U.HAIR) end
  -- the window: two brackets. The one a knob moves is 2 px thick and the
  -- other one drops to VAL (2.5)
  local fid = C.frame < C.flash_until and C.flash_id
  local s_id, e_id = C.tid("pos_start"), C.tid("pos_end")
  local turning = fid == s_id or fid == e_id or fid == "@win_move"
  local lx, rx = M.take_x(lo), M.take_x(hi)
  if T.land then   -- the brackets come in from the edges
    local k = U.ease(3, frame - T.land + 1)
    lx = floor(X0 + (lx - X0) * k + 0.5)
    rx = floor(X1 + (rx - X1) * k + 0.5)
  end
  for e = 1, 2 do
    local x = e == 1 and lx or rx
    local held = (e == 1 and fid == s_id) or (e == 2 and fid == e_id) or fid == "@win_move"
    local l = (turning and not held) and U.VAL or U.HAND
    U.vl(x, 22, 44, l)
    if held then U.vl(x + (e == 1 and 1 or -1), 22, 44, l) end
    local fx = e == 1 and x + 1 or x - 2
    U.R(fx, 22, 2, 1, l)
    U.R(fx, 44, 2, 1, l)
  end
  -- THE NEEDLE: the focused track's read head
  local focus = cur_track()
  local fmode = focus == 1 and pget("mode", 5) or pget(TK[focus].mode, 1)
  if fmode ~= 1 then
    local hx = M.take_x(clamp(track_phase(), 0, 1))
    if hx >= X0 and hx <= X1 then U.needle(hx) end
  end
  -- THE FLAG: solid where a pass writes now. Hollow where the next pass
  -- writes: at the start for a new take, at the play head for an aligned
  -- overdub, at the write head for a free one (the 67th change's mark)
  if rec and not C.rec_waiting then
    U.flag(clamp(wx, X0, X1), true)
  else
    local at
    if pget("pre_level", 0) < 0.001 then at = 0
    elseif C.aligns and C.aligns() then at = fmode ~= 1 and track_phase() or lo
    else at = wph end
    U.flag(clamp(M.take_x(clamp(at, 0, 1)), X0 + 2, X1 - 2), false)
  end
  take_top_row(frame, rec, armed)
  -- the floor: THE MAP stays while a pass runs (its head is the write head
  -- then), and under it the input as two 1 px lines. The count stands in
  -- the title row (the 113th change)
  if rec or armed then
    T.count(frame, rec, armed, wph)
    U.map(max(mat, wph), lo, hi, wph)
    T.meter()
  else
    local fm = fmode ~= 1 and clamp(track_phase(), 0, 1) or nil
    U.map(mat, lo, hi, fm)
  end
end

-- ============================================================================
-- 2 · VOICE — how the take plays: the window, and each voice's picture
-- ============================================================================

-- EROSION state: how aged the take is. The generation counter counts
-- completed loop passes while eroding; drawn inside VOICE's PLAY texture
-- (PLAY is the only mode the engine erodes in). Declared BEFORE body_VOICE:
-- referenced from there, and a later local would silently read as a global.
local eros_gen, eros_acc, eros_live = 0, 0, false
-- the one rule for "the erosion head is engaged": erode up, in PLAY. The
-- strip repaint (four.lua's take_writing) asks the same question.
function M.eroding()
  return pget("erode", 0) > 0 and pget("mode", 5) == 5
end
function M.erosion_tick()
  -- the engine spawns its erosion head at the window's start each time
  -- erosion engages (erode up in PLAY), so an engagement starts a new pass
  local live = M.eroding()
  if live and not eros_live then eros_acc = 0 end
  eros_live = live
  -- the erosion head runs at exactly one pass per window length, so a
  -- generation is span times sixty seconds of eroding time. paused under
  -- the same conditions the engine pauses its head (rec, freeze, and a
  -- SILENCED deck: the engine runs the head on level > 0.001, so the GEN
  -- counter must not keep counting through a STOP or a full mix throw).
  if live and pget("rec", 0) == 0 and pget("freeze", 0) == 0
      and (C.mix_gains()) > 0.001 then
    local _, _, span = track_window_n(1)   -- the erosion is track 1's
    eros_acc = eros_acc + (1 / FPS) / (span * C.BUF_SECS)
    if eros_acc >= 1 then
      eros_gen = eros_gen + 1
      eros_acc = eros_acc - 1
    end
  end
end
function M.erosion_reset() eros_gen, eros_acc = 0, 0 end


-- THE SIX MACHINES (the 134th change, drawn again in the 135th): VOICE in
-- EFFECT's language. The stage
-- (rows 22 to 44, x 2 to 125) holds one machine for the voice, drawn from the
-- real take, the read head and the knobs; under it the two knobs the
-- encoders turn, by name and in their units, and under those a thin map of
-- the window in the 60 s and the head in it.
--   PLAY   a playhead. The take is a comb of bars, 4 s of it across the
--          stage (the window, when it is shorter), running through a
--          hairline head; what the head just played is a comet behind it,
--          and a line marks the splice where the loop joins. Erosion bites
--          flecks out of the bars that travel with them.
--   GRAIN  a spray. The head's hairline stands in the window and the grains
--          leave it and ease into their place, in eleven lanes: DENSITY how
--          many, SIZE how long, JITTER how far along the window, SPREAD and
--          PAN where in the stereo field (left at the top). A reversed
--          grain drifts back.
--   WARP   a stretch. The windows below are bells that play at an even
--          pace, lit as they near the head, the nearest holding its piece
--          of take; on the rail above, where each one reads, SPEED times
--          their step apart, and one stem from the read that sounds to its
--          bell. Slow, the reads crowd together; fast, they part. WINDOW is
--          the bells' width, RANDOM throws the reads.
--   PV     a spectrum, the frame the head reads, which changes as the head
--          moves through the take: bars on a row of feet, each with a white
--          cap. PITCH slides it along, the unmoved one a ghost under it.
--          HELD keeps the frame, restless.
--   CLOUD  light on a matrix of dots. Each puff is a soft hill of light
--          that swells, drifts and fades, and the dots under it brighten
--          and grow: DENSITY how many, SIZE how big.
--   LIVE   the loop: two straight runs and two round ends. The input is
--          written round it at the flag, a comet where it is fresh; the
--          grains are read POS behind it, at the diamond, and fly into the
--          loop's middle; FEED keeps the loop lit and runs a light along a
--          lane inside it, from the diamond to the flag. LOCKED: the flag
--          is hollow and the loop a take.
--   OFF    the take's outline, flat at RAIL.
-- Every machine draws through EFFECT's table of light (M.FX.LUT): a silent
-- track lays it dim, a voice change crossfades the two machines. Each track
-- keeps its own clock, which runs only while the track is heard, so a
-- stopped track stands still. (Fields of M.VO: this file is at Lua's limit
-- of 200 locals.)
M.VO = { A = {}, Z = {}, ZI = {}, SPL = {}, X0 = 2, X1 = 125, CY = 33, HX = 64,
  -- each track's machine: its clock, the voice it shows, the voice before,
  -- the frame of the change, the last frame drawn, PV's held frame
  FR = { 0, 0, 0, 0 }, CUR = { 0, 0, 0, 0 }, OLD = { 0, 0, 0, 0 },
  AT = { -99, -99, -99, -99 }, SEEN = { -99, -99, -99, -99 },
  HOLD = { -1, -1, -1, -1 }, HLV = { 0, 0, 0, 0 },
  -- this frame's: the track's clock, the head's column in the window, the
  -- head and window (fractions of the buffer), the speed, the sound now
  fr = 0, hx = 64, ph = 0, lo = 0, span = 1, scan = 1, lv = 0, t = 1,
  -- the window's picture: made for this window, of this strip, at this frame
  f_lo = -1, f_hi = -1, f_w = false, f_at = -99,
  -- the values' strings, made when a value moves (M.VO.val)
  VS = {}, MAC = {}, RX = {}, RY = {}, RS = {}, RN = 0,
  -- CLOUD's field of light, WARP's bell (made for the width hl_w) and the
  -- order its windows are drawn in, the far ones first (before and after
  -- the middle of a step)
  F = {}, HL = {}, hl_w = -1,
  WO = { { -3, 3, -2, 2, -1, 1, 0 }, { -3, -2, 3, -1, 2, 0, 1 } },
  -- (LIVE is GRAIN on LIVE since the ninety-seventh change: its tag says so)
  NAME = { "OFF", "GRAIN", "WARP", "PV", "PLAY", "CLOUD", "GRAIN" },
  -- the grain randoms' words (the 108th change), the scale by its option
  SCALE = { false, "OCT", "5TH", "MIN", "MAJ" },
  -- LIVE's state word (the 109th change): WRITING, FB while the feedback is
  -- up, and the division while the delay is on the clock. Built once,
  -- WRITE[fb][sync].
  WRITE = { [false] = {}, [true] = {} } }
do
  local names = { "FREE", "1/16", "1/8", "1/8.", "1/4", "1/4.", "1/2", "1 BAR" }
  for s = 1, #names do
    local div = s > 1 and (" " .. names[s]) or ""
    M.VO.WRITE[false][s] = "WRITING" .. div
    M.VO.WRITE[true][s] = "WRITING FB" .. div
  end
  -- LIVE's loop, its points once: two straight runs (a point every second
  -- column, rows 26 and 40) and two round ends of radius 7. It starts in
  -- the middle of the right end and goes down and round. RS is the side a
  -- run's point stands out on (-1 up, 1 down, 0 on the ends).
  local n = 0
  local function p(x, y, s) M.VO.RX[n], M.VO.RY[n], M.VO.RS[n] = x, y, s; n = n + 1 end
  local ex, ey = { 0, 0, -1, -3, -5 }, { 0, 2, 4, 6, 7 }   -- a quarter of an end
  for i = 1, 5 do p(113 + ex[i], 33 + ey[i], 0) end
  for x = 106, 22, -2 do p(x, 40, 1) end
  for i = 5, 1, -1 do p(15 - ex[i], 33 + ey[i], 0) end
  for i = 2, 5 do p(15 - ex[i], 33 - ey[i], 0) end
  for x = 22, 106, 2 do p(x, 26, -1) end
  for i = 5, 2, -1 do p(113 + ex[i], 33 - ey[i], 0) end
  M.VO.RN = n
end
function M.VO.writing()
  local s = clamp(floor(pget(C.tid and C.tid("live_sync") or "live_sync", 1) + 0.5), 1, 8)
  return M.VO.WRITE[pget(C.tid and C.tid("clouds_fb") or "clouds_fb", 0) > 0.001][s]
end
for x = 0, 127 do M.VO.A[x], M.VO.Z[x], M.VO.ZI[x], M.VO.SPL[x] = 0, 0, 0, false end
for i = 1, 125 do M.VO.F[i] = 0 end
M.VO.GEN = {}
for g = 0, 99 do M.VO.GEN[g] = "GEN " .. g end
-- a bin's loudness as a height, 0 to 9, by thousandths (the strips' law:
-- sqrt so quiet material still reads), made once: AH[floor(a * 1000)]
M.VO.AH = {}
for i = 0, 500 do
  local a = i / 1000
  M.VO.AH[i] = a > 0.002 and max(1, min(9, floor(sqrt(min(a * 2, 1)) * 9 + 0.5))) or 0
end
-- the window's loudness for each column of the stage, into M.VO.A (0 to 9).
-- The window's picture is made again when the window moves or the strip
-- changes, and every fourth frame while it stands (a take that records or
-- loads paints its strip in place): it cost 40 us a frame
function M.VO.fill(lo, hi)
  local V = M.VO
  if V.f_lo == lo and V.f_hi == hi and V.f_w == wave and C.frame - V.f_at < 4
      and C.frame >= V.f_at then return end
  V.f_lo, V.f_hi, V.f_w, V.f_at = lo, hi, wave, C.frame
  local A, AH, n = V.A, V.AH, #wave
  local span = max(hi - lo, 0.0001)
  local per = span * n / 123
  for x = 2, 125 do
    local i0 = floor((lo + (x - 2) / 123 * span) * n) + 1
    local a = wave[i0] or 0
    for i = i0 + 1, min(n, floor(i0 + per)) do
      local b = wave[i]
      if b > a then a = b end
    end
    local q = floor(a * 1000)
    A[x] = AH[q > 500 and 500 or q]
  end
end
-- the take round the head, `view` of the buffer across the stage with the
-- head at HX, wrapped in the window: Z its loudness (0 to 9), ZI the bin
-- each column reads (so a mark keyed on it travels with the take), SPL
-- the columns where the loop joins
function M.VO.zoom(view)
  local V = M.VO
  local Z, ZI, S, AH = V.Z, V.ZI, V.SPL, V.AH
  local n = #wave
  local dz = view / 124
  local per = dz * n
  local lo, span = V.lo, V.span
  local q = (V.ph - lo + (2 - V.HX) * dz) % span
  local prev = -1
  for x = 2, 125 do
    local i0 = floor((lo + q) * n) + 1
    local a = wave[i0] or 0
    for i = i0 + 1, min(n, floor(i0 + per)) do
      local b = wave[i]
      if b > a then a = b end
    end
    local h = floor(a * 1000)
    Z[x] = AH[h > 500 and 500 or h]
    ZI[x] = i0
    S[x] = q < prev
    prev = q
    q = q + dz
    if q >= span then q = q - span end
  end
end
-- 4 s of take across the stage, or the window when it is shorter
function M.VO.view() return min(4 / (C.BUF_SECS or 60), M.VO.span) end
-- the take in the window as its outline: the top and the bottom edge, 1 px,
-- joined from column to column (OFF)
function M.VO.outline(l)
  local A = M.VO.A
  local prev = A[2]
  screen.level(l)
  for x = 2, 125 do
    local a = A[x]
    local lo, hi = min(a, prev), max(a, prev)
    screen.rect(x, 33 - hi, 1, hi - lo + 1)
    screen.rect(x, 33 + lo, 1, hi - lo + 1)
    prev = a
  end
  screen.fill()
end

-- OFF: the take's outline, flat at RAIL (dimmer while it fades)
M.VO.MAC[1] = function(T) M.VO.outline(min(U.RAIL, T[15])) end

-- PLAY: the playhead. The take is a comb (a bar every second column), so
-- the bars stand still and the sound flows through them; the head is a
-- hairline with two caps, and what it just played is a comet behind it.
M.VO.MAC[5] = function(T)
  local V = M.VO
  local Z, ZI, S, HX = V.Z, V.ZI, V.SPL, V.HX
  V.zoom(V.view())
  -- the take that waits, and the marks that travel with it on both edges
  screen.level(T[4])
  for x = 2, 124, 2 do
    local h = (Z[x - 1] + 2 * Z[x] + Z[x + 1]) * 2 // 9
    screen.rect(x, 33 - h, 1, 2 * h + 1)
  end
  screen.fill()
  screen.level(T[3])
  for x = 4, 124, 2 do
    if ZI[x] // 8 ~= ZI[x - 2] // 8 and (x < HX - 3 or x > HX + 3) then
      screen.rect(x, 22, 1, 1)
      screen.rect(x, 44, 1, 1)
    end
  end
  screen.fill()
  -- the splice: where the loop joins, a line across the take
  screen.level(T[9])
  for x = 2, 125 do
    if S[x] then screen.rect(x, 24, 1, 19) end
  end
  screen.fill()
  -- what the head just played: a comet, as long as the speed, falling
  -- fast at first and then slowly
  local dir = V.scan < 0 and -2 or 2
  local n = floor(8 + min(abs(V.scan), 2) * 8)
  for d = 1, n do
    local x = HX - d * dir
    if x >= 2 and x <= 124 then
      local h = (Z[x - 1] + 2 * Z[x] + Z[x + 1]) * 2 // 9
      local f = 1 - d / (n + 1)
      U.R(x, 33 - h, 1, 2 * h + 1, T[4 + floor(11 * f * f + 0.5)])
    end
  end
  -- EROSION (track 1): flecks bitten out of the take, keyed on the take, so
  -- they travel with it. A new generation bites anew.
  local e = V.t > 1 and 0 or clamp(pget("erode", 0), 0, 1)
  if e > 0 then
    screen.level(0)
    local lb, y, h = -1, 0, 0     -- (a bin spans two columns: hashed once)
    for x = 2, 125 do
      local b = ZI[x]
      if b ~= lb then
        lb, h = b, 0
        if hash(b, 7, eros_gen) < e * 0.7 then
          y, h = 33 - floor(hash(b, 3, 1) * 7), 1 + floor(hash(b, 5, 1) * 4)
        end
      end
      if h > 0 then screen.rect(x, y, 1, h) end
    end
    screen.fill()
  end
  -- the head: a hairline, a cap at each end
  screen.level(T[15])
  screen.rect(HX, 21, 1, 24)
  screen.rect(HX - 2, 21, 5, 1)
  screen.rect(HX - 1, 22, 3, 1)
  screen.rect(HX - 1, 43, 3, 1)
  screen.rect(HX - 2, 44, 5, 1)
  screen.fill()
end

-- GRAIN: the spray. The x axis is the window, so the head's hairline stands
-- where the take is read and position JITTER throws the grains over the
-- window; the y axis is the stereo field, left at the top, in eleven lanes
-- two rows apart, so no two grains touch. A grain leaves the head, eases
-- into its place in the first third of its life and swells and fades over
-- it, its ends a step dimmer. GRAIN's grains are stereo pairs: half lean
-- left, half right, 1 - SPREAD from the middle (the engine's law). The
-- randoms come from `hash` on the track's clock, never from math.random.
M.VO.MAC[2] = function(T)
  local V = M.VO
  local A = V.A
  -- the take in the window, a quiet comb the grains come from
  screen.level(T[3])
  for x = 2, 124, 2 do
    local a = A[x] // 3
    screen.rect(x, 33 - a, 1, 2 * a + 1)
  end
  screen.fill()
  local sn = value_norm("size", tp("size", 0.1))
  local dn = value_norm("density", tp("density", 20))
  local spread = clamp(tp("spread", 0.5), 0, 1)
  local pan = clamp(tp("pan", 0), -1, 1)
  local pj = clamp(tp("pos_jitter", 0), 0, 1)
  local gj = clamp(tp("grain_jitter", 0), 0, 1)
  local rev = clamp(tp("grain_rev", 0), 0, 1)
  local ga = clamp(tp("grain_amp", 0), 0, 1)
  local n = 3 + floor(dn * 29 + 0.5)
  local life = 6 + floor(sn * 14 + 0.5)
  local reach = 5 + pj * 121
  local held = pget("freeze", 0) == 1 or tp("pv_freeze", 0) == 1
  local drift = held and 0 or V.scan * 0.5
  local cx, fr = V.hx, V.fr
  -- the head: a hairline through the field
  U.R(cx, 22, 1, 23, T[15])
  for k = 1, n do
    local t = fr + floor(k * life / n)       -- the births are staggered
    local e = floor(t / life)                -- this grain's generation
    local age = t - e * life
    local p = min(1, (age + 1) * 3 / life)
    local o = p * (2 - p)                    -- how far it has flown, eased
    local dr = hash(k, e, 4) < rev and -drift or drift
    local x = 2 + (cx - 2 + ((hash(k, e, 1) * 2 - 1) * reach) * o + age * dr) % 124
    local side = (k % 2 == 0 and 1 or -1) * (1 - spread)
    local y = 33 + 2 * floor(clamp(pan + side + (hash(k, e, 2) * 2 - 1) * spread, -1, 1) * 5 * o + 0.5)
    local sw = sin(PI * (age + 0.5) / life) * (1 - ga * hash(k, e, 5))
    local len = max(1, floor((1 + sn * 10) * (1 + gj * (hash(k, e, 3) * 2 - 1)) + 0.5))
    local l = 3 + floor(sw * 11 + 0.5)
    local x0 = clamp(floor(x - len / 2), 2, 126 - len)
    if len >= 4 then
      U.R(x0, y, len, 1, T[(l + 1) // 2])
      U.R(x0 + 1, y, len - 2, 1, T[l])
    else
      U.R(x0, y, len, 1, T[l])
    end
  end
end

-- WARP: the stretch. Below, the windows as they play: bells an even step
-- apart (the window over WARP OVERLAPS), each one sliding left, lit as it
-- nears the head and dim as it leaves, the nearest holding the piece of
-- take it reads. Above, on a rail, where each window reads: SPEED times
-- the play step apart, so slow reads crowd over the head and fast ones
-- part, and at SPEED 0 every read stands in one place. One stem joins the
-- read that sounds to its window. WINDOW is the bells' width, RANDOM throws
-- the reads. The windows pass at a pace the eye can follow; the take
-- inside runs at its own.
M.VO.MAC[3] = function(T)
  local V = M.VO
  local Z, HX, HL = V.Z, V.HX, V.HL
  local ww = clamp(tp("warp_window", 0.25), 0.05, 0.5)
  local w = 7 + floor(value_norm("warp_window", ww) * 12 + 0.5)   -- half a bell
  if V.hl_w ~= w then
    V.hl_w = w
    for c = 0, 19 do
      HL[c] = c <= w and floor(5 * (1 + cos(c / (w + 1) * PI)) + 0.5) or 0
    end
  end
  local ov = clamp(floor(tp("warp_overlaps", 4) + 0.5), 1, 8)
  local hop = max(3, 2 * w / ov)
  local rnd = clamp(tp("warp_rand", 0), 0, 1)
  local sc = V.scan
  -- the take at the bells' scale: a bell is a window of take
  V.zoom(min(ww * 124 / (2 * w) / (C.BUF_SECS or 60), V.span))
  -- the rail of the reads
  U.hl(2, 125, 27, T[2])
  local kk = V.fr / 9               -- (a window passes every 9 frames)
  local base = floor(kk)
  local f = kk - base
  local WO = V.WO[f > 0.5 and 2 or 1]   -- the far ones first
  for j = 1, 7 do
    local k = WO[j]
    local d = abs(k - f)
    local xo = floor(HX + (k - f) * hop + 0.5)
    local xi = floor(HX + (k - f) * hop * sc + (hash(base + k, 9, 1) - 0.5) * rnd * 2 * w + 0.5)
    local near = d <= 0.5
    -- the read on the rail: the one that sounds stands a row taller
    if xi >= 2 and xi <= 125 then
      U.R(xi, near and 22 or 23, 1, near and 5 or 4, T[max(3, min(15, floor(17.5 - d * 10)))])
    end
    if d < 2.5 then
      -- the bell: its body, the far ones dimmer
      local c0, c1 = max(-w, 2 - xo), min(w, 125 - xo)
      screen.level(T[max(2, floor(4.9 - d * 1.2))])
      for c = c0, c1 do
        local h = HL[c < 0 and -c or c]
        if h > 1 then screen.rect(xo + c, 45 - h, 1, h - 1) end
      end
      screen.fill()
      if near then
        -- the piece of take it reads, and the stem from its read
        screen.level(T[floor(13.5 - d * 6)])
        for c = c0 + (xo + c0) % 2, c1, 2 do     -- (the take is a comb)
          local zx = xi + c
          if zx >= 2 and zx <= 125 then
            local h = min(HL[c < 0 and -c or c] - 2, Z[zx])
            if h > 0 then screen.rect(xo + c, 44 - h, 1, h) end
          end
        end
        for r = 0, 5 do
          screen.rect(floor(xi + (xo - xi) * r / 5 + 0.5), 28 + r, 1, 1)
        end
        screen.fill()
      end
      -- its crest
      screen.level(T[max(3, min(15, floor(17.5 - d * 10)))])
      for c = c0, c1 do
        local h = HL[c < 0 and -c or c]
        if h > 0 then screen.rect(xo + c, 44 - h, 1, 1) end
      end
      screen.fill()
    end
  end
end

-- PV: the spectrum the head reads. 31 bars on a row of feet, the low end on
-- the left, two octaves a quarter of the stage. A frame of it every 0.3 s
-- of take, each melting into the next as the head moves; HELD keeps the
-- frame and its level, restless. A bar is lighter the taller it stands and
-- wears a white cap. PITCH slides the bars along (8 bars an octave), the
-- unmoved spectrum a ghost of tops under them.
function M.VO.bar(b, s0, t)
  if b < 0 or b > 30 then return 0 end
  local tex = (1 - t) * hash(b, s0, 4) + t * hash(b, s0 + 1, 4)
  local env = (1 - b / 40) * (0.6 + 0.4 * sin(b * 0.8 + s0 * 0.37))
  return env * (0.45 + 0.55 * tex)
end
M.VO.MAC[4] = function(T)
  local V = M.VO
  local secs = C.BUF_SECS or 60
  local t = V.t
  local held = tp("pv_freeze", 0) == 1
  local seg = (V.ph - V.lo) % V.span * secs / 0.3
  local lv = V.lv
  if held then
    if V.HOLD[t] < 0 then V.HOLD[t], V.HLV[t] = seg, lv end
    seg, lv = V.HOLD[t], V.HLV[t]
  else V.HOLD[t] = -1 end
  local s0 = floor(seg)
  local ft = seg - s0
  local pitch = tp("pitch", 1)
  local sh = 8 * log(max(pitch, 0.01)) / log(2)
  local g = min(1, lv * 1.5) * 24
  -- the feet: every bar's place
  screen.level(T[3])
  for b = 0, 30 do screen.rect(3 + 4 * b, 43, 2, 1) end
  -- the ghost: where the bars would stand at pitch 1
  if abs(sh) >= 0.5 then
    for b = 0, 30 do
      local h = floor(g * V.bar(b, s0, ft) + 0.5)
      if h > 1 then screen.rect(3 + 4 * b, 44 - h, 2, 1) end
    end
  end
  screen.fill()
  local bi = floor(sh)
  local bf = sh - bi
  for b = 0, 30 do
    local v = (1 - bf) * V.bar(b - bi, s0, ft) + bf * V.bar(b - bi - 1, s0, ft)
    local wob = held and floor(hash(b, V.fr // 3, 3) * 2 + 0.5) or 0
    local h = floor(g * v + 0.5)
    if h > 0 then h = min(21, h + wob) end
    if h > 1 then
      U.R(3 + 4 * b, 45 - h, 2, h - 1, T[4 + h // 3])
      U.R(3 + 4 * b, 44 - h, 2, 1, T[min(15, 8 + h)])
    elseif h > 0 then
      U.R(3 + 4 * b, 43, 2, 1, T[8])
    end
  end
end

-- CLOUD: a field of light on a matrix of dots, 25 by 5, five pixels apart.
-- Each puff is a soft hill of light that swells and fades in its own place
-- and drifts slowly the way SPEED reads; the dots under it brighten and
-- grow (a point, a cross, a square) and where puffs meet their light adds
-- up. DENSITY how many (3 to 10), SIZE how big and how long they live (40
-- to 100 frames, so a life is a whole loop of the picture). JITTER spreads
-- them along, SPREAD and PAN place them in the stereo field, left at the
-- top. (Clouds blurs where it reads: the map says where the head is.)
M.VO.MAC[6] = function(T)
  local V = M.VO
  local F = V.F
  local sn = value_norm("size", tp("size", 0.1))
  local dn = value_norm("density", tp("density", 20))
  local spread = clamp(tp("spread", 0.5), 0, 1)
  local pan = clamp(tp("pan", 0), -1, 1)
  local pj = clamp(tp("pos_jitter", 0), 0, 1)
  local n = 3 + floor(dn * 7 + 0.5)
  local life = 40 + floor(sn * 60 + 0.5)
  local reach = 16 + pj * 100
  local rx, ry = 2 + sn * 3, 1.3 + sn * 1.2
  local held = pget("freeze", 0) == 1 or tp("pv_freeze", 0) == 1
  local drift = held and 0 or V.scan * 0.15
  local fr = V.fr
  for i = 1, 125 do F[i] = 0 end
  for k = 1, n do
    local age = (fr + floor(k * life / n)) % life
    local sw = sin(PI * (age + 0.5) / life)
    local r = (0.6 + 0.4 * hash(k, 0, 3)) * (0.5 + 0.5 * sw)
    local gx = ((62 + (hash(k, 0, 1) * 2 - 1) * reach + age * drift) % 124 - 2) / 5
    local gy = 2 + clamp(pan + (hash(k, 0, 2) * 2 - 1) * spread, -1, 1) * 2
    local ax, ay = rx * r, ry * r
    local c0, c1 = max(0, -floor(ax - gx)), min(24, floor(gx + ax))
    for row = 0, 4 do
      local dy = (row - gy) / ay
      local wy = (1 - dy * dy) * sw
      if wy > 0 then
        local o = row * 25 + 1
        for c = c0, c1 do
          local dx = (c - gx) / ax
          local wx = 1 - dx * dx
          if wx > 0 then F[o + c] = F[o + c] + wx * wy end
        end
      end
    end
  end
  -- the matrix at rest
  screen.level(T[2])
  for i = 1, 125 do
    if F[i] < 0.08 then screen.rect(4 + 5 * ((i - 1) % 25), 23 + 5 * ((i - 1) // 25), 1, 1) end
  end
  screen.fill()
  -- the light on it
  for i = 1, 125 do
    local v = F[i]
    if v >= 0.08 then
      local x, y = 4 + 5 * ((i - 1) % 25), 23 + 5 * ((i - 1) // 25)
      if v < 0.5 then
        U.R(x, y, 1, 1, T[3 + floor(v * 14)])
      elseif v < 1.15 then
        screen.level(T[min(13, 4 + floor(v * 8))])
        screen.rect(x - 1, y, 3, 1)
        screen.rect(x, y - 1, 1, 3)
        screen.fill()
      else
        U.R(x - 1, y - 1, 3, 3, T[min(15, floor(v * 11))])
      end
    end
  end
end

-- LIVE: the loop. The window is a loop of tape, a track with two straight
-- runs and two round ends, its start on the right. The flag writes the
-- input round it: the loop is bright where it is fresh and dims as it
-- ages, and on the straight runs it stands as tall, outward, as the take
-- is loud. The grains are read POS behind the flag, at the diamond, and
-- fly into the loop's middle. FEED keeps the loop lit as it ages (the
-- sound comes round again) and is a lane of dots inside the loop from the
-- diamond to the flag, a light running along it. LOCKED: the flag is
-- hollow and still, and the loop is a take, all at one level.
M.VO.MAC[7] = function(T)
  local V = M.VO
  local RX, RY, RS, RN, A = V.RX, V.RY, V.RS, V.RN, V.A
  local secs = C.BUF_SECS or 60
  local locked = tp("pv_freeze", 0) == 1
  local fb = clamp(tp("clouds_fb", 0), 0, 1)
  local pos = clamp(tp("clouds_pos", 0.5), 0, 1)
  local dist = min(pos * pos * 4 / secs / V.span, 0.97)
  local ur = clamp((V.ph - V.lo) / V.span, 0, 1)
  local uw = (ur + dist) % 1
  local ir, iw = floor(ur * RN + 0.5) % RN, floor(uw * RN + 0.5) % RN
  -- the loop
  local keep = 0.75 * fb
  for i = 0, RN - 1 do
    local s = RS[i]
    local l = locked and T[6] or T[M.VO.age(1 - (uw - i / RN) % 1, keep)]
    if s == 0 then U.R(RX[i], RY[i], 1, 1, l)
    else
      local a = A[2 + i * 123 // RN] // 3
      U.R(RX[i], s < 0 and RY[i] - a or RY[i], 1, 1 + a, l)
    end
  end
  local xr, yr, xw, yw = RX[ir], RY[ir], RX[iw], RY[iw]
  -- FEED: a lane inside the loop, from the read on to the flag
  if fb > 0.001 then
    local l0, l1 = T[M.FX.tw(1, 6, fb)], T[M.FX.tw(4, 15, fb)]
    for j = 1, (iw - ir) % RN - 1 do
      local i = (ir + j) % RN
      local x, y = RX[i], RY[i]
      U.R(x > 106 and x - 3 or (x < 22 and x + 3 or x),
        y > 34 and y - 3 or (y < 32 and y + 3 or y), 1, 1, (j - V.fr) % 4 == 0 and l1 or l0)
    end
  end
  -- the grains: they leave the loop at the read and ease into its middle
  local sn = value_norm("size", tp("size", 0.1))
  local dn = value_norm("density", tp("density", 20))
  local n = 3 + floor(dn * 17 + 0.5)
  local life = 6 + floor(sn * 14 + 0.5)
  local len = max(1, floor(1 + sn * 5 + 0.5))
  for k = 1, n do
    local t = V.fr + floor(k * life / n)
    local e = floor(t / life)
    local age = t - e * life
    local p = (age + 1) / life
    local o = p * (2 - p)
    local tx = clamp(xr + (hash(k, e, 1) * 2 - 1) * 22, 24, 104)
    local x = floor(xr + (tx - xr) * o + 0.5)
    local y = floor(yr + (33 + 2 * floor(hash(k, e, 3) * 3 - 1 + 0.5) - yr) * o + 0.5)
    local l = 3 + floor(sin(PI * (age + 0.5) / life) * 11 + 0.5)
    if len >= 4 then
      U.R(x - len // 2, y, len, 1, T[(l + 1) // 2])
      U.R(x - len // 2 + 1, y, len - 2, 1, T[l])
    else
      U.R(x - len // 2, y, len, 1, T[l])
    end
  end
  -- the read: a diamond on the loop
  U.R(xr - 2, yr - 2, 5, 5, 0)
  screen.level(T[15])
  screen.rect(xr - 1, yr - 1, 3, 3)
  screen.rect(xr - 2, yr, 5, 1)
  screen.rect(xr, yr - 2, 1, 5)
  screen.fill()
  -- the flag on the loop: solid while it writes, hollow on a locked loop
  if locked then
    U.R(xw - 3, yw - 3, 7, 7, 0)
    U.frame(xw - 2, yw - 2, 5, 5, T[10])
  else
    U.R(xw - 2, yw - 4, 5, 9, 0)
    U.R(xw - 1, yw - 3, 3, 7, T[15])
  end
end

-- LIVE's light for a piece of the loop by its freshness f (1 at the flag):
-- a comet behind the flag, and FEED keeps the rest lit
function M.VO.age(f, keep)
  f = f * f
  return 3 + floor(9 * (keep + (1 - keep) * f * f) + 0.5)
end

-- one machine at a gain of g sixteenths (EFFECT's table of light)
function M.VO.draw(mode, g)
  if g <= 0 then return end
  M.VO.MAC[mode](M.FX.LUT[g])
end

-- THE VALUES: the two knobs the encoders turn now (K1 held: the K1 pair),
-- each by its name and in its unit, under the stage: E2 on the left, E3
-- ending at the right. A value whose knob turns is a chip, so VOICE has no
-- value pop (EFFECT's law). A value's string is made when it moves.
function M.VO.fmt(id, v)
  local key = T2_BASE[id] or id
  if key == "warp_window" or key == "size" then
    return v >= 1 and string.format("%.1fS", v) or string.format("%dMS", floor(v * 1000 + 0.5))
  elseif key == "density" then return floor(v + 0.5) .. "HZ"
  elseif key == "grain_pitch_spread" then return string.format("%.1fST", v)
  elseif key == "clouds_pos" then
    local s = v * v * 4             -- (the ring's law: how far behind the flag)
    return s >= 1 and string.format("%.2fS", s) or string.format("%dMS", floor(s * 1000 + 0.5))
  end
  return fmt_value(id)
end
-- VS[id] = { value, its string, the string's width, the name, its width }
function M.VO.val(id)
  local v = pget(id, 0)
  local c = M.VO.VS[id]
  if c and c[1] == v then return c end
  if not c then
    local name = label_for(id, true)
    c = { 0, "", 0, name, text_w(name, 1) }
    M.VO.VS[id] = c
  end
  c[1], c[2] = v, M.VO.fmt(id, v)
  c[3] = text_w(c[2], 1)
  return c
end
function M.VO.values(lit)
  for n = 2, 3 do
    local id = C.enc_param and C.enc_param(n)
    if id and params.lookup[id] then
      local c = M.VO.val(id)
      local str = c[2]
      local bx = n == 2 and 2 or (123 - c[3] - 4 - c[5])
      ptext(c[4], bx, 47, 1, lit and U.LAB or U.RAIL)
      bx = bx + c[5] + 4
      if is_turning(id) then U.chip(str, bx - 3, 45, U.HAND)
      else ptext(str, bx, 47, 1, lit and U.VAL or U.LAB) end
    end
  end
end
-- THE THIN MAP: the 60 s as a HAIR line at y 55, the recorded part at LAB,
-- the window on it at VAL between two ticks, and the head a HAND tick
function M.VO.mx(v) return 2 + floor(clamp(v, 0, 1) * 123 + 0.5) end
function M.VO.map(mat, lo, hi, head, dim)
  local mx = M.VO.mx
  U.hl(2, 125, 55, U.HAIR)
  if mat and mat > 0 then U.R(2, 55, max(1, mx(mat) - 2), 1, U.LAB) end
  if lo then
    local a, b = mx(lo), mx(hi)
    U.R(a, 55, max(1, b - a + 1), 1, dim and U.LAB or U.VAL)
    U.vl(a, 54, 56, U.LAB)
    U.vl(b, 54, 56, U.LAB)
  end
  if head then U.vl(mx(head), 53, 56, U.HAND) end
end

local function body_VOICE(frame)
  local V = M.VO
  local mode = clamp(floor(tp("mode", 5) + 0.5), 1, 7)
  local held_pv = tp("pv_freeze", 0) == 1
  local t = cur_track()
  local lo, hi = track_window()
  -- silent = nothing recorded, OR the engine deck is choked (STOP, or MASTER
  -- thrown fully to tape): the engine halts the read head then, so the
  -- machine lies dim and still, as everywhere else (an open LIVE ring writes
  -- its own material: it is never empty)
  local ring_open = mode == 7 and not held_pv
  local empty = not C.wave_any and not ring_open
  local silent = empty or (C.mix_gains()) <= 0.001
    or (on_t2() and pget(TK[t].level, 1) <= 0.001)
  local heard = mode ~= 1 and not silent
  -- the title row: the voice as a chip (a dim tag where nothing sounds),
  -- quiet words, one state word
  U.title()
  U.t_chip(V.NAME[mode], heard)
  if mode == 7 then U.t_tag("LIVE", silent and U.LAB or U.HAND) end
  -- the grain randoms that are up, as quiet words (the 108th change), each
  -- only where it clears the state word (LIVE's WRITING leaves room for two)
  if mode == 2 or mode == 7 then
    local room = 123 - text_w(mode == 7 and (held_pv and "LOCKED" or V.writing())
      or (held_pv and "HELD" or ""), 1)
    local sw = V.SCALE[clamp(floor(tp("grain_scale", 1) + 0.5), 1, 5)]
    if tp("grain_rev", 0) > 0.001 and U.tx + V.W_REV <= room then U.t_word("REV") end
    if sw and U.tx + text_w(sw, 1) <= room then U.t_word(sw) end
    if tp("grain_amp", 0) > 0.001 and U.tx + V.W_AMP <= room then U.t_word("AMP") end
  end
  if mode == 5 and not on_t2() and pget("erode", 0) > 0 then U.t_word("ERODE") end
  if mode == 7 then
    U.t_state(held_pv and "LOCKED" or V.writing(), held_pv and U.HAND or U.VAL)
  elseif held_pv and (mode == 4 or mode == 2 or mode == 6) then
    U.t_state("HELD", U.HAND)
  elseif mode == 5 and not on_t2() and pget("erode", 0) > 0 then
    U.t_state(M.VO.GEN[min(eros_gen, 99)], U.VAL)
  end
  if empty then
    -- the one invitation, and K2 records here (the 114th change)
    U.hl(2, 125, 33, U.HAIR)
    U.invite(M.TK.EMPTY)
    V.map(nil, nil, nil, nil)
    return
  end
  -- this frame's state, for the machines. The track's clock runs only
  -- while the track is heard (two frames at most at a time: a page you come
  -- back to does not jump).
  local seen = frame - V.SEEN[t]
  V.SEEN[t] = frame
  if heard and seen > 0 and not U.still then V.FR[t] = V.FR[t] + min(seen, 2) end
  V.t, V.fr, V.lo, V.span = t, V.FR[t], lo, max(hi - lo, 0.0001)
  V.ph = clamp(track_phase(), 0, 1)
  V.scan = tp("scan", 1)
  V.hx = 2 + floor(clamp((V.ph - lo) / V.span, 0, 1) * 123 + 0.5)
  -- the sound at the head now, 0 to 1 (EFFECT's law)
  local nb = #wave
  V.lv = (heard and nb > 0) and sqrt(min((wave[floor(V.ph * nb) + 1] or 0) * 2, 1)) or 0
  V.fill(lo, hi)
  -- THE FADE (the 121st change): a voice that starts rises out of its dim
  -- machine over four frames, one that stops (STOP, a mute, OFF) sinks back
  -- into it. A voice change crossfades the two machines, the dimmer first
  -- (EFFECT's type change); a page you come back to, and a track the focus
  -- lands on, show their voice at once.
  local g = U.tween(3, 16, U.fade(U.SLOT.VOICE + t, heard))
  if mode ~= V.CUR[t] then
    V.OLD[t], V.CUR[t] = V.CUR[t], mode
    V.AT[t] = (U.still or seen > 8 or seen < 0 or V.OLD[t] == 0) and -99 or frame
  end
  local k, old = frame - V.AT[t] + 1, V.OLD[t]
  if U.still or k > 3 or k < 1 or old == 0 then
    V.draw(mode, g)
  elseif k <= 2 then
    V.draw(mode, U.tween(0, g, k))
    V.draw(old, U.tween(0, g, 4 - k))
  else
    V.draw(old, U.tween(0, g, 4 - k))
    V.draw(mode, U.tween(0, g, k))
  end
  V.values(heard)
  V.map(M.TK.mat_hi(wave), lo, hi, heard and V.ph or nil, not heard)
end

-- THE PICKER's words for each voice (by engine mode): what the voice is, in
-- two lines of 11 letters at most. The knobs it brings are its VOICE face.
M.PICK_DESC = {
  { "SILENT", "FREES CPU" }, { "A CLOUD OF", "SMALL BITS" }, { "ANY SPEED", "SAME PITCH" },
  { "SPECTRAL", "STRETCH" }, { "CLEAN LOOP", "EXACT PITCH" }, { "CLOUDS", "SOFT GRAINS" },
  { "GRAINS OF", "THE INPUT" },
}
-- FILTER's and EFFECT's words (the ninety-eighth change), by the type's value
M.PICK_FILT = { { "LOW PASS", "CUTS THE HIGH" }, { "HIGH PASS", "CUTS THE LOW" },
  { "BAND PASS", "KEEPS A BAND" } }
M.PICK_FX = { { "THE SOUND", "AS IT IS" }, { "DOUBLED", "AND WIDE" }, { "A SWEEPING", "COMB" },
  { "TAPE THAT", "WOBBLES" }, { "A STRING", "THAT RINGS" }, { "BELL TONES", "OF A RING" },
  { "A DELAY OF", "ITS OWN" }, { "THE SOUND", "A STEP AWAY" }, { "A SPIRAL", "OUT OF TUNE" },
  { "A VOICE", "THAT SPEAKS" } }
function M.draw_pick()
  local p = C.pick
  local P = C.PICK[p.kind]
  local v = P.vals[p.sel]
  if p.kind == "FILTER" then
    local d = M.PICK_FILT[v]
    U.picker(P.words, p.sel, d[1], d[2], label_for("cutoff", true), label_for("resonance", true))
    return
  elseif p.kind == "EFFECT" then
    local d = M.PICK_FX[v]
    U.picker(P.words, p.sel, d[1], d[2], v > 1 and label_for("effect_amt", true) or nil,
      v > 1 and (M.FX.RATE_W[v] or label_for("effect_rate", true)) or nil,
      "SLOT", P.slots, p.slot)
    return
  end
  if p.kind == "SEND" then return M.SP.pick(p) end
  if P.draw then return P.draw(p, v) end
  if v == 2 and p.src == 2 then v = 7 end      -- GRAIN on LIVE
  local rows = C.pick_rows and C.pick_rows()
  if rows then
    -- GRAIN brings its rows: they take the place of its words
    U.picker(P.words, p.sel)
    M.pick_rows(rows, p, P)
    return
  end
  local d = M.PICK_DESC[v]
  local face = v ~= 1 and C.VOICE_FACE and C.VOICE_FACE[v]
  U.picker(P.words, p.sel, d[1], d[2],
    face and label_for(face[1], true), face and label_for(face[2], true))
end
-- THE PICKER'S ROWS (the 114th change): at the right of the rail, one row
-- every 8 px from y 13. The row in the hand stands on a HAIR band at HAND;
-- the others' words are at LAB and their values at VAL. K2 steps the hand
-- down the rows, E2 turns its value.
function M.pick_rows(rows, p, P)
  for i = 1, #rows do
    local row = rows[i]
    local y = 13 + (i - 1) * 8
    local cur = i == p.row
    if cur then U.R(68, y - 2, 60, 9, U.HAIR) end
    ptext(row.word, 70, y, 1, cur and U.HAND or U.LAB)
    local s
    if row.src then
      s = P.src[p.src]
    else
      local id = C.pick_row_id(row)
      local v = pget(id, 0)
      if row.names then s = C[row.names][clamp(floor(v + 0.5), 1, #C[row.names])]
      elseif row.pcti then s = U.PCT[clamp(floor(v + 0.5), 0, 100)] elseif row.pct then s = U.pct(v)
      elseif row.ms then s = v < 2 and U.ms(v) or U.secs(v)
      elseif row.track then s = M.MO.TRK[clamp(floor(v + 0.5), 1, 4)]
      else s = U.NUM[clamp(floor(v + 0.5), 0, 999)] end
    end
    ptext_r(s, 126, y, 1, cur and U.HAND or U.VAL)
  end
end

-- ============================================================================
-- TRACKS (four): the console, on THE ROW LAW (doc/dev/ui-design.md, 2.6 and
-- 3.3). A row for each track: the cell (white for the focus), the voice, the
-- window on its take with the head, the mark of a modulator, the pan and the
-- level bar (travel, meter, knob, 0 dB). With K1 held the same rows show the
-- sends: six cells, 1 2 3 4, a hairline, D R, the column heads on the floor.
-- A row is where a sound comes FROM, a column where it goes TO. A word is
-- bright while its track sounds; everything dims while STOP or the MASTER
-- throw silences the engine. (Fields of M and M.TR: this file is at Lua's
-- limit of 200 locals.)
-- ============================================================================
M.TR = { k = { 0, 0, 0, 0 },
  MODE = { "OFF", "GRAIN", "WARP", "PV", "PLAY", "CLOUD", "LIVE" },
  PAN = { "pan", "t2_pan", "t3_pan", "t4_pan" },
  COL = { "1", "2", "3", "4", "D", "R" },
  SX0 = 44, SCW = 13,   -- the sends' first cell, and the step between cells
  RID = {}, FROM = "FROM", TO = "TO",
}
for r = 1, 4 do
  M.TR.RID[r] = {}
  for c = 1, 4 do M.TR.RID[r][c] = "send_" .. r .. "_" .. c end
  M.TR.RID[r][5] = r == 1 and "fx_dly" or ("t" .. r .. "_fx_dly")
  M.TR.RID[r][6] = r == 1 and "fx_rev" or ("t" .. r .. "_fx_rev")
end
-- the left edge of a sends cell
function M.TR.cx(c) return M.TR.SX0 + (c - 1) * M.TR.SCW + (c > 4 and 4 or 0) end
-- A SEND INTO A SILENT EFFECT (C11 of doc/dev/signature-workflow.md): with the
-- delay's or the reverb's WET at 0 a send into it makes no sound, so its
-- cell is drawn hollow, and opening one says why in THE SAY.
M.RT_WET = { [5] = "delay_mix", [6] = "rev_mix" }
M.RT_MSG = { [5] = "DELAY WET IS 0", [6] = "REVERB WET IS 0" }
M.rt_prev, M.rt_prev_id = 0, nil
local function track_sounds(n)
  if n == 1 then
    return pget("mode", 5) ~= 1 and pget("grain_level", 1) > 0.001 and C.track_gain(1) > 0
  end
  return track_live(n)
end
-- the focused track is heard now: it sounds, and STOP and the MASTER throw
-- leave the engine heard (THE SIGNAL runs the chain only then)
function M.flows()
  return track_sounds(cur_track()) and pget("stop_all", 0) ~= 1 and (C.mix_gains()) > 0.001
end
-- where a level sits on the bar, 0 to 1, in dB
function M.level_bar(v)
  local lo, hi = C.LEVEL_FLOOR, C.level_db(C.LEVEL_TOP)
  return clamp((C.level_db(v) - lo) / (hi - lo), 0, 1)
end
-- the cell and the voice of a row: the same on TRACKS, its sends and the
-- mix pop. Returns the row's y and whether its track sounds.
function M.TR.head(n, focus, audible)
  local U = C.ui
  local y = U.ROW_Y[n]
  local mode = clamp(floor(pget(C.MODE_ID[n], 1) + 0.5), 1, #M.TR.MODE)
  local sounds = audible and track_sounds(n)
  -- a row whose track starts or stops sounding fades (THE FADE): M.TR.k[n]
  local k = U.fade(U.SLOT.ROW + n, sounds)
  M.TR.k[n] = k
  U.row_cell(U.TRACK[n], y, n == focus, sounds)
  ptext(M.TR.MODE[mode], 12, y, 1, mode == 1 and U.RAIL or U.tween(U.LAB, U.VAL, k))
  return y, sounds, mode
end
-- the mark, the pan and the level bar of a row (or MUTE in the bar's place)
function M.TR.tail(n, y, focus, sounds, audible, no_pan)
  local U = C.ui
  if C.lfo and C.lfo.moves_track(n) then U.mod_mark(73, y, sounds and U.VAL or U.LAB) end
  if not no_pan then U.pan_pip(80, y, pget(M.TR.PAN[n], 0), sounds) end
  if C.solo ~= n and pget(C.MUTE_ID[n], 0) == 1 then
    ptext("MUTE", 90, y, 1, n == focus and U.VAL or U.LAB)
    return
  end
  local W = U.COL.BAR_W
  local knob = floor(M.level_bar(pget(C.LEVEL_ID[n], 1)) * W + 0.5)
  local meter = (C.has_meter and audible) and floor(M.level_bar(C.amp_t[n]) * W + 0.5) or nil
  if not C.has_meter then meter = sounds and knob or nil end
  U.level_bar(90, y, W, knob, meter, floor(M.level_bar(1) * W + 0.5), sounds)
end
local function route_grid(frame)
  local U = C.ui
  local audible = (C.mix_gains()) > 0.001
  local cur = C.route_cur and C.route_cur()
  local focus = cur_track()
  -- a send the cursor just opened into an effect whose WET is 0: the say
  if cur and M.RT_WET[cur.to] then
    local v = pget(cur.id, 0)
    if v > 0.001 and M.rt_prev <= 0.001 and M.rt_prev_id == cur.id
        and pget(M.RT_WET[cur.to], 0) <= 0.001 then
      U.say(M.RT_MSG[cur.to], false)
    end
    M.rt_prev, M.rt_prev_id = v, cur.id
  else
    M.rt_prev_id = nil
  end
  for r = 1, 4 do
    local y, sounds = M.TR.head(r, focus, audible)
    for c = 1, 6 do
      local x = M.TR.cx(c)
      if r == c then
        U.R(x + 4, y + 2, 2, 1, U.RAIL)       -- the track itself
      else
        U.R(x, y, 10, 5, U.HAIR)
        local v = clamp(pget(M.TR.RID[r][c], 0), 0, 1)
        if v > 0.001 then
          local w = max(1, floor(v * 10 + 0.5))
          if M.RT_WET[c] and pget(M.RT_WET[c], 0) <= 0.001 then
            -- hollow: the effect's WET is 0, so this send makes no sound
            U.frame(x, y, max(w, 3), 5, U.LAB)
            U.R(x + 1, y + 1, max(w, 3) - 2, 3, 0)
          else
            U.R(x, y, w, 5, (audible and sounds) and U.VAL or U.LAB)
          end
        end
        if cur and cur.from == r and cur.to == c then U.frame(x - 2, y - 2, 14, 9, U.HAND) end
      end
    end
  end
  -- the column heads sit on the floor, under the grid
  for c = 1, 6 do
    ptext_c(M.TR.COL[c], M.TR.cx(c) + 5, 50, 1, (cur and cur.to == c) and U.HAND or U.LAB)
  end
  ptext("TO", 12, 50, 1, U.RAIL)
  U.vl(M.TR.SX0 + 4 * M.TR.SCW, 10, 54, U.HAIR)
end

local function body_TRACKS(frame)
  if C.alt then route_grid(frame); return end
  local U = C.ui
  local audible = (C.mix_gains()) > 0.001
  local focus = cur_track()
  local SX, SW = U.COL.STRIP, U.COL.STRIP_W
  -- a copy's source, picked by the first K1+K3 arc: its strip reads FROM,
  -- and the track in the focus TO (the 111th change; it was a C in the cell)
  local from = C.copy_armed and floor(pget("copy_from", 1) + 0.5) or nil
  for n = 1, 4 do
    local y, sounds, mode = M.TR.head(n, focus, audible)
    -- the window on the take, and the head while it sounds
    if from and (n == from or n == focus) then
      ptext(n == from and M.TR.FROM or M.TR.TO, SX, y, 1, n == from and U.HAND or U.VAL)
    elseif not C.track_has(n) then
      ptext("EMPTY", SX, y, 1, U.RAIL)   -- no material of its own yet
    else
      local lo, hi = track_window_n(n)
      U.R(SX, y + 2, SW, 1, U.RAIL)
      U.R(SX + floor(lo * (SW - 1)), y + 1, max(1, floor((hi - lo) * (SW - 1) + 0.5)), 3,
        mode == 1 and U.RAIL or (n == focus and U.VAL or U.LAB))
      if M.TR.k[n] > 0 then
        local ph = n == 1 and C.play_phase or (C.play_phases[n] or 0)
        U.R(SX + floor(clamp(ph, 0, 1) * (SW - 1)), y - 1, 1, 7, U.tween(0, U.HAND, M.TR.k[n]))
      end
    end
    M.TR.tail(n, y, focus, sounds, audible)
  end
end

-- THE MIX POP (the ninety-fourth change; doc/dev/ui-design.md 2.8, 3.5): K1
-- held and E1 turned, on every page but TRACKS. The TRACKS rows over the
-- page, a line at y 53. The strip shows what E2 turns: the pan (a handle
-- off the middle), or on DELAY and REVERB the track's send into that effect.
-- E3 is the level. The header and the footer stay.
function M.draw_mix_pop()
  local U = C.ui
  local audible = (C.mix_gains()) > 0.001
  local focus = cur_track()
  local page = PAGES[C.page]
  local send = page == "DELAY" or page == "REVERB"
  local SX, SW = U.COL.STRIP, U.COL.STRIP_W
  local e2, e3 = C.enc_param(2), C.enc_param(3)
  local t2, t3 = is_turning(e2), is_turning(e3)
  U.R(0, 8, 128, 46, 0)
  for n = 1, 4 do
    local y, sounds = M.TR.head(n, focus, audible)
    if send then
      local v = clamp(pget(M.TR.RID[n][page == "DELAY" and 5 or 6], 0), 0, 1)
      U.R(SX, y + 1, SW, 3, U.HAIR)
      if v > 0.001 then
        U.R(SX, y + 1, max(1, floor(v * SW)), 3, sounds and U.VAL or U.LAB)
        U.R(SX + min(floor(v * SW), SW - 1), y - 1, 1, 7, n == focus and U.HAND or U.VAL)
      end
    else
      local v = clamp(pget(M.TR.PAN[n], 0), -1, 1)
      local mid = SX + 15
      U.R(SX, y + 2, SW, 1, U.RAIL)
      U.R(mid, y, 1, 5, U.LAB)
      local px = mid + floor(v * 15 + 0.5)
      if px ~= mid then
        U.R(min(px, mid), y + 1, abs(px - mid) + 1, 3, n == focus and U.VAL or U.LAB)
      end
      U.R(px, y - 1, 1, 7, n == focus and U.HAND or U.VAL)
    end
    -- the mark, a short level bar and the level in dB at its end (the 111th
    -- change: the pop is the mixer, so each row says its number)
    if C.lfo and C.lfo.moves_track(n) then U.mod_mark(73, y, sounds and U.VAL or U.LAB) end
    local lv = pget(C.LEVEL_ID[n], 1)
    if C.solo ~= n and pget(C.MUTE_ID[n], 0) == 1 then
      ptext_r("MUTE", 126, y, 1, n == focus and U.VAL or U.LAB)
    else
      local W = M.POP_BAR_W
      local knob = floor(M.level_bar(lv) * W + 0.5)
      local meter = (C.has_meter and audible) and floor(M.level_bar(C.amp_t[n]) * W + 0.5) or nil
      if not C.has_meter then meter = sounds and knob or nil end
      U.level_bar(M.POP_BAR_X, y, W, knob, meter, floor(M.level_bar(1) * W + 0.5), sounds)
      ptext_r(U.dbn(lv), 126, y, 1,
        n == focus and (t3 and U.HAND or U.VAL) or (sounds and U.VAL or U.LAB))
    end
  end
  -- the floor: the column heads, or the value of E2 while it turns, named
  -- (PAN R12), under its own column: a value pop would cover track 4's bar
  -- (doc/dev/ui-design-review.md, 10)
  if t2 then
    ptext_c(send and fmt_value(e2) or U.pan(pget(M.TR.PAN[focus], 0)), SX + 15, 48, 1, U.HAND)
  else
    ptext_c(send and M.POP_SEND or M.POP_PAN, SX + 15, 48, 1, U.LAB)
  end
  ptext_r(M.POP_DB, 126, 48, 1, t3 and U.VAL or U.LAB)
  U.hl(0, 127, 54, U.LAB)
end
M.POP_BAR_X, M.POP_BAR_W, M.POP_PAN, M.POP_SEND, M.POP_DB = 80, 19, "PAN", "SEND", "DB"

-- ============================================================================
-- 3 · TAPE — the second deck (doc/dev/ui-design.md 3.4, the hundredth change).
--     The stage is the tape between its two reels: the reels turn at the
--     effective rate (reverse backward, STOP still) and the pack moves from
--     the left reel to the right one as the loop goes round. The loop is the
--     strip between them, zoomed onto the loop. THE NEEDLE is the head, THE
--     FLAG while a pass records, with the fresh sound bright behind it. The
--     floor is THE MAP. The title row: PLAY or REC, the source as a tag
--     (always), REV DUB FRZ, the loop's length. (Fields of M.TP: this file
--     is at Lua's limit of 200 locals.)
-- ============================================================================
M.TP = { ang = 0, X0 = 29, X1 = 99, HX = 64, CY = 33, RX = { 15, 113 }, BLEND = {},
  NO_SOUND = "NO SOUND - K1+E3 SOURCE" }
for i = 0, 100 do M.TP.BLEND[i] = "WET " .. i .. "%" end
-- the source of a pass in words: WET (the default: what four plays), DRY
-- (the line input alone) or the blend. Reads the EFFECTIVE source.
function M.TP.src()
  local src = C.eff_cut_source()
  if src > 0.98 then return "WET", false end
  if src < 0.02 then return "DRY", true end
  return M.TP.BLEND[floor(src * 100 + 0.5)], true
end
-- a reel: the flange (a ring at RAIL), the pack of tape on it (a disc of
-- radius `pack`), three windows cut through the pack that turn with the
-- reel, and the hub
function M.TP.reel(cx, pack, ang, l)
  local cy = M.TP.CY
  screen.level(U.RAIL)        -- (the flange: RAIL since the 117th change; HAIR did not read)
  screen.circle(cx, cy, 11)
  screen.stroke()
  screen.level(U.RAIL)
  screen.circle(cx, cy, pack)
  screen.fill()
  screen.level(0)
  for k = 0, 2 do
    local a = ang + k * 2.094
    screen.move(cx + cos(a) * 3.5, cy + sin(a) * 3.5)
    screen.line(cx + cos(a) * (pack + 0.5), cy + sin(a) * (pack + 0.5))
  end
  screen.stroke()
  screen.level(l)
  screen.circle(cx, cy, 2.5)
  screen.fill()
  U.R(cx, cy, 1, 1, 0)
end
-- the tape: two edges that leave each pack at its top and its bottom and
-- run straight between the reels, past the head
function M.TP.band(pl, pr, l)
  local P = M.TP
  local cy = P.CY
  screen.level(l)
  screen.move(P.RX[1], cy - pl - 0.5); screen.line(P.X0, 22.5)
  screen.line(P.X1, 22.5); screen.line(P.RX[2], cy - pr - 0.5)
  screen.move(P.RX[1], cy + pl + 0.5); screen.line(P.X0, 43.5)
  screen.line(P.X1, 43.5); screen.line(P.RX[2], cy + pr + 0.5)
  screen.stroke()
end
-- the sound on the tape, running past a head that stands still: column x
-- reads the place `ph + (x - HX) / w * span`, wrapped into the loop [wlo,
-- whi). The loop's splice is a dotted line where the wrap falls. The ends
-- of the band fade, so the tape comes out of and goes into the reels.
function M.TP.strip(ph, span, wlo, whi, l)
  local P = M.TP
  local x0, x1, hx = P.X0 + 1, P.X1 - 1, P.HX
  local n = #twave
  local w = x1 - x0
  local wspan = max(whi - wlo, 0.0001)
  local per = span * (n - 1) / w
  local splice
  for pass = 1, 2 do
    screen.level(pass == 1 and U.LAB or l)
    for x = x0, x1 do
      local edge = x - x0 < 6 or x1 - x < 6
      if (pass == 1) == edge and (x - hx) % 2 == 0 then
        local raw = ph + (x - hx) / w * span
        local p = wlo + (raw - wlo) % wspan
        local i0 = floor(p * (n - 1)) + 1
        local a = twave[i0] or 0
        if per > 1 then
          for i = i0 + 1, min(n, floor(i0 + per)) do
            local b = twave[i]
            if b > a then a = b end
          end
        end
        if a > 0.002 then
          local h = floor(clamp(sqrt(min(a * 2, 1)) * 8, 1, 8) + 0.5)
          screen.rect(x, P.CY - h, 1, 2 * h + 1)
        end
        if pass == 2 and x > x0 + 1 then
          local prev = ph + (x - 2 - hx) / w * span
          if floor((raw - wlo) / wspan) ~= floor((prev - wlo) / wspan) then splice = x end
        end
      end
    end
    screen.fill()
  end
  if splice then
    for y = 24, 42, 3 do U.R(splice, y, 1, 1, U.VAL) end
  end
end
local function body_TAPE(frame)
  local P = M.TP
  local a2, b2 = pget("loop_start", 0), pget("loop_end", 1)
  local lo, hi = min(a2, b2), max(a2, b2)
  local lspan = max(hi - lo, 0.001)
  local len = C.TAPE_LEN or 60
  local _, tape_g = C.mix_gains()
  local heard = tape_g > 0.001
  local recording = pget("tape_rec", 0) == 1 and pget("tape_freeze", 0) == 0
  local empty = not C.twave_any and not recording
  -- the title row
  U.title()
  if recording then U.t_chip("REC", true)
  elseif empty then U.t_chip("STOP", false)
  else U.t_chip("PLAY", heard) end
  local sw, odd = P.src()
  U.t_tag(sw, odd and U.VAL or U.LAB)
  if pget("tape_reverse", 0) == 1 then U.t_word("REV") end
  if pget("tape_pre", 0) > 0.001 then U.t_word("DUB") end
  if pget("tape_freeze", 0) == 1 then U.t_word("FRZ") end
  if not empty and not heard and not recording then U.t_state("SEE MASTER")
  elseif not empty then U.t_state(U.secs(lspan * len), U.VAL) end
  -- the reels turn at the effective rate: reverse -> backward, stopped ->
  -- still. STOP halts the tape head (the rate law folds it), so it halts the
  -- reels. The pack winds from left to right once a loop.
  local r = pget("tape_rate", 1) * (pget("tape_reverse", 0) == 1 and -1 or 1)
    * (1 - pget("stop_all", 0))
  P.ang = P.ang + r * 0.3
  local ph = clamp((C.tape_phase - lo) / lspan, 0, 1)
  if empty then ph = 0.5 end
  local live = heard or recording
  local rl = live and U.VAL or U.LAB
  local pl, pr = 5 + floor((1 - ph) * 5 + 0.5), 5 + floor(ph * 5 + 0.5)
  P.reel(P.RX[1], pl, P.ang, rl)
  P.reel(P.RX[2], pr, P.ang, rl)
  P.band(pl, pr, live and U.LAB or U.RAIL)
  local hx = P.HX
  if empty then
    U.hl(P.X0 + 2, P.X1 - 2, P.CY, U.HAIR)
    U.invite("EMPTY - K2 REC")
    U.map(nil, nil, nil, nil)
    return
  end
  -- the loop, as what is ON it, running past the head. With no loop set the
  -- strip shows the material (deck_view), and the tape wraps round the deck.
  local td = C.tape_deck
  local _, vspan = deck_view(a2, b2, td and td.mat_lo, td and td.mat_hi, len)
  local wlo, whi = lo, hi
  if hi - lo >= 0.999 then wlo, whi = 0, 1 end
  local tph = clamp(C.tape_phase, 0, 1)
  P.strip(tph, vspan, wlo, whi, heard and U.VAL or U.LAB)
  if recording then
    -- the fresh sound behind the flag, bright (when the pass hears one)
    for d = 1, C.tape_heard and 8 or 0 do
      local x = hx - d * (r < 0 and -1 or 1)
      U.R(x, 30, 1, 7, U.HAND - floor(d / 2) * 2)
    end
    U.flag(hx, true)
  else
    U.needle(hx, heard and U.HAND or U.VAL)
  end
  -- THE MAP zooms as TAKE's stage does (the 117th change): from the tape's
  -- start to a quarter past the loop's end (or as far as the material while
  -- no loop is set), 8 s at least, so a loop of a few seconds is not a stub
  -- on a 60 s rail
  local mat = td and td.mat_hi or 1
  local mspan = (hi - lo >= 0.999) and mat or (hi + (hi - lo) * 0.25)
  mspan = max(mspan, tph, 8 / len)
  U.map(mat, lo, hi, tph, not heard, mspan)
  -- a pass that hears nothing says so while it runs (a silent source looks
  -- like a tape that does not record), as long as it is true; what the pass
  -- that just closed did, for two seconds
  if recording then
    if (C.tape_quiet or 0) > FPS then U.say_band(P.NO_SOUND) end
  elseif C.tape_msg and (frame - (C.tape_msg_at or -1e9)) < FPS * 2 then
    U.say_band(C.tape_msg)
  end
end

-- ============================================================================
-- 5 · FILTER — tone (approx DFM1 response, with labeled measurement rails;
--     drive = grit on the line, not a number). The ninety-eighth change: the
--     title row with the type as a chip, DRIVE and CRUSH as quiet words, OPEN
--     at HAND while the throw holds, and THE CHAIN. OPEN keeps the carved
--     curve as a ghost. The spectrum under the curve moves only while the
--     track sounds. (Fields of M.FI and M.FX: this file is at Lua's limit of
--     200 locals.)
-- ============================================================================
M.FI = { G = {}, OPEN = { "OPEN", "OPEN2", "OPEN3", "OPEN4" } }
for x = 1, 128 do M.FI.G[x] = 0 end
-- the response of (ft, cut, res) into Y[1..128], in screen rows
function M.FI.curve(ft, cut, res, Y)
  local rq = max(1 - res * 0.92, 0.05)
  local rq2 = rq * rq
  local px_per_db = (FILT_BOT - FILT_TOP) / FILT_DB_RANGE
  for x = 0, 127 do
    local w = FILT_FREQ[x + 1] / cut
    local w2 = w * w
    local d = 1 - w2
    d = d * d + w2 * rq2
    local h2
    if ft == 1 then h2 = 1 / d
    elseif ft == 2 then h2 = (w2 * w2) / d
    else                              -- BP = resonant LP peak, high-passed below cutoff/2
      local u = w + w                 -- freq / (cutoff*0.5), the engine's HP corner
      local u4 = u * u * u * u
      h2 = (1 / d) * u4 / (1 + u4)
    end
    local y = FILT_TOP + (FILT_DB_TOP - 4.342944819 * log(h2)) * px_per_db
    if y < FILT_TOP then y = FILT_TOP elseif y > FILT_BOT then y = FILT_BOT end
    Y[x + 1] = y
  end
end
local function body_FILTER(frame)
  local cut = tp("cutoff", 20000)
  local ft = tp("filt_type", 1)
  local res = tp("resonance", 0)
  local drv = tp("drive", 0)
  local crush = tp("crush", 0)
  local n = cur_track()
  local live = track_sounds(n)
  local mem = C.throw_mem and C.throw_mem[M.FI.OPEN[n]]
  -- the title row: the type, the colour, the throw, the chain
  U.title()
  U.t_chip(params:string(C.tid("filt_type")), live)
  if drv > 0.005 then U.t_word("DRIVE") end
  if crush > 0.005 then U.t_word("CRUSH") end
  if mem then U.t_word("OPEN", U.HAND) end
  U.chain("F", M.flows())
  -- the rails and their names on the floor
  screen.level(U.HAIR)
  for i = 1, 3 do
    for y = FILT_TOP, FILT_BOT, 2 do screen.rect(FILT_GRID_X[i], y, 1, 1) end
  end
  screen.fill()
  for i = 1, 3 do
    ptext(FILT_GRID_LBL[i], FILT_GRID_X[i] - 5, FILT_BOT + 3, 1, U.LAB)
  end
  M.FI.curve(ft, cut, res, FILT_Y)
  -- passband filled dim, the spectrum under it (still while silent)
  screen.level(2)
  for x = 0, 127 do
    local y = FILT_Y[x + 1]
    if y < FILT_BOT then
      screen.move(x + 0.5, y)
      screen.line(x + 0.5, FILT_BOT)
    end
  end
  screen.stroke()
  local ssd = live and floor(frame / 4) or 0
  screen.level(live and 4 or 3)
  for x = 0, 127, 5 do
    local under = FILT_BOT - FILT_Y[x + 1]
    if under > 1 then
      local th = floor(hash(x, 3, ssd) * under)
      if th > 0 then screen.rect(x, FILT_BOT - th, 1, th) end
    end
  end
  screen.fill()
  -- OPEN: the carved curve stays as a ghost at LAB until the second tap
  if mem then
    local G = M.FI.G
    M.FI.curve(ft, mem[C.tid("cutoff")] or cut, mem[C.tid("resonance")] or res, G)
    screen.level(U.LAB)
    for x = 0, 127, 2 do screen.rect(x, floor(G[x + 1]), 1, 1) end
    screen.fill()
  end
  screen.level(live and U.VAL or U.LAB)
  if crush > 0.005 then
    -- CRUSH draws the curve as stairs: held in steps as wide as the rate
    -- falls, and in rows as coarse as the bits fall
    local sx = 1 + floor(crush * 7)
    local sy = 1 + floor(crush * 3)
    for x = 0, 127, sx do
      local y = floor(FILT_Y[x + 1] / sy + 0.5) * sy
      screen.rect(x, y, min(sx, 128 - x), 1)
    end
    screen.fill()
  else
    for x = 1, 127 do
      screen.move(x - 1, FILT_Y[x])
      screen.line(x, FILT_Y[x + 1])
    end
    screen.stroke()
  end
  if drv > 0.005 then          -- saturation as texture: grit flecks the curve
    screen.level(7)
    for x = 0, 127, 2 do
      if hash(x, 9, ssd) < drv * 0.35 then
        screen.rect(x, FILT_Y[x + 1] - 2 - floor(hash(x, 11, ssd) * 2), 1, 1)
      end
    end
    screen.fill()
  end
  -- the cutoff as a grabbable node: E2 moves exactly this dot
  local nx = floor(clamp(log(cut / 20) / log(1000), 0, 1) * 127 + 0.5)
  U.R(nx - 1, floor(FILT_Y[nx + 1]) - 1, 3, 3, U.HAND)
end

-- ============================================================================
-- 5b · EFFECT — the focused track's two effect slots, in series
--      (the ninety-eighth change; two halves since the 115th; THE TEN
--      MACHINES, the 128th change, a proposal).
--      THE SLOT IN THE HAND OPENS. The slot the encoders turn has a stage
--      of 84 px, and the other one stands beside it at 35 px, the same
--      picture small. K1 moves the hand, and the two stages trade their
--      widths in three frames (a landing). The order never changes: slot 1
--      is on the left, the sound goes to the right.
--      Each type is a small machine that the track's sound drives, so the
--      ten are told apart without their names:
--        OFF     a wire, and the sound on it, dim
--        CHORUS  a rope: the voice and two copies of it that slide along
--                it, a quarter turn apart, and braid
--        FLANGE  the sound as bars, and the comb's notches through it as
--                contour lines that run with the sound and sweep
--        WOBBLE  a plate that turns untrue: it tilts and rocks, and the
--                sound runs in along its grooves
--        RESON   a string between a nut and a bridge: as long as the note
--                is low, lifted by each hit, ringing as long as the decay
--        RING    a ribbon that twists: the sound times a sine, the front
--                face bright and the back face dim
--        ECHO    a hall: one frame for each echo, further in and dimmer,
--                and a hit steps into it at the echo's own time
--        PITCH   pendulums: the copy's is shorter and swings faster for a
--                step up, longer and slower for a step down
--        SHIFT   a barber pole: stripes that run one way for ever
--        VOWEL   a mouth: as open as the first formant, as wide as the
--                second, and it moves with the sound
--      ONE LANGUAGE: 1 px strokes, the object in the greys and the sound
--      as its light. Every picture draws through one table of levels
--      (M.FX.LUT), which dims the slot that is not in the hand, lays a
--      silent track's picture dim and still, and carries THE FADE of a
--      type change. Nothing moves while the track does not sound.
--      THE VALUES: under the open stage, the slot's two knobs by the names
--      and in the units of this type (`CENT 33`, `TIME 190MS`). A value
--      whose knob turns is a chip, so EFFECT has no value pop. The small
--      slot keeps two bars. (Fields of M.FX: this file is at Lua's limit
--      of 200 locals.)
-- ============================================================================
M.FX = { CY = 33, NX = 43, BIG = 84, SMALL = 35, GAP = 5,
  X0 = { 2, 91 }, W = { 84, 35 },
  IN = {}, LUT = {}, PROF = {}, M1 = {}, M2 = {}, M3 = {}, OFFS = {}, SHADE = {},
  OFF = "OFF", SEP = ">", nb = 0, q = 0, lo = 0, span = 1, step = 1,
  lv = 0, e = 0, ls = 0, spd = 0, a2 = 0, a3 = 0, xs = 0, yr = -99,
  hand = 1, hand_at = -99, pos = 0, pos_from = 0,
  -- each track's slots' own motion: their phase, the copies' pendulums,
  -- RESON's ring, the mouth's level, the type each shows, the type it
  -- showed before, the frame of the change, and the last frame the track
  -- was drawn. [track][slot], made here, so a frame makes nothing.
  PH = {}, P2 = {}, P3 = {}, EN = {}, LS = {}, CUR = {}, OLD = {}, AT = {}, SEEN = {}, PIC = {},
  -- the new effects' words: PITCH's steps (as the floor says them and as
  -- ratios too), VOWEL's vowels
  -- and each one's mouth (half its width and half its height on the open
  -- stage: the jaw opens with the first formant, the lips spread with the
  -- second), the picker's name for RATE where it is not RATE
  STEP_W = { "-24ST", "-12ST", "-7ST", "-5ST", "+7ST", "+12ST", "+19ST", "+24ST" },
  STEP_V = { "-24", "-12", "-7", "-5", "+7", "+12", "+19", "+24" },
  STEP_R = { 0.25, 0.5, 0.667, 0.749, 1.498, 2, 2.997, 4 },
  VOWEL_W = { "U", "O", "A", "E", "I" },
  VW = { 8, 12, 21, 27, 32 }, VH = { 6, 9, 10, 6, 3 },
  RATE_W = { [7] = "TIME", [8] = "STEP", [9] = "HZ", [10] = "VOWEL" },
  -- the two knobs' names by type, and their values as words: AV[type] and
  -- RV[type][0..100], built once. RESON's note, PITCH's step and VOWEL's
  -- vowel are read from their own tables.
  -- CHORUS's wave, built once: sin and cos of a turn of 26 px at each column
  CS = {}, CC = {},
  AN = { "", "CENT", "FB", "WOW", "RING", "MIX", "FB", "MIX", "MIX", "MIX" },
  RN = { "", "RATE", "RATE", "RATE", "KEY", "FREQ", "TIME", "STEP", "UP", "SAYS" },
  AV = {}, RV = {}, NOTE = {},
  AID = { "effect_amt", "effect2_amt" }, RID = { "effect_rate", "effect2_rate" } }
for j = 0, 42 do M.FX.IN[j] = 0 end
-- THE LIGHT: LUT[g][l] is level l at a gain of g sixteenths. 16: the slot
-- in the hand. 11: the other slot. 3: a silent track (nothing above RAIL).
-- From 3 up a lit pixel stays lit; under 3 (a picture that fades) it may
-- go out.
for g = 0, 16 do
  M.FX.LUT[g] = {}
  for l = 0, 15 do
    M.FX.LUT[g][l] = l == 0 and 0 or max(g >= 3 and 1 or 0, floor(l * g / 16 + 0.5))
  end
end
-- the shapes, built once: a quarter circle (PROF), a string's first three
-- modes (M1 to M3), the barber pole's rows (how far a stripe leans at each
-- row of a cylinder, and how bright that row is)
for i = 0, 128 do
  M.FX.PROF[i] = sqrt(1 - (i / 128) ^ 2)
  M.FX.M1[i], M.FX.M2[i], M.FX.M3[i] = sin(PI * i / 128), sin(2 * PI * i / 128), sin(3 * PI * i / 128)
end
for c = 0, 127 do M.FX.CS[c], M.FX.CC[c] = sin(2 * PI * c / 26), cos(2 * PI * c / 26) end
for dy = -8, 8 do
  M.FX.OFFS[dy] = floor(5.5 * math.asin(dy / 8.6) + 0.5)
  M.FX.SHADE[dy] = abs(dy) <= 2 and 15 or (abs(dy) <= 5 and 10 or (abs(dy) <= 7 and 5 or 3))
end
for m = 36, 84 do M.FX.NOTE[m] = NOTE_NAMES[m % 12 + 1] .. (floor(m / 12) - 1) end
for t = 1, 4 do
  M.FX.PH[t], M.FX.P2[t], M.FX.P3[t], M.FX.EN[t], M.FX.LS[t] = { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }
  M.FX.CUR[t], M.FX.OLD[t], M.FX.AT[t] = { 0, 0 }, { 0, 0 }, { -99, -99 }
  M.FX.SEEN[t] = -99
  for _, id in ipairs({ "effect_amt", "effect_rate", "effect2_amt", "effect2_rate" }) do
    M.NO_POP[t == 1 and id or ("t" .. t .. "_" .. id)] = true
  end
end
for fx = 2, 10 do
  local AV, RV = {}, {}
  M.FX.AV[fx], M.FX.RV[fx] = AV, RV
  for i = 0, 100 do
    local v = i / 100
    local hz
    if fx == 2 then AV[i] = tostring(floor(8 + 42 * v + 0.5)); RV[i] = string.format("%.1fHZ", 0.1 * 60 ^ v)
    elseif fx == 3 then AV[i] = floor(90 * sqrt(v) + 0.5) .. "%"; RV[i] = string.format("%.2fHZ", 0.05 * 100 ^ v)
    elseif fx == 4 then AV[i] = tostring(i); RV[i] = string.format("%.1fHZ", 0.3 * 6 ^ v)
    elseif fx == 5 then AV[i] = string.format("%.2fS", 0.05 + 3 * v * v)
    elseif fx == 6 then
      hz = 20 * 200 ^ v
      AV[i] = i .. "%"
      RV[i] = hz >= 1000 and string.format("%.1fK", hz / 1000) or tostring(floor(hz + 0.5))
    elseif fx == 7 then
      local s = 0.03 * 40 ^ v
      AV[i] = floor(80 * sqrt(v) + 0.5) .. "%"
      RV[i] = s >= 1 and string.format("%.2fS", s) or string.format("%dMS", floor(s * 1000 + 0.5))
    elseif fx == 9 then
      hz = 2 * 500 ^ v
      AV[i] = i .. "%"
      RV[i] = hz >= 100 and string.format("%dHZ", floor(hz + 0.5)) or string.format("%.1fHZ", hz)
    else AV[i] = i .. "%" end
  end
end
-- a knob's value as this type says it (a string made at load)
function M.FX.amt_word(fx, a) return M.FX.AV[fx][floor(a * 100 + 0.5)] end
function M.FX.rate_word(fx, r)
  local F = M.FX
  if fx == 5 then return F.NOTE[floor(36 + r * 48 + 0.5)] end
  if fx == 8 then return F.STEP_V[floor(r * 7 + 0.5) + 1] end
  if fx == 10 then return F.VOWEL_W[floor(r * 4 + 0.5) + 1] end
  return F.RV[fx][floor(r * 100 + 0.5)]
end
-- the focused track's sound `lag` frames ago: the take behind the read
-- head, wrapped in the window. The head is read in whole frames, so a
-- piece of sound keeps its height as it runs across a stage.
function M.FX.at(lag)
  local F = M.FX
  if F.nb == 0 then return 0 end
  local p = F.lo + ((F.q - lag) * F.step - F.lo) % F.span
  return sqrt(min((wave[floor(p * F.nb) + 1] or 0) * 2, 1))
end
-- the recent sound into IN[0..NX-1], the newest first, a frame of sound
-- each. 0 while the track is silent.
function M.FX.listen(live)
  local F, IN = M.FX, M.FX.IN
  F.nb = live and #wave or 0
  if F.nb == 0 then
    for j = 0, F.NX - 1 do IN[j] = 0 end
    return
  end
  local lo, hi = track_window()
  F.lo, F.span = lo, max(hi - lo, 0.0001)
  F.step = 1 / 15 / (C.BUF_SECS or 60)
  F.q = floor(clamp(track_phase(), 0, 1) / F.step + 0.5)
  for j = 0, F.NX - 1 do IN[j] = F.at(j) end
end
function M.FX.tw(lo, hi, f) return floor(lo + (hi - lo) * f + 0.5) end
-- A LINE, column by column: row y at column x, joined to the column before
-- it. A run of one row is one rect. `line0` starts a line, `line1(x)`
-- closes it one column past its end. The caller sets the level and fills.
function M.FX.line0() M.FX.yr = -99 end
function M.FX.line(x, y)
  local F = M.FX
  local yr = F.yr
  if yr == -99 then F.xs, F.yr = x, y
  elseif y ~= yr then
    screen.rect(F.xs, yr, x - F.xs, 1)
    if y > yr + 1 then screen.rect(x, yr + 1, 1, y - yr - 1)
    elseif y < yr - 1 then screen.rect(x, y + 1, 1, yr - y - 1) end
    F.xs, F.yr = x, y
  end
end
function M.FX.line1(x)
  if M.FX.yr ~= -99 then screen.rect(M.FX.xs, M.FX.yr, x - M.FX.xs, 1) end
end
-- how far a slot's phase moves in a frame. The engine's rates reach 6 Hz
-- and 4 kHz; the pictures keep their order and run between 0.05 and 2.5
-- turns a second, which 15 frames a second can show.
function M.FX.speed(fx, r)
  if fx == 2 then return 0.0419 * 25 ^ r end       -- CHORUS 0.1 to 2.5 Hz
  if fx == 3 then return 0.0209 * 40 ^ r end       -- FLANGE 0.05 to 2 Hz
  if fx == 4 then return 0.1257 * 6 ^ r end        -- WOBBLE 0.3 to 1.8 Hz, the wow's own
  if fx == 5 then return 2.3 end                   -- RESON: the string's blur
  if fx == 6 then return 0.1047 * 8 ^ r end        -- RING 0.25 to 2 lobes a second
  if fx == 8 then return 0.21 end                  -- PITCH: the dry pendulum, a swing in two seconds
  if fx == 9 then return 0.3 * 7 ^ r end           -- SHIFT 0.3 to 2.1 px a frame
  return 0
end

-- ---- the ten machines: PIC[type](x, w, a, r, ph, T) -----------------------
-- x, w: the stage's left column and its width (rows 22 to 44, the middle
-- row CY). a, r: AMOUNT and RATE. ph: the slot's phase. T: the levels
-- (LUT[gain]). M.FX.lv is the sound now, .ls the same with a slow fall, .e
-- RESON's ring, .a2 and .a3 the phases of PITCH's other pendulums.

-- OFF: a wire, and the sound on it
M.FX.PIC[1] = function(x, w, a, r, ph, T)
  local F, IN = M.FX, M.FX.IN
  screen.level(T[3])
  screen.rect(x, F.CY, w, 1)
  for j = 0, w // 2 - 1 do
    local h = floor(IN[j] * 4 + 0.5)
    if h > 0 then screen.rect(x + 2 * j, F.CY - h, 1, 2 * h + 1) end
  end
  screen.fill()
end
-- CHORUS: a rope. The voice is a wave as tall as the sound that passes.
-- The two copies are the same wave, each early or late by its side's
-- delay: they slide along the voice a quarter turn apart (the two sides'
-- LFOs), further for more depth. The strands between the two copies are
-- the chorus: wide where they part, gone where they meet.
M.FX.PIC[2] = function(x, w, a, r, ph, T)
  local F, IN = M.FX, M.FX.IN
  local cy = F.CY
  local D = (0.25 + 0.75 * a) * 2.2
  local CS, CC = F.CS, F.CC
  -- sin(k c - t) = sin(k c) cos(t) - cos(k c) sin(t): two sines a frame,
  -- not two a column
  local t1, t2 = D * sin(ph), D * cos(ph)
  local c1, s1, c2, s2 = cos(t1), sin(t1), cos(t2), sin(t2)
  local l = T[F.tw(0, 9, sqrt(a))]
  if l > 0 then
    screen.level(l)
    for c = 0, w - 1, 2 do
      local A = 10 * IN[c // 2]
      local y1 = (A * (CS[c] * c1 - CC[c] * s1) + 0.5) // 1
      local y2 = (A * (CS[c] * c2 - CC[c] * s2) + 0.5) // 1
      if y2 < y1 then y1, y2 = y2, y1 end
      screen.rect(x + c, cy + y1, 1, y2 - y1 + 1)
    end
    screen.fill()
  end
  screen.level(T[15])
  local xs, yr = x, cy
  for c = 1, w - 1 do
    local y = cy + (10 * IN[c // 2] * CS[c] + 0.5) // 1
    if y ~= yr then
      local xx = x + c
      screen.rect(xs, yr, xx - xs, 1)
      if y > yr + 1 then screen.rect(xx, yr + 1, 1, y - yr - 1)
      elseif y < yr - 1 then screen.rect(xx, y + 1, 1, yr - y - 1) end
      xs, yr = xx, y
    end
  end
  screen.rect(xs, yr, x + w - xs, 1)
  screen.fill()
end
-- FLANGE: a comb. The sound is bars, a frame of sound each, and the
-- notches cut through them, evenly spaced (one for each multiple of 1
-- over the delay). Each bar keeps the notches of its own moment, so the
-- sweep is drawn along the sound as contour lines that crowd and spread.
-- What the comb lets through is bright, what it takes is the ghost.
M.FX.PIC[3] = function(x, w, a, r, ph, T)
  local F, IN = M.FX, M.FX.IN
  local cy = F.CY
  local p = sqrt(a)
  local nb = w // 2
  local lg, lt = T[F.tw(10, 1, p)], T[F.tw(10, 15, p)]
  screen.level(lg)
  for j = 0, nb - 1 do
    local h = floor(IN[j] * 11 + 0.5)
    screen.rect(x + 2 * j, cy - h, 1, 2 * h + 1)
  end
  screen.fill()
  if lt == lg then return end
  screen.level(lt)
  -- sin(ph - j spd) by a rotation, one step a bar: two sines a frame
  local sn, cs, sk, ck = sin(ph), cos(ph), sin(F.spd), cos(F.spd)
  for j = 0, nb - 1 do
    local h = (IN[j] * 11 + 0.5) // 1
    local s = 4.6 * 1.8 ^ (-sn)     -- 2.6 to 8.3 rows between notches
    sn, cs = sn * ck - cs * sk, cs * ck + sn * sk
    local xx = x + 2 * j
    local nk = (s * 0.5 + 0.5) // 1
    local c = min(h, nk - 1)
    if c >= 0 then screen.rect(xx, cy - c, 1, 2 * c + 1) end
    local y = s * 1.5
    while nk < h do
      local nx = (y + 0.5) // 1
      local hi = min(h, nx - 1)
      if hi > nk then
        screen.rect(xx, cy - hi, 1, hi - nk)
        screen.rect(xx, cy + nk + 1, 1, hi - nk)
      end
      nk, y = nx, y + s
    end
  end
  screen.fill()
end
-- WOBBLE: a plate that turns untrue. It tilts one way and the other on
-- the wow (0.3 to 1.8 Hz), as far as the depth, and shivers with the
-- flutter. The sound runs in along its grooves: the rim is the sound now.
-- No dry sound: the plate is all there is. At depth 0 it lies still.
-- (one half of an ellipse as a line, from its middle out to both ends at
-- once: each column's height is read once for the two sides)
function M.FX.arc(cx, cy, A, tk, B)
  local PROF = M.FX.PROF
  local y0 = cy + (B + 0.5) // 1
  local xs, yr, xe, yl = cx, y0, cx - 1, y0
  for dx = 1, A do
    local p = B * PROF[dx * 128 // A] + 0.5
    local y = cy + (p + tk * dx) // 1
    if y ~= yr then
      local xx = cx + dx
      screen.rect(xs, yr, xx - xs, 1)
      if y > yr + 1 then screen.rect(xx, yr + 1, 1, y - yr - 1)
      elseif y < yr - 1 then screen.rect(xx, y + 1, 1, yr - y - 1) end
      xs, yr = xx, y
    end
    y = cy + (p - tk * dx) // 1
    if y ~= yl then
      local xx = cx - dx
      screen.rect(xx + 1, yl, xe - xx, 1)
      if y > yl + 1 then screen.rect(xx, yl + 1, 1, y - yl - 1)
      elseif y < yl - 1 then screen.rect(xx, y + 1, 1, yl - y - 1) end
      xe, yl = xx, y
    end
  end
  screen.rect(xs, yr, cx + A + 1 - xs, 1)
  screen.rect(cx - A, yl, xe - cx + A + 1, 1)
end
M.FX.PIC[4] = function(x, w, a, r, ph, T)
  local F, IN = M.FX, M.FX.IN
  local cx = x + w // 2
  local A = floor(w * 0.45)
  local B0 = w > 58 and 7 or 4
  local tk = a * B0 * 0.75 * sin(ph) / A
  local B = B0 * (1 + 0.45 * a * cos(ph))
  local cy = F.CY + floor(a * 1.2 * sin(7 * ph) + 0.5)
  -- the plate's edge, under the rim
  screen.level(T[2])
  F.arc(cx, cy + 2, A, tk, B)
  screen.fill()
  for i = 0, 2 do
    local Ai = floor(A * (1 - 0.3 * i) + 0.5)
    local Bi = B * (1 - 0.3 * i)
    screen.level(T[F.tw(3, 15, IN[i * 6])])
    F.arc(cx, cy, Ai, tk, -Bi)
    F.arc(cx, cy, Ai, tk, Bi)
    screen.fill()
  end
  screen.level(T[F.tw(5, 15, IN[18])])
  screen.rect(cx - 1, cy, 3, 1)
  screen.fill()
end
-- RESON: a string tuned to a note, between a nut and a bridge. The lower
-- the note the longer the string (half as long for two octaves). Each hit
-- sets it ringing and the ring falls by 60 dB in the decay's time (0.05 to
-- 3 s): the lens is how far it swings now, the bright line the string.
M.FX.PIC[5] = function(x, w, a, r, ph, T)
  local F = M.FX
  local cy = F.CY
  local m = floor(36 + r * 48 + 0.5)
  local L = floor((w - 7) * 2 ^ (-(m - 36) / 32) + 0.5)
  local x0 = x + 3
  local e = F.e
  local amp = min(1, a * (3.26 - 2.21 * a)) * sqrt(e) * 11
  -- the rest of the string behind the bridge, the nut and the bridge
  screen.level(T[2])
  screen.rect(x0 + L, cy, x + w - x0 - L, 1)
  screen.fill()
  screen.level(T[8])
  screen.rect(x + 1, cy - 4, 2, 9)
  screen.rect(x0 + L, cy - 3, 2, 7)
  screen.fill()
  if amp >= 1 then
    local M1, M2, M3 = F.M1, F.M2, F.M3
    -- the lens: a column of light every 2 px, as tall as the swing
    screen.level(T[F.tw(1, 3, e)])
    for c = 1, L - 1, 2 do
      local h = floor(amp * M1[c * 128 // L] + 0.5)
      screen.rect(x0 + c, cy - h, 1, 2 * h + 1)
    end
    screen.fill()
    local c1, c2, c3 = 0.75 * cos(ph), 0.3 * cos(2 * ph + 1), 0.2 * cos(3 * ph + 2)
    screen.level(T[F.tw(6, 15, e)])
    F.line0()
    for c = 0, L - 1 do
      local i = c * 128 // L
      F.line(x0 + c, cy + floor(amp * (c1 * M1[i] + c2 * M2[i] + c3 * M3[i]) + 0.5))
    end
    F.line1(x0 + L)
    screen.fill()
  else
    screen.level(T[6])
    screen.rect(x0, cy, L, 1)
    screen.fill()
  end
end
-- RING: a ribbon that twists. The sound times a sine changes its sign
-- with the sine: where the product is positive the ribbon shows its front
-- (bright), where it is negative its back (dim), and between the two it is
-- seen edge on. The twist is as long as the carrier is slow. At amount 0
-- the ribbon lies flat; the dry sound leaves as the amount rises (an equal
-- power crossfade), so the twist closes all the way only at the top.
M.FX.PIC[6] = function(x, w, a, r, ph, T)
  local F, IN = M.FX, M.FX.IN
  local cy = F.CY
  local cd, sd = cos(a * PI / 2), 1.414 * sin(a * PI / 2)
  local k = 2 * PI / (40 * 0.2 ^ r)        -- a turn of 40 px to 8 px
  local lf, lb = T[F.tw(10, 15, a)], T[4]
  local cur = -1
  -- sin(k c - ph) by a rotation, one step a column
  local sn, cs, sk, ck = -sin(ph), cos(ph), sin(k), cos(k)
  for c = 0, w - 1 do
    local m = cd + sd * sn
    sn, cs = sn * ck + cs * sk, cs * ck - sn * sk
    local l = m >= 0 and lf or lb
    if m < 0 then m = -m end
    local h = (IN[c // 2] * 6.4 * m + 0.5) // 1
    if l ~= cur then
      if cur >= 0 then screen.fill() end
      screen.level(l)
      cur = l
    end
    screen.rect(x + c, cy - h, 1, 2 * h + 1)
  end
  screen.fill()
end
-- ECHO: a hall. The first frame is the sound now. Each frame further in is
-- one echo: as much dimmer as the feedback says, and lit by the sound of
-- one, two, three echo times ago, so a hit steps into the hall at the
-- delay's own time. The frames stand closer for a short time.
M.FX.PIC[7] = function(x, w, a, r, ph, T)
  local F = M.FX
  local cy = F.CY
  local p = sqrt(a)
  local fb = 0.8 * p
  local tf = 0.03 * 40 ^ r * 15            -- the echo's time in frames
  local q = 0.84 - 0.3 * r
  local vx = x + floor(w * 0.7)
  local g, s, n = 1, 1, 0
  while g > 0.04 and 11 * s >= 1.5 do
    local x0, x1 = vx - floor((vx - x) * s + 0.5), vx + floor((x + w - 1 - vx) * s + 0.5)
    local hh = floor(11 * s + 0.5)
    local lag = floor(n * tf + 0.5)
    local snd = lag < F.NX and F.IN[lag] or F.at(lag)
    screen.level(T[F.tw(F.tw(1, 4, g), 15, g * snd)])
    screen.rect(x0, cy - hh, x1 - x0 + 1, 1)
    screen.rect(x0, cy + hh, x1 - x0 + 1, 1)
    screen.rect(x0, cy - hh + 1, 1, 2 * hh - 1)
    screen.rect(x1, cy - hh + 1, 1, 2 * hh - 1)
    screen.fill()
    n = n + 1
    g = n == 1 and p or g * fb
    s = s * q
  end
end
-- PITCH: pendulums. The first is the sound: it swings once in two
-- seconds. The copy's pendulum swings as much faster as its step is high
-- (twice for an octave up, half for an octave down), and is shorter for
-- it. Above the amount's middle the dry one dims and the feedback stacks
-- the step again: a third pendulum, a step further. Each bob leaves a
-- ghost where it was a frame ago.
function M.FX.pend(px, len, th, dth, sw, lr, lb, rb)
  if lb <= 0 then return end
  local top = M.FX.CY - 11
  for pass = 1, 3 do
    local an = sw * sin(th - (3 - pass) * dth)
    local bx, by = px + floor(len * sin(an) + 0.5), top + floor(len * cos(an) + 0.5)
    if pass == 3 and lr > 0 then
      screen.level(lr)
      local n = by - top - rb
      for i = 1, n do screen.rect(px + floor((bx - px) * i / (n + rb) + 0.5), top + i, 1, 1) end
      screen.fill()
    end
    screen.level(pass == 3 and lb or max(1, lb * pass // 5))
    if rb > 1 then screen.rect(bx - rb + 1, by - rb, 2 * rb - 1, 2 * rb + 1) end
    screen.rect(bx - rb, by - rb + 1, 2 * rb + 1, 2 * rb - 1)
    screen.fill()
  end
end
M.FX.PIC[8] = function(x, w, a, r, ph, T)
  local F = M.FX
  local k = F.STEP_R[floor(r * 7 + 0.5) + 1]
  local big = w > 58
  local gap = w * 0.29
  local px = x + floor(w * 0.5 - gap + 0.5)
  local sw = big and 0.62 or 0.3
  local lit = 0.5 + 0.5 * F.ls
  local g0, g1, g2 = min(1, 2 - 2 * a), sqrt(a), max(a - 0.5, 0) * 1.8
  -- the beam they hang from
  screen.level(T[3])
  screen.rect(x + 2, F.CY - 11, w - 4, 1)
  screen.fill()
  F.pend(px, 13, ph, F.spd, sw, T[F.tw(2, 8, g0)], T[F.tw(3, 11, g0 * lit)], big and 3 or 2)
  F.pend(px + floor(gap + 0.5), floor(clamp(13 * k ^ -0.5, 6, 18) + 0.5), F.a2, min(F.spd * k, 1.1), sw,
    T[F.tw(1, 10, g1)], T[F.tw(0, 15, g1 * (0.6 + 0.4 * lit))], (k > 1.9 and 2 or (k < 0.6 and 4 or 3)) - (big and 0 or 1))
  if g2 > 0 then
    F.pend(px + floor(2 * gap + 0.5), floor(clamp(13 / k, 5, 18) + 0.5), F.a3, min(F.spd * k * k, 1.3), sw,
      T[F.tw(0, 6, g2)], T[F.tw(0, 12, g2 * lit)], (k > 1.4 and 2 or (k < 0.7 and 4 or 3)) - (big and 0 or 1))
  end
end
-- SHIFT: a barber pole. Every frequency moves up by the same hertz, and
-- with the feedback it climbs again and again: stripes that run one way
-- for ever, faster for more hertz. The pole is the sound (its light is
-- the level). Above the amount's middle the dry sound leaves and a second
-- set of stripes runs between the first.
M.FX.PIC[9] = function(x, w, a, r, ph, T)
  local F, OFFS, SHADE = M.FX, M.FX.OFFS, M.FX.SHADE
  local cy = F.CY
  local lit = 0.3 + 0.7 * F.ls
  local dry = min(1, 2 - 2 * a) * lit
  local o = floor(ph)
  -- the pole: three bands, the middle one the nearest
  screen.level(T[F.tw(1, 3, dry)])
  screen.rect(x, cy - 8, w, 17)
  screen.fill()
  screen.level(T[F.tw(1, 5, dry)])
  screen.rect(x, cy - 5, w, 11)
  screen.fill()
  screen.level(T[F.tw(1, 8, dry)])
  screen.rect(x, cy - 2, w, 5)
  screen.fill()
  local p = sqrt(a) * lit
  if p <= 0 then return end
  for pass = 1, (a > 0.5) and 2 or 1 do
    local f = pass == 1 and p or (a - 0.5) * 1.4 * lit
    for band = 1, pass == 1 and 4 or 2 do
      local sh = band == 1 and 15 or (band == 2 and 10 or (band == 3 and 5 or 3))
      local l = T[F.tw(band == 1 and 4 or (band == 2 and 3 or 1), sh, f)]
      screen.level(l)
      for dy = -8, 8 do
        if SHADE[dy] == sh then
          local xs = (o + OFFS[dy] + (pass - 1) * 8) % 16 - 16
          while xs < w do
            local x0, x1 = max(xs, 0), min(xs + (pass == 1 and 5 or 2), w)
            if x1 > x0 then screen.rect(x + x0, cy + dy, x1 - x0, 1) end
            xs = xs + 16
          end
        end
      end
      screen.fill()
    end
  end
end
-- VOWEL: a mouth. The jaw is as open as the first formant is high and the
-- lips as wide as the second: U small and round, O taller, A wide open, E
-- wide and half shut, I a wide slit. It moves with the sound, and the
-- sound that passes it is the bars between the lips. The lips are as
-- bright as the amount.
M.FX.PIC[10] = function(x, w, a, r, ph, T)
  local F, IN, PROF = M.FX, M.FX.IN, M.FX.PROF
  local cy = F.CY
  local cx = x + w // 2
  local sc = w / 82
  local q = r * 4
  local i = min(floor(q), 3)
  local W = floor((F.VW[i + 1] + (F.VW[i + 2] - F.VW[i + 1]) * (q - i)) * sc + 0.5)
  local H = (F.VH[i + 1] + (F.VH[i + 2] - F.VH[i + 1]) * (q - i)) * (w > 58 and 1 or 0.6)
  H = max(1, H * (0.3 + 0.7 * F.ls))
  -- the sound between the lips
  screen.level(T[10])
  for j = (cx - W - x + 1) // 2, (cx + W - x) // 2 do
    local dx = abs(x + 2 * j - cx)
    if dx < W then
      local e = floor(H * PROF[dx * 128 // W] + 0.5) - 1
      local h = min(floor(IN[j] * 11 + 0.5), e)
      if h >= 0 then screen.rect(x + 2 * j, cy - h, 1, 2 * h + 1) end
    end
  end
  screen.fill()
  -- the lips: the upper one with its bow (two rises and a dip between
  -- them), the lower one full
  screen.level(T[F.tw(3, 15, sqrt(a))])
  local tu, tl = w > 58 and 3 or 1.5, w > 58 and 3 or 1.6
  for dx = -W - 2, W + 2 do
    local ad = abs(dx)
    local e = ad < W and floor(H * PROF[ad * 128 // W] + 0.5) or 0
    local u = PROF[ad * 128 // (W + 3)]
    local bow = 3 * ad < W and 0.55 + 0.45 * 3 * ad / W or 1
    local a1 = floor(tu * u * bow + 0.5)
    local a2 = floor(tl * u + 0.5)
    if ad > W then a1, a2 = 0, 0 end
    screen.rect(cx + dx, cy - e - a1, 1, a1 + 1)
    if e > 0 or a2 > 0 then screen.rect(cx + dx, cy + e + (e > 0 and 0 or 1), 1, a2 + (e > 0 and 1 or 0)) end
  end
  screen.fill()
end
-- one picture at a gain of g sixteenths
function M.FX.draw(fx, x, w, a, r, ph, g)
  if g <= 0 then return end
  M.FX.PIC[fx](x, w, a, r, ph, M.FX.LUT[g])
end
local function body_EFFECT(frame)
  local F = M.FX
  local fx1 = floor(tp("effect", 1) + 0.5)
  local fx2 = floor(tp("effect2", 1) + 0.5)
  local t = cur_track()
  local live = track_sounds(t)
  local runs = live and M.flows()
  local hand = C.alt and 2 or 1
  local PH, CUR, OLD, AT = F.PH[t], F.CUR[t], F.OLD[t], F.AT[t]
  local seen = frame - F.SEEN[t]
  F.SEEN[t] = frame
  -- THE SLOT IN THE HAND OPENS: the two stages trade their widths in three
  -- frames. A page you come back to stands as the hand says.
  if hand ~= F.hand then F.hand, F.hand_at, F.pos_from = hand, frame, F.pos end
  if U.still or seen > 8 or seen < 0 then F.hand_at = -99 end
  F.pos = F.pos_from + (hand - 1 - F.pos_from) * U.ease(3, min(3, frame - F.hand_at + 1))
  F.W[1] = floor(F.BIG - (F.BIG - F.SMALL) * F.pos + 0.5)
  F.W[2] = F.BIG + F.SMALL - F.W[1]
  F.X0[2] = 2 + F.W[1] + F.GAP
  -- the title row: each slot's type above its stage. The slot in the hand
  -- is the chip, the other one a tag, an off slot a dim tag. (U.title
  -- starts the row: without it the chip took a new fade slot every frame,
  -- so the kit's fade table grew by an entry a frame and the chip's slot
  -- walked into the other objects' slots. Found in the 128th change.)
  U.title()
  for s = 1, 2 do
    local fx = s == 1 and fx1 or fx2
    local name = params:string(C.tid(s == 1 and "effect" or "effect2"))
    U.tx = F.X0[s]
    if fx <= 1 then U.t_tag(name, U.LAB)
    elseif s == hand then U.t_chip(name, live)
    else U.t_tag(name, U.VAL) end
  end
  -- the stage and the floor follow what is HEARD: STOP and the MASTER
  -- throw lay the machines dim and still too, as a silent track (the
  -- title's chip keeps the kit's law, the track's own state)
  F.listen(runs)
  F.lv = runs and F.IN[0] or 0
  -- a track that starts or stops being heard fades (THE FADE)
  local kl = U.fade(U.SLOT.DIM + 10 + t, runs)
  for s = 1, 2 do
    local fx = clamp(s == 1 and fx1 or fx2, 1, #F.PIC)
    local aid, rid = C.tid(F.AID[s]), C.tid(F.RID[s])
    local a = clamp(pget(aid, 0.5), 0, 1)
    local r = clamp(pget(rid, 0.5), 0, 1)
    local x0, w = F.X0[s], F.W[s]
    local hd = s == hand
    -- the slot's own motion runs only while the track is heard. RESON's
    -- ring rises with the sound and falls in its own decay; the mouth and
    -- the wheels' light fall in a third of a second
    local EN, LS, P2, P3 = F.EN[t], F.LS[t], F.P2[t], F.P3[t]
    if runs and seen > 0 and not U.still then
      local n = min(seen, 2)
      local sp = F.speed(fx, r)
      PH[s] = (PH[s] + n * sp) % (fx == 9 and 48 or 2 * PI)
      if fx == 8 then
        local k = F.STEP_R[floor(r * 7 + 0.5) + 1]
        P2[s] = (P2[s] + n * min(sp * k, 1.1)) % (2 * PI)
        P3[s] = (P3[s] + n * min(sp * k * k, 1.3)) % (2 * PI)
      end
      EN[s] = max(F.lv, EN[s] * 0.001 ^ (1 / (15 * (0.05 + 3 * a * a))))
      LS[s] = max(F.lv, LS[s] * 0.7)
    elseif not runs then EN[s], LS[s] = 0, 0
    elseif U.still then EN[s], LS[s] = F.lv, F.lv end
    F.e, F.ls, F.a2, F.a3, F.spd = EN[s], LS[s], P2[s], P3[s], F.speed(fx, r)
    -- the light: the hand's slot whole, the other one a step down, a silent
    -- track's dim
    local g = U.tween(3, hd and 16 or 11, kl)
    -- a type change crossfades the two pictures (THE FADE): the old one
    -- falls as the new one rises, the dimmer of the two drawn first. A page
    -- you come back to, and a track the focus lands on, show their type at
    -- once (each track keeps its own state).
    if fx ~= CUR[s] then
      OLD[s], CUR[s] = CUR[s], fx
      AT[s] = (U.still or seen > 8 or seen < 0 or OLD[s] == 0) and -99 or frame
    end
    local k, ph = frame - AT[s] + 1, PH[s]
    if U.still or k > 3 or k < 1 then
      F.draw(fx, x0, w, a, r, ph, g)
    elseif k <= 2 then
      F.draw(fx, x0, w, a, r, ph, U.tween(0, g, k))
      F.draw(OLD[s], x0, w, a, r, ph, U.tween(0, g, 4 - k))
    else
      F.draw(OLD[s], x0, w, a, r, ph, U.tween(0, g, 4 - k))
      F.draw(fx, x0, w, a, r, ph, U.tween(0, g, k))
    end
    -- the floor. The open stage: the slot's two knobs, each by its name in
    -- this type and its value in this type's unit; a value whose knob turns
    -- is a chip. The small stage: two bars.
    if fx > 1 then
      if hd then
        for k2 = 1, 2 do
          local str = k2 == 1 and F.amt_word(fx, a) or F.rate_word(fx, r)
          local name = (k2 == 1 and F.AN or F.RN)[fx]
          -- (the rate's value ends 3 px inside the stage, so its chip ends
          -- on the stage's last column: it ran 3 px past it, off the
          -- screen on slot 2)
          local bx = k2 == 1 and x0 or x0 + w - 3 - text_w(name, 1) - 4 - text_w(str, 1)
          ptext(name, bx, 48, 1, runs and U.LAB or U.RAIL)
          bx = bx + text_w(name, 1) + 4
          if is_turning(k2 == 1 and aid or rid) then
            U.chip(str, bx - 3, 46, U.HAND)     -- (a pixel clear of its name)
          else ptext(str, bx, 48, 1, runs and U.VAL or U.LAB) end
        end
      else
        for k2 = 1, 2 do
          local bx = x0 + (k2 - 1) * 18
          U.R(bx, 50, 16, 1, U.RAIL)
          U.R(bx, 49, floor((k2 == 1 and a or r) * 16 + 0.5), 3, U.LAB)
        end
      end
    end
  end
  -- the slots are in series
  ptext_c(F.SEP, 2 + F.W[1] + F.GAP // 2, 31, 1, runs and U.LAB or U.RAIL)
end

-- ============================================================================
-- 6 · DELAY / REVERB — the two shared effects (doc/dev/ui-design.md 3.5, the
--     ninety-ninth change). The title row: the time or the decay as a chip
--     (a dim tag at wet 0), the throws as quiet words at HAND, THE CHAIN.
--     The stage: the echoes, or four rooms as wide as the screen. The floor:
--     THE SENDS ROW, who feeds the effect. A picture moves only while a track
--     that sends is sounding. (Fields of M.SP: this file is at Lua's limit of
--     200 locals.)
-- ============================================================================
M.SP = { BASE = 44, X0 = 4, PPS = 60,
  DLY = { "fx_dly", "t2_fx_dly", "t3_fx_dly", "t4_fx_dly" },
  REV = { "fx_rev", "t2_fx_rev", "t3_fx_rev", "t4_fx_rev" },
  HINT = "NO SEND - K3+E2",
  -- THE SEND's sentence (the 122nd change): SAYS[base][track][percent], built once
  SAYS = { fx_dly = {}, fx_rev = {} },
  GAP = { 4, 3, 2, 1 }, PERIOD = 14 }
for base, word in pairs({ fx_dly = " INTO DELAY ", fx_rev = " INTO REVERB " }) do
  for n = 1, 4 do
    M.SP.SAYS[base][n] = {}
    for v = 0, 100 do M.SP.SAYS[base][n][v] = "T" .. n .. word .. v .. "%" end
  end
end
-- the track THE SEND holds on this page (K3 held), or nil
function M.SP.hand()
  local p = C.pick
  if p and p.kind == "SEND" and p.page == C.page then return p.sel end
  return nil
end
-- THE SEND drawn: the page stays as it is (its stage answers the send as it
-- turns), the floor's row holds the track in the hand, and the title row
-- says what E2 has set
function M.SP.pick(p)
  C.say_text = nil     -- (the hand's sentence takes the say's place)
  local v = pget(C.tid_n and C.tid_n(p.sel, p.base) or p.base, 0)
  U.say_band(M.SP.SAYS[p.base][p.sel][clamp(floor(v * 100 + 0.5), 0, 100)], U.HAND)
end
-- no track sends into the effect
function M.SP.no_send(ids)
  for n = 1, 4 do if pget(ids[n], 0) > 0.005 then return false end end
  return true
end
-- a track that sends into it is sounding
function M.SP.fed(ids)
  for n = 1, 4 do
    if pget(ids[n], 0) > 0.01 and track_sounds(n) then return true end
  end
  return false
end
local function body_DELAY(frame)
  local S = M.SP
  local emix = pget("delay_mix", 0)
  local live = emix > 0.005
  local mem = C.throw_mem or {}
  local sync = floor(pget("delay_sync", 1) + 0.5)
  local time = pget("delay_time", 0.3)
  U.title()
  U.t_chip(sync > 1 and params:string("delay_sync") or U.ms(time), live)
  if mem.INF then U.t_word("INF", U.HAND) end
  if mem.KILL then U.t_word("KILL", U.HAND) end
  if pget("dly_rev", 0) > 0.005 then U.t_word(">REV") end
  U.chain("D", M.flows())
  -- the base line, a tick at each second
  local nosend = live and S.no_send(S.DLY)
  U.hl(S.X0, 124, S.BASE, (live and not nosend) and U.RAIL or U.HAIR)
  for k = 1, 2 do U.R(S.X0 + k * S.PPS, S.BASE + 1, 1, 2, nosend and U.HAIR or U.RAIL) end
  U.sends_row(S.DLY, cur_track(), track_sounds, live, S.hand())
  if not live then                      -- wet 0: a stub of an onset, dim
    U.R(S.X0, S.BASE - 4, 2, 4, U.RAIL)
    return
  end
  -- up with nothing sent into it: no echoes to draw, the invitation on a
  -- hair line (the 112th change; the bars cut through the words)
  if nosend then
    U.hl(S.X0, 124, 33, U.HAIR)
    U.invite(S.HINT)
    return
  end
  local fed = S.fed(S.DLY)
  -- the echoes brighten as a feed starts and dim as it stops (THE FADE)
  local kf = U.fade(U.SLOT.FED, fed)
  -- the onset and the echo taps: spaced by the time, falling by the ACTUAL
  -- feedback coefficient (the knob is curved through ctx.delay_fb_curve, so
  -- the taps match what you hear)
  U.R(S.X0, S.BASE - 20, 2, 20, U.tween(U.LAB, U.HAND, kf))
  local sp = max(time * S.PPS, 6)
  local fbk = pget("delay_fb", 0.3)
  local fb = max(C.delay_fb_curve and C.delay_fb_curve(fbk) or fbk, 0.05)
  local h = 20 * (0.4 + emix * 0.6)
  -- the light walks the echoes at the delay's own time while it is fed
  local lit = fed and (floor(frame / max(1, time * FPS)) % 8) + 1 or 0
  local x, k = S.X0 + sp, 1
  while x <= 124 and h >= 1.5 do
    local l = k == lit and U.HAND or U.tween(U.LAB, U.VAL, kf)
    local hh = floor(h + 0.5)
    U.R(floor(x), S.BASE - hh, 2, hh, l)
    h = h * fb
    x = x + sp
    k = k + 1
  end
end

-- REVERB: FOUR ROOMS as wide as the screen (the four squares of the 18th
-- change, doc/dev/space-plan.md 12.2, on the screen's shape). The room spreads a
-- sound in four steps, and each step turns every echo into eight: each room
-- is denser than the one inside it.
--   SIZE   is the size of the rooms
--   DECAY  is how long a room glows after the pulse reached it
--   DAMP   is a second dim line on the outer two
-- The inner room is the brightest: a ring's top level falls by 2 for each
-- step out. A pulse leaves the middle only while a track that sends is
-- sounding. The shimmer is motes that climb through the room.
local function body_REVERB(frame)
  local S = M.SP
  local vmix = pget("rev_mix", 0)
  local live = vmix > 0.005
  local mem = C.throw_mem or {}
  local decay = pget("rev_decay", 2)
  local shim = pget("shimmer", 0)
  U.title()
  U.t_chip(U.secs(decay), live)
  if mem.WASH then U.t_word("WASH", U.HAND) end
  if mem.BLOOM then U.t_word("BLOOM", U.HAND)
  elseif shim > 0.01 then U.t_word("SHIM") end
  U.chain("R", M.flows())
  U.sends_row(S.REV, cur_track(), track_sounds, live, S.hand())
  local size = clamp((pget("rev_size", 1) - 0.5) / 4.5, 0, 1)
  local hw4, hh4 = 34 + floor(size * 28 + 0.5), 6 + floor(size * 5 + 0.5)
  local damp = pget("rev_damp", 0.3)
  local tau = max(decay, 0.1) * FPS / 6.9     -- frames for one e-fold
  local fed = live and S.fed(S.REV)
  -- up with nothing sent into it: the rooms at HAIR behind the invitation
  -- (the 112th change)
  local nosend = live and S.no_send(S.REV)
  local p = frame % S.PERIOD
  for k = 1, 4 do
    local hw, hh = floor(hw4 * k / 4 + 0.5), max(1, floor(hh4 * k / 4 + 0.5))
    local top = U.HAND - 2 * (k - 1)
    local lv = (live and not nosend) and U.LAB - (k > 2 and 1 or 0) or U.HAIR
    if fed then
      local age = (p - 2 * k) % S.PERIOD          -- frames since the pulse reached this room
      lv = max(U.RAIL, floor(U.RAIL + (top - U.RAIL) * (0.25 + 0.75 * vmix) * exp(-age / tau) + 0.5))
    end
    local gap = S.GAP[k]
    screen.level(lv)
    for d = -hw, hw - 1, gap do
      screen.rect(64 + d, 33 - hh, 1, 1)
      screen.rect(64 - d, 33 + hh, 1, 1)
    end
    for d = -hh, hh - 1, gap do
      screen.rect(64 + hw, 33 + d, 1, 1)
      screen.rect(64 - hw, 33 - d, 1, 1)
    end
    screen.fill()
    if damp > 0.5 and k > 2 and live and not nosend then    -- a dark room: a second dim line
      screen.level(U.RAIL)
      for d = -hw + 2, hw - 3, gap + 1 do
        screen.rect(64 + d, 33 - hh + 1, 1, 1)
        screen.rect(64 - d, 33 + hh - 1, 1, 1)
      end
      screen.fill()
    end
  end
  -- the point the sound enters at
  U.R(63, 32, 2, 2, fed and U.HAND or (live and U.LAB or U.RAIL))
  -- the shimmer: motes that climb through the room
  if live and not nosend and shim > 0.01 then
    local spd = 0.4 + value_norm("shimmer_pitch", pget("shimmer_pitch", 12)) * 1.4
    screen.level(fed and U.VAL or U.LAB)
    for i = 1, 3 + floor(shim * 9) do
      local mx = 64 - hw4 + floor(hash(i, 3, 0) * 2 * hw4)
      local ph = fed and floor((frame * spd + hash(i, 5, 0) * 100) % (2 * hh4)) or floor(hash(i, 5, 0) * 2 * hh4)
      screen.rect(mx, 33 + hh4 - ph, 1, 1)
    end
    screen.fill()
  end
  if nosend then U.invite(S.HINT) end
end

-- ============================================================================
-- 8 · MASTER (the page MIX) — the console on THE ROW LAW: IN with its two
--     ways out as words and a stereo meter, ENG and TAPE with what each
--     holds and its REAL gain, the crossfade handle between their two bars,
--     OUT with a stereo meter and the level bar (doc/dev/ui-design.md, 3.6).
-- ============================================================================
-- a stereo pair at the meter's law (sqrt), with its peak pips that fall
-- slowly. k is the pair's first slot in vu_peak.
M.vu_l, M.vu_r = 0, 0
local function vu_pair(amp, k, newframe)
  local l, r = sqrt(clamp(amp[1], 0, 1)), sqrt(clamp(amp[2], 0, 1))
  if newframe then
    vu_peak[k] = max(l, vu_peak[k] - 0.0045)
    vu_peak[k + 1] = max(r, vu_peak[k + 1] - 0.0045)
  end
  M.vu_l, M.vu_r = l, r
end

-- MASTER with K1 held (the seventieth change; a diagram since the 116th): the
-- input's two ways to the output. The user heard the input pass through and
-- could not tell how (doc/dev/ux-feedback.md, item 35). MON is the norns's own
-- monitor: it runs with or without a script. DRY is four's dry/wet: the input
-- as it comes, mixed with what four plays. IN branches into the two paths and
-- they join at OUT; a path is lit while it is up, and its level is a bar on
-- it. With both up the input is heard twice, 6 ms apart (the limiter's
-- delay): OUT says 2X. Neither path has a filter or an effect on it, and the
-- diagram draws none.
M.MI = { ROWS = { { "MON", "NORNS", 19 }, { "DRY", "FOUR", 37 } }, X0 = 16, X1 = 106,
  BX = 54, BW = 46, TWICE = "2X" }
function M.mix_input(frame)
  local U, I = C.ui, M.MI
  local newframe = C.frame ~= vu_last_frame
  vu_pair(amp_in, 1, newframe)
  if newframe then vu_last_frame = C.frame end
  local inl = M.vu_l > 0.01 or M.vu_r > 0.01
  local p = params.lookup["monitor_level"] and params:lookup_param("monitor_level")
  local cs = p and p.controlspec
  local mon = (cs and cs.unmap) and cs:unmap(params:get("monitor_level"))
    or pget("monitor_level", 0)
  mon = clamp(mon, 0, 1)
  local dry = sqrt(clamp(1 - pget("dry_wet", 0.5), 0, 1))
  local turn = C.frame <= (C.flash_until or -1) and C.flash_id
  -- IN, and its stem into the branch
  ptext("IN", 2, 26, 1, inl and U.HAND or U.VAL)
  U.hl(11, I.X0, 28, U.LAB)
  local any = false
  for i = 1, 2 do
    local r = I.ROWS[i]
    local y = r[3]
    local v = i == 1 and mon or dry
    local up = v > 0.001
    if up then any = true end
    local hand = turn == (i == 1 and "monitor_level" or "dry_wet")
    local l = up and U.LAB or U.RAIL
    -- the branch, the path, the join
    U.vl(I.X0, min(y, 28), max(y, 28), l)
    U.hl(I.X0, I.X1, y, l)
    U.vl(I.X1, min(y, 28), max(y, 28), l)
    -- the path's name over it, and its level as a bar on it
    ptext(r[1], I.X0 + 4, y - 7, 1, hand and U.HAND or (up and U.VAL or U.LAB))
    ptext(r[2], I.X0 + 22, y - 7, 1, up and U.LAB or U.RAIL)
    U.R(I.BX, y - 1, I.BW, 3, U.HAIR)
    if up then U.R(I.BX, y - 1, max(1, floor(v * I.BW + 0.5)), 3, hand and U.HAND or U.VAL) end
  end
  -- OUT, where they join
  U.hl(I.X1, 112, 28, any and U.LAB or U.RAIL)
  ptext("OUT", 113, 26, 1, any and U.VAL or U.LAB)
  if mon > 0.001 and dry > 0.001 then ptext(I.TWICE, 115, 34, 1, U.HAND) end
end

-- the take or the loop as one 1 px line, its loudness over the strip (MASTER)
function M.MI.line(bins, x0, x1, ym, lo, span, l)
  local n = #bins
  local w = x1 - x0
  local per = span * (n - 1) / w
  local prev
  screen.level(l)
  for x = x0, x1 do
    local i0 = floor((lo + (x - x0) / w * span) * (n - 1)) + 1
    local a = bins[i0] or 0
    if per > 1 then
      for i = i0 + 1, min(n, floor(i0 + per)) do
        local b = bins[i]
        if b > a then a = b end
      end
    end
    local h = floor(sqrt(min(a * 2, 1)) * 3 + 0.5)
    local y = ym - h
    local y0 = prev and min(prev, y) or y
    local y1 = prev and max(prev, y) or y
    screen.rect(x, y0, 1, y1 - y0 + 1)
    prev = y
  end
  screen.fill()
end

-- MASTER at rest (the 116th change): four rows, one level bar style in the
-- right column. IN: its two ways out as words, its meter. ENG and TAPE: what
-- each holds as a 1 px line with its head, and its REAL gain (the ONE law,
-- C.mix_gains). The crossfade is one fader between them, in the column the
-- pan has on TRACKS: up is the engine, down the tape. OUT: its level and
-- meter.
local function body_MIX(frame)
  if C.alt then return M.mix_input(frame) end
  local U = C.ui
  local SX, BX, BW = U.COL.STRIP, U.COL.BAR, U.COL.BAR_W
  local SW = U.COL.STRIP_W
  local mixv = clamp(pget("mix", 0.5), 0, 1)
  local eng_g, tape_g = C.mix_gains()
  local eng_on = pget("mode", 5) ~= 1 and eng_g > 0.001 and C.wave_any
  local tape_on = C.twave_any and tape_g > 0.001
  local newframe = C.frame ~= vu_last_frame
  -- IN
  vu_pair(amp_in, 1, newframe)
  local inl = M.vu_l > 0.01 or M.vu_r > 0.01
  ptext("IN", 3, 12, 1, inl and U.VAL or U.LAB)
  ptext("MON", SX, 12, 1, pget("monitor_level", 0) > 0.001 and U.VAL or U.RAIL)
  ptext("DRY", SX + 19, 12, 1, pget("dry_wet", 0.5) < 0.999 and U.VAL or U.RAIL)
  U.level_bar(BX, 12, BW, nil, floor(max(M.vu_l, M.vu_r) * BW + 0.5))
  -- ENG
  local y = 22
  ptext("ENG", 3, y, 1, eng_g > 0.001 and U.VAL or U.RAIL)
  if C.wave_any then
    M.MI.line(wave, SX, SX + SW - 1, y + 3, 0, max(M.TK.mat_hi(wave), 0.001),
      eng_on and U.LAB or U.RAIL)
    if eng_on then
      U.R(SX + floor(clamp(C.play_phase / max(M.TK.mat_hi(wave), 0.001), 0, 1) * (SW - 1)),
        y - 1, 1, 7, U.HAND)
    end
  else
    U.R(SX, y + 2, SW, 1, U.HAIR)
  end
  U.level_bar(BX, y, BW, nil, floor(clamp(eng_g, 0, 1) * BW + 0.5))
  -- TAPE: the loop, as the TAPE page shows it
  y = 32
  local ttd = C.tape_deck
  local tvlo, tvspan = deck_view(pget("loop_start", 0), pget("loop_end", 1),
    ttd and ttd.mat_lo, ttd and ttd.mat_hi, C.TAPE_LEN or 60)
  ptext("TAPE", 3, y, 1, tape_g > 0.001 and U.VAL or U.RAIL)
  if C.twave_any then
    M.MI.line(twave, SX, SX + SW - 1, y + 3, tvlo, tvspan, tape_on and U.LAB or U.RAIL)
    local hx = view_x(clamp(C.tape_phase, 0, 1), SX, SX + SW - 1, tvlo, tvspan)
    if hx then U.R(floor(hx), y - 1, 1, 7, tape_on and U.HAND or U.LAB) end
  else
    U.R(SX, y + 2, SW, 1, U.HAIR)
  end
  U.level_bar(BX, y, BW, nil, floor(clamp(tape_g, 0, 1) * BW + 0.5))
  -- THE CROSSFADE: one fader between the two rows it feeds (the handle stays
  -- put in STOP: settings held)
  local fx = U.COL.PAN + 3
  U.vl(fx, 21, 38, U.RAIL)
  local hy = 21 + floor(mixv * 15 + 0.5)
  U.R(fx - 2, hy, 5, 3, U.HAND)
  -- OUT
  vu_pair(amp_out, 3, newframe)
  if newframe then vu_last_frame = C.frame end
  y = 42
  ptext("OUT", 3, y, 1, U.VAL)
  local ol = pget("out_level", 1) / 1.5
  U.level_bar(BX, y, BW, floor(ol * BW + 0.5), floor(max(M.vu_l, M.vu_r) * BW + 0.5),
    floor(BW / 1.5 + 0.5), true)
end

-- ============================================================================
-- 9 · PADS — the take as eight tiles (doc/dev/ui-design.md 3.7, the hundred and
--     first change). The title row: the chip PAD n with its sound lock, CHOP
--     or AUTO, KEYS (a chip while the keys play the pads) and the voice pips.
--     The tiles have the real edges (the cuts after a chop), a tile is at
--     HAND for the one frame of its hit and at VAL while it rings, and the
--     cursor is framed. Under them the pad numbers and the slice voice's line,
--     and the sequencer's row on the floor at all times. (Fields of M.PD:
--     this file is at Lua's limit of 200 locals.)
-- ============================================================================
M.PD = { X0 = 4, W = 120, NAME = {}, LOCK = { [0] = {}, [1] = {} }, NUM = {},
  hit = {}, at = {}, CHOP = "CHOP", AUTO = "AUTO" }
for i = 0, 7 do M.PD.NAME[i] = "PAD " .. (i + 1); M.PD.hit[i] = false end
for t = 0, 1 do
  for p = -48, 48 do
    M.PD.LOCK[t][p] = (t == 1 and "SLICE" or "GRAIN") .. (p ~= 0 and ((p > 0 and " +" or " ") .. p) or "")
  end
end
for i = 1, 16 do M.PD.NUM[i] = tostring(i) end
-- tile i's two edges, 0..1 of the window: the cuts after a chop, else eighths
function M.PD.edges(i, wlo, wspan)
  local cuts = C.pad_cuts
  if cuts and #cuts >= 9 then
    return clamp((cuts[i + 1] - wlo) / wspan, 0, 1), clamp((cuts[i + 2] - wlo) / wspan, 0, 1)
  end
  return i / 8, (i + 1) / 8
end
local function body_PADS(frame)
  local P = M.PD
  for i = 0, 7 do pad_lit[i] = false end
  local used = 0
  for _, padi in pairs(C.pad_held) do
    pad_lit[padi] = true
    used = used + 1
  end
  local cur = clamp(floor((C.pad_cursor or 0) + 0.5), 0, 7)
  -- the title row
  U.title()
  U.t_chip(P.NAME[cur], true)
  local cp = clamp(floor((C.pad_pitch and C.pad_pitch[cur] or 0) + 0.5), -48, 48)
  U.t_word(P.LOCK[(C.pad_type and C.pad_type[cur] or 0) == 1 and 1 or 0][cp], U.VAL)
  if C.pad_notes then U.t_word(P.AUTO) elseif C.pad_cuts then U.t_word(P.CHOP) end
  local nv = clamp(floor(pget("voices", 8) + 0.5), 1, 16)
  for i = 1, nv do U.R(127 - (nv - i + 1) * 2, 13, 1, 5, i <= used and U.HAND or U.RAIL) end
  local kx = 127 - nv * 2 - 4 - text_w("KEYS", 1)
  if pget("pad_input", 0) == 1 then
    U.R(kx - 3, 11, text_w("KEYS", 1) + 6, 9, U.VAL)
    ptext("KEYS", kx, 13, 1, 0)
  else
    ptext("KEYS", kx, 13, 1, U.RAIL)
  end
  if not C.wave_any and pget("rec", 0) == 0 then
    U.invite("EMPTY - K2 REC")
    return
  end
  local wlo, _, wspan = window_bounds()
  local bx0, bw = P.X0, P.W
  for i = 0, 7 do
    local e0, e1 = P.edges(i, wlo, wspan)
    local tx0 = bx0 + floor(e0 * bw + 0.5)
    local tx1 = bx0 + floor(e1 * bw + 0.5) - 2
    if tx1 >= tx0 then
      local lit = pad_lit[i]
      -- the hit: the first frame a pad sounds is white, then VAL while it rings
      -- (kept by the frame: a redraw between two frames keeps the hit white)
      if lit and not P.hit[i] then P.at[i] = frame end
      P.hit[i] = lit
      local first = lit and P.at[i] == frame
      local here = i == cur
      if lit then
        U.R(tx0, 23, tx1 - tx0 + 1, 18, (first or here) and U.HAND or U.VAL)
        screen.level(0)
      else
        U.R(tx0, 23, tx1 - tx0 + 1, 18, U.HAIR)
        screen.level(here and U.HAND or U.LAB)
      end
      -- the tile holds the slice its pad plays
      local s = C.pad_slice_of and C.pad_slice_of(i) or i
      local s0, s1 = P.edges(clamp(s, 0, 7), wlo, wspan)
      if tx1 - 1 > tx0 + 1 then
        wave_lane(wave, tx0 + 1, tx1 - 1, 32, 7, 1, 7, wlo + s0 * wspan, max((s1 - s0) * wspan, 0.0001))
      end
      if here then U.frame(tx0 - 1, 22, tx1 - tx0 + 3, 20, U.HAND) end
      if C.pad_pitch and (C.pad_pitch[i] or 0) ~= 0 then
        U.R(tx1 - 2, 24, 2, 2, lit and 0 or U.HAND)
      end
      local cx = floor((tx0 + tx1) / 2)
      ptext(P.NUM[s + 1] or "?", cx - 1, 45, 1, here and U.HAND or U.LAB)
      if (C.pad_type and C.pad_type[i] or 0) == 1 then
        U.R(tx0, 43, tx1 - tx0 + 1, 1, here and U.HAND or U.LAB)
      end
    end
  end
  -- the head
  if pget("mode", 5) ~= 1 then
    local ph = (clamp(C.play_phase, 0, 1) - wlo) / wspan
    if ph >= 0 and ph <= 1 then U.R(bx0 + floor(ph * bw), 22, 1, 20, U.HAND) end
  end
  -- the floor: the sequencer's row at all times, its steps across the
  -- tiles, the hits as bars, the rests as dots. Running, the step the clock
  -- is on is at HAND; stopped, the pattern waits dim.
  local seq = C.seq
  if seq then
    local run = pget("step_run", 0) == 1
    local n = clamp(floor(pget("step_len", 4) + 0.5), 1, 64)
    local sw = floor(120 / n)
    for st = 0, n - 1 do
      local x = 4 + st * sw
      local now = run and st == seq.step
      if seq.hits[st + 1] then
        U.R(x, now and 51 or 52, max(1, sw - 2), now and 3 or 2, now and U.HAND or (run and U.VAL or U.RAIL))
      else
        U.R(x + floor(sw / 2) - 1, 52, 1, 2, now and U.HAND or U.RAIL)
      end
    end
  end
end

-- ============================================================================
-- 10 · MOTION — the gesture loop (doc/dev/ui-design.md 3.8, the hundred and
--     second change). The title row: the loop's state as a chip (PLAY, REC,
--     or a dim STOP), the pass length as a quiet word, the loop's length.
--     Then three rows on THE ROW LAW, the lanes first and the eight
--     modulators after them, grouped by track (the 118th change), with a bar
--     at x 126 that shows where the three are in the stack. A lane: the cell
--     is the track its knob belongs to (empty for a shared knob), the word
--     its knob, the strip its curve over the loop. One needle, the loop's
--     head, crosses every lane. A modulator reads `LFO1 ~ CUT`: the cell is
--     its track, then its name, a glyph of its shape, the knob it moves, and
--     its wave as high as its depth with a dot that rides it. With nothing
--     recorded the title row asks `K2 ARM - THEN MOVE A KNOB`. (Fields of
--     M.MO: this file is at Lua's limit of 200 locals.)
-- ============================================================================
M.MO = { TRK = { "T1", "T2", "T3", "T4" }, Y = { 24, 34, 44 }, GX0 = 50, GX1 = 120, CELL = {}, LOOP = {},
  NAME = {}, OFF = "OFF", NONE = "--", SHARED = "", ARM = "MOVE A KNOB",
  EMPTY = "K2 ARM - THEN MOVE A KNOB", PID = {}, GLYPH = {} }
for k = 1, 8 do
  M.MO.NAME[k] = "LFO" .. k
  M.MO.PID[k] = { target = "lfo" .. k .. "_target", depth = "lfo" .. k .. "_depth",
    shape = "lfo" .. k .. "_shape", track = "lfo" .. k .. "_track",
    src = "lfo" .. k .. "_src" }
end
-- THE SHAPE GLYPHS: 7 x 5, one for each shape, as the pixels to light (built
-- once): SINE TRI SQUARE RAMP RANDOM ENV PRESS
do
  local G = {
    { ".#.....", "#.#....", "...#...", "....#.#", ".....#." },
    { "...#...", "..#.#..", ".#...#.", "#.....#", "......." },
    { "####...", "...#...", "...#...", "...#...", "...####" },
    { "....#..", "...##..", "..#.#..", ".#..#..", "#...#.." },
    { "..###..", "..#.#..", "###.#..", "....###", "......." },
    { ".#.....", "#.##...", "#...##.", "#.....#", "......." },
    { "...#...", "...#...", ".#####.", "..###..", "...#..." },
  }
  for s = 1, #G do
    local pts = {}
    for y = 1, 5 do
      for x = 1, 7 do
        if G[s][y]:sub(x, x) == "#" then pts[#pts + 1] = x - 1; pts[#pts + 1] = y - 1 end
      end
    end
    M.MO.GLYPH[s] = pts
  end
end
function M.MO.glyph(s, x, y, l)
  local pts = M.MO.GLYPH[s]
  if not pts then return end
  screen.level(l)
  for i = 1, #pts, 2 do screen.rect(x + pts[i], y + pts[i + 1], 1, 1) end
  screen.fill()
end
-- the cell of a lane: the track its knob belongs to, or nothing for a shared
-- one (worked out once for each id)
function M.MO.cell(id)
  local c = M.MO.CELL[id]
  if c then return c end
  local n = id:match("^t(%d)_")
  c = n or (params.lookup["t2_" .. id] and "1" or M.MO.SHARED)
  M.MO.CELL[id] = c
  return c
end
-- a modulator's row at text row y
local function lfo_row(k, y, selected)
  local L = C.lfo
  if not L then return end
  local O = M.MO
  local P = O.PID[k]
  local picked = L.TARGETS[floor(pget(P.target, 1) + 0.5) - 1]
  -- the knob it moves on its own track: nil when that track has no such knob
  local tid = picked and L.target_of(k)
  local depth = pget(P.depth, 0)
  local live = tid ~= nil and abs(depth) >= 0.001
  U.row_cell(U.TRACK[clamp(floor(pget(P.track, 1) + 0.5), 1, 4)], y, selected, live)
  local lvl = selected and U.VAL or (live and U.LAB + 1 or U.LAB)
  local shape = floor(pget(P.shape, 1) + 0.5)
  ptext(O.NAME[k], 12, y, 1, lvl)
  O.glyph(shape, 33, y, selected and U.HAND or (live and U.VAL or U.LAB))
  -- the knob, by its own word (the cell already says the track)
  local word = picked and (tid and (SHORT[picked] or "?") or O.NONE) or O.OFF
  ptext(word, 43, y, 1, picked and lvl or U.RAIL + 1)
  local gx0 = max(O.GX0, 43 + text_w(word, 1) + 4)
  -- does it also go out? The tag sits after the wave, and a wide one (>OUT)
  -- pulls the wave's end back
  local tag
  if floor(pget("out_src", 1) + 0.5) == k + 3 then
    local cc = pget("out_midi", 0) > 0
    local cv = pget("out_crow", 0) == 1
    if cc or cv then tag = cc and cv and ">OUT" or (cc and ">CC" or ">CV") end
  end
  local tx = tag and min(O.GX1 + 2, 124 - text_w(tag, 1)) or nil
  local m = L.mods[k]
  -- FOLLOW: an ENV that follows a track names it where the wave starts
  if live and shape == 6 then
    local src = floor(pget(P.src, 1) + 0.5)
    if src > 1 then
      local sw = L.SRC[src]
      ptext(sw, gx0, y, 1, lvl)
      gx0 = gx0 + text_w(sw, 1) + 2
    end
  end
  local w = (tx and min(O.GX1, tx - 3) or O.GX1) - gx0
  local mid = y + 2
  if not live then
    U.R(gx0, mid, w, 1, U.HAIR)
  else
    local a = max(1, abs(depth) * 4)
    local sg = depth < 0 and -1 or 1
    screen.level(selected and U.VAL or U.LAB + 1)
    local lv = shape == 6 and m.env or shape == 7 and L.press or nil
    if lv then                                -- ENV, PRESS: a level, as a bar
      screen.rect(gx0, mid - 1, max(1, floor(lv * w)), 3)
    else
      for x = 0, w do
        local ph = (x / w * 2) % 1
        local v = shape == 5 and (hash(floor(x / w * 6), k, 7) * 2 - 1)
          or L.wave(shape, ph)
        screen.rect(gx0 + x, floor(mid - v * a * sg + 0.5), 1, 1)
      end
    end
    screen.fill()
    -- the dot that rides it at its rate
    local v = lv and (lv * 2 - 1) or (m.out * 2 - 1)
    local dx = lv and gx0 + lv * w or gx0 + m.phase * w / 2
    U.R(floor(dx) - 1, floor(mid - v * a * sg + 0.5) - 1, 3, 3, U.HAND)
  end
  if tag then ptext(tag, tx, y, 1, 6) end
end

local function body_MOTION(frame)
  local O = M.MO
  local mo = C.motion
  local ll = mo.loop_len
  local ids = mo.lane_ids
  local nlane = #ids
  local armed = pget("motion_rec", 0) == 1
  local playing = pget("motion_play", 0) == 1
  local gx0, gx1 = O.GX0, O.GX1
  -- the selection over every row: 0 none, 1..nlane the lanes, then the
  -- eight modulators in their places, grouped by track
  local L = C.lfo
  local nlfo = L and L.N or 0
  if L then L.order() end
  local focus = floor(pget("mod_focus", 1) + 0.5)
  local sel = (focus > 1 and L) and nlane + L.POS[focus - 1]
    or clamp(floor(pget("motion_lane", 0) + 0.5), 0, nlane)
  -- the title row
  U.title()
  local bars = C.motion.BAR_NAMES[floor(pget("motion_bars", 1) + 0.5)] or "FREE"
  if nlane == 0 then
    if armed then
      U.t_chip("REC", false)
      U.t_word(O.ARM, U.VAL)
      U.t_state(bars, U.LAB)
    else
      -- nothing recorded: the row asks, and the modulators stand under it
      ptext_c(O.EMPTY, 64, 13, 1, U.VAL)
    end
  else
    if armed then U.t_chip("REC", true)
    elseif playing and ll > 0 then U.t_chip("PLAY", true)
    else U.t_chip("STOP", false) end
    U.t_word(bars)
    if ll > 0 then U.t_state(O.LOOP[min(600, floor(ll / FPS * 10 + 0.5))] or "", U.LAB) end
  end
  local nrow = nlane + nlfo
  local VIS = 3
  -- scroll: the window follows the selection so every row is reachable
  local off = 0
  if nrow > VIS then
    local fsel = sel > 0 and sel or 1
    off = clamp(fsel - VIS, 0, nrow - VIS)
    if fsel - 1 < off then off = fsel - 1 end
  end
  local lshown = clamp(nlane - off, 0, VIS)
  -- drawing length: the loop once set, else the furthest event so far
  local dl = ll
  if dl == 0 then
    for i = 1, nlane do
      local L = mo.lanes[ids[i]]
      if L.n > 0 and L.f[L.n] > dl then dl = L.f[L.n] end
    end
  end
  if dl < 1 then dl = 1 end
  -- events live in the rec_len timebase; plotting them against rec_len keeps
  -- the step-curve aligned with the playhead when motion_len retimes the loop
  local el = mo.rec_len or 0
  if el < 1 then el = dl end
  local phx = floor(gx0 + (clamp(mo.playhead, 0, dl) / dl) * (gx1 - gx0) + 0.5)
  for row = 1, VIS do
    local li = off + row
    local y = O.Y[row]
    if li > nrow then break end
    if li > nlane then
      lfo_row(L.ORD[li - nlane], y, li == sel)
    else
      local id = ids[li]
      local L = mo.lanes[id]
      local selected = li == sel
      U.row_cell(O.cell(id), y, selected, playing)
      ptext(SHORT[id] or string.upper(id), 12, y, 1, selected and U.VAL or U.LAB + 1)
      local yb = y + 6                      -- the lane's value baseline
      -- the recorded motion as a STEP CURVE (hold value between events)
      local n = L.n
      local lp = lookup_p(id)               -- once per lane, not once per event
      if n > 0 then
        screen.level(armed and selected and U.HAND or (selected and U.VAL or U.LAB + 1))
        local py = yb - pnorm(lp, L.v[1]) * 7
        screen.move(gx0, py)
        if n <= gx1 - gx0 then
          for e = 1, n do
            local ex = gx0 + (L.f[e] / el) * (gx1 - gx0)
            local ey = yb - pnorm(lp, L.v[e]) * 7
            screen.line(ex, py)
            screen.line(ex, ey)
            py = ey
          end
        else
          -- more events than pixel columns: one vertical for each column
          local col, ylo, yhi
          for e = 1, n do
            local c = floor(gx0 + (L.f[e] / el) * (gx1 - gx0))
            local ey = yb - pnorm(lp, L.v[e]) * 7
            if c ~= col then
              if col then
                screen.line(col, ylo); screen.line(col, yhi); screen.line(col, py)
              end
              screen.line(c, py)
              col, ylo, yhi = c, min(py, ey), max(py, ey)
            else
              if ey < ylo then ylo = ey end
              if ey > yhi then yhi = ey end
            end
            py = ey
          end
          screen.line(col, ylo); screen.line(col, yhi); screen.line(col, py)
        end
        -- (while a pass records, the curve is drawn only behind the head)
        screen.line((armed and ll == 0) and phx or gx1, py)
        screen.stroke()
      else
        U.R(gx0, yb - 1, gx1 - gx0, 1, U.HAIR)
      end
      -- the value sounding right now, where the head crosses
      if ll > 0 then
        local vy = floor(yb - pnorm(lp, pget(id, 0)) * 7 + 0.5)
        U.R(phx - 1, vy - 1, 3, 3, U.HAND)
      end
    end
  end
  -- one needle, the loop's head, crosses every lane
  if lshown > 0 and (ll > 0 or armed) then
    local x = ll > 0 and phx or gx1
    U.vl(x, O.Y[1] - 2, O.Y[lshown] + 6, (playing or armed) and U.HAND or U.RAIL)
  end
  -- the bar at x 126: the three rows' place in the whole stack
  if nrow > VIS then
    local sy0, sy1 = O.Y[1] - 2, O.Y[VIS] + 6
    U.R(126, sy0, 1, sy1 - sy0 + 1, U.HAIR)
    local th0 = sy0 + floor((sy1 - sy0) * (off / nrow) + 0.5)
    local th1 = sy0 + floor((sy1 - sy0) * ((off + VIS) / nrow) + 0.5)
    U.R(126, th0, 1, max(1, th1 - th0), U.LAB)
  end
end

-- ============================================================================
-- 11 · SCENE — states and the way back (doc/dev/ui-design.md 3.9, the hundred
--     and third change). The title row: the tempo and the recall's quantize
--     word (the chip ORBIT while the orbit runs), `K1+E3 FADES` at rest while
--     B is filled. The bank: the < cell (the way back) and eight tiles. B is
--     the white tile (a frame when empty), A a bar under its cell, the scene
--     that plays wears a black ring inside its tile, a queued recall is lit
--     at VAL. The fade: A and B at 2x at the two ends, a bar that grows
--     behind the handle, the bright end swaps at the middle, where a tick
--     marks where the switches cross. A capture or a recall says its
--     sentence in THE SAY. (Fields of M.SC: this file is at Lua's limit of
--     200 locals.)
-- ============================================================================
M.SC = { X0 = 38, X1 = 104, FADES = "K1+E3 FADES", LAND = "K2 TO LAND THE REST",
  LETGO = "LET GO OF K1 THEN K2", PLUS = "+K2", LIVE = "LIVE",
  BACK = "K2 = THE WAY BACK", FILLS = "< FILLS ON RECALL/CHAOS", EMPTY = "EMPTY - K3 CAP",
  SLOT_EMPTY = {} }
for i = 1, 8 do M.SC.SLOT_EMPTY[i] = "SLOT " .. i .. " EMPTY - K3 CAP" end
-- the chain's word (the 106th change): the rule and the bars left, built once,
-- CHAIN[rule][left] (rule 2 to 4, left 0 to 64)
M.SC.CHAIN = {}
for r, w in pairs({ [2] = "NEXT", [3] = "RND", [4] = "SAME" }) do
  M.SC.CHAIN[r] = {}
  for b = 0, 64 do M.SC.CHAIN[r][b] = w .. " " .. b end
end
function M.SC.cell_x(i) return 16 + (i - 1) * 14 end
local function body_SCENE(frame)
  local S = M.SC
  local sc = C.scene
  local sel = clamp(floor(pget("scene_slot", 1) + 0.5), 0, 8)
  local sel_a = clamp(floor(pget("scene_slot_a", 0) + 0.5), 0, 8)
  local a_end = sc.a_end()             -- the A the fader starts from (0 = LIVE)
  local amt = pget("scene_morph_amt", 0)
  local orbit = pget("orbit_on", 0) == 1
  local msg_live = sc.msg ~= nil and (frame - sc.msg_at) < FPS * 1.2
  -- the title row
  U.title()
  if orbit then
    U.t_chip("ORBIT", true)
  elseif C.clock_word then
    local cw, cx = C.clock_word(), U.tx
    U.t_word(cw, U.VAL)
    U.t_beat(cx, text_w(cw, 1))
  end
  if not orbit and amt <= 0.001 and sel >= 1 and sc.slots[sel] then
    U.t_word(S.FADES)                  -- at rest with B filled (DECISION 2)
  end
  -- a chain that runs takes the quantize word's place: its rule and the bars
  -- left (the 106th change)
  local ch = sc.chain
  local cw = ch and S.CHAIN[floor(pget("scene_rule", 1) + 0.5)]
  if cw then
    U.t_state(cw[clamp(ch.left, 0, 64)], 9)
  else
    U.t_state(params:string("scene_recall_mode"), U.LAB)
  end
  -- what the page just did, and the cue at the end of a fade: K1 held makes
  -- K2 the STOP, so the cue says to let go first (the review, finding 4)
  if msg_live then
    U.say_band(sc.msg)
  elseif amt >= 0.999 and sc.engaged and sc.unlanded(sel) then
    U.say_band(C.alt and S.LETGO or S.LAND)
  end
  -- the < cell: the way back (the safe state, auto-marked by chaos)
  if sc.safe then
    U.R(2, 22, 11, 13, U.LAB)
    ptext("<", 6, 26, 1, 0)
  else
    ptext("<", 6, 26, 1, U.RAIL)
    U.R(2, 34, 11, 1, U.HAIR)
  end
  if sel == 0 then U.frame(1, 21, 13, 15, U.HAND) end
  -- the refusal shake: a no-op action (an empty slot) shakes its cell for a
  -- beat: the instrument never silently ignores you, and needs no words
  local shake = 0
  if msg_live and (frame - sc.msg_at) < 4 and sc.msg and sc.msg:find("EMPTY") then
    shake = (frame % 2 == 0) and 1 or -1
  end
  local nfilled = 0
  for i = 1, 8 do
    local x = S.cell_x(i)
    if i == sc.msg_slot then x = x + shake end
    local filled = sc.slots[i] ~= nil
    if filled then nfilled = nfilled + 1 end
    local pending = sc.pending == i
    if i == sel then
      if filled then
        U.R(x, 22, 12, 13, U.HAND)
        ptext_c(SLOT_STR[i], x + 6, 26, 1, 0)
      else
        U.frame(x, 22, 12, 13, U.HAND)
        ptext_c(SLOT_STR[i], x + 6, 26, 1, U.HAND)
      end
    elseif filled or pending then
      U.R(x, 22, 12, 13, pending and U.VAL or U.LAB)
      ptext_c(SLOT_STR[i], x + 6, 26, 1, 0)
    else
      ptext_c(SLOT_STR[i], x + 6, 26, 1, U.RAIL)
      U.R(x, 34, 12, 1, U.HAIR)
    end
    -- the scene that plays: a black ring inside its tile
    if i == sc.plays and filled then U.frame(x + 1, 23, 10, 11, 0) end
    -- the A end, a bar under its cell: bright while it is the fader's A, dim
    -- while it waits (an empty slot, the orbit or a K2 peek departs from
    -- LIVE, a fade still on the A it left from)
    if i == sel_a then U.R(x, 36, 12, 2, a_end == i and U.VAL or U.LAB) end
  end
  -- a queued recall: the emptying wedge counts down to the sync point
  -- (clock.get_beats is device-side; the sim has no clock, so no wedge)
  if sc.pending then
    local ok, beats = pcall(clock.get_beats)
    if ok and type(beats) == "number" then
      local mode = floor(pget("scene_recall_mode", 1) + 0.5)
      local span = mode == 3 and 4 or 1
      local frac = clamp(1 - ((beats % span) / span), 0, 1)
      for k = 0, 7 do
        local a = -PI / 2 + k * PI / 4
        U.R(floor(122 + cos(a) * 3 + 0.5), floor(40 + sin(a) * 3 + 0.5), 1, 1,
          (k / 8) < frac and U.HAND or U.RAIL)
      end
    end
  end
  -- < selected: the rail has no target, this cell is a recall, not a morph
  if sel == 0 then
    ptext_c(sc.safe and S.BACK or S.FILLS, 64, 44, 1, U.LAB)
    return
  end
  if nfilled == 0 then ptext_c(S.EMPTY, 64, 44, 1, U.VAL); return end
  if not sc.slots[sel] then
    ptext_c(S.SLOT_EMPTY[sel], 64, 44, 1, U.VAL)
    return
  end
  -- the fade: A and B at 2x, the nearer end the brighter; the bar grows
  -- behind the handle
  local la = amt < 0.5 and U.HAND or U.LAB
  local lb = amt >= 0.5 and U.HAND or U.LAB
  ptext("A", 2, 40, 2, la)
  ptext(a_end == 0 and S.LIVE or SLOT_STR[a_end], 13, 45, 1, la)
  ptext_r("B", 126, 40, 2, lb)
  ptext_r(SLOT_STR[sel], 115, 45, 1, lb)
  local x0, x1 = S.X0, S.X1
  U.R(x0, 45, x1 - x0 + 1, 1, U.RAIL)
  local hx = x0 + floor(clamp(amt, 0, 1) * (x1 - x0) + 0.5)
  if hx > x0 then U.R(x0, 44, hx - x0, 3, U.VAL) end
  U.R(x0 - 1, 43, 1, 5, U.VAL)
  U.R(x1 + 1, 43, 1, 5, amt >= 0.999 and U.VAL or U.RAIL)
  -- the middle: where the switches cross
  U.R(x0 + floor((x1 - x0) / 2), 50, 1, 2, U.LAB)
  U.R(hx - 2, 40, 5, 11, U.HAND)
  U.R(hx, 42, 1, 7, 0)
  -- part of B is out of the fade's reach (a voice mode, a hold)
  if amt > 0.001 and sc.unlanded(sel) then ptext_r(S.PLUS, 126, 51, 1, U.VAL) end
end

-- each page draws its body through this dispatch table, selected by name;
-- built ONCE at load, so the redraw stays allocation-free
local BODY = {
  TAKE = body_TAKE, VOICE = body_VOICE, TAPE = body_TAPE,
  FILTER = body_FILTER, EFFECT = body_EFFECT, DELAY = body_DELAY, REVERB = body_REVERB, MIX = body_MIX,
  PADS = body_PADS, MOTION = body_MOTION, SCENE = body_SCENE,
  TRACKS = body_TRACKS,
}

local function draw_body()
  local f = BODY[PAGES[C.page]]
  if f then f(C.frame) end
end

-- the purity mark ◇ (doc/dev/redesign.md §4): lit ONLY when the output
-- is the take, verbatim. conservative — it may stay dark when technically
-- pure, but it never lies pure.
local function purity()
  if not C.wave_any then return false end
  if pget("stop_all", 0) == 1 then return false end
  if pget("mode", 5) ~= 5 then return false end             -- PLAY only
  if C.track_gain(1) == 0 then return false end              -- muted: nothing is heard
  -- track 2 is a second engine source: switched on and audible, the output
  -- is not the take alone
  -- (and tracks 3 and 4; and a send moves sound between tracks even when
  -- the receiving track's own voice is off)
  for n = 2, 4 do
    if track_live(n) then return false end
  end
  if C.ROUTES then
    for _, r in ipairs(C.ROUTES) do
      -- a send between tracks moves sound; the FX sends only scale what
      -- the delay and reverb mixes (checked below) let through
      if not r.fx and pget(r.id, 0) > 0.001 then return false end
    end
  end
  if abs(pget("pitch", 1) - 1) > 0.001 then return false end
  if abs(pget("scan", 1) - 1) > 0.001 then return false end
  -- pan reaches the PLAY voice's Balance2: off-center output is not the
  -- recording, however clean the rest of the path is
  if abs(pget("pan", 0)) > 0.001 then return false end
  -- an effect in track 1's slot (the other tracks' are covered by track_live)
  if pget("effect", 1) ~= 1 then return false end
  if pget("drive", 0) > 0.001 or pget("crush", 0) > 0.001 or pget("delay_mix", 0) > 0.001
      or pget("rev_mix", 0) > 0.001 or pget("shimmer", 0) > 0.001
      or pget("clouds_fb", 0) > 0.001 or pget("resample", 0) > 0.001
      or pget("regen", 0) > 0.001
      -- erode belongs with the other buffer writers: the mark would otherwise
      -- claim "verbatim" at exactly the moment the erosion head is grinding
      -- the take away underneath it
      or pget("erode", 0) > 0.001 then return false end
  if pget("freeze", 0) == 1 or pget("pv_freeze", 0) == 1 then return false end
  -- a pad voice sounds on top of the take, and so does the sequencer that
  -- plays them (between its hits too: the voices release with a tail)
  if next(C.pad_held) ~= nil or pget("step_run", 0) == 1 then return false end
  -- a held beat repeat plays a captured slice, not the take
  if C.repeat_live and C.repeat_live() then return false end
  -- a modulator moving a knob: even at a zero crossing it is not the take
  if C.lfo and C.lfo.active() then return false end
  -- the take must be ALL of what you hear. dry_wet blends the live INPUT
  -- against the playback path, so anything short of full wet means the monitor
  -- is mixed in on top of the recording — and at 0 the take is not audible at
  -- all. This tested `dw > 0.001` and so lit at the 0.5 default (half and half)
  -- and at 0 (nothing but the input). The mark says "the recording, verbatim";
  -- it has to mean it, and it is supposed to be the conservative one.
  if pget("dry_wet", 0.5) < 0.999 then return false end
  -- ...and the filter must be out of the way
  if pget("filt_type", 1) ~= 1 or pget("cutoff", 20000) < 19000
      or pget("resonance", 0) > 0.02 then return false end
  -- the tape deck must not be adding its own material
  if C.twave_any and pget("mix", 0.5) > 0.02 then return false end
  return true
end

-- header: [1][2][3][4] TITLE ◇ flags ···· path dots. The four cells on
-- the left are the TRACKS (see draw_tracks); STOP inverts the title chip.
-- THE FLAGS (the 111th change): words, at most two, then +N for the rest.
-- In priority order: CPU (the load is near the limit; when it is not a word
-- it is a line under the page's title, which takes no room), the writers
-- (TAPE, MOTION: a blinking dot before the word, the ONLY fast blink; the
-- take's REC is the blinking track cell), the holds (FRZ, TAPE FRZ,
-- REPEAT), then the machines that play on their own (SEQ, MOD). A flag that
-- does not fit as a word joins the +N, and a writer among them keeps its
-- blinking dot before the +N, so a pass never hides. K1 held lists every
-- lit flag in the title row while some are behind the +N. Built once:
-- draw_header refreshes `on`, and leaves `x` and `full` for the tests.
local HFLAGS = {
  { ch = "CPU", long = "CPU HIGH", lvl = 15, under = true },
  { ch = "TAPE", long = "TAPE REC", write = true },
  { ch = "MOTION", long = "MOTION REC", write = true },
  { ch = "FRZ", long = "FREEZE", lvl = 10 }, { ch = "TAPE FRZ", long = "TAPE FRZ", lvl = 10 },
  { ch = "REPEAT", long = "REPEAT", lvl = 12 },
  { ch = "SEQ", long = "SEQ", lvl = 7 }, { ch = "MOD", long = "MOD", lvl = 7 },
}
M.HF_ID = { "CPU", "T", "M", "FZ", "TF", "RP", "SQ", "LF" }
M.HFLAGS = HFLAGS
local HF = {}
for i, f in ipairs(HFLAGS) do
  f.id = M.HF_ID[i]
  HF[f.id] = f
  f.w, f.on, f.x, f.full = 0, false, nil, false   -- w: set in init
end
-- the repeat's long word names its division, built once
M.RP_LONG = { "REPEAT 1/2", "REPEAT 1/4", "REPEAT 1/8", "REPEAT 1/16", "REPEAT 1/32" }
M.HPLUS = {}
for i = 1, 8 do M.HPLUS[i] = "+" .. i end
-- the width of a flag as a word (a writer's dot and its gap before it)
local function hflag_w(f) return f.write and f.w + 5 or f.w end
-- where the page's title is, for CPU's line under it, and what the flags
-- hid (fields of M: this file is at Lua's limit of 200 locals)
M.TITLE_X, M.TITLE_W = 0, 0
M.hf_hidden, M.hf_more_x = 0, nil
M.K1_PAGE = { TRACKS = true, MIX = true }
-- draw the lit flags from x, keeping clear of `lim` (the page dots)
local function draw_hflags(x, lim, blink)
  local n = #HFLAGS
  local words, hidden, wr, lit = 0, 0, false, 0
  for i = 1, n do if HFLAGS[i].on then lit = lit + 1 end end
  for i = 1, n do
    local f = HFLAGS[i]
    f.x, f.full = nil, false
    if f.on then
      lit = lit - 1
      -- room for this word, and for a +N after it while others are lit
      if words < 2 and hidden == 0 and x + hflag_w(f) + (lit > 0 and 14 or 0) <= lim then
        f.x, f.full = x, true
        if f.write then
          if blink then U.R(x, 2, 3, 3, 15) end
          ptext(f.ch, x + 5, 1, 1, 15)
        else
          ptext(f.ch, x, 1, 1, f.lvl)
        end
        x = x + hflag_w(f) + 4
        words = words + 1
      elseif f.under then
        U.R(M.TITLE_X, 7, M.TITLE_W, 1, f.lvl)
      else
        hidden = hidden + 1
        if f.write then wr = true end
      end
    end
  end
  M.hf_hidden, M.hf_more_x = hidden, nil
  if hidden > 0 then
    if wr then
      if blink then U.R(x, 2, 3, 3, 15) end
      x = x + 5
    end
    M.hf_more_x = x
    ptext(M.HPLUS[min(hidden, 8)], x, 1, 1, 8)
  end
end
-- K1 held while flags hide behind the +N (or CPU is a line): every lit flag
-- in words, in the title row's band, on a second line when it must.
local function hflag_rows(draw)
  local x, y = 4, 13
  for i = 1, #HFLAGS do
    local f = HFLAGS[i]
    if f.on then
      local w = text_w(f.long, 1)
      if x > 4 and x + w > 124 then x, y = 4, y + 8 end
      if draw then ptext(f.long, x, y, 1, (f.write or f.id == "CPU") and U.HAND or U.VAL) end
      x = x + w + 7
    end
  end
  return y
end
function M.draw_hflag_list()
  if not (M.hf_hidden > 0 or (HF.CPU.on and not HF.CPU.full)) then return false end
  local h = hflag_rows(false) - 13 + 11
  U.R(0, 9, 128, h + 2, 0)
  U.R(0, 10, 128, h, U.RAIL)
  hflag_rows(true)
  return true
end
-- path dots, top-right. Every page has a fixed slot on one straight row: all
-- dots share rows y=4..5 and a 3px pitch, and no dot ever moves when the page
-- changes. The current page is the one BRIGHT dot (four: the track cells took
-- the room the 4px pitch and the wider bar had). The row is RIGHT-ANCHORED
-- whatever the page count (a fixed left origin cropped the last dot once the
-- count reached twelve). Laid out once, in init.
local DOT_PITCH = 3
local DOT_OFF = {}
local function layout_dots()
  for i = 1, #PAGES do DOT_OFF[i] = (i - 1) * DOT_PITCH end
  -- the last dot ends 1px clear of the edge (it was 2px until the EFFECT
  -- page made thirteen dots: the worst case of flags then met the row)
  M.DOT_X0 = 127 - ((DOT_OFF[#PAGES] or 0) + 2)
end
-- the page's name, with its track on VOICE and FILTER while track 2 is
-- selected (four). Fixed strings: the redraw path allocates nothing.
-- (four) THE TRACKS, always on the left of the header: four cells, 1 to 4,
-- one rule each, so nothing needs a legend:
--   a WHITE BOX is the track this page edits (TAKE, VOICE, FILTER and
--     TRACKS belong to the focused track; on the shared pages, DELAY,
--     REVERB ..., the focus is only underlined: those pages edit no track)
--   a BRIGHT number sounds, a DIM one is silent (OFF, level 0, or STOP)
--   a BLINKING box is the track being RECORDED: a solid block, then a frame
--     with its number. Neither phase looks like any other cell.
-- It replaces the badge and the old T2 / T23 / T234 flag.
local TRACK_PAGE = { TAKE = true, VOICE = true, FILTER = true, EFFECT = true, TRACKS = true }
local BADGE = { "1", "2", "3", "4" }
local CELL_W = 6
M.TRACKS_W = 4 * CELL_W   -- the strip's width; the title starts after it
-- MIX is titled MASTER (the ninety-second change). The page's name in PAGES,
-- the key and encoder maps and every param id stay.
M.TITLE = { MIX = "MASTER" }
local function page_title()
  local name = PAGES[C.page]
  return M.TITLE[name] or name
end
-- a cell's outline (four 1px fills: a stroke's corners land half a pixel off)
local function cell_frame(x)
  screen.rect(x, 0, CELL_W, 1)
  screen.rect(x, 7, CELL_W, 1)
  screen.rect(x, 0, 1, 8)
  screen.rect(x + CELL_W - 1, 0, 1, 8)
end
-- M.CELL[n] = how cell n was drawn last ("box", "rec", "line", "lit",
-- "dim"), for the tests
M.CELL = {}
local function draw_tracks(blink, own)
  local focus = cur_track()
  local audible = (C.mix_gains()) > 0.001 and pget("stop_all", 0) ~= 1
  local recording = pget("rec", 0) == 1 and pget("freeze", 0) == 0
  for n = 1, 4 do
    local x = (n - 1) * CELL_W
    local sounds = audible and track_sounds(n)
    -- a track that starts or stops sounding fades (THE FADE, the 121st change)
    local k = U.fade(U.SLOT.CELL + n, sounds)
    if recording and n == focus then
      -- REC: the box blinks, and between blinks its frame stays. The lit phase
      -- is a solid block with no number: with the number it was the white
      -- box of the focus, so on TAKE, VOICE, FILTER, EFFECT and TRACKS half
      -- the blink looked like no recording at all. Each phase now reads REC
      -- in a still frame, and the number shows in the other one.
      screen.level(15)
      if blink then
        screen.rect(x, 0, CELL_W, 8)
        screen.fill()
      else
        cell_frame(x)
        screen.fill()
        ptext(BADGE[n], x + 1, 1, 1, 15)
      end
      M.CELL[n] = "rec"
    elseif n == focus and own then
      screen.level(15)
      screen.rect(x, 0, text_w(BADGE[n], 1) + 2, 7)   -- 1 px round the digit
      screen.fill()
      ptext(BADGE[n], x + 1, 1, 1, 0)
      M.CELL[n] = "box"
    elseif n == focus then
      ptext(BADGE[n], x + 1, 1, 1, U.tween(5, 15, k))
      screen.level(15)
      screen.rect(x + 1, 7, CELL_W - 2, 1)
      screen.fill()
      M.CELL[n] = "line"
    else
      ptext(BADGE[n], x + 1, 1, 1, U.tween(U.RAIL + 1, U.VAL, k))
      M.CELL[n] = sounds and "lit" or "dim"
    end
  end
end
M.page_title = page_title

-- THE LIVE DOTS (the 123rd change): a page's dot is at LAB, not at 2, while
-- the part of the instrument it holds works now, so a glance at the twelve
-- dots from any page shows what runs. Read every 8 frames into M.DOT_LV, the
-- level of each dot (2 to LAB is too short a ramp for THE FADE to show, and
-- twelve fades a frame cost more than the dots: measured).
-- (The 128th change, a proposal: the glow is OFF. The user saw dots at
-- three levels and asked whether that was right: a level with no legend
-- reads as a fault, and while a track plays half the row glows, which says
-- little. The header's cells, its flags and THE CHAIN say what works. The
-- dots are uniform again, as the screen rules say: this page white, the
-- others at 2. M.DOT_GLOW = true brings the glow back.)
M.DOT_LIVE, M.DOT_LV, M.dot_read, M.DOT_GLOW = {}, {}, -99, false
M.DOT_TEST = {
  TAKE = function() return pget("rec", 0) == 1 end,
  VOICE = function() return M.flows() end,
  TRACKS = function()
    for n = 1, 4 do if track_sounds(n) then return true end end
    return false
  end,
  TAPE = function()
    local _, g = C.mix_gains()
    return pget("tape_rec", 0) == 1 or (C.twave_any and g > 0.001)
  end,
  FILTER = function() return M.flows() and U.chain_state().F end,
  EFFECT = function()
    local on = U.chain_state()
    return M.flows() and (on["1"] or on["2"])
  end,
  DELAY = function() return M.SP.fed(M.SP.DLY) and pget("delay_mix", 0) > 0.005 end,
  REVERB = function() return M.SP.fed(M.SP.REV) and pget("rev_mix", 0) > 0.005 end,
  MIX = function() return max(C.amp_out[1] or 0, C.amp_out[2] or 0) > 0.01 end,
  PADS = function() return pget("step_run", 0) == 1 or next(C.pad_held) ~= nil end,
  MOTION = function()
    return pget("motion_play", 0) == 1 or (C.lfo and C.lfo.active()) or false
  end,
  SCENE = function()
    return pget("orbit_on", 0) == 1 or pget("scene_morph_amt", 0) > 0.001
      or (C.scene and C.scene.chain) ~= nil
  end,
}
function M.dot_live_read(frame)
  if frame - M.dot_read < 8 and frame >= M.dot_read then return end
  M.dot_read = frame
  -- (with the glow off nothing reads the tests: they are not run)
  local audible = M.DOT_GLOW and pget("stop_all", 0) ~= 1
  for i = 1, #PAGES do
    local f = M.DOT_TEST[PAGES[i]]
    M.DOT_LIVE[i] = audible and f ~= nil and f() == true
    M.DOT_LV[i] = M.DOT_LIVE[i] and U.LAB or 2
  end
end
local function draw_header()
  local page, frame = C.page, C.frame
  local title = page_title()
  local x
  local blink = (frame % 4) < 2
  draw_tracks(blink, TRACK_PAGE[PAGES[page]])
  local x0 = M.TRACKS_W + 3
  M.TITLE_X, M.TITLE_W = x0, text_w(title, 1)
  if pget("stop_all", 0) == 1 then
    screen.level(15)
    screen.rect(x0 - 2, 1, text_w(title, 1) + 4, 7)   -- 2 px each side, 1 above and below
    screen.fill()
    ptext(title, x0, 2, 1, 0)
    x = x0 - 2 + text_w(title, 1) + 9
  else
    ptext(title, x0, 1, 1, 8)
    x = x0 + text_w(title, 1) + 3
  end
  if purity() then
    screen.level(15)
    screen.rect(x + 2, 0, 1, 1) screen.rect(x + 1, 1, 1, 1)
    screen.rect(x + 3, 1, 1, 1) screen.rect(x, 2, 1, 1)
    screen.rect(x + 4, 2, 1, 1) screen.rect(x + 1, 3, 1, 1)
    screen.rect(x + 3, 3, 1, 1) screen.rect(x + 2, 4, 1, 1)
    screen.fill()
    x = x + 8
  end
  local dx0 = M.DOT_X0
  HF.CPU.on = C.cpu_high == true
  HF.T.on = pget("tape_rec", 0) == 1
  HF.M.on = pget("motion_rec", 0) == 1
  -- FZ: the take's freeze, or ANY track's voice freeze. It read track 1's
  -- alone, so a frozen track 3 held its sound with no flag on any page.
  HF.FZ.on = pget("pv_freeze", 0) == 1 or pget("freeze", 0) == 1
    or pget(TK[2].pv_freeze, 0) == 1 or pget(TK[3].pv_freeze, 0) == 1
    or pget(TK[4].pv_freeze, 0) == 1
  HF.TF.on = pget("tape_freeze", 0) == 1
  -- RP bright while the engine loops, dim while a press waits for its beat
  HF.RP.on = pget("beat_repeat", 0) == 1
  HF.RP.lvl = (C.repeat_live and C.repeat_live()) and 12 or 4
  HF.RP.long = M.RP_LONG[clamp(floor(pget("repeat_div", 3) + 0.5), 1, #M.RP_LONG)]
  HF.SQ.on = pget("step_run", 0) == 1
  HF.LF.on = C.lfo and C.lfo.active() or false
  draw_hflags(x, dx0 - 2, blink)
  -- the dot of the page just left keeps an afterglow for three frames, so
  -- a turn of E1 shows which way it went (THE FADE, the 121st change)
  if M.dot_page ~= page then M.dot_from, M.dot_page, M.dot_at = M.dot_page, page, frame end
  local ga = frame - (M.dot_at or -99)
  M.dot_live_read(frame)
  -- one fill for each run of dots at one level (the dots never touch)
  local cur
  for i = 1, #PAGES do
    local dx = dx0 + DOT_OFF[i]
    local l = M.DOT_LV[i]
    if i == page then l = 15
    elseif i == M.dot_from and ga >= 0 and ga < 4 then l = max(l, U.tween(2, 15, 3 - ga)) end
    if l ~= cur then
      if cur then screen.fill() end
      screen.level(l)
      cur = l
    end
    screen.rect(dx, 4, 2, 2)
  end
  if cur then screen.fill() end
end

-- idle dim: after two minutes without a key or encoder touch every level is
-- cut to 0.4 (M.DIM_F) to keep the OLED from burning the static chrome in;
-- the first touch restores full brightness. one closure, made once.
local orig_level, dim_level
-- the page-name pop: E1 arms C.page_flash while stations scroll past, and the
-- destination's name reads BIG and centered for a beat. Eleven pages go by
-- faster than the 1x title reads, and finding the page mid-set should not
-- need squinting. Same framed-box idiom as the footer value swell, so it is
-- legible over any body; transient chrome, gone by itself.
-- the pop on a track page names the track first: "2 VOICE" (not on TRACKS,
-- where "2 TRACKS" read as a count)
local FLASH_N = {}
for _, p in ipairs({ "TAKE", "VOICE", "FILTER", "EFFECT" }) do
  FLASH_N[p] = {}
  for n = 1, 4 do FLASH_N[p][n] = n .. " " .. p end
end
local function draw_page_flash()
  -- THE PAGE POP: the page's name at 2x in a framed box, and under it the
  -- twelve dots at twice the header's size, this page as a block. It leaves
  -- in 2 frames: dim, gone.
  if not C.page_flash then return end
  local left = C.page_flash - C.frame
  if left < 0 then return end
  local name = page_title()
  if FLASH_N[name] then name = FLASH_N[name][cur_track()] end
  local w = max(text_w(name, 2) + 12, 60)
  local x = floor(64 - w / 2)
  U.R(x, 20, w, 26, 0)
  -- it leaves over three frames, down the greys (THE FADE)
  local k = left >= 3 and 4 or left + 1
  U.frame(x, 20, w, 26, U.tween(U.HAIR, U.VAL, k))
  ptext_c(name, 64, 24, 2, U.tween(U.RAIL, 15, k))
  local dx = 64 - floor((#PAGES * 4 - 2) / 2)
  for i = 1, #PAGES do
    if i == C.page then U.R(dx + (i - 1) * 4 - 1, 38, 4, 4, U.tween(U.RAIL, 15, k))
    else U.R(dx + (i - 1) * 4, 39, 2, 2, U.tween(U.HAIR, U.LAB, k)) end
  end
end

-- A NOTICE: what the player must do, once (C.notice, its lines; the plugin's
-- install asks for a RESTART). A framed box over the page. It starts when the
-- opening ends, stays ten seconds, and the first key or knob after it showed
-- takes it away.
local function draw_notice()
  local n = C.notice
  if not n then return end
  if not C.notice_from then C.notice_from = C.frame end
  if C.frame - C.notice_from > FPS * 10 or C.last_input > C.notice_from then
    C.notice = nil
    return
  end
  local w = 0
  for i = 1, #n do w = max(w, text_w(n[i], 1)) end
  local h = 8 * #n + 10
  local x, y = floor(64 - (w + 12) / 2), floor(34 - h / 2)
  screen.level(0)
  screen.rect(x, y, w + 12, h)
  screen.fill()
  screen.level(12)
  screen.rect(x, y, w + 12, h)
  screen.stroke()
  for i = 1, #n do ptext_c(n[i], 64, y + 6 + (i - 1) * 8, 1, 15) end
end

-- THE OPENING: a second and a half, once, when the script starts. Four bars
-- rise one after the other (the four tracks) and the name lands on them. Any
-- key or knob ends it at once.
-- Frames 16 to 19 are THE FLIGHT: the bars fly up and become the four track
-- cells of the header, where the four tracks live. The focused track's bar
-- lands lit on its cell. The page is under them from frame 22.
local SPLASH_FRAMES = 22
local function draw_splash(t)
  local fly = t >= 16 and U.ease(4, t - 15) or 0
  local hand = cur_track() - 1
  -- the four bars, each rising for five frames, two frames apart
  for k = 0, 3 do
    local g = clamp((t - k * 2) / 5, 0, 1)
    if g > 0 then
      local h = floor(22 * g * (2 - g) + 0.5)                -- ease out
      local x, y, w = 37 + k * 14, 40 - h, 10
      if fly > 0 then
        x = floor(x + (k * CELL_W - x) * fly + 0.5)
        y = floor(y - y * fly + 0.5)
        w = floor(w + (CELL_W - w) * fly + 0.5)
        h = floor(h + (8 - h) * fly + 0.5)
      end
      U.R(x, y, w, h, t < 11 and U.VAL or (fly > 0 and (k == hand and U.HAND or U.LAB) or U.RAIL + 1))
    end
  end
  if t >= 10 and t < 19 then
    -- the name, cut out of the bars' place: it brightens, then leaves as
    -- the bars fly
    local b = clamp((t - 10) / 4, 0, 1)
    local out = t >= 16 and (19 - t) / 3 or 1
    local w = text_w("FOUR", 3)
    U.R(64 - floor(w / 2) - 2, 20, w + 4, 19, 0)
    ptext_c("FOUR", 64, 22, 3, max(1, floor((4 + 11 * b) * out)))
  end
end

function M.redraw()
  if C.splash_from then
    local t = C.frame - C.splash_from
    if t >= SPLASH_FRAMES or t < 0 or C.last_input > C.splash_from then
      C.splash_from = nil
    else
      screen.clear()
      draw_splash(t)
      screen.update()
      return
    end
  end
  if orig_level == nil then
    orig_level = screen.level
    dim_level = function(l)
      orig_level(l and l > 0 and max(1, floor(l * M.DIM_F)) or 0)
    end
  end
  -- (the 125th change) the dim comes on THE FADE, over four frames, and a
  -- touch wakes it at once. Settled it is 0.4 exactly, and the levels it
  -- gives are floor(l * 0.4), as before that change (the 126th)
  local dk = U.fade(U.SLOT.DIM, C.idle_dim, 1, 4)
  M.DIM_F = dk >= 4 and 0.4 or 1 - 0.6 * U.LIT[dk]
  screen.level = dk > 0 and dim_level or orig_level
  screen.clear()
  draw_header()
  draw_body()
  if C.pick and C.pick.page == C.page then M.draw_pick() end
  -- an autosample's pass and its save hold the say: a line along its foot
  -- is how far they are (the 138th change)
  if U.draw_say() and C.auto_prog then
    U.R(0, 20, max(1, floor(C.auto_prog * 128 + 0.5)), 1, U.VAL)
  end
  -- (not on TRACKS and MASTER: K1 there is a whole layer of its own)
  if C.alt and not C.mix_pop and not C.pick and not M.K1_PAGE[PAGES[C.page]] then
    M.draw_hflag_list()
  end
  draw_footer()
  if C.mix_pop then M.draw_mix_pop() else draw_page_flash() end
  draw_notice()
  screen.update()
  screen.level = orig_level
end

function M.init(ctx)
  C = ctx
  U = ctx.ui
  W = ctx.wav
  pget, clamp, window_bounds = ctx.pget, ctx.clamp, ctx.window_bounds
  FPS, PAGES = ctx.FPS, ctx.PAGES
  amp_in, amp_out = ctx.amp_in, ctx.amp_out
  local F = ctx.font
  ptext, ptext_c, ptext_r, chip, text_w =
    F.ptext, F.ptext_c, F.ptext_r, F.chip, F.text_w
  for _, f in ipairs(HFLAGS) do f.w = text_w(f.ch, 1) end
  M.VO.W_REV, M.VO.W_AMP = text_w("REV", 1), text_w("AMP", 1)   -- (the 108th change)
  layout_dots()
  if U then
    for i = 0, 600 do M.TK.SAY[i] = "TAKE " .. U.SECS[i]; M.MO.LOOP[i] = "LOOP " .. U.SECS[i] end
  end
end

return M
