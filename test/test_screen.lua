-- test_screen.lua — the screen's own promises, read off the real pixels.
--
-- The render suite proves every page draws, and a person looks at the shots.
-- Some promises are easy to miss by eye in 70 shots, so this harness reads
-- the screen the script really drew (test/uisim/env.lua) and asserts them:
--   the header: a lit flag never drops off, however long the title and
--               however many flags are lit (the beat repeat's RP did)
--   the footer: the erase arc clears the encoder words (it sat on "MOVE")
--   VOICE:      the GRAIN cloud follows its knobs (it drew the same dots
--               whatever size, density, spread, pan or jitter said)
--   a held key: the footer keeps the tap's word while a release still taps
--   the cells:  the recording track reads REC in either blink phase
--   the edges:  TAKE's count and MOTION's >OUT stay on the screen
--
--   lua test/test_screen.lua        # from the repo root

local T = dofile("test/harness.lua")
local ok = T.ok

local SCENARIO
local env = dofile("test/uisim/env.lua")
local _h = env.install{ dir = "/tmp", scenario = function() return SCENARIO end }
include = function(p) return dofile(p .. ".lua") end
math.randomseed(1)
dofile("four.lua")
init()

local CTX, Mp
for i = 1, 255 do
  local n, v = debug.getupvalue(key, i)
  if n == nil then break end
  if n == "ctx" then CTX = v end
end
for i = 1, 255 do
  local n, v = debug.getupvalue(redraw, i)
  if n == nil then break end
  if n == "Mpages" then Mp = v end
end
assert(CTX and Mp, "could not reach the script's ctx and the pages module")
-- the promises below read settled states: THE FADE stands at its end until
-- its own section (F) lets it run
CTX.ui.still = true

-- ---- material: a take, so the erase arc and the voice have something -----
SCENARIO = function(t)
  if t == 2 then params:set("rec", 1) end
  if t == 25 then params:set("rec", 0) end
  _h.push("rec_phase", 0.02 + t * 0.004)
  _h.push("rec_amp", 0.5)
  _h.push("amp_in_l", 0.4); _h.push("amp_in_r", 0.4)
  _h.push("play_phase", 0.4)
end
_h.run_ticks(40)
SCENARIO = nil
ok(CTX.wave_any, "the scenario recorded a take")

local px = _h.pixel

-- ============================================================================
-- 1 · the header: every lit flag stays on it
-- ============================================================================
do
  -- the sequencer's and the repeat's clocks are not run here: env's
  -- clock.run would replace the frame loop
  local real_run, real_cancel = clock.run, clock.cancel
  clock.run = function() return {} end
  clock.cancel = function() end
  local HF = {}
  for _, f in ipairs(Mp.HFLAGS) do HF[f.id] = f end
  local dx0 = Mp.DOT_X0

  -- a lone writer draws whole
  T.goto_page("TAKE")
  params:set("motion_rec", 1)
  redraw()
  ok(HF.M.x and HF.M.full, "a lone write flag draws whole (dot and word)")
  params:set("motion_rec", 0)

  -- all of them at once, on the longest title, in the blink's lit phase
  local WIDEST, widest_w = nil, -1
  for _, name in ipairs(T.pages()) do
    local w = CTX.font.text_w(name, 1)
    if w > widest_w then WIDEST, widest_w = name, w end
  end
  T.goto_page(WIDEST)
  local ON = { "rec", "tape_rec", "motion_rec", "freeze",
    "tape_freeze", "beat_repeat", "step_run" }
  for _, id in ipairs(ON) do params:set(id, 1) end
  _h.push("cpu_avg", 70)   -- the load near the limit lights CPU
  params:set("lfo1_target", 2); params:set("lfo1_depth", 0.5)
  params:set("t2_mode", 5)   -- four: track 2 sounding lights T2
  _h.run_ticks(1)
  while CTX.frame % 4 >= 2 do _h.run_ticks(1) end
  redraw()
  -- THE FLAGS (the 111th change): at most two words, the rest a +N, and a
  -- writer behind the +N keeps its blinking dot
  local words, lit, prev, last = 0, 0, -1, 0
  for _, f in ipairs(Mp.HFLAGS) do
    if f.on then
      lit = lit + 1
      if f.full then
        words = words + 1
        ok(f.x > prev, "...a worded flag in priority order (" .. f.ch .. ")")
        prev = f.x
        local w = f.write and f.w + 5 or f.w
        last = f.x + w
        local ink = false
        for x = f.x, f.x + 3 do for y = 1, 5 do if px(x, y) > 0 then ink = true end end end
        ok(ink, "...and drawn where it sits (" .. f.ch .. ")")
      end
    end
  end
  ok(lit == 8, "every flag is lit (" .. lit .. ")")
  ok(words <= 2, "at most two flags are words (" .. words .. ")")
  ok(Mp.hf_hidden == lit - words - ((HF.CPU.on and not HF.CPU.full) and 1 or 0),
    "the +N counts the rest (" .. Mp.hf_hidden .. ")")
  ok(Mp.hf_more_x ~= nil, "...and is drawn")
  if Mp.hf_more_x then
    ok(Mp.hf_more_x + 9 <= dx0 - 2, "the +N ends before the page dots")
    ok(px(Mp.hf_more_x - 5, 2) == 15, "...with the blinking dot of a writer it hides")
  end
  ok(last <= dx0 - 2, "the last word ends before the page dots (" .. last .. " <= " .. (dx0 - 2) .. ")")
  ok(HF.CPU.on and (HF.CPU.full or px(Mp.TRACKS_W + 3, 7) > 0),
    "CPU is a word, or a line under the title")
  -- K1 held lists them all in words, in the title row (on a page whose K1
  -- is not a layer of its own: not TRACKS, not MASTER)
  T.goto_page("TAKE"); redraw()
  key(1, 1); redraw()
  local band = 0
  for x = 0, 127 do if px(x, 11) == CTX.ui.RAIL then band = band + 1 end end
  ok(band > 60, "K1 held: every flag in words, on a band in the title row")
  key(1, 0); redraw()
  -- CPU: a word while the load is near the limit, with two marks
  for _, id in ipairs(ON) do params:set(id, 0) end
  params:set("lfo1_depth", 0); params:set("t2_mode", 1)
  redraw()
  ok(HF.CPU.full, "CPU is a whole word when the row has room")
  for _, id in ipairs(ON) do params:set(id, 1) end
  redraw()
  _h.push("cpu_avg", 60); redraw()
  ok(HF.CPU.on, "CPU stays lit between its two marks (60)")
  _h.push("cpu_avg", 57); redraw()
  ok(not HF.CPU.on, "CPU goes below 58")
  _h.push("cpu_avg", 60); redraw()
  ok(not HF.CPU.on, "CPU does not come back before 62")
  -- the repeat's long word names its division
  T.goto_page("TAKE")
  for _, id in ipairs(ON) do if id ~= "beat_repeat" then params:set(id, 0) end end
  params:set("lfo1_depth", 0)
  params:set("t2_mode", 1)
  params:set("repeat_div", 4)
  redraw()
  ok(HF.RP.long == "REPEAT 1/16" and HF.RP.full, "REPEAT is a word, and K1's list names the division (" .. HF.RP.long .. ")")
  params:set("repeat_div", 3)
  for _, id in ipairs(ON) do params:set(id, 0) end
  params:set("lfo1_depth", 0); params:set("lfo1_target", 1)
  _h.run_ticks(1)
  clock.run, clock.cancel = real_run, real_cancel
end

-- ============================================================================
-- 2 · the footer: the erase arc clears the encoder words
-- ============================================================================
do
  T.goto_page("TAKE")
  key(1, 1); key(3, 1)
  _h.run_ticks(8)                     -- mid-arc, before it lands
  redraw()
  ok(Mp.FOOT.arc ~= nil, "the arc draws while K1+K3 is held on TAKE")
  ok(Mp.FOOT.arc and Mp.FOOT.e2 > Mp.FOOT.arc,
    "the E2 word starts right of the arc (" .. tostring(Mp.FOOT.e2) .. " > "
      .. tostring(Mp.FOOT.arc) .. ")")
  key(3, 0); key(1, 0)                -- released in the abort zone
  _h.run_ticks(1)
  ok(CTX.wave_any, "...and the abort leaves the take")
  redraw()
  ok(Mp.FOOT.arc == nil, "the arc is gone with the keys")
  -- TAKE's K3 held toward UNDO draws the same arc, with the same room
  local real_undo = CTX.take_undo
  CTX.take_undo = function() end
  key(3, 1)
  _h.run_ticks(8)
  redraw()
  ok(Mp.FOOT.arc ~= nil, "K3 held on TAKE draws the UNDO arc")
  ok(Mp.FOOT.arc and Mp.FOOT.e2 > Mp.FOOT.arc, "...and the E2 word clears it")
  key(3, 0)
  _h.run_ticks(1)
  redraw()
  ok(Mp.FOOT.arc == nil, "...gone with the key")
  -- a hold aborted by leaving the page draws no arc when it comes back
  key(3, 1); _h.run_ticks(3)
  T.goto_page("VOICE"); _h.run_ticks(2)
  T.goto_page("TAKE"); _h.run_ticks(8)
  redraw()
  ok(Mp.FOOT.arc == nil, "an aborted hold draws no arc back on TAKE")
  key(3, 0); _h.run_ticks(1)
  -- K1 pressed mid-hold aborts: no arc under another word
  key(3, 1); _h.run_ticks(4); key(1, 1); _h.run_ticks(4)
  redraw()
  ok(Mp.FOOT.arc == nil, "K1 mid-hold aborts the UNDO arc")
  key(1, 0); key(3, 0); _h.run_ticks(1)
  CTX.take_undo = real_undo
end

-- ============================================================================
-- 3 · VOICE: the GRAIN cloud follows its knobs
-- ============================================================================
-- the cloud's pixels on the stage: brighter than the take's ground (RAIL),
-- THE NEEDLE's column left out (the one line from y 23 to 43 at HAND). Every
-- case is drawn on the SAME frame, so only the knob differs.
local function cloud()
  redraw()
  local n, x0, x1, y0, y1 = 0, 999, -1, 999, -1
  for x = 0, 127 do
    if not (px(x, 23) == 15 and px(x, 43) == 15 and px(x, 33) == 15) then
      for y = 22, 45 do
        if px(x, y) > CTX.ui.RAIL then
          n = n + 1
          x0, x1 = math.min(x0, x), math.max(x1, x)
          y0, y1 = math.min(y0, y), math.max(y1, y)
        end
      end
    end
  end
  return n, x1 - x0, y0, y1
end
do
  T.goto_page("VOICE")
  local BASE = { mode = 2, size = 0.1, density = 20, spread = 0.5, pan = 0,
    pos_jitter = 0, grain_jitter = 0, freeze = 0, stop_all = 0, mix = 0.5,
    pos_start = 0, pos_end = 1 }   -- the whole buffer: jitter has room to show
  local function set(t)
    for id, v in pairs(BASE) do params:set(id, v) end
    for id, v in pairs(t or {}) do params:set(id, v) end
    redraw(); Mp.VO.AT[1] = -99     -- (no voice change crosses under the cloud)
  end
  set()
  _h.run_ticks(30)                    -- the page-name pop has gone
  local n = cloud()
  ok(n > 0, "GRAIN draws a cloud (" .. n .. " px)")

  set({ size = 0.01 }); local small = cloud()
  set({ size = 0.5 }); local big = cloud()
  ok(big > small * 2, "a bigger SIZE draws longer grains (" .. big .. " > 2 x " .. small .. ")")

  set({ density = 1 }); local thin = cloud()
  set({ density = 200 }); local thick = cloud()
  ok(thick > thin * 3, "a higher DENSITY draws more grains (" .. thick .. " > 3 x " .. thin .. ")")

  -- GRAIN plays stereo PAIRS: at SPREAD 0 the left grains sit at the left
  -- edge and the right grains at the right edge, the take as recorded
  local _, _, y0, y1 = (function() set({ spread = 0 }); return cloud() end)()
  ok(y1 - y0 >= 20, "GRAIN at SPREAD 0 keeps the take's stereo: grains at both edges (rows "
    .. y0 .. ".." .. y1 .. ")")
  -- CLOUD's puffs (the 135th change) sit round the pan: at SPREAD 0 every
  -- puff is centred on the middle row of the matrix, so the cloud is too
  BASE.mode = 6
  _, _, y0, y1 = (function() set({ spread = 0 }); return cloud() end)()
  ok(y0 + y1 == 66, "CLOUD at SPREAD 0 centres every puff on the middle of the stereo field (rows "
    .. y0 .. ".." .. y1 .. ")")
  set({ spread = 1 })
  local _, _, s0, s1 = cloud()
  ok(s1 - s0 >= 12 and s1 - s0 > y1 - y0, "SPREAD 1 scatters them over it (" .. (s1 - s0) .. " rows)")

  set({ spread = 0, pan = -1 })
  local _, _, ly0, ly1 = cloud()
  set({ spread = 0, pan = 1 })
  local _, _, ry0, ry1 = cloud()
  ok(ly0 + ly1 + 8 <= ry0 + ry1, "PAN moves the cloud: left above right (middle rows "
    .. (ly0 + ly1) / 2 .. " and " .. (ry0 + ry1) / 2 .. ")")
  BASE.mode = 2

  set({ pos_jitter = 0 }); local _, near_w = cloud()
  set({ pos_jitter = 1 }); local _, wide_w = cloud()
  ok(wide_w > near_w * 2, "position JITTER widens the cloud over the window ("
    .. wide_w .. " > 2 x " .. near_w .. ")")

  -- the draw is pure: the same frame and knobs draw the same picture
  set()
  local a = cloud()
  local b = cloud()
  ok(a == b, "the cloud is drawn from the frame, not from math.random")
  set({ mode = 5 })
end

-- ============================================================================
-- 4 · one blink: only the header's write flags blink
-- ============================================================================
-- A page's own chip for a write (TAPE's REC, MOTION's REC and
-- frame, TAKE's WAIT) is steady: drawn the same on every phase of the old
-- blinks (every 4 frames, every 8, every second).
local function region(x0, y0, x1, y1)
  local t = {}
  for y = y0, y1 do for x = x0, x1 do t[#t + 1] = px(x, y) end end
  return table.concat(t, ",")
end
local function steady(name, x0, y0, x1, y1)
  local keep = CTX.frame
  local ref
  local same, lit = true, false
  for _, f in ipairs({ 0, 2, 6, 8, 12 }) do
    CTX.frame = f
    redraw()
    local r = region(x0, y0, x1, y1)
    if r:find("[1-9]") then lit = true end
    if ref and r ~= ref then same = false end
    ref = ref or r
  end
  CTX.frame = keep
  ok(lit, name .. " draws")
  ok(same, name .. " is steady (the header's write flags are the one blink)")
end
do
  T.goto_page("TAPE")
  _h.run_ticks(30)
  params:set("tape_rec", 1)
  steady("TAPE's REC chip", 0, 10, 24, 20)
  params:set("tape_rec", 0)
  T.goto_page("MOTION")
  _h.run_ticks(30)
  params:set("motion_rec", 1)
  steady("MOTION's REC chip", 0, 10, 24, 20)
  params:set("motion_rec", 0)
  -- the header still blinks
  params:set("tape_rec", 1)
  CTX.frame = 0; redraw(); local on = region(30, 0, 80, 7)
  CTX.frame = 2; redraw(); local off = region(30, 0, 80, 7)
  ok(on ~= off, "...and the header's T still blinks")
  params:set("tape_rec", 0)
  _h.run_ticks(1)
end

-- ============================================================================
-- 5 · the page dots stay on one straight, fixed grid
-- ============================================================================
do
  -- where the dots are on one page: the middle of every lit run on row 4
  local function dots()
    local at = {}
    local c = Mp.DOT_X0 - 1
    while c <= 127 do
      if px(c, 4) > 0 then
        local from = c
        while px(c + 1, 4) > 0 do c = c + 1 end
        at[#at + 1] = (from + c) / 2
      end
      c = c + 1
    end
    return at
  end
  local first
  local same, straight, evenly = true, true, true
  for i = 1, #CTX.PAGES do
    T.goto_page(CTX.PAGES[i])
    _h.run_ticks(30)
    redraw()
    local at = dots()
    ok(#at == #CTX.PAGES, CTX.PAGES[i] .. ": one dot per page (" .. #at .. ")")
    first = first or at
    for k = 1, #at do
      if at[k] ~= first[k] then same = false end
      if k > 1 and at[k] - at[k - 1] ~= 3 then evenly = false end
    end
    for c = Mp.DOT_X0 - 1, 127 do
      if px(c, 3) > 0 or px(c, 6) > 0 then straight = false end
      if (px(c, 4) > 0) ~= (px(c, 5) > 0) then straight = false end
    end
  end
  ok(same, "no dot moves when the page changes")
  ok(evenly, "the dots are evenly spaced")
  ok(straight, "every dot sits on rows 4 and 5, the current page too")
end

-- ============================================================================
-- 6 · PADS (the hundred and first change): the sequencer's row on the floor
--     at all times, the tiles with their real edges, the hit frame
-- ============================================================================
do
  local U = CTX.ui
  T.goto_page("PADS"); CTX.page_flash = nil
  _h.run_ticks(30)
  params:set("step_run", 0)
  params:set("step_len", 8); params:set("step_fill", 3)
  redraw()
  local bars, maxl = 0, 0
  for x = 0, 127 do
    for y = 51, 53 do
      if px(x, y) > 0 then bars = bars + 1; maxl = math.max(maxl, px(x, y)) end
    end
  end
  ok(bars > 0, "stopped, the step row is drawn on the floor, y 51 to 53 (" .. bars .. " px)")
  ok(maxl <= U.RAIL, "...dim (level " .. maxl .. ")")
  params:set("step_len", 4); params:set("step_fill", 4)
  -- the tiles: eight of them, the cursor framed at HAND
  ok(px(2 + Mp.PD.X0, 22) == 15 or px(Mp.PD.X0 - 1, 22) == 15, "the cursor's tile is framed at HAND")
  -- the gaps between the eight tiles: a black column (or the cursor's frame)
  local tiles = 1
  for i = 1, 7 do
    local g = Mp.PD.X0 + math.floor(i / 8 * Mp.PD.W + 0.5) - 1
    if px(g, 40) == 0 or px(g, 40) == 15 then tiles = tiles + 1 end
  end
  ok(tiles == 8, "the take is eight tiles (" .. tiles .. ")")
  -- after a chop, the tile edges are the cuts
  local wlo, _, wspan = CTX.window_bounds()
  local keep = CTX.pad_cuts
  CTX.pad_cuts = {}
  local f = { 0, 0.05, 0.3, 0.35, 0.5, 0.6, 0.7, 0.9, 1 }
  for i = 1, 9 do CTX.pad_cuts[i] = wlo + f[i] * wspan end
  redraw()
  local e = Mp.PD.X0 + math.floor(0.3 * Mp.PD.W + 0.5)
  ok(px(e - 1, 40) == 0 and px(e, 40) > 0 and px(e - 2, 40) > 0,
    "after a chop, a tile's edge is its cut (x " .. e .. ")")
  CTX.pad_cuts = keep
  -- the hit: a tile is at HAND for the one frame of its hit, then VAL
  CTX.pad_held[99] = 5
  _h.run_ticks(1); redraw()
  local e5 = Mp.PD.X0 + math.floor(5 / 8 * Mp.PD.W + 0.5)
  ok(px(e5 + 1, 24) == 15, "a pad's hit is white for one frame")
  _h.run_ticks(1); redraw()
  ok(px(e5 + 1, 24) == U.VAL, "...then lit at VAL while it rings")
  CTX.pad_held[99] = nil
  _h.run_ticks(1); redraw()
  ok(px(e5 + 1, 24) == U.HAIR, "...and dark again when it stops")
end

-- ============================================================================
-- 7 · EFFECT: THE TEN MACHINES (the 128th change, a proposal). The slot
--     in the hand has the open stage (84 px) and the other one the small
--     stage (34 px). Each type draws its own machine, each knob moves it,
--     the floor says the knobs' values in the type's own units, an off slot
--     and a silent track lie dim, and a type change fades.
-- ============================================================================
do
  local U, F = CTX.ui, Mp.FX
  -- the stage of slot s: its lit pixels, its brightest level, its lit rows
  local function body(s)
    local lit, maxl, rows = 0, 0, {}
    for y = 22, 45 do
      for x = F.X0[s], F.X0[s] + F.W[s] - 1 do
        local l = px(x, y)
        if l > 0 then lit = lit + 1; maxl = math.max(maxl, l); rows[y] = true end
      end
    end
    local n = 0
    for _ in pairs(rows) do n = n + 1 end
    return lit, maxl, n
  end
  local function snap(s, y0, y1)
    local t = {}
    for y = y0 or 22, y1 or 45 do
      for x = F.X0[s], F.X0[s] + F.W[s] - 1 do t[#t + 1] = px(x, y) end
    end
    return table.concat(t, ",")
  end
  T.goto_page("EFFECT"); CTX.page_flash = nil
  params:set("track_sel", 1); params:set("mode", 5); params:set("effect", 1); params:set("effect2", 1)
  -- the track's recent sound: the head in the take's material, which varies
  local strip = Mp.track_wave(1)
  local kept = {}
  for i = 1, #strip do kept[i] = strip[i]; strip[i] = 0.1 + 0.4 * ((i * 7) % 11) / 11 end
  local function show(p)
    _h.push("play_phase", p or 0.09); redraw()
  end
  _h.run_ticks(30); show()
  ok(F.W[1] == F.BIG and F.W[2] == F.SMALL and F.X0[2] + F.W[2] == 126,
    "slot 1, in the hand, has the open stage and slot 2 the small one")
  local lit, maxl, rows = body(1)
  local _, maxl2 = body(2)
  ok(lit > 0 and math.max(maxl, maxl2) <= U.RAIL,
    "EFFECT, both slots off: the sound on a wire, dim (level " .. math.max(maxl, maxl2) .. ")")

  -- each type is bright on the open stage and moves with the sound, and no
  -- two types draw the same stage
  local pics, same = {}, 0
  U.still = false
  for fx = 2, 10 do
    local name = F.OFF
    params:set("effect", fx); params:set("effect_amt", 0.7); params:set("effect_rate", 0.5)
    name = params:string("effect")
    _h.push("play_phase", 0.09); _h.run_ticks(8); show(0.09)
    lit, maxl, rows = body(1)
    local a = snap(1)
    pics[fx] = a
    _h.push("play_phase", 0.097); _h.run_ticks(3); show(0.097)
    ok(rows >= 8 and maxl >= U.VAL, name .. " draws on the open stage, bright (" .. rows .. " rows, level " .. maxl .. ")")
    ok(snap(1) ~= a, "...and it moves with the sound")
    local _, m2 = body(2)
    ok(m2 <= U.RAIL, "...while slot 2, off, is a dim wire")
  end
  for i = 2, 10 do for j = i + 1, 10 do if pics[i] == pics[j] then same = same + 1 end end end
  ok(same == 0, "the nine types draw nine different machines (" .. same .. " pairs alike)")

  -- each knob moves its picture: from the same phase and the same sound,
  -- five frames at one setting and five at another end in two pictures
  local function after(fx, a, r)
    params:set("effect_amt", a); params:set("effect_rate", r)
    _h.push("play_phase", 0.09); _h.run_ticks(2)
    F.PH[1][1], F.P2[1][1], F.P3[1][1], F.EN[1][1], F.LS[1][1] = 0, 0, 0, 0.5, 0.5
    _h.run_ticks(5); show(0.09)
    return snap(1)
  end
  for fx = 2, 10 do
    params:set("effect", fx); _h.run_ticks(6)
    local name = params:string("effect")
    ok(after(fx, 0.3, 0.5) ~= after(fx, 0.9, 0.5), name .. ": AMOUNT moves its picture")
    ok(after(fx, 0.7, 0.2) ~= after(fx, 0.7, 0.8), name .. ": RATE moves its picture")
  end
  U.still = true

  -- the values are true: each knob in its type's own unit, read off the def
  local want = {
    [2] = { 0.6, "33", 0.5, "0.8HZ" }, [3] = { 0.49, "63%", 0.5, "0.50HZ" },
    [4] = { 0.6, "60", 0, "0.3HZ" }, [5] = { 0.5, "0.80S", 0.5, "C4" },
    [6] = { 0.6, "60%", 1, "4.0K" }, [7] = { 1, "80%", 0.5, "190MS" },
    [8] = { 0.6, "60%", 0.5, "+7" }, [9] = { 0.6, "60%", 0.5, "44.7HZ" },
    [10] = { 0.6, "60%", 0.5, "A" },
  }
  for fx = 2, 10 do
    local w = want[fx]
    ok(F.amt_word(fx, w[1]) == w[2] and F.rate_word(fx, w[3]) == w[4],
      F.AN[fx] .. " " .. tostring(F.amt_word(fx, w[1])) .. " and " .. F.RN[fx] .. " "
      .. tostring(F.rate_word(fx, w[3])) .. " (type " .. fx .. ")")
  end
  -- ...and no two fields meet, whatever the knobs say
  local tight = 99
  for fx = 2, 10 do
    for i = 0, 100 do
      for j = 0, 100, 5 do
        local tw = CTX.font.text_w
        local w = tw(F.AN[fx], 1) + 4 + tw(F.amt_word(fx, i / 100), 1)
          + tw(F.RN[fx], 1) + 4 + tw(F.rate_word(fx, j / 100), 1)
        tight = math.min(tight, F.BIG - w)
      end
    end
  end
  ok(tight >= 4, "the two fields never meet under the open stage (" .. tight .. " px at the least)")
  -- the floor: the hand's values at VAL, the name at LAB; a value whose
  -- knob turns is a chip, and EFFECT has no value pop
  params:set("effect", 7); params:set("effect_amt", 0.6); params:set("effect_rate", 0.5)
  _h.run_ticks(1); show()
  local function floor_max(x0, x1)
    local m = 0
    for y = 46, 54 do for x = x0, x1 do m = math.max(m, px(x, y)) end end
    return m
  end
  ok(floor_max(2, 85) == U.VAL and px(2, 48) == U.LAB, "the floor says the hand's two knobs: the name at LAB, the value at VAL")
  enc(2, 1); _h.run_ticks(1); show()
  ok(floor_max(2, 40) == U.HAND and floor_max(50, 85) == U.VAL, "a value whose knob turns is a chip")
  ok(px(126, 47) == 0, "...and no value pop covers it")
  CTX.flash_until = 0

  -- a type change crossfades on THE FADE: the frame of the change is
  -- dimmer than the settled picture four frames later
  U.still = false
  params:set("effect", 2); _h.run_ticks(6)
  params:set("effect", 6); _h.run_ticks(1); show()
  local _, m1 = body(1)
  _h.run_ticks(4); show()
  local _, m4 = body(1)
  ok(m1 < m4 and m4 > U.VAL, "a type change fades the new picture in (level " .. m1 .. " then " .. m4 .. ")")

  -- THE SLOT IN THE HAND OPENS: K1 moves the hand to slot 2, its chip is
  -- white at once, and the stages trade their widths in three frames
  params:set("effect", 2); params:set("effect2", 7); params:set("effect2_amt", 0.6)
  _h.run_ticks(6); show()
  ok(px(2, 11) == 15, "slot 1, in the hand, is the white chip")
  local _, ms = body(2)
  ok(ms > U.RAIL and ms <= U.VAL, "slot 2, on, plays on the small stage, a step dimmer (level " .. ms .. ")")
  ok(floor_max(F.X0[2], 125) == U.LAB, "...and its two knobs are two bars at LAB")
  key(1, 1); _h.run_ticks(1); show()
  local w1 = F.W[1]
  ok(px(2, 11) ~= 15 and px(F.X0[2], 11) == 15, "K1 moves the hand to slot 2: its chip is white at once")
  ok(w1 < F.BIG and w1 > F.SMALL, "...and the stages are on their way (slot 1 at " .. w1 .. " px)")
  _h.run_ticks(3); show()
  ok(F.W[1] == F.SMALL and F.W[2] == F.BIG and F.X0[2] + F.W[2] == 126, "...and land in three frames: slot 2 has the open stage")
  ok(floor_max(F.X0[2], 125) == U.VAL, "...with its values under it")
  -- a turned rate's chip ends on the open stage's last column, on either
  -- slot (it ran 3 px past it, and off the screen on slot 2), with 3 px of
  -- box each side of its text
  local function chip_right(x0, x1)
    local r = -1
    for x = x0, x1 do if px(x, 47) == U.HAND then r = x end end
    return r
  end
  enc(3, 1); _h.run_ticks(1); show()
  ok(chip_right(F.X0[2], 127) == F.X0[2] + F.W[2] - 1,
    "slot 2's turned rate: its chip ends on the stage's last column (x " .. chip_right(F.X0[2], 127) .. ")")
  CTX.flash_until = 0
  key(1, 0); _h.run_ticks(5)
  enc(3, 1); _h.run_ticks(1); show()
  ok(chip_right(2, 90) == F.X0[1] + F.W[1] - 1,
    "slot 1's turned rate: its chip ends on the stage's last column (x " .. chip_right(2, 90) .. ")")
  CTX.flash_until = 0
  -- ...and with a chip on either knob the fields keep 1 px apart at the least
  local tw, close = CTX.font.text_w, 99
  for fx = 2, 10 do
    for i = 0, 100 do
      for j = 0, 100 do
        local an, rn = F.AN[fx], F.RN[fx]
        local ae = 2 + tw(an, 1) + 4 + tw(F.amt_word(fx, i / 100), 1) - 1 + 3   -- the amount's chip's last column
        local rs = 2 + F.BIG - 3 - tw(F.rate_word(fx, j / 100), 1) - 4 - tw(rn, 1)
        close = math.min(close, rs - ae - 1)
      end
    end
  end
  ok(close >= 1, "...a turned amount's chip stays clear of the rate's name (" .. close .. " px at the least)")
  -- THE TITLE ROW keeps one fade slot for its chip: frames that run on take
  -- none more (on `live` body_EFFECT never called U.title, so the chip took
  -- a new slot every frame, and the chip popped where it should fade)
  local t_n = U.t_n
  _h.run_ticks(30); show()
  ok(U.t_n == t_n and t_n == 1, "EFFECT's title chip keeps one fade slot (" .. t_n .. " then " .. U.t_n .. ")")
  params:set("mode", 1); _h.run_ticks(12); show()
  params:set("mode", 5); _h.run_ticks(1); show()
  local c1 = px(4, 15)
  _h.run_ticks(4); show()
  ok(c1 > 0 and c1 < U.HAND and px(4, 15) == U.HAND,
    "...so the chip fades in as the track sounds again (" .. c1 .. " then " .. px(4, 15) .. ")")
  -- STOP is a track that is not heard: the stage lies dim and still
  params:set("stop_all", 1); _h.run_ticks(6); show()
  local _, mstop = body(1)
  local q0 = snap(1)
  _h.run_ticks(3); show(0.097)
  ok(mstop <= U.RAIL and snap(1) == q0, "under STOP the machine lies dim and still (level " .. mstop .. ")")
  params:set("stop_all", 0); _h.run_ticks(6)
  -- (the checks above ran 64 frames. THE SIGNAL's test in section F reads
  -- 16 frames from a beat set by the frame count: 4 more keep its beat in
  -- that window, where 2 to 7 all pass)
  _h.run_ticks(4)
  U.still = true

  -- a silent track: every type lies dim and stands still
  params:set("mode", 1)
  for fx = 2, 10 do
    params:set("effect", fx); params:set("effect_amt", 0.7); _h.run_ticks(3); show()
    lit, maxl = body(1)
    local q = snap(1)
    _h.run_ticks(5); show(0.097)
    ok(lit > 0 and maxl <= U.RAIL and snap(1) == q,
      params:string("effect") .. " on a silent track lies dim and still (level " .. maxl .. ")")
  end
  ok(floor_max(2, 125) <= U.LAB, "...and its values are dim")
  params:set("mode", 5)

  -- no garbage: 200 frames of each type on both stages allocate nothing
  local saved = {}
  for k, f in pairs(screen) do
    if type(f) == "function" then saved[k] = f; screen[k] = function() end end
  end
  U.still = false
  local frame0 = CTX.frame
  for fx = 1, 10 do
    params:set("effect", fx); params:set("effect2", fx); _h.run_ticks(12)
    redraw()
    collectgarbage("collect"); collectgarbage("stop")
    -- (a full collect shrinks the Lua stack: sixteen frames before the
    -- first count grow it back on every path, the header's too, which reads
    -- the live dots every eighth frame). The frames run on: a chip that
    -- took a new fade slot each frame was found here.
    for _ = 1, 16 do CTX.frame = CTX.frame + 1; redraw() end
    local k0 = collectgarbage("count")
    for _ = 1, 200 do CTX.frame = CTX.frame + 1; redraw() end
    local k1 = collectgarbage("count")
    collectgarbage("restart")
    ok(k1 - k0 == 0, params:string("effect") .. " on both stages: 200 frames allocate nothing ("
      .. string.format("%.3f", k1 - k0) .. " KB)")
  end
  U.still = true
  CTX.frame = frame0
  U.fade_reset()
  for k, f in pairs(saved) do screen[k] = f end
  for i = 1, #strip do strip[i] = kept[i] end
  params:set("effect", 1); params:set("effect2", 1); params:set("effect_amt", 0.5)
  params:set("effect_rate", 0.5); params:set("effect2_amt", 0.5)
  _h.run_ticks(2)
end

-- ============================================================================
-- 8 · a held key's word changes when its release changes meaning
-- ============================================================================
-- Before TAP_FRAMES a release is still the tap (SNAP, DRY), so the footer
-- keeps the tap's word, with no arc and no hatch. The hold's word drew from
-- the second frame, and a release in frames 2 to 4 did what it did not say.
do
  local TAP = CTX.TAP_FRAMES
  T.goto_page("TAKE")
  _h.run_ticks(30)
  local real_undo = CTX.take_undo
  CTX.take_undo = function() end
  params:set("pos_start", 0.1); params:set("pos_end", 0.4)
  key(3, 1); _h.run_ticks(TAP - 1); redraw()
  ok(Mp.FOOT.k3 == "SNAP" and Mp.FOOT.arc == nil,
    "K3 held " .. (TAP - 1) .. " frames on TAKE still reads SNAP, no arc (" .. tostring(Mp.FOOT.k3) .. ")")
  CTX.take_msg = nil
  key(3, 0)
  ok(CTX.take_msg and CTX.take_msg:find("SNAP"), "...and its release snaps, as it said")
  key(3, 1); key(3, 0)                -- the second tap puts the window back
  key(3, 1); _h.run_ticks(TAP); redraw()
  ok(Mp.FOOT.k3 == "UNDO" and Mp.FOOT.arc ~= nil,
    "held " .. TAP .. " frames it reads UNDO with its arc (" .. tostring(Mp.FOOT.k3) .. ")")
  CTX.take_msg = nil
  key(3, 0); _h.run_ticks(1)
  ok(CTX.take_msg == nil, "...and a release there does nothing")
  CTX.take_undo = real_undo
  -- K1+K3: DRY until a release can no longer be a tap, then ERASE and the hatch
  -- the hatch: LAB pixels on a diagonal with black between them, over the
  -- wave from the left (a solid column of the wave has no black in it)
  local function hatch_n()
    local n = 0
    for y = 24, 42 do for x = 2, 125 do
      if px(x, y) == CTX.ui.LAB and px(x, y - 1) == 0 and px(x, y + 1) == 0 then n = n + 1 end
    end end
    return n
  end
  local function hatched() return hatch_n() > 0 end
  params:set("pos_start", 0.02); params:set("pos_end", 0.13)   -- the take fills the stage
  key(1, 1); key(3, 1); _h.run_ticks(TAP - 1); redraw()
  ok(Mp.FOOT.k3 == "DRY" and Mp.FOOT.arc == nil and not hatched(),
    "K1+K3 held " .. (TAP - 1) .. " frames reads DRY: no ERASE, no arc, no hatch ("
      .. tostring(Mp.FOOT.k3) .. ")")
  _h.run_ticks(1); redraw()
  ok(Mp.FOOT.k3 == "ERASE" and Mp.FOOT.arc ~= nil and hatched(),
    "...and at " .. TAP .. " frames ERASE, the arc and the hatch")
  local h0 = hatch_n()
  _h.run_ticks(4); redraw()
  ok(hatch_n() > h0, "...the hatch fills the wave from the left with the ring")
  key(3, 0); key(1, 0); _h.run_ticks(1)
  ok(CTX.wave_any, "...released in the abort zone, the take stays")
end

-- ============================================================================
-- 9 · the recording track's cell reads REC in either blink phase
-- ============================================================================
-- The lit phase was the focus's white box, so on a track page half the blink
-- looked like no recording. Each phase must differ from every other drawing
-- of that cell: the box (a page that edits it) and the underline (a shared page).
do
  local function cell(n) return region((n - 1) * 6, 0, n * 6 - 1, 7) end
  local keep = CTX.frame
  local function at(phase) CTX.frame = 400 + phase; redraw() end
  params:set("track_sel", 2)
  T.goto_page("EFFECT"); _h.run_ticks(30)
  at(0); local box = cell(2)
  at(2); ok(cell(2) == box, "the focus box is steady while nothing records")
  T.goto_page("DELAY"); _h.run_ticks(30)
  at(0); local line = cell(2)
  params:set("rec", 1)
  for _, page in ipairs({ "EFFECT", "DELAY" }) do
    T.goto_page(page); _h.run_ticks(30)
    for _, ph in ipairs({ 0, 2 }) do
      at(ph)
      local c = cell(2)
      ok(Mp.CELL[2] == "rec" and c:find("[1-9]") ~= nil and c ~= box and c ~= line,
        page .. ", blink phase " .. ph .. ": the recording cell is neither the box nor the underline")
    end
  end
  params:set("rec", 0)
  CTX.frame = keep
  params:set("track_sel", 1)
  _h.run_ticks(1)
end

-- ============================================================================
-- 10 · numbers and tags stay on the screen
-- ============================================================================
do
  -- TAKE's elapsed seconds at the widest (58.2S): it lost its S's last two
  -- columns from 20 s on
  T.goto_page("TAKE"); _h.run_ticks(30)
  params:set("rec", 1)
  _h.run_ticks(1)
  CTX.rec_waiting = false
  CTX.rec_arm_phase, CTX.rec_phase = 0, 0.97
  redraw()
  local right = -1
  for y = 46, 55 do for x = 70, 127 do if px(x, y) > 0 then right = math.max(right, x) end end end
  ok(right >= 110 and right <= 125, "TAKE's count at 58 s ends inside the screen (x " .. right .. ")")
  params:set("rec", 0)
  _h.run_ticks(1)
  -- MOTION: a modulator that goes out to MIDI and crow says >OUT after its wave
  local function tgt(id)
    for k, t in ipairs(CTX.lfo.TARGETS) do if t == id then return k + 1 end end
  end
  T.goto_page("MOTION"); _h.run_ticks(30)
  params:set("motion_rec", 0)
  params:set("lfo1_target", tgt("cutoff")); params:set("lfo1_depth", 0.6)
  params:set("out_src", 4); params:set("out_midi", 1); params:set("out_crow", 1)
  params:set("mod_focus", 2)
  _h.run_ticks(2); redraw()
  -- the tag is the row's one level-6 ink (a scrollbar on x 127 is 2 or 9)
  local edge, tag = false, false
  for y = 9, 54 do
    if px(126, y) == 6 or px(127, y) == 6 then edge = true end
    for x = 105, 125 do if px(x, y) == 6 then tag = true end end
  end
  ok(tag and not edge, ">OUT draws whole, clear of the screen's last two columns")
  params:set("out_src", 1); params:set("out_midi", 0); params:set("out_crow", 0)
  params:set("lfo1_depth", 0); params:set("lfo1_target", 1); params:set("mod_focus", 1)
  _h.run_ticks(1)
end

-- ============================================================================
-- A · TAKE (the ninety-fifth change): the stage is the take, not the buffer
-- ============================================================================
do
  local U = CTX.ui
  params:set("track_sel", 1)
  T.goto_page("TAKE"); CTX.page_flash = nil
  params:set("pos_start", 0.02); params:set("pos_end", 0.06)
  _h.run_ticks(U.SAY_FRAMES + 1); redraw()
  -- the take of about 7 s fills the stage: its last sound is far right
  local last = 0
  for x = 2, 125 do if px(x, 33) >= U.LAB then last = x end end
  ok(last > 90, "a take of 7 s fills the stage from the left (its sound ends at x " .. last .. ")")
  ok(#Mp.track_wave(1) == 1024, "the take's picture has 1024 bins")
  -- the window: inside VAL, outside LAB, two brackets at HAND
  local lx, rx = Mp.take_x(0.02), Mp.take_x(0.06)
  ok(px(lx, 22) == 15 and px(lx, 44) == 15 and px(rx, 30) == 15, "the window is two brackets at HAND")
  local inv, outl = false, false
  for x = lx + 2, rx - 2 do if px(x, 33) == U.VAL then inv = true end end
  for x = rx + 2, 125 do if px(x, 33) == U.LAB then outl = true end end
  ok(inv and outl,
    "...the wave inside it is at VAL, outside at LAB")
  -- the bracket a knob moves is 2 px thick, the other drops to VAL
  enc(3, 1); redraw()
  rx = Mp.take_x(params:get("pos_end"))
  ok(px(rx, 30) == 15 and px(rx - 1, 30) == 15 and px(lx, 30) == U.VAL,
    "E3: the end bracket is 2 px thick and the start one drops to VAL")
  _h.run_ticks(12); redraw()
  -- the title row: the source tag, the state word
  ok(px(2, 11) > 0 and px(2, 11) < 15, "at rest the title row has no chip: a tag names the source")
  -- THE MAP: the window 3 px high at VAL where it is in the 60 s
  local mx = U.map_x(0.04)
  ok(px(mx, 48) == U.VAL and px(mx, 50) == U.VAL, "the map shows the window in the 60 s")
  -- a pass that records: the chip REC is white, the flag solid
  params:set("rec", 1); _h.run_ticks(1)
  CTX.rec_waiting = false
  CTX.rec_phase = 0.05
  redraw()
  ok(px(2, 11) == 15, "while a pass records, REC is a white chip")
  local fx = Mp.take_x(0.05)
  ok(px(fx, 23) == 15 and px(fx, 40) == 15, "...and the flag writes, solid on its line")
  CTX.rec_waiting = true; redraw()
  ok(px(2, 11) ~= 15, "armed and waiting for sound, REC is a tag")
  CTX.rec_waiting = false
  -- the pass closes: THE SAY reads its length, and the view lands in 3 frames
  params:set("rec", 0); _h.run_ticks(1); redraw()
  local said = CTX.say_text
  ok(type(said) == "string" and said:find("^TAKE %d+%.%dS$") ~= nil,
    "a pass that closes says its length (" .. tostring(said) .. ")")
  local lo, hi = params:get("pos_start"), params:get("pos_end")
  ok(px(U.map_x((lo + hi) / 2), 49) == U.VAL, "...and on the landing's first frame the map already has the true window")
  _h.run_ticks(4); redraw()
  ok(Mp.TK.land == nil, "...the landing is over after 3 frames")
  params:set("pos_start", 0); params:set("pos_end", 1)
end

-- ============================================================================
-- 11 · FZ: any track's freeze is a hold the header shows
-- ============================================================================
do
  local FZ
  for _, f in ipairs(Mp.HFLAGS) do if f.id == "FZ" then FZ = f end end
  T.goto_page("DELAY"); _h.run_ticks(2)
  params:set("t3_pv_freeze", 1); redraw()
  ok(FZ.on and FZ.x ~= nil, "track 3's freeze lights FZ")
  params:set("t3_pv_freeze", 0); redraw()
  ok(not FZ.on, "...and FZ goes with it")
end

-- ============================================================================
-- 12 · SCENE names both ends of the crossfader (the hundred and third change:
--      A and B at 2x at the two ends, the slot or LIVE beside each, a bar
--      under A's cell, the cue in THE SAY's band)
-- ============================================================================
-- reads() compares the lit pixels in a string's box with that string drawn
-- alone in the same font, so a label that is cut, moved or overdrawn fails.
-- reads15() does the same with the HAND pixels only, for words on a band.
do
  local U = CTX.ui
  local Mf = CTX.font
  local function mask(x, y, w, sc, only15)
    local t = {}
    for yy = y, y + 5 * sc - 1 do
      for xx = x, x + w - 1 do
        local v = px(xx, yy)
        t[#t + 1] = (only15 and v == 15 or (not only15 and v > 0)) and "1" or "0"
      end
    end
    return table.concat(t)
  end
  local function reads(str, x, y, sc, only15)
    sc = sc or 1
    local w = Mf.text_w(str, sc)
    local drawn = mask(x, y, w, sc, only15)
    screen.clear()
    Mf.ptext(str, x, y, sc, 15)
    local want = mask(x, y, w, sc, only15)
    redraw()
    return drawn == want
  end
  local function lmax(x0, y0, x1, y1)
    local m = 0
    for y = y0, y1 do for x = x0, x1 do m = math.max(m, px(x, y)) end end
    return m
  end
  local cell_x = Mp.SC.cell_x
  local function bw(str) return Mf.text_w(str, 1) end
  T.goto_page("SCENE"); CTX.page_flash = nil
  params:set("orbit_on", 0)
  params:set("scene_morph_amt", 0); _h.run_ticks(2)
  params:set("scene_slot", 1); T.pulse("scene_capture")
  params:set("cutoff", 5000)
  params:set("scene_slot", 4); T.pulse("scene_capture")
  params:set("scene_slot", 8); T.pulse("scene_capture")
  params:set("scene_slot", 4)
  params:set("scene_slot_a", 1)
  _h.run_ticks(25)                           -- the SAVED say has gone
  params:set("scene_morph_amt", 0.4); _h.run_ticks(2)
  redraw()
  ok(reads("A", 2, 40, 2) and reads("1", 13, 45), "the fade's left end reads A at 2x and 1 beside it")
  ok(reads("B", 126 - Mf.text_w("B", 2), 40, 2) and reads("4", 115 - bw("4"), 45),
    "...its right end reads B at 2x and 4 beside it")
  ok(lmax(2, 40, 10, 49) == 15 and lmax(117, 40, 125, 49) == U.LAB,
    "...and the nearer end (A, at 0.4) is the bright one")
  ok(lmax(cell_x(1), 36, cell_x(1) + 11, 37) == U.VAL, "A is a bar under its cell, bright: it is the fader's A")
  local others = 0
  for i = 2, 8 do others = math.max(others, lmax(cell_x(i), 36, cell_x(i) + 11, 37)) end
  ok(others == 0, "...and under no other cell")
  ok(lmax(cell_x(4), 22, cell_x(4) + 11, 34) == 15, "B is the white tile")
  ok(px(cell_x(8), 28) == U.LAB and px(cell_x(8) + 1, 28) == 0 and px(cell_x(8) + 2, 24) == U.LAB,
    "the scene that plays (the last captured, 8) wears a black ring inside its tile")
  local mid = Mp.SC.X0 + math.floor((Mp.SC.X1 - Mp.SC.X0) / 2)
  ok(px(mid, 50) == U.LAB and px(mid, 51) == U.LAB, "a tick under the rail marks the middle, where the switches cross")
  ok(reads("A", Mp.FOOT.e2, 58) and reads("1", Mp.FOOT.e2 + 7, 58),
    "the footer names E2 A·1 (" .. tostring(Mp.FOOT.e2) .. ")")
  ok(reads("B", Mp.FOOT.e3, 58) and reads("4", Mp.FOOT.e3 + 7, 58),
    "...and E3 B·4 (" .. tostring(Mp.FOOT.e3) .. ")")
  key(1, 1); redraw()
  ok(reads("FADE", Mp.FOOT.e3, 58), "...and K1 held names E3 FADE")
  key(1, 0); redraw()

  -- at the end of a fade with something only a recall lands, the cue says
  -- K2; while K1 is held (K2 is then STOP) it says to let go first (C9)
  params:set("freeze", 1)
  params:set("scene_slot", 4); T.pulse("scene_capture")
  params:set("freeze", 0)
  _h.run_ticks(25)
  params:set("scene_morph_amt", 0); _h.run_ticks(2); redraw()
  local fx = 2 + bw(CTX.clock_word()) + 5
  ok(reads("K1+E3 FADES", fx, 13), "at rest with B filled, the title row reads K1+E3 FADES (DECISION 2)")
  ok(lmax(112, 51, 126, 55) == 0, "...and no +K2 while the fade rests")
  params:set("scene_morph_amt", 0.3); _h.run_ticks(2); redraw()
  ok(not reads("K1+E3 FADES", fx, 13), "...and it leaves during the fade")
  ok(reads("+K2", 126 - bw("+K2"), 51), "part of B out of the fade's reach: +K2 under the B end mid-fade")
  params:set("scene_morph_amt", 1); _h.run_ticks(2); redraw()
  local cue = "K2 TO LAND THE REST"
  ok(px(0, 10) == U.RAIL and reads(cue, math.floor(64 - bw(cue) / 2 + 0.5), 13, 1, true),
    "the end of the fade says K2 TO LAND THE REST in the band")
  key(1, 1); redraw()
  cue = "LET GO OF K1 THEN K2"
  ok(reads(cue, math.floor(64 - bw(cue) / 2 + 0.5), 13, 1, true),
    "...and with K1 held, LET GO OF K1 THEN K2 (the review, finding 4)")
  key(1, 0)
  params:set("scene_morph_amt", 0.4); _h.run_ticks(2); redraw()

  -- A changed mid-fade: the fade keeps the A it left from, and the bar
  -- under the new A waits dim
  params:set("scene_slot_a", 8); _h.run_ticks(1); redraw()
  ok(reads("1", 13, 45), "A changed mid-fade: the left end still reads 1")
  ok(lmax(cell_x(8), 36, cell_x(8) + 11, 37) == U.LAB, "...and the bar under cell 8 waits dim")
  params:set("scene_morph_amt", 0); _h.run_ticks(2); redraw()
  ok(reads("8", 13, 45) and lmax(cell_x(8), 36, cell_x(8) + 11, 37) == U.VAL,
    "...home at 0, A 8 takes over, at the end and on its cell")

  -- the widest labels stay on the screen and clear of the rail
  params:set("scene_slot_a", 0); params:set("scene_slot", 8)
  params:set("scene_morph_amt", 0.6); _h.run_ticks(2); redraw()
  ok(reads("LIVE", 13, 45), "A = LIVE: the left end reads LIVE")
  ok(reads("8", 115 - bw("8"), 45), "...and slot 8 reads 8")
  local any = 0
  for i = 1, 8 do any = math.max(any, lmax(cell_x(i), 36, cell_x(i) + 11, 37)) end
  ok(any == 0, "...and with A LIVE no cell carries the A")
  -- the handle parked at either end keeps a gap of dark columns to the label
  params:set("scene_morph_amt", 0); _h.run_ticks(2); redraw()
  local lw = 13 + bw("LIVE")
  ok(reads("LIVE", 13, 45) and lmax(lw, 40, Mp.SC.X0 - 4, 50) == 0,
    "the handle at 0 stays clear of LIVE (x " .. (lw - 1) .. ")")
  params:set("scene_morph_amt", 1); _h.run_ticks(2); redraw()
  ok(reads("8", 115 - bw("8"), 45) and lmax(Mp.SC.X1 + 4, 40, 115 - bw("8") - 1, 50) == 0,
    "the handle at 1 stays clear of 8 (x " .. (115 - bw("8")) .. ")")
  ok(lmax(127, 36, 127, 47) == 0, "...and nothing reaches the last column")

  params:set("scene_morph_amt", 0); _h.run_ticks(2)
  for _, s in ipairs({ 1, 4, 8 }) do params:set("scene_slot", s); T.pulse("scene_clear") end
  params:set("scene_slot", 1); params:set("cutoff", 20000)
  _h.run_ticks(1)
end

-- ============================================================================
-- 13 · the notice (the plugin's install asks for a RESTART): framed, whole,
--      and gone at the first key after it showed
-- ============================================================================
do
  T.goto_page("TAKE"); _h.run_ticks(2)
  CTX.notice, CTX.notice_from = { "PLUGIN INSTALLED", "SYSTEM > RESTART" }, nil
  redraw()
  local w = math.max(CTX.font.text_w("PLUGIN INSTALLED", 1), CTX.font.text_w("SYSTEM > RESTART", 1))
  local x0 = math.floor(64 - (w + 12) / 2)
  ok(x0 >= 2 and x0 + w + 12 <= 126, "the notice fits the screen (" .. x0 .. " to " .. (x0 + w + 12) .. ")")
  ok(px(x0, 25) == 12 and px(x0 + w + 11, 25) == 12, "the notice is framed")
  local ink = 0
  for y = 26, 45 do for x = x0 + 2, x0 + w + 9 do if px(x, y) == 15 then ink = ink + 1 end end end
  ok(ink > 60, "the notice's two lines are drawn (" .. ink .. " lit pixels)")
  _h.run_ticks(2); redraw()
  ok(CTX.notice ~= nil, "the notice stays while nothing is touched")
  enc(3, 1); enc(3, -1); _h.run_ticks(1); redraw()
  ok(CTX.notice == nil, "the first knob after it showed takes it away")
  ok(px(x0, 25) ~= 12 or px(x0 + w + 11, 25) ~= 12, "...and its frame is gone")
end

-- ============================================================================
-- 14 · TAPE says what a pass records, and says when a pass hears nothing
--      (the hundredth change: the source is a tag in every state, and the
--      message is THE SAY's band, held as long as its cause)
-- ============================================================================
do
  local U = CTX.ui
  local function amps(i, o)
    _h.push("amp_in_l", i); _h.push("amp_in_r", i)
    _h.push("amp_out_l", o); _h.push("amp_out_r", o)
  end
  -- the tag: the second box of the title row; its frame's level
  local function tag_level()
    local word = (params:get("tape_rec") == 1) and "REC" or (CTX.twave_any and "PLAY" or "STOP")
    local x = 2 + CTX.font.text_w(word, 1) + 6 + 2       -- the tag's left edge
    return px(x, 15), x
  end
  local function band() return px(0, 10) == U.RAIL and px(127, 20) == U.RAIL end
  T.goto_page("TAPE"); CTX.page_flash = nil; _h.run_ticks(2)
  params:set("cut_source", 1); _h.run_ticks(1); redraw()
  local l = tag_level()
  ok(l == U.LAB, "at WET, the default, TAPE's source tag is dim (level " .. l .. ")")
  params:set("cut_source", 0); _h.run_ticks(1); redraw()
  l = tag_level()
  ok(l == U.VAL, "at DRY it is bright: the tape records the input alone (level " .. l .. ")")
  params:set("cut_source", 1)
  local w = CTX.font.text_w("NO SOUND - K1+E3 SOURCE", 1)
  ok(w <= 124, "the hint fits the screen (" .. w .. " px)")
  amps(0, 0); _h.run_ticks(1)
  params:set("tape_rec", 1)
  _h.run_ticks(4); redraw()
  ok(not band() and tag_level() > 0, "a pass that just opened says nothing yet, and still names its source")
  _h.run_ticks(30); redraw()
  ok(band(), "after a second of silence at the source it says NO SOUND - K1+E3 SOURCE")
  _h.run_ticks(60); redraw()
  ok(band(), "...and holds it as long as the source is silent")
  amps(0, 0.5); _h.run_ticks(2); redraw()
  ok(not band(), "the hint leaves when the source sounds")
  params:set("tape_rec", 0); _h.run_ticks(1); redraw()
  ok(not band(), "a pass that heard a sound closes without a message")
  amps(0, 0); _h.run_ticks(1)
  params:set("tape_rec", 1); _h.run_ticks(6)
  params:set("tape_rec", 0); _h.run_ticks(1); redraw()
  ok(band() and CTX.tape_msg == "NO SOUND RECORDED", "a pass that heard nothing closes with NO SOUND RECORDED")
  _h.run_ticks(40); redraw()
  ok(not band(), "...and the message leaves after two seconds")
  -- the reels' pack winds from the left to the right as the loop goes round
  local function pack(x0, x1)
    local n = 0
    for y = 24, 42 do for x = x0, x1 do if px(x, y) == U.RAIL then n = n + 1 end end end
    return n
  end
  local keep_any, keep_ph = CTX.twave_any, CTX.tape_phase
  CTX.twave_any = true
  params:set("loop_start", 0.2); params:set("loop_end", 0.4)
  CTX.tape_phase = 0.21; redraw()
  local l0, r0 = pack(2, 20), pack(107, 125)
  CTX.tape_phase = 0.39; redraw()
  local l1, r1 = pack(2, 20), pack(107, 125)
  ok(l0 > l1 and r1 > r0, "the tape winds from the left reel onto the right one as the loop goes round")
  CTX.twave_any, CTX.tape_phase = keep_any, keep_ph
  -- leave the tape empty and whole
  params:set("loop_start", 0); params:set("loop_end", 1)
  CTX.clear_twave(); CTX.tape_msg = nil
  _h.run_ticks(1); redraw()
  ok(tag_level() > 0, "an empty tape still names its source")
end

-- ============================================================================
-- C11 · TRACKS with K1: a send into an effect whose WET is 0 is hollow, and
-- opening one says so in THE SAY. The sends keep the four rows.
-- ============================================================================
do
  local U = CTX.ui
  T.goto_page("TRACKS"); CTX.page_flash = nil
  params:set("track_sel", 1); params:set("route_sel", 5)      -- T1 > R
  local rm = params:get("rev_mix")
  params:set("rev_mix", 0); params:set("fx_rev", 0)
  key(1, 1); _h.run_ticks(2)
  params:set("fx_rev", 0.5); _h.run_ticks(1); redraw()
  ok(CTX.say_text == "REVERB WET IS 0" and U.saying() and px(0, 10) == U.RAIL,
    "opening a send into the reverb at WET 0 says REVERB WET IS 0 in the say")
  ok(px(20, U.ROW_Y[1] + 2) == U.RAIL, "...the say covers the first row while it lives")
  _h.run_ticks(U.SAY_FRAMES + 1); redraw()
  ok(not U.saying(), "after a second the say is gone")
  local x, y = Mp.TR.cx(6), U.ROW_Y[1]                 -- the T1 > R cell, on row 1
  ok(px(x, y) == U.LAB and px(x + 2, y + 2) == 0 and px(x + 1, y + 3) == 0,
    "...and the cell on the track's row is hollow")
  ok(px(x - 2, y - 2) == 15 and px(x + 11, y + 6) == 15, "...framed white: the cursor")
  ok(px(Mp.TR.cx(1) + 4, y + 2) == U.RAIL and px(Mp.TR.cx(1), y) <= U.HAIR,
    "the track's own column is a dash, not a cell")
  local head = false
  for xx = x, x + 10 do for yy = 50, 54 do if px(xx, yy) == 15 then head = true end end end
  ok(head, "the cursor's column head on the floor is at HAND")

  params:set("rev_mix", 0.5); redraw()
  ok(px(x + 2, y + 2) > 0 and px(x + 1, y + 3) > 0, "with the reverb's WET up the cell is filled")
  params:set("fx_rev", 0); params:set("rev_mix", rm)
  key(1, 0); _h.run_ticks(1)
end

-- ============================================================================
-- T · TRACKS and MASTER on THE ROW LAW (the ninety-third change)
-- ============================================================================
do
  local U = CTX.ui
  T.goto_page("TRACKS"); CTX.page_flash = nil
  params:set("track_sel", 2); _h.run_ticks(1); CTX.page_flash = nil; redraw()
  local y2 = U.ROW_Y[2]
  ok(px(1, y2 - 2) == 15 and px(0, y2 - 2) == U.HAIR and px(127, y2 + 6) == U.HAIR,
    "the focused row has a hair band and a white cell")
  ok(px(1, U.ROW_Y[1] - 2) == 0, "...and only that row")
  -- the pan has a column: a pip on a 7 px rail, at LAB in the middle
  params:set("t2_pan", 0); redraw()
  ok(px(83, y2 + 1) == U.LAB and px(80, y2 + 2) == U.HAIR, "a centred pan is a LAB pip on the rail")
  params:set("t2_pan", 1); redraw()
  ok(px(83, y2 + 1) ~= U.LAB and px(86, y2 + 1) > 0, "...and a pan to the right moves the pip right")
  params:set("t2_pan", 0)
  -- the level bar: its knob tick follows the level
  local function tick_x(y)
    for x = 125, 90, -1 do if px(x, y - 1) >= U.LAB and px(x, y) >= U.LAB and px(x, y + 5) >= U.LAB then return x end end
  end
  params:set("track_sel", 1); _h.run_ticks(1); CTX.page_flash = nil
  params:set("grain_level", 1); redraw()
  local a = tick_x(U.ROW_Y[1])
  params:set("grain_level", 0.5); redraw()
  local b = tick_x(U.ROW_Y[1])
  ok(a and b and b < a, "the level's knob is a tick that moves with the level (" .. tostring(a) .. ", " .. tostring(b) .. ")")
  params:set("grain_level", 1)
  params:set("mute_1", 1); redraw()
  local ink = 0
  for x = 90, 110 do if px(x, U.ROW_Y[1] + 2) > U.HAIR then ink = ink + 1 end end
  ok(ink > 3 and px(124, U.ROW_Y[1] + 2) <= U.HAIR, "a muted track says MUTE in the bar's place")
  params:set("mute_1", 0); redraw()
  -- MASTER: four rows, the crossfade handle between the two gain bars
  T.goto_page("MIX"); CTX.page_flash = nil
  -- (the 116th change) the crossfade is one upright fader in the pan's
  -- column between ENG and TAPE: up is the engine, down the tape
  local fx = U.COL.PAN + 3
  params:set("mix", 0); redraw()
  local h0 = px(fx, 22) == 15 and px(fx, 37) ~= 15
  params:set("mix", 1); redraw()
  local h1 = px(fx, 37) == 15 and px(fx, 22) ~= 15
  ok(h0 and h1, "MASTER: E2 moves the crossfade fader from ENG to TAPE")
  ok(px(124, 34) == U.VAL and px(124, 24) ~= U.VAL, "...thrown to the tape, the tape's bar is full and the engine's is not")
  params:set("mix", 0.5); redraw()
  ok(px(124, 34) == U.VAL and px(124, 24) == U.VAL, "...in the middle both decks are full")
  key(1, 1); _h.run_ticks(1); redraw()
  ok(px(Mp.MI.X0, 28) > 0 and px(Mp.MI.X1, 28) > 0 and px(Mp.MI.BX, Mp.MI.ROWS[1][3]) > 0
      and px(Mp.MI.BX, Mp.MI.ROWS[2][3]) > 0,
    "K1 held on MASTER: IN branches into MON and DRY and they join at OUT, a bar on each")
  key(1, 0); _h.run_ticks(1)
end

-- ============================================================================
-- K · THE KIT (lib/mui.lua, the ninety-first change): the shared objects
-- ============================================================================
do
  local U = CTX.ui
  local Mf = CTX.font
  ok(U ~= nil and U.HAND == 15 and U.VAL == 10 and U.LAB == 5 and U.HAIR == 1,
    "the kit is handed to the pages as ctx.ui, with its greys")
  ok(U.RAIL == 3, "RAIL is 3: it must separate from HAIR in a dark room")
  -- a chip is a white box with black text, a tag a frame with text in it
  screen.clear()
  local w = U.chip("PLAY", 2, 11)
  ok(w == Mf.text_w("PLAY", 1) + 6, "a chip is as wide as its word and 6: 3 px each side")
  ok(px(2, 11) == 15 and px(2 + w - 1, 19) == 15 and px(2 + w, 15) == 0,
    "a chip is a white box, 9 px high")
  ok(px(5, 13) == 0, "...with its text cut out in black")
  screen.clear()
  w = U.tag("IN", 2, 11, U.VAL)
  ok(px(2, 11) == U.VAL and px(2 + w - 1, 19) == U.VAL and px(3, 12) == 0,
    "a tag is a 1 px frame, hollow")
  -- the title row runs left to right and the state word ends at x 126
  screen.clear()
  U.title(); U.t_chip("REC", true); U.t_tag("IN"); U.t_word("DUB"); U.t_state("6.2S")
  ok(px(2, 11) == 15, "the title row's chip starts at x 2")
  ok(px(126, 13) > 0 or px(125, 13) > 0 or px(126, 17) > 0 or px(125, 17) > 0,
    "the state word is right-aligned at x 126")
  screen.clear()
  U.title(); U.t_chip("OFF", false)
  local white = false
  for y = 10, 20 do for x = 0, 40 do if px(x, y) == 15 then white = true end end end
  ok(not white, "a chip whose state does not sound is a dim tag: nothing white")
  -- the string tables cover their whole range (a nil is a black screen)
  local full = true
  for i = 0, 600 do if type(U.SECS[i]) ~= "string" then full = false end end
  ok(full and U.secs(60) == "60.0S" and U.secs(5.24) == "5.2S" and U.secs(99) == "60.0S",
    "the seconds table covers 0.0S to 60.0S and clamps")
  ok(U.pct(0.4) == "40%" and U.pct(2) == "100%" and U.pct(-1) == "0%", "the percent table clamps")
  ok(U.ms(0.3) == "300MS" and U.ms(9) == "2000MS", "the milliseconds table covers 2000MS")
  ok(U.db(1) == "0.0DB" and U.db(0.5) == "-6.0DB" and U.db(0) == "-INF" and U.db(1.5) == "+3.5DB",
    "the dB table goes in half steps, and silence is -INF")
  ok(U.pan(0) == "PAN C" and U.pan(0.6) == "PAN R60" and U.pan(-0.6) == "PAN L60",
    "the pan reads in words a player knows")
  for _, str in ipairs({ U.SECS[600], U.DB[-80], U.MS[2000], U.PAN[-100] }) do
    ok(Mf.text_w(str, 2) + 11 <= 124, "the widest strings fit the value pop (" .. str .. ")")
  end
  -- the map: the rail, the material, the window, the head
  screen.clear()
  U.map(0.5, 0.1, 0.3, 0.2)
  ok(px(124, 49) == U.HAIR and px(50, 49) == U.LAB, "the map: the 60 s are a hair rail, the material is at LAB")
  ok(px(U.map_x(0.15), 48) == U.VAL and px(U.map_x(0.15), 50) == U.VAL, "...the window is 3 px high")
  ok(px(U.map_x(0.2), 47) == U.HAND and px(U.map_x(0.2), 51) == U.HAND, "...and the head is a tick")
  -- the two heads
  screen.clear()
  U.needle(40); U.flag(60, true); U.flag(80, false)
  ok(px(40, 23) == 15 and px(40, 43) == 15 and px(40, 22) == 0, "the needle is a line from y 23 to 43")
  ok(px(60, 23) == 15 and px(58, 21) == 15 and px(60, 44) == 15, "a flag that writes is solid on its line")
  ok(px(80, 23) == 0 and px(78, 21) == U.VAL and px(80, 30) == 0, "a flag that waits is hollow, with no line")
  -- the level bar: travel, meter, knob, the two dots at 0 dB
  screen.clear()
  U.level_bar(90, 22, 36, 20, 10, 30, true)
  ok(px(92, 24) == U.VAL and px(105, 24) == U.RAIL and px(124, 24) == U.HAIR,
    "the level bar: meter over travel over the empty bar")
  ok(px(110, 21) == U.HAND and px(110, 27) == U.HAND, "...the knob is a tick 7 px high")
  ok(px(120, 21) == U.LAB and px(120, 27) == U.LAB, "...and two dots mark 0 dB")
  -- the ease tables end at 1
  ok(U.ease(3, 3) == 1 and U.ease(4, 9) == 1 and U.ease(3, 0) == 0 and U.ease(3, 1) == 0.5,
    "a landing is a table: 3 frames stand at 0.5, 0.85 and 1")
  -- the picker: the choice at 2x, its neighbours, what it brings with no encoder names
  screen.clear()
  U.picker({ "OFF", "PLAY", "GRAIN", "WARP" }, 3, "A CLOUD OF", "SMALL BITS", "SIZE", "DENSITY",
    "SRC", { "TAKE", "LIVE" }, 2)
  local ink2x = false
  for y = 27, 36 do for x = 6, 50 do if px(x, y) == 15 then ink2x = true end end end
  ok(ink2x and px(0, 30) == 15, "the picker shows its choice at 2x beside a white bar")
  ok(px(66, 30) == U.RAIL, "...and a rail parts the wheel from what the choice is")
  redraw()
end

-- ============================================================================
-- H · THE CHROME (the ninety-second change): MASTER, the say, the two pops,
-- the opening's flight
-- ============================================================================
do
  local U = CTX.ui
  T.goto_page("MIX"); CTX.page_flash = nil
  redraw()
  ok(Mp.TITLE.MIX == "MASTER", "the page MIX is titled MASTER")
  local ink = 0
  for x = 26, 60 do if px(x, 3) > 0 then ink = ink + 1 end end
  ok(ink > 10, "...and the header draws the longer name")
  -- THE SAY: a RAIL band across the title row with the sentence at HAND,
  -- for 1.2 s, then gone. One place on every page. On THE FADE (the 121st
  -- change) it comes in at VAL and leaves over three frames: VAL, LAB, and
  -- RAIL on a HAIR band.
  T.goto_page("FILTER"); CTX.page_flash = nil
  CTX.say("SAID HERE", false)
  redraw()
  ok(px(0, 10) == U.RAIL and px(127, 20) == U.RAIL, "the say is a RAIL band across the title row")
  local function say_lv()
    local m = 0
    for x = 30, 100 do for y = 13, 17 do m = math.max(m, px(x, y)) end end
    return m
  end
  ok(say_lv() == U.VAL, "...its sentence comes in at VAL")
  _h.run_ticks(1); redraw()
  ok(say_lv() == 15, "...with its sentence at HAND")
  _h.run_ticks(U.SAY_FRAMES - 5); redraw()
  ok(say_lv() == 15, "...for its whole life")
  local lv = {}
  for i = 1, 3 do _h.run_ticks(1); redraw(); lv[i] = say_lv() end
  ok(lv[1] == U.VAL and lv[2] == U.LAB and lv[3] == U.RAIL and px(0, 10) == U.HAIR,
    "...and leaves over three frames, down the greys (" .. table.concat(lv, " ") .. ")")
  _h.run_ticks(1); redraw()
  ok(px(0, 10) ~= U.RAIL or px(127, 20) ~= U.RAIL, "...and then it is gone")
  CTX.say("ON FILTER", false)
  T.goto_page("EFFECT"); CTX.page_flash = nil; redraw()
  ok(not U.saying(), "a say belongs to the page that said it")
  -- THE VALUE POP: there on the first detent, dim on its last frame, gone after
  T.goto_page("FILTER"); CTX.page_flash = nil
  enc(2, 1); redraw()
  local function pop_frame() return px(126, 47) end
  ok(pop_frame() == U.VAL, "the value pop is there on the first detent, framed at VAL")
  while CTX.frame < CTX.flash_until - 2 do _h.run_ticks(1) end
  local pl = {}
  for i = 1, 3 do redraw(); pl[i] = pop_frame(); _h.run_ticks(1) end
  ok(pl[1] < U.VAL and pl[1] > pl[2] and pl[2] > pl[3] and pl[3] > 0,
    "...leaves over three frames, down the greys (" .. table.concat(pl, " ") .. ")")
  redraw()
  ok(pop_frame() == 0, "...and is gone on the next")
  -- THE PAGE POP: the name with its track, and the twelve dots, this page a block
  enc(1, 1); redraw()
  local dx = 64 - math.floor((#CTX.PAGES * 4 - 2) / 2)
  local pg = CTX.page
  ok(px(dx + (pg - 1) * 4 - 1, 38) == 15 and px(dx + (pg - 1) * 4 + 2, 41) == 15,
    "the page pop marks this page as a 4 px block")
  local other = pg == 1 and 2 or 1
  ok(px(dx + (other - 1) * 4, 39) == U.LAB and px(dx + (other - 1) * 4 - 1, 38) == 0,
    "...and the other pages as small dots")
  _h.run_ticks(12); redraw()
  ok(px(dx + (pg - 1) * 4 - 1, 38) == 0, "...and it leaves")
  -- THE OPENING: the bars fly up into the four header cells
  CTX.splash_from = CTX.frame - 19
  CTX.last_input = CTX.splash_from - 1
  redraw()
  local cells = true
  for n = 0, 3 do if px(n * 6 + 2, 3) == 0 then cells = false end end
  ok(cells and px(64, 30) == 0, "the opening's bars land in the four track cells")
  CTX.splash_from = nil
  redraw()
end

-- ============================================================================
-- P · THE MIX POP (the ninety-fourth change): the TRACKS rows over the page
-- ============================================================================
do
  local U = CTX.ui
  params:set("track_sel", 1)
  T.goto_page("VOICE"); CTX.page_flash = nil
  key(1, 1); enc(1, 1); redraw()
  ok(px(1, U.ROW_Y[1] - 2) == 15 and px(0, 54) == U.LAB and px(127, 54) == U.LAB,
    "the pop draws the rows with the focus's white cell, and a line at y 54")
  local function tick_x(y)
    for x = 125, 90, -1 do if px(x, y - 1) >= U.LAB and px(x, y) >= U.LAB and px(x, y + 5) >= U.LAB then return x end end
  end
  local a = tick_x(U.ROW_Y[1])
  enc(3, -6); redraw()
  local b = tick_x(U.ROW_Y[1])
  ok(a and b and b < a, "E3 in the pop moves the focused row's level tick")
  local hidden = false
  for x = 90, 125 do if px(x, 41) == U.VAL or px(x, 40) == U.VAL then hidden = true end end
  ok(not hidden, "...and no value pop covers track 4's bar")
  local val = false
  for x = 102, 126 do for y = U.ROW_Y[1], U.ROW_Y[1] + 4 do if px(x, y) == 15 then val = true end end end
  ok(val, "...its dB reads at the end of its bar, white while E3 turns (the 111th change)")
  local dbs = 0
  for n = 2, 4 do
    for x = 110, 126 do if px(x, U.ROW_Y[n] + 2) > 0 then dbs = dbs + 1; break end end
  end
  ok(dbs == 3, "...and every row says its dB while the pop is up")
  local keys = 0
  for x = 2, 40 do if px(x, 60) > 0 then keys = keys + 1 end end
  ok(keys > 6, "the footer's key words are still drawn")
  -- the pan: a handle off the middle of the strip
  params:set("pan", 0); redraw()
  local mid = U.COL.STRIP + 15
  ok(px(mid, U.ROW_Y[1] - 1) == 15, "a centred pan's handle stands in the middle of the strip")
  local p0 = params:get("pan")
  enc(2, 3)
  ok(params:get("pan") > p0, "E2 in the pop moves the pan")
  params:set("pan", 0.6); redraw()
  ok(px(mid, U.ROW_Y[1] - 1) ~= 15 and px(mid + 9, U.ROW_Y[1] - 1) == 15 and px(mid + 3, U.ROW_Y[1] + 2) == U.VAL,
    "...the handle stands off the middle by the pan, filled from the middle")
  enc(3, 6)
  key(1, 0); _h.run_ticks(1); redraw()
  ok(px(0, 54) ~= U.LAB or px(127, 54) ~= U.LAB, "K1's release takes the pop away")
  params:set("pan", 0)
end

-- ============================================================================
-- V · VOICE and THE PICKER (the ninety-sixth change)
-- ============================================================================
do
  local U = CTX.ui
  local function white(y0, y1)
    for y = y0, y1 do for x = 0, 127 do if px(x, y) == 15 then return true end end end
    return false
  end
  params:set("track_sel", 1)
  T.goto_page("VOICE"); CTX.page_flash = nil
  local kept = {}
  for _, id in ipairs({ "scan", "pitch", "clouds_fb", "pv_freeze" }) do kept[id] = params:get(id) end
  params:set("mode", 5); params:set("pos_start", 0.02); params:set("pos_end", 0.1)
  _h.run_ticks(8); Mp.VO.AT[1] = -99; redraw()
  ok(px(2, 11) == 15, "VOICE's chip is white while the voice sounds")
  -- PLAY (the 135th change): the playhead. The take is a comb across the
  -- stage, a bar every second column and nothing between, the head a white
  -- hairline at x 64 with a cap at each end, the comet behind it
  local ink, gaps = 0, 0
  for x = 2, 124, 2 do if px(x, 33) > 0 then ink = ink + 1 end end
  for x = 3, 61, 2 do if px(x, 33) == 0 then gaps = gaps + 1 end end
  ok(ink == 62 and gaps == 30, "PLAY draws the take as a comb across the stage (" .. ink
    .. " bars, " .. gaps .. " gaps left of the head)")
  local hair = true
  for y = 21, 44 do if px(64, y) ~= 15 then hair = false end end
  ok(hair and px(62, 21) == 15 and px(66, 44) == 15 and px(62, 23) ~= 15 and px(63, 33) == 0,
    "...and the head reads it at x 64: a white hairline, a cap at each end, clear on both sides")
  ok(px(62, 33) > px(54, 33) and px(54, 33) > px(20, 33) and px(20, 33) == px(100, 33),
    "...what it just played a comet behind it: " .. px(62, 33) .. ", " .. px(54, 33)
    .. ", then the take's own " .. px(20, 33))
  ok(px(Mp.VO.mx(0.06), 55) == U.VAL and px(Mp.VO.mx(0.02), 54) == U.LAB,
    "...and the thin map shows the window in the 60 s, between its ticks")
  -- THE VALUES: the two knobs under the stage, by name and in their units
  local function row(y0, y1, x0, x1)
    local t = {}
    for y = y0, y1 do for x = x0, x1 do t[#t + 1] = px(x, y) end end
    return table.concat(t, ",")
  end
  local function lit(x0, x1, y0, y1, l)
    for y = y0, y1 do for x = x0, x1 do if px(x, y) == l then return true end end end
    return false
  end
  ok(lit(2, 20, 47, 51, U.LAB) and lit(30, 60, 47, 51, U.VAL) and lit(100, 123, 47, 51, U.VAL),
    "VOICE reads its two knobs under the stage: names at LAB, values at VAL")
  local rest = row(45, 53, 0, 127)
  enc(2, 1); redraw()
  ok(lit(30, 60, 45, 45, 15) and not (px(110, 40) == U.VAL and px(124, 40) == U.VAL),
    "a turned knob's value is a chip in place, and no value pop covers the stage")
  _h.run_ticks(30); redraw()
  key(1, 1); redraw()
  ok(row(45, 53, 0, 127) ~= rest, "K1 held: the values are the K1 pair's")
  key(1, 0); _h.run_ticks(1)
  params:set("scan", 1)
  -- OFF: no white on the page's body or title
  params:set("mode", 1); _h.run_ticks(1); Mp.VO.AT[1] = -99; redraw()
  ok(not white(10, 54), "VOICE OFF has nothing white: the chip is a dim tag, the take flat")
  params:set("mode", 5); redraw()
  -- a voice change crossfades the two machines (EFFECT's type change)
  params:set("mode", 3); redraw()
  ok(Mp.VO.OLD[1] == 5 and Mp.VO.CUR[1] == 3, "a voice change keeps the old voice to draw under the new one")
  _h.run_ticks(6); redraw()
  -- WARP: the lens that sounds is at HAND, the reads on their rail
  local lens = false
  for x = 2, 125 do if px(x, 35) == 15 then lens = true end end
  ok(lens, "WARP draws the window that sounds at HAND")
  -- the reads crowd at a slow SPEED and part at a fast one
  local function reads()
    redraw()
    local a, b = 999, -1
    -- (a read is a tick across the rail, rows 23 to 25)
    for x = 2, 125 do if px(x, 25) > 0 then a, b = math.min(a, x), math.max(b, x) end end
    return b - a
  end
  params:set("scan", 0.25); local slow = reads()
  params:set("scan", 2); local fast = reads()
  ok(fast > slow * 3, "WARP's reads crowd at SPEED 0.25 and part at 2 (" .. slow .. " and " .. fast .. " px)")
  params:set("scan", 1)
  -- PV: PITCH slides the spectrum up, the unmoved one a ghost
  params:set("mode", 4); _h.run_ticks(2)
  local function centre()
    redraw()
    local sx, sw = 0, 0
    for x = 2, 125 do for y = 23, 44 do if px(x, y) >= U.LAB then sx, sw = sx + x, sw + 1 end end end
    return sw > 0 and sx / sw or 0
  end
  params:set("pitch", 1); local c1 = centre()
  params:set("pitch", 2); local c2 = centre()
  ok(c1 > 0 and c2 > c1 + 4, string.format("PV: PITCH 2 slides the spectrum up (middle x %.1f to %.1f)", c1, c2))
  params:set("pitch", 1)
  -- each voice is its own machine: no two stages are the same
  local seen, same = {}, false
  for m = 2, 7 do
    params:set("mode", m); _h.run_ticks(2); Mp.VO.AT[1] = -99; redraw()
    local st = row(21, 44, 2, 125)
    for _, o in ipairs(seen) do if o == st then same = true end end
    seen[#seen + 1] = st
  end
  ok(not same, "GRAIN, WARP, PV, PLAY, CLOUD and LIVE draw six different machines")
  -- CLOUD (the 135th change): light on a matrix of dots five pixels apart.
  -- Nothing is lit off the matrix: every lit pixel is a dot's, or touches one
  params:set("mode", 6); _h.run_ticks(2); Mp.VO.AT[1] = -99; redraw()
  local off, on = 0, 0
  for y = 21, 44 do
    for x = 2, 125 do
      if px(x, y) > 0 then
        local dx, dy = (x - 4 + 1) % 5 - 1, (y - 23 + 1) % 5 - 1
        if dx > 1 or dy > 1 then off = off + 1 end
        if px(x, y) > U.RAIL then on = on + 1 end
      end
    end
  end
  ok(off == 0 and on > 0, "CLOUD lights dots of one matrix and nothing between them (" .. on
    .. " px lit, " .. off .. " off the matrix)")
  ok(px(4, 23) > 0 and px(124, 43) > 0 and px(64, 33) > 0,
    "...the matrix is centred on the stage, corner to corner")
  -- LIVE: the loop is two straight runs, a point every second column, the
  -- same on the left and the right
  params:set("mode", 7); params:set("pv_freeze", 1); _h.run_ticks(2); Mp.VO.AT[1] = -99; redraw()
  local comb, mirror = true, true
  for x = 40, 60, 2 do
    if px(x, 26) == 0 or px(x, 40) == 0 or px(x + 1, 26) ~= 0 or px(x + 1, 40) ~= 0 then comb = false end
  end
  for _, y in ipairs({ 29, 31, 33, 35, 37 }) do
    for x = 12, 21 do if (px(x, y) > 0) ~= (px(128 - x, y) > 0) then mirror = false end end
  end
  ok(comb and mirror and px(15, 33) > 0 and px(113, 33) > 0,
    "LIVE's loop: two even runs and two round ends that mirror each other")
  -- LIVE: the flag writes the ring; locked, it is hollow; FEED brightens the ring
  params:set("mode", 7); params:set("pv_freeze", 0); params:set("clouds_fb", 0); redraw()
  local function ring_sum()
    local n = 0
    for x = 20, 108 do for y = 22, 44 do n = n + px(x, y) end end
    return n
  end
  local open = ring_sum()
  local ring = row(21, 44, 2, 125)
  params:set("clouds_fb", 1); redraw()
  ok(ring_sum() > open, "LIVE: FEED keeps the ring brighter (" .. open .. " to " .. ring_sum() .. ")")
  params:set("clouds_fb", 0); params:set("pv_freeze", 1); redraw()
  ok(row(21, 44, 2, 125) ~= ring, "LIVE locked draws another ring: the flag hollow, the ring one level")
  for id, v in pairs(kept) do params:set(id, v) end
  CTX.say_text = nil                  -- (LIVE's lock said so: the say is not VOICE's)
  params:set("mode", 5); _h.run_ticks(6)
  -- THE PICKER: the footer's word is VOICE before and after TAP_FRAMES
  local TAP = CTX.TAP_FRAMES
  key(3, 1); _h.run_ticks(TAP - 1); redraw()
  ok(Mp.FOOT.k3 == "VOICE" and CTX.pick == nil, "K3 held " .. (TAP - 1) .. " frames on VOICE: no picker yet, the word is VOICE")
  _h.run_ticks(1); redraw()
  ok(CTX.pick ~= nil and Mp.FOOT.k3 == "VOICE", "...at " .. TAP .. " frames the picker opens under the same word")
  ok(px(0, 30) == 15 and px(66, 30) == U.RAIL, "the picker's wheel: a white bar at its choice, a rail beside it")
  ok(Mp.FOOT.arc == nil, "...and no arc: the picker is not a hold that fires")
  enc(3, 1); redraw()
  ok(params:get("mode") == 5 and CTX.pick.sel == 3, "E3 turns the wheel and moves nothing")
  key(1, 1); key(1, 0); key(3, 0); _h.run_ticks(1); redraw()
  ok(CTX.pick == nil and params:get("mode") == 5, "K1 closes it with no change")
  -- an empty track: the chip is a dim tag and the page invites
  params:set("track_sel", 4); _h.run_ticks(1); CTX.page_flash = nil; redraw()
  ok(not white(10, 54), "VOICE on an empty track has nothing white")
  params:set("track_sel", 1); _h.run_ticks(1)
  params:set("pos_start", 0); params:set("pos_end", 1)
end

-- ============================================================================
-- M · VOICE's MACHINES move only while heard, and allocate nothing (the 134th
-- change)
-- ============================================================================
do
  local U = CTX.ui
  params:set("track_sel", 1)
  T.goto_page("VOICE"); CTX.page_flash = nil
  local function stage()
    local t = {}
    for y = 21, 44 do for x = 2, 125 do t[#t + 1] = px(x, y) end end
    return table.concat(t, ",")
  end
  local function most()
    local m = 0
    for y = 21, 44 do for x = 2, 125 do m = math.max(m, px(x, y)) end end
    return m
  end
  local keep_mode = params:get("mode")
  local start = CTX.frame
  U.still = false
  -- GRAIN, PV (restless only while HELD), CLOUD and LIVE move on the track's
  -- clock while it sounds; under STOP every machine lies dim and still
  for _, m in ipairs({ 2, 3, 4, 5, 6, 7 }) do
    params:set("mode", m); params:set("pv_freeze", 0); _h.run_ticks(8)
    local name = Mp.VO.NAME[m] .. (m == 7 and " LIVE" or "")
    if m == 2 or m == 3 or m == 6 or m == 7 then
      local a = stage(); _h.run_ticks(3); redraw()
      ok(stage() ~= a, name .. " moves while it sounds")
    end
    params:set("stop_all", 1); _h.run_ticks(6)
    local q = stage()
    _h.run_ticks(5); redraw()
    ok(most() <= U.RAIL and stage() == q, name .. " under STOP lies dim and still (level " .. most() .. ")")
    params:set("stop_all", 0); _h.run_ticks(6)
  end
  -- each track keeps its own clock: a focus change and back finds track 1's
  -- machine where it stood
  params:set("mode", 2); _h.run_ticks(6)
  local fr = Mp.VO.FR[1]
  params:set("track_sel", 2); _h.run_ticks(5)
  params:set("track_sel", 1); _h.run_ticks(1)
  -- (a page or a track that comes back steps two frames at most, as EFFECT)
  ok(Mp.VO.FR[1] - fr <= 2, "track 1's machine waits while the focus is away (" .. (Mp.VO.FR[1] - fr) .. " frames on)")
  -- no garbage: 200 frames of each voice allocate nothing
  local saved = {}
  for k, f in pairs(screen) do
    if type(f) == "function" then saved[k] = f; screen[k] = function() end end
  end
  local frame0 = CTX.frame
  for m = 1, 7 do
    params:set("mode", m); params:set("erode", m == 5 and 0.5 or 0); _h.run_ticks(12)
    redraw()
    collectgarbage("collect"); collectgarbage("stop")
    for _ = 1, 16 do CTX.frame = CTX.frame + 1; redraw() end
    local k0 = collectgarbage("count")
    for _ = 1, 200 do CTX.frame = CTX.frame + 1; redraw() end
    local k1 = collectgarbage("count")
    collectgarbage("restart")
    ok(k1 - k0 == 0, "VOICE " .. Mp.VO.NAME[m] .. ": 200 frames allocate nothing ("
      .. string.format("%.3f", k1 - k0) .. " KB)")
  end
  CTX.frame = frame0
  for k, f in pairs(saved) do screen[k] = f end
  params:set("erode", 0); params:set("mode", keep_mode)
  U.still = true
  U.fade_reset()
  -- THE SIGNAL's test in section F reads frames from a beat set by the frame
  -- count: this section runs whole beats (7.5 frames at 120 BPM), so it
  -- leaves the beat where it found it
  _h.run_ticks(2)
  _h.run_ticks((15 - (CTX.frame - start) % 15) % 15)
end

-- ============================================================================
-- F · FILTER and THE CHAIN (the ninety-eighth change)
-- ============================================================================
do
  local U = CTX.ui
  local function snap()
    local t = {}
    for y = 22, 45 do for x = 0, 127 do t[#t + 1] = px(x, y) end end
    return table.concat(t, ",")
  end
  params:set("track_sel", 1); params:set("mode", 5)
  T.goto_page("FILTER"); CTX.page_flash = nil
  params:set("cutoff", 2000); params:set("resonance", 0.3)
  _h.run_ticks(20); redraw()
  -- the chain: this page's stage at HAND with a line under it
  local fx = U.CH_X[1]
  ok(px(fx, 19) == 15 and px(fx + 3, 19) == 15, "FILTER: F in the chain has a line under it")
  local lit = false
  for y = 13, 17 do for x = fx, fx + 3 do if px(x, y) == 15 then lit = true end end end
  ok(lit, "...and is at HAND")
  -- a stage with its param on is lit, one that is off at LAB
  params:set("effect", 1)
  redraw()
  local e1 = 0
  for y = 13, 17 do for x = U.CH_X[2], U.CH_X[2] + 3 do e1 = math.max(e1, px(x, y)) end end
  ok(e1 == U.LAB, "slot 1 off is at LAB in the chain (readable on the OLED)")
  params:set("effect", 2); redraw()
  e1 = 0
  for y = 13, 17 do for x = U.CH_X[2], U.CH_X[2] + 3 do e1 = math.max(e1, px(x, y)) end end
  ok(e1 == U.VAL, "...and on, at VAL")
  -- (the 115th change) EFFECT has no chain: its two halves are its two
  -- stages, each labelled in the title row above it
  T.goto_page("EFFECT"); CTX.page_flash = nil; redraw()
  ok(px(Mp.FX.X0[2], 11) > 0 and px(Mp.FX.X0[2], 19) > 0, "EFFECT: slot 2's type stands above its half")
  params:set("effect", 1)
  -- OPEN keeps the carved curve as a ghost until the second tap
  T.goto_page("FILTER"); CTX.page_flash = nil
  key(2, 1); key(2, 0); redraw()
  local ghost = 0
  for x = 0, 127, 2 do for y = 22, 45 do if px(x, y) == U.LAB then ghost = ghost + 1 end end end
  ok(params:get("cutoff") == 20000 and ghost > 10, "OPEN keeps the carved curve as a ghost at LAB (" .. ghost .. " px)")
  local inkw = 0
  for x = 20, 70 do if px(x, 13) == 15 then inkw = inkw + 1 end end
  ok(inkw > 3, "...and says OPEN at HAND in the title row")
  key(2, 1); key(2, 0); redraw()
  ok(params:get("cutoff") == 2000, "...the second tap brings the curve back")
  -- the spectrum under the curve moves only while the track sounds
  _h.run_ticks(1); redraw(); local a = snap()
  _h.run_ticks(8); redraw(); local b = snap()
  ok(a ~= b, "the spectrum moves while the track sounds")
  params:set("mode", 1); _h.run_ticks(1); redraw(); a = snap()
  _h.run_ticks(8); redraw(); b = snap()
  ok(a == b, "...and stands still on a silent track")
  params:set("mode", 5); params:set("resonance", 0); params:set("cutoff", 20000)
end

-- ============================================================================
-- D · DELAY and REVERB (the ninety-ninth change)
-- ============================================================================
do
  local U = CTX.ui
  local Mf = CTX.font
  local function white(y0, y1)
    for y = y0, y1 do for x = 0, 127 do if px(x, y) == 15 then return true end end end
    return false
  end
  params:set("track_sel", 1); params:set("mode", 5)
  params:set("fx_dly", 0); params:set("delay_mix", 0)
  T.goto_page("DELAY"); CTX.page_flash = nil
  _h.run_ticks(20); redraw()
  ok(not white(10, 54), "DELAY at wet 0 has nothing white: a dim tag, a stub")
  params:set("delay_mix", 0.5); redraw()
  ok(px(2, 11) == 15, "DELAY up: its time is a white chip")
  local inv = false
  for x = 20, 108 do if px(x, 31) == U.VAL then inv = true end end
  ok(inv, "...and with no send the stage says how to feed it")
  -- the chain: D underlined; the sends row: a bar as wide as the send
  ok(px(U.CH_X[4], 20) == U.VAL, "DELAY: D is underlined in the chain, at VAL while no send feeds it")
  params:set("fx_dly", 0.5); redraw()
  ok(px(U.CH_X[4], 20) == 15, "...and at HAND once the track sends")
  local bx = U.SEND_X[1]
  local w = 0
  for x = bx, bx + 22 do if px(x, 50) >= U.LAB then w = w + 1 end end
  ok(w == 10, "the sends row: track 1's bar is as wide as its send (" .. w .. " of 20)")
  params:set("fx_dly", 1); redraw()
  w = 0
  for x = bx, bx + 22 do if px(x, 50) >= U.LAB then w = w + 1 end end
  ok(w == 20, "...and full at 1 (" .. w .. ")")
  -- the light walks the echoes while a track that sends is sounding
  local function taps()
    local t = {}
    for x = 4, 124 do t[#t + 1] = px(x, 40) end
    return table.concat(t, ",")
  end
  _h.run_ticks(1); redraw(); local a = taps()
  local moved = false
  for _ = 1, 12 do _h.run_ticks(1); redraw(); if taps() ~= a then moved = true end end
  ok(moved, "the light walks the echoes while the track sounds")
  params:set("mode", 1); _h.run_ticks(1); redraw(); a = taps()
  moved = false
  for _ = 1, 12 do _h.run_ticks(1); redraw(); if taps() ~= a then moved = true end end
  ok(not moved, "...and the echoes rest when no sound goes in")
  params:set("mode", 5)
  -- every chip of the time fits the title row
  for k = 1, 7 do
    params:set("delay_sync", k)
    local str = k > 1 and params:string("delay_sync") or U.ms(2)
    ok(Mf.text_w(str, 1) + 6 < 90, "the delay's chip " .. str .. " fits before the chain")
  end
  params:set("delay_sync", 1)
  -- REVERB: four rooms, the decay as the chip, the sends row
  params:set("fx_rev", 0); params:set("rev_mix", 0)
  T.goto_page("REVERB"); CTX.page_flash = nil; redraw()
  ok(not white(10, 54), "REVERB at wet 0 has nothing white")
  params:set("rev_mix", 0.5); params:set("fx_rev", 1); redraw()
  ok(px(2, 11) == 15 and px(U.CH_X[5], 20) == 15, "REVERB up: the decay's chip is white, R underlined")
  local function room_w()
    local x0, x1 = 999, -1
    for x = 0, 127 do for y = 22, 45 do if px(x, y) > 0 then x0 = math.min(x0, x); x1 = math.max(x1, x) end end end
    return x1 - x0
  end
  params:set("rev_size", 0.5); redraw(); local small = room_w()
  params:set("rev_size", 5); redraw(); local big = room_w()
  ok(big > small + 30, "SIZE is the size of the rooms (" .. small .. " to " .. big .. " px)")
  ok(big > 100, "...as wide as the screen at the top")
  params:set("rev_size", 1)
  params:set("fx_dly", 0); params:set("delay_mix", 0); params:set("fx_rev", 0); params:set("rev_mix", 0)
end

-- ============================================================================
-- M · MOTION (the hundred and second change): a title row, three rows on
-- the row law, one needle across the lanes
-- ============================================================================
do
  local U = CTX.ui
  T.goto_page("MOTION"); CTX.page_flash = nil
  params:set("motion_rec", 0); params:set("motion_play", 0)
  _h.run_ticks(2); redraw()
  if #CTX.motion.lane_ids == 0 then
    ok(px(2, 11) ~= 15, "MOTION empty: STOP is a dim tag")
    params:set("motion_rec", 1); _h.run_ticks(1); redraw()
    ok(px(2, 11) ~= 15, "armed with no move yet, REC is a tag")
    local w = 0
    for x = 20, 80 do if px(x, 13) == U.VAL then w = w + 1 end end
    ok(w > 5, "...and the row says MOVE A KNOB")
    for t = 1, 20 do
      params:set("cutoff", 400 + 3000 * (1 + math.sin(t * 0.4)))
      params:set("delay_mix", 0.5 + 0.35 * math.sin(t * 0.25))
      _h.run_ticks(1)
    end
    redraw()
    ok(px(2, 11) == 15, "a pass that records: REC is a white chip")
    params:set("motion_rec", 0); _h.run_ticks(10); redraw()
  end
  local ids = CTX.motion.lane_ids
  ok(#ids >= 2, "two lanes were recorded (" .. #ids .. ")")
  -- the rows: text at y 24, 34, 44; a lane's cell is its knob's track
  local function cell_ink(y)
    local n = 0
    for yy = y, y + 4 do for x = 3, 6 do if px(x, yy) > 0 and px(x, yy) ~= U.HAIR then n = n + 1 end end end
    return n
  end
  params:set("motion_lane", 0); params:set("mod_focus", 1); redraw()
  local cells = 0
  for _, y in ipairs({ 24, 34, 44 }) do if cell_ink(y) > 0 then cells = cells + 1 end end
  ok(cells >= 2, "three rows on the row law, a track's knob with its cell (" .. cells .. ")")
  ok(Mp.MO.cell("cutoff") == "1" and Mp.MO.cell("t3_cutoff") == "3" and Mp.MO.cell("delay_mix") == "",
    "a lane's cell is its knob's track, empty for a shared knob (the 118th change: it read -)")
  -- one needle crosses every lane while the loop plays
  params:set("motion_play", 1); _h.run_ticks(3); redraw()
  local needle = false
  for x = Mp.MO.GX0, Mp.MO.GX1 do
    if px(x, 22) == 15 and px(x, 40) == 15 then needle = true end
  end
  ok(needle, "one needle, the loop's head, crosses the lanes")
  ok(px(2, 11) == 15, "...and the chip PLAY is white")
  -- the stack is taller than three rows: the bar at x 126 says where
  ok(px(126, 30) > 0, "the bar at x 126 shows the three rows' place in the stack")
  params:set("mod_focus", 5); redraw()
  local sel = false
  for _, y in ipairs(Mp.MO.Y) do if px(1, y - 2) == 15 then sel = true end end
  ok(sel, "the selection scrolls into view: modulator 4's row is in the hand")
  params:set("mod_focus", 1); params:set("motion_play", 0)
end

-- ============================================================================
-- G · THE COST and NO GARBAGE (doc/dev/ui-design.md 6.4): every body costs no
-- more primitive calls than the heaviest, and 30 redraws of a page at rest
-- allocate nothing
-- ============================================================================
do
  local calls = 0
  local real = { rect = screen.rect, line = screen.line, circle = screen.circle, move = screen.move }
  local function count(f) return function(...) calls = calls + 1; return f(...) end end
  local cost = {}
  for i, name in ipairs(CTX.PAGES) do
    T.goto_page(name); CTX.page_flash = nil; _h.run_ticks(2)
    screen.rect, screen.line, screen.circle = count(real.rect), count(real.line), count(real.circle)
    -- the most of eight frames: FILTER's own cost moves by 5 calls from
    -- frame to frame, and one frame's count made the order luck (the 134th
    -- change found it). The frames are drawn, not run: the clock goes back.
    local f0 = CTX.frame
    cost[name] = 0
    for k = 0, 7 do
      CTX.frame = f0 + k
      calls = 0
      redraw()
      cost[name] = math.max(cost[name], calls)
    end
    CTX.frame = f0
    screen.rect, screen.line, screen.circle = real.rect, real.line, real.circle
  end
  for _, name in ipairs(CTX.PAGES) do
    ok(cost[name] <= cost.FILTER, name .. " costs no more than FILTER, the heaviest body ("
      .. cost[name] .. " of " .. cost.FILTER .. " calls)")
  end
  -- no garbage: the screen of no-ops, so only the pages' own Lua counts
  local saved = {}
  for k, f in pairs(screen) do
    if type(f) == "function" then saved[k] = f; screen[k] = function() end end
  end
  for _, name in ipairs(CTX.PAGES) do
    T.goto_page(name); CTX.page_flash = nil; _h.run_ticks(20)
    redraw()
    collectgarbage("collect"); collectgarbage("stop")
    -- a full collect shrinks the Lua stack, and the next call grows it back:
    -- those bytes are the stack's, not the page's. One redraw before the
    -- first count takes them (they were 30 to 110 bytes a redraw under Lua
    -- 5.3 and 2 to 9 under 5.5 before the 124th change).
    redraw()
    local k0 = collectgarbage("count")
    for _ = 1, 30 do redraw() end
    local k1 = collectgarbage("count")
    collectgarbage("restart")
    ok(k1 - k0 == 0, name .. ": 30 redraws allocate nothing (" .. string.format("%.3f", k1 - k0) .. " KB)")
  end
  for k, f in pairs(saved) do screen[k] = f end
end


-- ============================================================================
-- C · the chain's word on SCENE (the hundred and sixth change): with a rule
--     other than STAY, the right end of the title row reads the rule and the
--     bars left, and the widest (SAME 64) clears the words before it
-- ============================================================================
do
  local Mf = CTX.font
  T.goto_page("SCENE"); CTX.page_flash = nil
  params:set("orbit_on", 0); params:set("scene_morph_amt", 0)
  params:set("scene_slot", 2); T.pulse("scene_capture")
  _h.run_ticks(25)
  local sc = CTX.scene
  local function lit(x0, x1)
    for y = 13, 17 do for x = x0, x1 do if px(x, y) > 0 then return true end end end
    return false
  end
  for _, c in ipairs({ { 2, 2, "NEXT 2" }, { 4, 64, "SAME 64" }, { 3, 9, "RND 9" } }) do
    params:set("scene_rule", c[1], true)
    sc.chain = { slot = 2, left = c[2] }
    CTX.say_text = nil
    redraw()
    local w = Mf.text_w(c[3], 1)
    local drawn = {}
    for y = 13, 17 do for x = 126 - w, 125 do drawn[#drawn + 1] = px(x, y) > 0 and "1" or "0" end end
    screen.clear(); Mf.ptext(c[3], 126 - w, 13, 1, 15)
    local want = {}
    for y = 13, 17 do for x = 126 - w, 125 do want[#want + 1] = px(x, y) > 0 and "1" or "0" end end
    redraw()
    ok(table.concat(drawn) == table.concat(want), "the title row reads " .. c[3] .. " at its right end")
    -- (the kit's tx stands 5 px past the last word: its gap)
    ok(CTX.ui.tx - 5 <= 126 - w - 3,
      "...and the words before it end before it (" .. CTX.ui.tx - 5 .. ")")
    ok(not lit(126 - w - 2, 126 - w - 1), "...with a gap")
  end
  sc.chain = nil
  params:set("scene_rule", 1, true)
  redraw()
  local q = params:string("scene_recall_mode")
  ok(lit(126 - Mf.text_w(q, 1), 125), "at STAY the quantize word is back")
  sc.slots[2] = nil
end

-- ============================================================================
-- TAPE's map zooms onto the loop (the 117th change)
-- ============================================================================
do
  local U = CTX.ui
  T.goto_page("TAPE"); CTX.page_flash = nil
  local a, b = params:get("loop_start"), params:get("loop_end")
  params:set("loop_start", 0); params:set("loop_end", 4 / 60)
  CTX.twave_any = true
  redraw()
  ok(U.map_x(4 / 60) - U.map_x(0) > 40, "a 4 s loop spans a good part of TAPE's map ("
    .. (U.map_x(4 / 60) - U.map_x(0)) .. " px)")
  params:set("loop_start", a); params:set("loop_end", b)
  T.goto_page("TAKE"); redraw()
  ok(U.map_x(1) == 125, "TAKE's map is the whole 60 s again")
end

-- ============================================================================
-- F · THE FADE and THE SIGNAL (the 121st change): a thing that starts,
-- stops, appears or leaves climbs or falls over the greys in four frames; a
-- light runs the chain on the beat; the sends flow; the bar under the tempo
-- ============================================================================
do
  local U = CTX.ui
  U.still = false
  U.fade_reset()
  local function lmax(x0, y0, x1, y1)
    local m = 0
    for y = y0, y1 do for x = x0, x1 do m = math.max(m, px(x, y)) end end
    return m
  end
  params:set("track_sel", 1); params:set("mode", 5); params:set("stop_all", 0)
  params:set("fx_dly", 0.6); params:set("delay_mix", 0.35)
  T.goto_page("DELAY"); CTX.page_flash = nil; CTX.say_text = nil
  _h.run_ticks(12)
  ok(px(3, 12) == 15, "THE FADE: DELAY's chip is white while it sounds")
  -- the chip goes out over the greys, and comes back the same way
  params:set("delay_mix", 0)
  local lv = {}
  for i = 1, 4 do _h.run_ticks(1); lv[i] = px(3, 12) end
  ok(lv[1] == 11 and lv[2] == 7 and lv[3] == 3 and lv[4] == 0,
    "...WET to 0: the chip goes out over four frames (" .. table.concat(lv, " ") .. ")")
  ok(px(2, 11) == U.LAB, "...and is the dim tag at the end")
  params:set("delay_mix", 0.35)
  for i = 1, 4 do _h.run_ticks(1); lv[i] = px(3, 12) end
  ok(lv[1] == 3 and lv[2] == 7 and lv[3] == 11 and lv[4] == 15,
    "...WET up: it lights over four frames (" .. table.concat(lv, " ") .. ")")
  -- a key's pill: white at once on the latch, out over three frames
  key(2, 1); key(2, 0); _h.run_ticks(1)
  ok(px(0, 57) == 15, "a latched key's pill is white at once")
  key(2, 1); key(2, 0)
  for i = 1, 4 do _h.run_ticks(1); lv[i] = px(0, 57) end
  ok(lv[1] == 11 and lv[2] == 7 and lv[3] == 3 and lv[4] == 0,
    "...and goes out over three frames when it lets go (" .. table.concat(lv, " ") .. ")")
  -- THE SIGNAL: once a beat a light runs F 1 2, then D and R together
  -- (read on FILTER, where D is not the page's own stage)
  T.goto_page("FILTER"); CTX.page_flash = nil
  params:set("effect", 2); _h.run_ticks(6)
  local fl, dl = {}, {}
  local fpk, dpk
  for i = 1, 16 do
    _h.run_ticks(1)
    fl[i] = lmax(U.CH_X[2], 13, U.CH_X[2] + 3, 17)
    dl[i] = lmax(U.CH_X[4], 15, U.CH_X[4] + 3, 19)
    if fl[i] == 15 and not fpk then fpk = i end
    if fpk and not dpk and dl[i] == 15 and i > fpk then dpk = i end
  end
  ok(fpk and fl[fpk] == 15, "THE SIGNAL: the light reaches slot 1 (" .. table.concat(fl, " ") .. ")")
  local fmin = 15
  for i = 1, 16 do fmin = math.min(fmin, fl[i]) end
  ok(fmin == U.VAL, "...and it falls back to VAL between beats (" .. fmin .. ")")
  ok(dpk and dpk - fpk == 3, "...and D, which the track sends into, three frames after it ("
    .. tostring(dpk) .. ")")
  -- a shut send is not reached: R stays dark
  local rl = 0
  for i = 1, 8 do _h.run_ticks(1); rl = math.max(rl, lmax(U.CH_X[5], 15, U.CH_X[5] + 3, 19)) end
  ok(rl == U.LAB, "...R, which it does not send into, is never lit (" .. rl .. ")")
  T.goto_page("DELAY"); CTX.page_flash = nil
  -- THE FLOW: light runs along the bar of a track that sends and sounds
  local x0 = U.SEND_X[1]
  local function bar() local t = {} for x = x0, x0 + 11 do t[#t + 1] = px(x, 50) end return table.concat(t, ",") end
  _h.run_ticks(1); local b1 = bar()
  _h.run_ticks(1); local b2 = bar()
  ok(b1 ~= b2 and lmax(x0, 49, x0 + 11, 51) == 15, "THE FLOW: light runs along the send's bar")
  params:set("fx_dly", 0); params:set("delay_mix", 0)
  -- VOICE: STOP sinks the picture into its outline over four frames
  T.goto_page("VOICE"); CTX.page_flash = nil
  _h.run_ticks(12)
  local function needle() return lmax(2, 30, 125, 30) end
  ok(needle() == 15, "VOICE plays: the needle is white")
  params:set("stop_all", 1)
  for i = 1, 4 do _h.run_ticks(1); lv[i] = needle() end
  ok(lv[1] > lv[2] and lv[2] > lv[3] and lv[3] >= lv[4] and lv[1] < 15,
    "...STOP: the picture and the needle sink over the greys (" .. table.concat(lv, " ") .. ")")
  params:set("stop_all", 0)
  -- THE INVITATION comes up over the greys
  local T1 = CTX.wave_any
  params:set("track_sel", 2); params:set("t2_mode", 5)
  T.goto_page("VOICE"); CTX.page_flash = nil
  local il = {}
  if not CTX.track_has(2) then
    for i = 1, 4 do _h.run_ticks(1); il[i] = lmax(20, 30, 108, 36) end
    ok(il[1] < il[2] and il[2] < il[3] and il[3] < il[4] and il[4] == U.VAL,
      "THE INVITATION comes up over four frames (" .. table.concat(il, " ") .. ")")
  end
  params:set("track_sel", 1)
  -- THE BAR: a line under the tempo, its beat white and fading
  T.goto_page("SCENE"); CTX.page_flash = nil
  params:set("orbit_on", 0)
  local w = CTX.font.text_w(CTX.clock_word(), 1)
  local seen = {}
  for i = 1, 32 do
    _h.run_ticks(1)
    for q = 0, 3 do
      local x = 2 + q * math.floor((w + 1) / 4)
      if px(x, 19) == 15 then seen[q + 1] = true end
    end
  end
  ok(seen[1] and seen[2] and seen[3] and seen[4], "THE BAR: each beat of the bar flashes in turn under the tempo")
  U.still = true
end

-- ============================================================================
-- THE SEND drawn (the 122nd change): the invitation names K3+E2; with K3
-- held the floor's row holds the track in the hand (a white cell, its bar
-- at HAND as E2 turns it) and the title row says what is sent
-- ============================================================================
do
  local U = CTX.ui
  local keep = {}
  for _, id in ipairs({ "fx_dly", "t2_fx_dly", "t3_fx_dly", "t4_fx_dly" }) do
    keep[id] = params:get(id); params:set(id, 0)
  end
  local dm = params:get("delay_mix")
  params:set("delay_mix", 0.4); params:set("track_sel", 1)
  T.goto_page("DELAY"); CTX.page_flash = nil; CTX.say_text = nil
  _h.run_ticks(2)
  ok(Mp.SP.HINT == "NO SEND - K3+E2", "with no send, DELAY asks for K3+E2")
  local ink = 0
  for x = 20, 108 do if px(x, 33) > 0 then ink = ink + 1 end end
  ok(ink > 20, "...in the middle of its stage")
  key(3, 1); CTX.frame = CTX.frame + CTX.TAP_FRAMES + 1; CTX.tick_keys()
  enc(2, 50); redraw()
  local x0 = U.SEND_X[1]
  ok(px(1, 47) == 15 and px(5, 54) == 15 and px(6, 54) == 0, "K3 held: track 1's number is a white cell on the floor")
  ok(px(x0, 50) == 15 and px(x0 + 9, 50) == 15 and px(x0 + 10, 50) == U.HAIR,
    "...its bar at HAND, as long as its send (half: 10 px)")
  ok(px(0, 10) == U.RAIL and px(64, 15) > 0, "...and the title row says what is sent")
  local hl = 0
  for x = 20, 108 do for y = 13, 17 do hl = math.max(hl, px(x, y)) end end
  ok(hl == 15, "...at HAND")
  ok(Mp.FOOT.k3 == "SEND", "...and K3's pill names SEND")
  local e = 0
  for y = 24, 44 do if px(4, y) > 0 then e = e + 1 end end
  ok(e > 10, "...while the stage answers: the onset of the echoes stands")
  key(1, 1); key(1, 0); key(3, 0)
  for id, v in pairs(keep) do params:set(id, v) end
  params:set("delay_mix", dm)
  T.goto_page("TAKE")
end

-- ============================================================================
-- THE LIVE DOTS (the 123rd change): a page's dot is at LAB while its part
-- works, at 2 while it rests; STOP rests them all
-- ============================================================================
do
  local U = CTX.ui
  local function dot(name)
    for i, p in ipairs(CTX.PAGES) do
      if p == name then return px(Mp.DOT_X0 + (i - 1) * 3, 4) end
    end
  end
  params:set("track_sel", 1); params:set("mode", 5); params:set("stop_all", 0)
  params:set("fx_dly", 0.5); params:set("delay_mix", 0.4)
  params:set("rec", 0); params:set("motion_play", 0)
  T.goto_page("SCENE"); CTX.page_flash = nil
  params:set("orbit_on", 0); params:set("scene_morph_amt", 0)
  _h.run_ticks(12)
  -- (the 128th change, a proposal) the dots are uniform: one white dot
  -- for this page, the others at 2, whatever works. Mp.DOT_GLOW brings THE
  -- LIVE DOTS back.
  local lv = {}
  for _, name in ipairs(CTX.PAGES) do if name ~= "SCENE" then lv[dot(name)] = true end end
  ok(lv[2] and next(lv, next(lv)) == nil and dot("SCENE") == 15,
    "the page dots are uniform: this page white, every other at 2, while VOICE and DELAY work")
  Mp.DOT_GLOW = true; Mp.dot_read = -99
  _h.run_ticks(12)
  ok(dot("VOICE") == U.LAB and dot("DELAY") == U.LAB,
    "THE LIVE DOTS: VOICE and DELAY work, their dots at LAB (" .. dot("VOICE") .. " " .. dot("DELAY") .. ")")
  ok(dot("TAKE") == 2 and dot("PADS") == 2, "...TAKE (no pass) and PADS (no sequence) rest at 2")
  params:set("stop_all", 1); _h.run_ticks(12)
  ok(dot("VOICE") == 2 and dot("DELAY") == 2, "...and STOP rests them all")
  Mp.DOT_GLOW = false; Mp.dot_read = -99
  params:set("stop_all", 0); params:set("fx_dly", 0); params:set("delay_mix", 0)
  T.goto_page("TAKE")
end

-- (the 125th change) the idle dim comes on THE FADE and a touch wakes it
-- at once: the white chip falls over four frames to 6, and back to 15
do
  local U = CTX.ui
  U.still = false
  T.goto_page("EFFECT"); CTX.page_flash = nil
  params:set("mode", 5); params:set("effect", 2); _h.run_ticks(2); redraw()
  local l0 = px(2, 11)
  CTX.last_input = CTX.frame - 15 * 121
  _h.run_ticks(1); redraw()
  local l1 = px(2, 11)
  _h.run_ticks(5); redraw()
  local l4 = px(2, 11)
  CTX.last_input = CTX.frame
  _h.run_ticks(1); redraw()
  local l5 = px(2, 11)
  ok(l0 == 15 and l1 < 15 and l1 > l4 and l4 == 6 and l5 == 15,
    "the idle dim fades in (" .. l0 .. " " .. l1 .. " " .. l4 .. ") and a touch wakes it at once (" .. l5 .. ")")
  U.still = true
  params:set("effect", 1)
  T.goto_page("TAKE")
end

-- ============================================================================
-- (the 126th change) the 125th change's review, one promise each
-- ============================================================================
do
  local U, F = CTX.ui, Mp.FX
  U.still = true
  -- 1. the idle dim, settled, gives every level what it gave before the
  -- 125th change: floor(l * 0.4), and 1 at least for a lit level
  T.goto_page("EFFECT"); CTX.page_flash = nil
  local got, bad = {}, 0
  local real_update = screen.update
  screen.update = function()
    for l = 0, 15 do screen.level(l); screen.rect(l * 2, 62, 1, 1); screen.fill() end
  end
  CTX.last_input = CTX.frame - 15 * 121
  _h.run_ticks(1); redraw()
  screen.update = real_update
  for l = 0, 15 do
    got[#got + 1] = px(l * 2, 62)
    if px(l * 2, 62) ~= (l > 0 and math.max(1, math.floor(l * 0.4)) or 0) then bad = bad + 1 end
  end
  ok(bad == 0, "the idle dim, settled, keeps the old levels (" .. table.concat(got, " ") .. ")")
  CTX.last_input = CTX.frame; _h.run_ticks(1)

  -- the same sound on tracks 1 and 2
  local s1, s2, k1, k2 = Mp.track_wave(1), Mp.track_wave(2), {}, {}
  for i = 1, #s1 do
    k1[i], k2[i] = s1[i], s2[i]
    s1[i] = 0.1 + 0.4 * ((i * 7) % 11) / 11; s2[i] = s1[i]
  end
  local function snap(x0, x1)
    local t = {}
    for y = 22, 44 do for x = x0, x1 do t[#t + 1] = px(x, y) end end
    return table.concat(t, ",")
  end
  local function mask(x0, x1)
    local t = {}
    for y = 22, 44 do for x = x0, x1 do t[#t + 1] = px(x, y) > 0 and 1 or 0 end end
    return table.concat(t)
  end
  local function show()
    _h.push("play_phase", 0.09); _h.push("play_phase2", 0.09); redraw()
  end
  params:set("track_sel", 1); params:set("mode", 5)
  params:set("effect", 1); params:set("effect2", 1)
  params:set("effect_rate", 0.5); params:set("effect2_rate", 0.5)

  -- 3. each track keeps its own slots' type and phase. A focus change to a
  -- track with another type draws that track's picture at once (the frame
  -- after the change is the settled one), and track 1's motion leaves
  -- track 2's phase where it was
  U.still = false
  params:set("effect", 2); params:set("effect_amt", 0.7)
  params:set("t2_mode", 5); params:set("t2_effect", 6); params:set("t2_effect_amt", 0.7)
  params:set("t2_effect_rate", 0.5)
  params:set("track_sel", 2); _h.run_ticks(10); show()
  params:set("track_sel", 1); _h.run_ticks(10); show()
  params:set("track_sel", 2); _h.run_ticks(1); show()
  local a = snap(2, 85)
  U.still = true; show()
  ok(snap(2, 85) == a, "a focus change to another type draws its picture at once, no fade")
  params:set("t2_effect", 2); _h.run_ticks(1); show()
  local c = snap(2, 85)
  U.still = false
  params:set("track_sel", 1); _h.run_ticks(10); show()
  U.still = true
  params:set("track_sel", 2); show()
  ok(snap(2, 85) == c, "track 1's motion leaves track 2's phase where it was")

  for i = 1, #s1 do s1[i], s2[i] = k1[i], k2[i] end
  params:set("track_sel", 1); params:set("t2_mode", 1); params:set("t2_effect", 1)
  params:set("effect", 1); params:set("effect2", 1); params:set("effect_amt", 0.5)
  params:set("effect2_amt", 0.5)
  T.goto_page("TAKE")
end

T.report("screen harness OK")
