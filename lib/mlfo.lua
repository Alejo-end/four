-- mlfo: eight modulators (four until the 118th change) that each move the SOUND of one knob, on any track.
--
-- A modulator never writes its target param. The param stays where the hand,
-- MIDI, a scene, the morph or a motion lane left it: that is the knob, the
-- single source of truth, and everything that reads or stores it (scene
-- capture, the safe snapshot and UNDO, the throws, the motion looper, a PSET
-- save) sees the knob and never the wave. Each frame the modulator sends the
-- ENGINE the knob's value plus depth x wave, in the param's own 0..1
-- (unmapped) space, so a curve-mapped knob such as cutoff swings evenly, and
-- through the same send map the param's action uses (`ctx.eng_map`).
-- An earlier version wrote the param and tracked a "base" by polling. A
-- reviewer found what that costs: an encoder nudge moved the centre by the
-- whole swing, a hand on the knob could not be recorded, two modulators on
-- one knob ran away, and every snapshot stored where the wave happened to be.
--
-- So only ENGINE controls are targets (a plain `engine[id](v)` action). Two
-- modulators on one knob add their swings. A target that the engine frees at
-- 0 (delay and reverb mix) is held just above 0 while modulated, or the FX
-- synth would be freed and spawned again every cycle; at depth 0 the knob's
-- own value goes back to the engine, so a mix at 0 frees it as before.
-- Pages draw the knob, not the swing; the header's LF says a modulator runs.
--
-- Shapes: SINE, TRI, SQUARE, RAMP, RANDOM (a new level each cycle), and ENV,
-- the input's envelope, and PRESS, the pressure of a MIDI keyboard (channel or
-- key aftertouch: an Exquis in KEYS, any MPE controller). The hardest-pressed
-- key counts. Depth is -1..1; negative inverts, so ENV with a
-- negative depth ducks. A period other than FREE locks the phase to the
-- clock's beat count, so a modulator stays on the bar through a tempo change.
--
-- The TARGETS list is APPEND-ONLY: the target param stores an index into it,
-- so a PSET or a PMAP names a target by its position here.
--
-- PER TRACK (four, the S-4's modulators): each modulator also has a
-- track (`lfo<i>_track`). A target names track 1's knob; on track n it
-- moves `t<n>_<target>` (track 1's `grain_level` is `t<n>_level`). A knob
-- every track shares (the delay, the reverb, dry/wet) is the same knob on
-- any track. A knob track n does not have (the erosion's wear) moves
-- nothing there. MOTION sets the track to the focus when you pick a target.
--
-- FOLLOW (the 105th change): an ENV modulator follows a source,
-- `lfo<i>_src`: IN (the line input) or a track's meter (T1 to T4), with its
-- own rise and fall (`lfo<i>_rise`, `lfo<i>_fall`, in seconds). The defaults
-- are the old fixed steps of 0.6 and 0.15 a frame at 15 frames a second, so
-- an old PSET sounds the same. A track is read after its level and mute:
-- a muted track moves nothing. The meters run while a modulator follows a
-- track (M.follows, four.lua's frame_tick).

local floor, min, max, sin, pi = math.floor, math.min, math.max, math.sin, math.pi
local C, pget, FPS

local TARGETS = {
  "cutoff", "resonance", "drive", "dry_wet",
  "delay_mix", "delay_fb", "rev_mix", "rev_size", "shimmer",
  "scan", "size", "density", "spread", "pan", "grain_jitter",
  "pos_jitter", "warp_window", "clouds_pos", "clouds_tex", "wear",
  -- four: the COLOR and SPACE of a track, and its level
  "crush", "fx_dly", "fx_rev", "grain_level",
  -- four: the two knobs of a track's effect (appended: a PSET stores the index)
  "effect_amt", "effect_rate",
  -- the second effect slot (appended)
  "effect2_amt", "effect2_rate",
  -- the grain randoms (appended, the 108th change)
  "grain_rev", "grain_amp",
  -- LIVE's feedback (appended, the 109th change)
  "clouds_fb",
}
-- the knobs all four tracks share: the same id whatever the track
local SHARED = {
  dry_wet = true, delay_mix = true, delay_fb = true, rev_mix = true,
  rev_size = true, shimmer = true,
}
-- track 1's id to track n's word, where they differ
local ALIAS = { grain_level = "level" }
local NTRACKS = 4
-- kept above 0 while modulated: the engine frees these synths at 0
local FLOOR = { delay_mix = 0.001, rev_mix = 0.001 }
-- APPEND-ONLY too: a PSET stores a shape by its index
local SHAPES = { "SINE", "TRI", "SQUARE", "RAMP", "RANDOM", "ENV", "PRESS" }
local ENV_SHAPE, PRESS_SHAPE = 6, 7
-- beats per cycle, matching the lfoN_period option names (false = FREE)
local PERIODS = { false, 1, 2, 4, 8, 16, 32 }
local PERIOD_NAMES = { "FREE", "1 BEAT", "2 BEAT", "1 BAR", "2 BAR", "4 BAR", "8 BAR" }
local N = 8   -- (the 118th change: eight, grouped by track on MOTION)
-- what an ENV modulator follows (APPEND-ONLY: a PSET stores the index)
local SRC = { "IN", "T1", "T2", "T3", "T4" }

local M = {
  TARGETS = TARGETS, SHAPES = SHAPES, PERIOD_NAMES = PERIOD_NAMES, N = N, SRC = SRC,
  env = 0,        -- the input envelope, 0..1, shared by every ENV modulator
  press = 0,      -- the keyboard pressure, 0..1, shared by every PRESS modulator
  mods = {},      -- mods[i] = { id, phase, cycle, held, out (0..1) }
}
for i = 1, N do
  M.mods[i] = { id = nil, phase = 0, cycle = -1, held = 0, out = 0.5, env = 0 }
end
local sum = {}    -- this frame's swing per target id (reused, never rebuilt)

-- the pressure of each pressed key, 0..1. A key is a number the caller makes
-- from the channel and the note (lib/minput.lua). nil ends a key.
local pressed = {}
function M.press_in(k, v)
  pressed[k] = (v and v > 0) and min(v, 1) or nil
end
-- every key up at once: the keyboard left, or four is closing
function M.press_clear()
  for k in pairs(pressed) do pressed[k] = nil end
  M.press = 0
end

-- the param ids, built once (the redraw path asks active() every frame)
local PID = {}
for i = 1, N do
  PID[i] = {}
  for _, w in ipairs({ "target", "shape", "period", "rate", "depth", "track",
      "src", "rise", "fall" }) do
    PID[i][w] = "lfo" .. i .. "_" .. w
  end
end

-- RID[n][id]: track n's id for track 1's `id`, false when track n has no
-- such knob. Built on first use and kept (the tick must not allocate).
local RID = {}
for n = 2, NTRACKS do RID[n] = {} end
local function on_track(n, id)
  if n <= 1 or SHARED[id] then return id end
  local r = RID[n][id]
  if r == nil then
    local t = "t" .. n .. "_" .. (ALIAS[id] or id)
    r = params.lookup[t] and t or false
    RID[n][id] = r
  end
  return r or nil
end
M.on_track = on_track

-- the track modulator i sits on (1 to 4)
local function track_of(i)
  local n = floor(pget(PID[i].track, 1) + 0.5)
  return n < 1 and 1 or (n > NTRACKS and NTRACKS or n)
end
M.track_of = track_of

-- the param id modulator i moves (on its track), or nil when it is OFF or
-- its track has no such knob
local function target_of(i)
  local t = TARGETS[floor(pget(PID[i].target, 1) + 0.5) - 1]
  return t and on_track(track_of(i), t) or nil
end
M.target_of = target_of

local function depth_of(i)
  local d = pget(PID[i].depth, 0)
  return math.abs(d) >= 0.001 and d or 0
end

-- one value of the wave, -1..1 (ENV is 0..1, handled by the caller)
local function wave(shape, ph, m)
  if shape == 1 then return sin(ph * 2 * pi) end
  if shape == 2 then return ph < 0.5 and (ph * 4 - 1) or (3 - ph * 4) end
  if shape == 3 then return ph < 0.5 and 1 or -1 end
  if shape == 4 then return ph * 2 - 1 end
  return m.held                      -- RANDOM: the level drawn this cycle
end

-- the shape of a wave for drawing (MOTION's modulator rows): SINE to RAMP
-- only, since RANDOM and ENV have no shape to draw ahead of time
function M.wave(shape, ph) return wave(shape, ph) end

-- send the engine a value for param `id`, through the param's own send map
local function send(id, v)
  local f = engine[id]
  if not f then return end
  local map = C.eng_map and C.eng_map[id]
  f(map and map(v) or v)
end

local function beats_now()
  return (clock.get_beats and clock.get_beats()) or 0
end

-- one frame. `amp`: the input level now (max of the two ADC polls).
function M.tick(amp)
  -- the envelope: fast up, slower down, on a square-root scale so a quiet
  -- source still moves the knob
  local a = math.sqrt(min(max(amp or 0, 0), 1))
  M.env = M.env + (a - M.env) * (a > M.env and 0.6 or 0.15)
  -- the pressure: the hardest key, smoothed over the frames like the envelope
  local p = 0
  for _, v in pairs(pressed) do if v > p then p = v end end
  M.press = M.press + (p - M.press) * (p > M.press and 0.7 or 0.4)
  if p == 0 and M.press < 0.001 then M.press = 0 end
  for id in pairs(sum) do sum[id] = nil end
  for i = 1, N do
    local m = M.mods[i]
    local depth = depth_of(i)
    local id = depth ~= 0 and target_of(i) or nil
    if id ~= m.id then
      -- the knob it left gets its own value back (unless the other one
      -- still swings it: that one's send below then wins)
      if m.id then send(m.id, pget(m.id, 0)) end
      if id then print("four: LFO " .. i .. " moves " .. params:lookup_param(id).name) end
      m.id = id
    end
    -- the wave runs whether or not it moves a knob: `out` (0..1) is also a
    -- source for the modulation outputs (lib/mout.lua)
    local shape = floor(pget(PID[i].shape, 1) + 0.5)
    local per = PERIODS[floor(pget(PID[i].period, 1) + 0.5)]
    -- a RANDOM level is drawn only for a RANDOM wave, so the other shapes,
    -- which run whether or not they move a knob, leave the orbit's random
    -- sequence alone. Switched to RANDOM, it draws at once, not a cycle late.
    local rnd = shape == 5
    if rnd and m.shape ~= 5 then m.held = math.random() * 2 - 1 end
    m.shape = shape
    if per then
      local b = beats_now() / per
      m.phase = b - floor(b)
      local cyc = floor(b)
      if cyc ~= m.cycle then
        m.cycle = cyc
        if rnd then m.held = math.random() * 2 - 1 end
      end
    else
      -- the real time since the last frame (four.lua's frame clock), so a
      -- FREE wave keeps its rate when a frame comes late
      local ph = m.phase + pget(PID[i].rate, 0.5) * (C.frame_dt or 1 / FPS)
      if ph >= 1 and rnd then m.held = math.random() * 2 - 1 end
      m.phase = ph - floor(ph)
    end
    -- ENV and PRESS are levels, 0..1; the waves swing -1..1
    local level = shape == ENV_SHAPE or shape == PRESS_SHAPE
    if shape == ENV_SHAPE then
      -- FOLLOW: this modulator's own envelope of its source
      local src = floor(pget(PID[i].src, 1) + 0.5)
      local x = src > 1 and (C.amp_t and C.amp_t[src - 1] or 0) or (amp or 0)
      local e = math.sqrt(min(max(x, 0), 1))
      local tau = e > m.env and pget(PID[i].rise, 0.073) or pget(PID[i].fall, 0.41)
      m.env = m.env + (e - m.env) * (1 - math.exp(-(C.frame_dt or 1 / FPS) / tau))
    end
    local w = shape == ENV_SHAPE and m.env or shape == PRESS_SHAPE and M.press
      or wave(shape, m.phase, m)
    m.out = level and w or (w + 1) * 0.5
    if id then
      local off = level and depth * w or depth * 0.5 * w
      sum[id] = (sum[id] or 0) + off
    end
  end
  for id in pairs(sum) do send(id, M.swung(id, pget(id, 0))) end
end

-- the delay's feedback HOLD: with the delay mix at 0 the engine keeps the
-- delay synth alive only while the (curved) feedback is above 0.9, so a
-- held loop survives a KILL. A swing across that line would free the synth
-- and drop the loop each cycle, so it is kept on the knob's own side of it.
local FB_HOLD = 0.9
local function fb_sent(v)
  local map = C.eng_map and C.eng_map.delay_fb
  return map and map(v) or v
end

-- is param `id` swung this frame (its action asks, before it sends)
function M.swinging(id) return sum[id] ~= nil end

-- knob value `v` of param `id` with this frame's swing on it, as the engine
-- should get it (before the send map)
function M.swung(id, v)
  local off = sum[id]
  if not off then return v end
  local cs = params:lookup_param(id).controlspec
  local w = cs:map(min(max(cs:unmap(v) + off, 0), 1))
  if FLOOR[id] then w = max(w, FLOOR[id]) end
  if id == "delay_fb" and pget("delay_mix", 0) <= 0 then
    local above = fb_sent(v) > FB_HOLD
    -- step back toward the knob until the sent value is on its side
    for _ = 1, 20 do
      if (fb_sent(w) > FB_HOLD) == above then break end
      w = (w + v) / 2
    end
    if (fb_sent(w) > FB_HOLD) ~= above then w = v end
  end
  return w
end


-- MOTION's order (the 118th change): the modulators grouped by their track,
-- each group in its own order. M.ORD[k] is the modulator at place k and
-- M.POS[i] the place of modulator i. Two tables reused, no allocation.
M.ORD, M.POS = {}, {}
function M.order()
  local ORD = M.ORD
  for i = 1, N do ORD[i] = i end
  for i = 2, N do
    local v = ORD[i]
    local tv = track_of(v)
    local j = i - 1
    while j >= 1 and track_of(ORD[j]) > tv do
      ORD[j + 1] = ORD[j]
      j = j - 1
    end
    ORD[j + 1] = v
  end
  for k = 1, N do M.POS[ORD[k]] = k end
  return ORD
end

-- does a modulator move one of track n's own knobs (the TRACKS hub asks)
function M.moves_track(n)
  for i = 1, N do
    if depth_of(i) ~= 0 and track_of(i) == n then
      local t = TARGETS[floor(pget(PID[i].target, 1) + 0.5) - 1]
      if t and not SHARED[t] and target_of(i) then return true end
    end
  end
  return false
end

-- any modulator set to move a knob (the purity mark and the header ask). Read
-- from the params, so it is true from the moment it is set.
function M.active()
  for i = 1, N do
    if depth_of(i) ~= 0 and target_of(i) then return true end
  end
  return false
end

-- a modulator follows a track's meter: ENV, a depth, a target and a
-- source above IN (four.lua runs the meter polls while it does)
function M.follows()
  for i = 1, N do
    if floor(pget(PID[i].shape, 1) + 0.5) == ENV_SHAPE and depth_of(i) ~= 0
        and target_of(i) and floor(pget(PID[i].src, 1) + 0.5) > 1 then
      return true
    end
  end
  return false
end

-- every modulated knob's own value back to the engine (cleanup)
function M.restore_all()
  for i = 1, N do
    local m = M.mods[i]
    if m.id then send(m.id, pget(m.id, 0)) end
    m.id = nil
  end
end

function M.init(ctx)
  C = ctx
  pget, FPS = ctx.pget, ctx.FPS
end

-- the params, added by four.lua's init_params after every target exists
-- (an option's names are the targets' own names)
function M.add_params(add_group)
  local names = { "OFF" }
  for k = 1, #TARGETS do
    local p = params:lookup_param(TARGETS[k])
    names[k + 1] = p and p.name or TARGETS[k]
  end
  add_group("grp_lfo", "modulators", 9 * N)
  for i = 1, N do
    params:add_option(PID[i].target, "LFO " .. i .. " target", names, 1)
    params:add_option(PID[i].shape, "LFO " .. i .. " shape", SHAPES, 1)
    params:add_option(PID[i].period, "LFO " .. i .. " period", PERIOD_NAMES, 1)
    -- the frames sample the wave 15 times a second (four.lua FPS). Above
    -- 7.5 Hz a wave aliases (10 Hz played as 5 Hz), so the rate stops at
    -- 6 Hz: at least 2.5 frames a cycle, with room for a late frame.
    params:add_control(PID[i].rate, "LFO " .. i .. " rate",
      controlspec.new(0.01, 6, "exp", 0, 0.5, "Hz"))
    params:add_control(PID[i].depth, "LFO " .. i .. " depth",
      controlspec.new(-1, 1, "lin", 0, 0, ""))
    params:add_number(PID[i].track, "LFO " .. i .. " track", 1, NTRACKS, 1)
    -- FOLLOW: what an ENV follows, and how fast it rises and falls
    params:add_option(PID[i].src, "LFO " .. i .. " follows", SRC, 1)
    params:add_control(PID[i].rise, "LFO " .. i .. " rise",
      controlspec.new(0.01, 2, "exp", 0, 0.073, "s"))
    params:add_control(PID[i].fall, "LFO " .. i .. " fall",
      controlspec.new(0.1, 5, "exp", 0, 0.41, "s"))
  end
end

return M
