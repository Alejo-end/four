-- mock.lua: the proposed pages of doc/dev/ui-revamp-plan.md, as real pixels.
-- It draws with the offscreen norns's own screen stub (test/uisim/env.lua)
-- and the script's own font (lib/mfont.lua). Nothing of four.lua is loaded:
-- these are pictures of a proposal, not of code that exists.
--
-- usage: lua mock.lua <repo> <outdir>

local REPO, OUT = arg[1], arg[2]
local env = dofile(REPO .. "/test/uisim/env.lua")
local h = env.install{ dir = OUT }
local F = dofile(REPO .. "/lib/mfont.lua")
local text_w, ptext, ptext_c, ptext_r = F.text_w, F.ptext, F.ptext_c, F.ptext_r
local floor, sin, cos, abs, max, min = math.floor, math.sin, math.cos, math.abs, math.max, math.min

-- THE FIVE GREYS of the proposal
local HAND, VAL, LAB, RAIL, HAIR = 15, 10, 5, 2, 1

local function R(x, y, w, hh, l)
  screen.level(l) screen.rect(x, y, w, hh) screen.fill()
end
local function frame(x, y, w, hh, l)
  R(x, y, w, 1, l) R(x, y + hh - 1, w, 1, l) R(x, y, 1, hh, l) R(x + w - 1, y, 1, hh, l)
end
local function chip(str, x, y)
  local w = text_w(str, 1) + 5
  R(x, y, w, 9, 15)
  ptext(str, x + 3, y + 2, 1, 0)
  return w
end
-- a tag: a framed word, the lighter sibling of the chip
local function tag(str, x, y, l)
  local w = text_w(str, 1) + 5
  frame(x, y, w, 9, l)
  ptext(str, x + 3, y + 2, 1, l)
  return w
end
local function hash(a, b, c)
  local v = sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453
  return v - floor(v)
end
-- a believable take: an envelope 0..1 over 0..1
local function env_at(t, seed)
  local s = seed or 0
  local e = 0.55 + 0.25 * sin(t * 9 + s) + 0.2 * sin(t * 23 + s * 2)
  local burst = (hash(floor(t * 160), s, 1) - 0.5) * 0.35
  return max(0.08, min(1, e * (0.7 + 0.3 * abs(sin(t * 4 + s))) + burst))
end
local function wave(x0, x1, ym, half, l, lo, span, seed)
  screen.level(l)
  for x = x0, x1 do
    local t = (lo or 0) + (span or 1) * (x - x0) / (x1 - x0)
    local a = max(1, floor(env_at(t, seed) * half + 0.5))
    screen.rect(x, ym - a, 1, a * 2)
  end
  screen.fill()
end

-- ---------------------------------------------------------------- chrome
local PAGES = { "TAKE", "VOICE", "TRACKS", "TAPE", "FILTER", "EFFECT", "DELAY",
  "REVERB", "MIX", "PADS", "MOTION", "SCENE" }
local PIDX = {}
for i, n in ipairs(PAGES) do PIDX[n] = i end
local OWN = { TAKE = 1, VOICE = 1, FILTER = 1, EFFECT = 1, TRACKS = 1 }

-- o: page, title (the word shown), focus, sounds = {bool x4}, flags = "FZ"
local function header(o)
  local page = o.page
  for n = 1, 4 do
    local x = (n - 1) * 6
    local s = o.sounds and o.sounds[n]
    if n == o.focus and OWN[page] then
      R(x, 0, 6, 8, 15)
      ptext(tostring(n), x + 1, 1, 1, 0)
    elseif n == o.focus then
      ptext(tostring(n), x + 1, 1, 1, s and 15 or 5)
      R(x + 1, 7, 4, 1, 15)
    else
      ptext(tostring(n), x + 1, 1, 1, s and 13 or 3)
    end
  end
  local title = o.title or page
  ptext(title, 27, 1, 1, 8)
  if o.flags then ptext(o.flags, 27 + text_w(title, 1) + 3, 1, 1, 12) end
  local dx0 = 127 - ((#PAGES - 1) * 3 + 2)
  for i = 1, #PAGES do
    R(dx0 + (i - 1) * 3, 4, 2, 2, i == PIDX[page] and 15 or 2)
  end
end

-- o: k2, k3 (words), k2on, k3on, e2, e3 (words), e2v, e3v (a selector's
-- value), alt (K1 held), turn = 2 or 3 (the knob that turns), big (its value)
local function footer(o)
  local FY, x = 58, 2
  if o.alt then R(0, 57, 2, 6, 15) x = 5 end
  local function key(lab, on)
    local w = text_w(lab, 1)
    if on then R(x - 2, 56, w + 5, 8, 15) ptext(lab, x, FY, 1, 0)
    else ptext(lab, x, FY, 1, 6) end
    x = x + w + 9
  end
  key(o.k2 or "--", o.k2on)
  key(o.k3 or "--", o.k3on)
  local function word(lab, val, rx, lvl)
    local tot = text_w(lab, 1) + 3 + (val and text_w(val, 1) or 0)
    local wx = rx - tot
    ptext(lab, wx, FY, 1, lvl)
    R(wx + text_w(lab, 1) + 1, FY + 2, 1, 1, lvl)
    if val then ptext(val, wx + text_w(lab, 1) + 3, FY, 1, lvl) end
    return wx
  end
  local e3x = 126
  if o.e3 then e3x = word(o.e3, o.e3v, 126, o.turn == 3 and 15 or 6) end
  if o.e2 then word(o.e2, o.e2v, e3x - 9, o.turn == 2 and 15 or 6) end
  if o.big then
    local w = text_w(o.big, 2) + 9
    local bx = 126 - w
    R(bx, 41, w + 2, 15, 0)
    frame(bx, 41, w + 2, 15, 12)
    ptext(o.big, bx + 5, 44, 2, 15)
  end
end

local function shot(name, draw)
  screen.clear()
  draw()
  h.export(name)
end

-- ============================================================ VOICE
-- the title row: the voice as ONE chip, its tags, and the state word
local function voice_title(name, tags, state, state_l, src)
  local x = 2 + chip(name, 2, 11) + 2
  if src then x = x + tag(src, x, 11, 15) + 2 end
  x = x + 2
  for _, t in ipairs(tags or {}) do
    ptext(t, x, 13, 1, LAB)
    x = x + text_w(t, 1) + 5
  end
  if state then ptext_r(state, 126, 13, 1, state_l or VAL) end
end
local function window_bar(lo, hi, head)
  R(0, 48, 128, 1, RAIL)
  R(floor(lo * 127), 47, max(2, floor((hi - lo) * 127)), 3, LAB)
  R(floor(lo * 127), 45, 1, 5, VAL)
  R(floor(hi * 127), 45, 1, 5, VAL)
  if head then R(floor(head * 127), 22, 1, 28, HAND) end
end
local function cloud(cx, reach, n, seed, len0)
  for k = 1, n do
    local x = cx + (hash(k, seed, 1) * 2 - 1) * reach
    local y = 34 + floor((hash(k, seed, 2) * 2 - 1) * 10 + 0.5)
    local len = (len0 or 3) + floor(hash(k, seed, 3) * 6)
    local l = 3 + floor(hash(k, seed, 4) * 12)
    R(floor(x - len / 2), y, len, 1, l)
  end
end

local T1 = { true, false, false, false }
local T12 = { true, true, false, false }
local ALL = { true, true, true, true }

shot("voice_1_play", function()
  header{ page = "VOICE", focus = 1, sounds = T1 }
  voice_title("PLAY")
  screen.level(VAL)
  for x = 0, 127 do screen.rect(x, 34 + sin((x + 9) * 0.21) * 8, 1, 1) end
  screen.fill()
  window_bar(0.08, 0.52, 0.19)
  footer{ k2 = "HEAL", k3 = "VOICE", e2 = "SPEED", e3 = "PITCH" }
end)

-- the picker: K3 held. The list scrolls under a fixed middle line; the
-- voice changes ONCE, at the release.
local function picker(list, sel, desc, k1, k2, src)
  -- the body under it is gone: the picker owns the page while K3 is down
  local ys = { [-2] = 12, [-1] = 19, [1] = 41, [2] = 48 }
  for d = -2, 2 do
    local w = list[sel + d]
    if w and d ~= 0 then ptext(w, 6, ys[d], 1, abs(d) == 1 and LAB or RAIL) end
  end
  R(0, 26, 2, 12, HAND)
  ptext(list[sel], 6, 27, 2, HAND)
  R(64, 12, 1, 41, RAIL)
  ptext(desc[1], 69, 13, 1, VAL)
  if desc[2] then ptext(desc[2], 69, 20, 1, VAL) end
  ptext("E2", 69, 31, 1, RAIL) ptext(k1, 81, 31, 1, LAB)
  ptext("E3", 69, 38, 1, RAIL) ptext(k2, 81, 38, 1, LAB)
  if src then
    ptext("SRC", 69, 47, 1, LAB)
    local x = 86
    for i, s in ipairs({ "TAKE", "IN" }) do
      if i == src then x = x + chip(s, x, 45) + 2
      else ptext(s, x + 3, 47, 1, LAB) x = x + text_w(s, 1) + 7 end
    end
  end
end
local SIX = { "OFF", "PLAY", "GRAIN", "WARP", "PV", "CLOUD" }
local SEVEN = { "OFF", "PLAY", "GRAIN", "WARP", "PV", "CLOUD", "LIVE" }

shot("voice_2_pick", function()
  header{ page = "VOICE", focus = 1, sounds = T1 }
  picker(SIX, 3, { "A CLOUD OF", "SMALL PIECES" }, "SIZE", "DENSITY", 1)
  footer{ k2 = "FRZ", k3 = "PICK", k3on = true, e2 = "SRC", e3 = "VOICE", turn = 3 }
end)

shot("voice_2b_pick_in", function()
  header{ page = "VOICE", focus = 1, sounds = T1 }
  picker(SIX, 3, { "GRAINS OF THE", "LINE INPUT" }, "SIZE", "POS", 2)
  footer{ k2 = "LOCK", k3 = "PICK", k3on = true, e2 = "SRC", e3 = "VOICE", turn = 2 }
end)

shot("voice_2c_pick_seven", function()
  header{ page = "VOICE", focus = 1, sounds = T1 }
  picker(SEVEN, 7, { "GRAINS OF THE", "LINE INPUT" }, "POS", "SIZE")
  footer{ k2 = "LOCK", k3 = "PICK", k3on = true, e3 = "VOICE", turn = 3 }
end)

shot("voice_3_grain", function()
  header{ page = "VOICE", focus = 2, sounds = T12 }
  voice_title("GRAIN", { "OCT", "REV" })
  cloud(58, 16, 26, 3)
  window_bar(0.2, 0.7, 0.455)
  footer{ k2 = "FRZ", k3 = "VOICE", e2 = "SIZE", e3 = "DENSITY" }
end)

shot("voice_3b_grain_turn", function()
  header{ page = "VOICE", focus = 2, sounds = T12 }
  voice_title("GRAIN", { "OCT", "REV" }, "HELD", HAND)
  cloud(58, 16, 26, 3, 7)
  window_bar(0.2, 0.7, 0.455)
  footer{ k2 = "FRZ", k2on = true, k3 = "VOICE", e2 = "SIZE", e3 = "DENSITY", turn = 2, big = "180MS" }
end)

-- LIVE as GRAIN with the source IN: the write head, the distance, the grains
local function ring(lo, hi, wh, pos, locked)
  R(0, 48, 128, 1, RAIL)
  local x0, x1 = floor(lo * 127), floor(hi * 127)
  R(x0, 47, x1 - x0, 3, LAB)
  R(x0, 45, 1, 5, VAL) R(x1, 45, 1, 5, VAL)
  local wx = floor(wh * 127)
  local rx = wx - pos
  -- the distance POS: a dotted line from the grains to the write head
  for x = rx, wx - 2, 2 do R(x, 23, 1, 1, LAB) end
  -- the write head: a solid flag while it writes, hollow while locked
  if locked then
    frame(wx - 2, 21, 5, 5, VAL)
    R(wx, 26, 1, 22, LAB)
  else
    R(wx - 2, 21, 5, 5, HAND)
    R(wx, 26, 1, 24, HAND)
    -- what it just wrote: the input, fading behind the head
    for i = 1, 22 do
      local a = max(1, floor(env_at(i / 30, 4) * 5))
      R(wx - i, 34 - a, 1, a * 2, max(1, 6 - floor(i / 4)))
    end
  end
  return rx
end

shot("voice_4_grain_in_writing", function()
  header{ page = "VOICE", focus = 3, sounds = { true, true, true, false } }
  voice_title("GRAIN", { "FB", "1/4" }, "WRITING", VAL, "IN")
  local rx = ring(0.1, 0.9, 0.66, 30)
  cloud(rx, 7, 22, 5)
  footer{ k2 = "LOCK", k3 = "VOICE", e2 = "SIZE", e3 = "POS" }
end)

shot("voice_5_grain_in_locked", function()
  header{ page = "VOICE", focus = 3, sounds = { true, true, true, false }, flags = "FZ" }
  voice_title("GRAIN", {}, "LOCKED", HAND, "IN")
  local rx = ring(0.1, 0.9, 0.66, 30, true)
  wave(13, 114, 34, 4, RAIL, 0, 1, 6)
  cloud(rx, 7, 22, 5)
  footer{ k2 = "LOCK", k2on = true, k3 = "VOICE", e2 = "SIZE", e3 = "POS" }
end)

shot("voice_6_live_seventh", function()
  header{ page = "VOICE", focus = 3, sounds = { true, true, true, false } }
  voice_title("LIVE", { "FB", "1/4" }, "WRITING", VAL)
  local rx = ring(0.1, 0.9, 0.66, 30)
  cloud(rx, 7, 22, 5)
  footer{ k2 = "LOCK", k3 = "VOICE", e2 = "POS", e3 = "SIZE" }
end)

shot("voice_7_empty", function()
  header{ page = "VOICE", focus = 4, sounds = { true, true, true, false } }
  voice_title("PLAY")
  R(0, 34, 128, 1, HAIR)
  ptext_c("EMPTY - REC ON TAKE", 64, 26, 1, VAL)
  R(0, 48, 128, 1, RAIL)
  footer{ k2 = "FRZ", k3 = "VOICE", e2 = "SPEED", e3 = "PITCH" }
end)

shot("voice_8_off", function()
  header{ page = "VOICE", focus = 4, sounds = { true, true, true, false } }
  tag("OFF", 2, 11, LAB)
  R(0, 34, 128, 1, HAIR)
  R(0, 48, 128, 1, HAIR)
  R(76, 47, 30, 3, RAIL)
  footer{ k2 = "FRZ", k3 = "VOICE", e2 = "SPEED", e3 = "PITCH" }
end)

-- ============================================================ THE STRIP ROW
-- one row law for TRACKS, the mix pop and MASTER.
--   x 2..8    the cell: a track's number, white when it has the focus
--   x 12..36  the word: the voice
--   x 40..75  the strip: the window on the take, with its head
--   x 79..83  the mark: a modulator moves this track
--   x 88..125 the bar: travel, meter, knob, 0 dB
local SX, SW, BX, BW, ZERO = 40, 36, 88, 38, 32
local function bar(y, knob, meter, sounds, peak)
  R(BX, y + 1, BW, 3, HAIR)
  if knob then R(BX, y + 1, floor(knob * BW), 3, RAIL) end
  if meter and meter > 0 then R(BX, y + 1, floor(meter * BW), 3, VAL) end
  if peak then R(BX + floor(peak * BW), y + 1, 1, 3, HAND) end
  if knob then R(BX + min(floor(knob * BW), BW - 1), y - 1, 1, 7, sounds and HAND or LAB) end
  R(BX + ZERO, y - 1, 1, 1, LAB)
  R(BX + ZERO, y + 5, 1, 1, LAB)
end
-- t: mode, lo, hi, head, knob, meter, sounds, mute, empty, lfo, src
local function track_row(n, t, focus, mark)
  local y = 12 + (n - 1) * 10
  if n == focus then
    R(0, y - 2, 128, 9, HAIR)
    R(1, y - 2, 7, 9, HAND)
    ptext(mark or tostring(n), 3, y, 1, 0)
  else
    ptext(tostring(n), 3, y, 1, t.sounds and HAND or LAB)
  end
  ptext(t.mode, 12, y, 1, t.mode == "OFF" and RAIL or (t.sounds and VAL or LAB))
  if t.empty then
    ptext("EMPTY", SX, y, 1, RAIL)
  else
    R(SX, y + 2, SW, 1, RAIL)
    local wx = SX + floor(t.lo * (SW - 1))
    R(wx, y + 1, max(1, floor((t.hi - t.lo) * (SW - 1))), 3, t.mode == "OFF" and RAIL or (n == focus and VAL or LAB))
    if t.src then R(SX + floor(t.head * (SW - 1)) - 1, y - 1, 3, 3, HAND) end
    if t.sounds then R(SX + floor(t.head * (SW - 1)), y - 1, 1, 7, HAND) end
  end
  if t.lfo then
    screen.level(t.sounds and VAL or LAB)
    screen.rect(79, y + 2, 1, 1) screen.rect(80, y + 1, 1, 1) screen.rect(81, y + 2, 1, 1)
    screen.rect(82, y + 3, 1, 1) screen.rect(83, y + 2, 1, 1)
    screen.fill()
  end
  if t.mute then
    ptext("MUTE", BX, y, 1, n == focus and VAL or LAB)
  else
    bar(y, t.knob, t.meter, t.sounds)
  end
end
local SET = {
  { mode = "PLAY", lo = 0.05, hi = 0.45, head = 0.2, knob = 0.84, meter = 0.71, sounds = true },
  { mode = "GRAIN", lo = 0.2, hi = 0.7, head = 0.45, knob = 0.92, meter = 0.58, sounds = true },
  { mode = "PV", lo = 0.05, hi = 0.3, head = 0.12, knob = 0.71, meter = 0.44, sounds = true, lfo = true },
  { mode = "OFF", empty = true, knob = 0.84, meter = 0 },
}
shot("tracks_1", function()
  header{ page = "TRACKS", focus = 3, sounds = { true, true, true, false }, flags = "LF" }
  for n = 1, 4 do track_row(n, SET[n], 3) end
  footer{ k2 = "MUTE", k3 = "VOICE", e2 = "TRACK", e2v = "3", e3 = "LEVEL" }
end)
shot("tracks_2_level_mute", function()
  header{ page = "TRACKS", focus = 3, sounds = { true, false, true, false }, flags = "LF" }
  local s2 = {}
  for k, v in pairs(SET[2]) do s2[k] = v end
  s2.mute, s2.sounds = true, false
  local s3 = {}
  for k, v in pairs(SET[3]) do s3[k] = v end
  s3.knob, s3.meter = 0.62, 0.36
  track_row(1, SET[1], 3) track_row(2, s2, 3) track_row(3, s3, 3) track_row(4, SET[4], 3)
  footer{ k2 = "MUTE", k3 = "VOICE", e2 = "TRACK", e2v = "3", e3 = "LEVEL", turn = 3, big = "-6.0DB" }
end)
-- the 91st change's mix pop, as the same four rows over any page
shot("mixpop_on_voice", function()
  header{ page = "VOICE", focus = 2, sounds = { true, true, true, false }, flags = "LF" }
  for n = 1, 4 do track_row(n, SET[n], 2) end
  R(0, 52, 128, 1, LAB)
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "PAN", e3 = "LEVEL", turn = 3 }
end)

-- ============================================================ MASTER (MIX)
local function stereo(x, y, w, l, r, pl, pr)
  R(x, y, w, 2, HAIR) R(x, y + 3, w, 2, HAIR)
  if l > 0 then R(x, y, floor(l * w), 2, VAL) end
  if r > 0 then R(x, y + 3, floor(r * w), 2, VAL) end
  if pl then R(x + floor(pl * w), y, 1, 2, HAND) end
  if pr then R(x + floor(pr * w), y + 3, 1, 2, HAND) end
end
local function master(o)
  local y
  -- IN: where the input goes (the two ways out, lit while open), its meter
  y = 12
  ptext("IN", 3, y, 1, o.inl > 0 and VAL or LAB)
  ptext("MON", SX, y, 1, o.mon > 0 and VAL or RAIL)
  ptext("DRY", SX + 19, y, 1, o.dry > 0 and VAL or RAIL)
  stereo(BX, y, BW, o.inl, o.inr, o.inl > 0 and o.inl + 0.08, o.inr > 0 and o.inr + 0.05)
  -- ENG and TAPE: what each deck holds, and what the crossfade lets through
  local ge, gt = min(1, 2 * (1 - o.mix)), min(1, 2 * o.mix)
  y = 22
  ptext("ENG", 3, y, 1, ge > 0 and VAL or RAIL)
  ptext(o.eng_word or "", 20, y, 1, LAB)
  if ge > 0 then
    wave(SX, SX + SW - 1, y + 2, 3, ge > 0.5 and VAL or LAB, 0, 0.25, 1)
    R(SX + 9, y - 1, 1, 7, HAND)
  else R(SX, y + 2, SW, 1, HAIR) end
  R(BX, y + 1, BW, 3, HAIR) R(BX, y + 1, floor(ge * BW), 3, ge > 0 and VAL or HAIR)
  y = 32
  ptext("TAPE", 3, y, 1, gt > 0 and VAL or RAIL)
  if o.tape_word then ptext(o.tape_word, 24, y, 1, LAB) end
  if gt > 0 then
    wave(SX, SX + SW - 1, y + 2, 3, gt > 0.5 and VAL or LAB, 0.3, 0.25, 8)
    R(SX + 24, y - 1, 1, 7, HAND)
  else R(SX, y + 2, SW, 1, HAIR) end
  R(BX, y + 1, BW, 3, HAIR) R(BX, y + 1, floor(gt * BW), 3, gt > 0 and VAL or HAIR)
  -- the crossfade, between the two bars it feeds
  R(BX, 29, BW, 1, RAIL)
  R(BX + floor(o.mix * (BW - 3)), 27, 3, 5, HAND)
  -- OUT: the stereo meter, and the level knob on the track law
  y = 42
  ptext("OUT", 3, y, 1, VAL)
  stereo(SX, y, SW, o.outl, o.outr, o.outl + 0.1, o.outr + 0.07)
  bar(y, o.out, max(o.outl, o.outr), true)
end
shot("master_1", function()
  header{ page = "MIX", title = "MASTER", focus = 1, sounds = ALL }
  master{ inl = 0.42, inr = 0.38, mon = 0, dry = 0.7, mix = 0.5, outl = 0.63, outr = 0.58, out = 0.78 }
  footer{ k2 = "ENG", k3 = "TAPE", e2 = "MIX", e3 = "OUT" }
end)
shot("master_2_tape_throw", function()
  header{ page = "MIX", title = "MASTER", focus = 1, sounds = { false, false, false, false } }
  master{ inl = 0, inr = 0, mon = 0, dry = 0.7, mix = 1, outl = 0.5, outr = 0.47, out = 0.78 }
  footer{ k2 = "ENG", k3 = "TAPE", k3on = true, e2 = "MIX", e3 = "OUT" }
end)
shot("master_3_input", function()
  header{ page = "MIX", title = "MASTER", focus = 1, sounds = ALL }
  ptext("IN", 3, 12, 1, VAL)
  stereo(SX, 12, SW, 0.42, 0.38, 0.5, 0.43)
  ptext_r("TWO WAYS OUT", 126, 12, 1, LAB)
  local rows = { { "MON", 0.45, "NORNS" }, { "DRY", 0.7, "FOUR" } }
  for i, r in ipairs(rows) do
    local y = 22 + (i - 1) * 10
    if i == 2 then R(0, y - 2, 128, 9, HAIR) end
    ptext(r[1], 3, y, 1, VAL)
    ptext(r[3], SX, y, 1, LAB)
    R(BX - 20, y + 1, BW + 20, 3, HAIR)
    R(BX - 20, y + 1, floor(r[2] * (BW + 20)), 3, VAL)
    R(BX - 20 + floor(r[2] * (BW + 20)), y - 1, 1, 7, HAND)
  end
  ptext("BOTH UP: HEARD TWICE", 3, 41, 1, VAL)
  ptext("NO FILTER OR FX ON EITHER", 3, 48, 1, LAB)
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "MON", e3 = "DRY/WET", turn = 3 }
end)

-- ============================================================ SCENE
-- o: tempo, right (word), right_l, filled = {..}, a (0 = LIVE), b, amt,
--    plays (slot), safe, msg, plusk2, a_wait
local function scene(o)
  if o.msg then
    chip(o.msg, 64 - floor((text_w(o.msg, 1) + 5) / 2), 11)
  else
    local w = ptext(o.tempo or "120", 2, 13, 1, VAL)
    ptext(o.clock or "BPM", 2 + w + 4, 13, 1, LAB)
    ptext_r(o.right or "NOW", 126, 13, 1, o.right_l or LAB)
  end
  -- the way back
  if o.safe then R(2, 22, 11, 13, LAB) ptext("<", 6, 26, 1, 0)
  else ptext("<", 6, 26, 1, RAIL) R(2, 34, 11, 1, HAIR) end
  if o.b == 0 then frame(1, 21, 13, 15, HAND) end
  for i = 1, 8 do
    local x = 16 + (i - 1) * 14
    local f = o.filled[i]
    if i == o.b then
      if f then R(x, 22, 12, 13, HAND) ptext_c(tostring(i), x + 6, 26, 1, 0)
      else frame(x, 22, 12, 13, HAND) ptext_c(tostring(i), x + 6, 26, 1, HAND) end
    elseif f then
      R(x, 22, 12, 13, LAB) ptext_c(tostring(i), x + 6, 26, 1, 0)
    else
      ptext_c(tostring(i), x + 6, 26, 1, RAIL)
      R(x, 34, 12, 1, HAIR)
    end
    if i == o.plays then R(x + 4, 19, 4, 2, HAND) end        -- the scene that plays
    if i == o.a then R(x, 36, 12, 2, o.a_wait and LAB or VAL) end
    if i == o.nxt then R(x + 5, 19, 2, 2, LAB) end           -- where the chain goes
  end
  if o.say then ptext_c(o.say, 64, 42, 1, VAL) return end
  -- the fade: A on the left, B on the right, the nearer end the brighter
  local amt = o.amt or 0
  local la, lb = amt < 0.5 and HAND or LAB, amt >= 0.5 and HAND or LAB
  ptext("A", 2, 39, 2, la)
  local an = o.a == 0 and "LIVE" or tostring(o.a)
  ptext(an, 13, 44, 1, la)
  ptext_r("B", 126, 39, 2, lb)
  ptext_r(tostring(o.b), 115, 44, 1, lb)
  local x0, x1 = 38, 104
  R(x0, 44, x1 - x0 + 1, 1, RAIL)
  local hx = x0 + floor(amt * (x1 - x0))
  if amt > 0 then R(x0, 43, hx - x0, 3, VAL) end
  R(x0 - 1, 42, 1, 5, VAL)
  R(x1 + 1, 42, 1, 5, amt >= 1 and VAL or RAIL)
  R(hx - 2, 39, 5, 11, HAND)
  R(hx, 41, 1, 7, 0)
  if amt <= 0 and o.cue then ptext_c("K1+E3 FADES", 71, 48, 1, LAB) end
  if o.plusk2 then ptext_r("+K2", 126, 51, 1, VAL) end
end
shot("scene_1_rest", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = { true, false, false, true, false, false, true, false }, a = 0, b = 4,
    amt = 0, plays = 1, safe = true, cue = true }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "4" }
end)
shot("scene_2_fade", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = { true, false, false, true, false, false, true, false }, a = 1, b = 4,
    amt = 0.62, plays = 1, safe = true, plusk2 = true, right = "BAR" }
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "TEMPO", e3 = "FADE" }
end)
shot("scene_3_chain", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = { true, false, false, true, false, false, true, false }, a = 0, b = 7,
    amt = 0, plays = 4, nxt = 7, safe = true, right = "NEXT 3", right_l = VAL, tempo = "96", clock = "MIDI" }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "7" }
end)
shot("scene_4_saved", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = { true, false, false, true, false, true, true, false }, a = 0, b = 6,
    amt = 0, plays = 6, safe = true, msg = "SAVED 6" }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "6" }
end)
shot("scene_5_empty", function()
  header{ page = "SCENE", focus = 1, sounds = T1 }
  scene{ filled = {}, a = 0, b = 1, amt = 0, say = "EMPTY - K3 CAP" }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "1" }
end)

-- ============================================================ PADS
-- o: sel (0..7), lit = {[i] = true}, cuts (9 edges 0..1) or nil, lock,
--    routed, used, voices, pitch = {[i] = n}, slc = {[i] = true},
--    seq = { n, hits = {}, step, run }, head, word
local function pads(o)
  local x = 2 + chip("PAD " .. (o.sel + 1), 2, 11) + 4
  ptext(o.lock, x, 13, 1, VAL)
  -- right: the voices as pips, and where a keyboard's notes go
  local n = o.voices or 8
  for i = 1, n do R(127 - (n - i + 1) * 2, 13, 1, 5, i <= (o.used or 0) and HAND or RAIL) end
  local rx = 127 - n * 2 - 4
  local kw = text_w("KEYS", 1)
  if o.routed then R(rx - kw - 3, 11, kw + 5, 9, VAL) ptext("KEYS", rx - kw, 13, 1, 0)
  else ptext("KEYS", rx - kw, 13, 1, RAIL) end
  if o.word then ptext_r(o.word, rx - kw - 8, 13, 1, LAB) end
  -- the eight tiles ARE the take's window: each one holds its own piece
  local bx0, bw = 4, 120
  for i = 0, 7 do
    local e0 = o.cuts and o.cuts[i + 1] or i / 8
    local e1 = o.cuts and o.cuts[i + 2] or (i + 1) / 8
    local tx0 = bx0 + floor(e0 * bw + 0.5)
    local tx1 = bx0 + floor(e1 * bw + 0.5) - 2
    local cur, lit = i == o.sel, o.lit and o.lit[i]
    if lit then
      R(tx0, 23, tx1 - tx0 + 1, 18, cur and HAND or VAL)
      wave(tx0 + 1, tx1 - 1, 32, 7, 0, e0, e1 - e0, 2)
    else
      R(tx0, 23, tx1 - tx0 + 1, 18, HAIR)
      wave(tx0 + 1, tx1 - 1, 32, 7, cur and HAND or LAB, e0, e1 - e0, 2)
    end
    if cur then frame(tx0 - 1, 22, tx1 - tx0 + 3, 20, HAND) end
    local cx = floor((tx0 + tx1) / 2)
    if o.pitch and o.pitch[i] then R(tx1 - 2, 24, 2, 2, lit and 0 or HAND) end
    local s = tostring(i + 1)
    ptext(s, cx - 1, 45, 1, cur and HAND or LAB)
    if o.slc and o.slc[i] then R(tx0, 43, tx1 - tx0 + 1, 1, cur and HAND or LAB) end
  end
  if o.head then R(bx0 + floor(o.head * bw), 22, 1, 20, HAND) end
  -- the sequencer: one thin row
  local q = o.seq
  if q then
    local sw = floor(120 / q.n)
    local x0 = 4
    for s = 0, q.n - 1 do
      local now = q.run and s == q.step
      if q.hits[s + 1] then R(x0 + s * sw, now and 51 or 52, sw - 2, now and 3 or 2, now and HAND or (q.run and VAL or RAIL))
      else R(x0 + s * sw + floor(sw / 2) - 1, 52, 1, 2, now and HAND or RAIL) end
    end
  end
end
shot("pads_1_rest", function()
  header{ page = "PADS", focus = 1, sounds = T1 }
  pads{ sel = 0, lock = "GRAIN", head = 0.83, voices = 8, used = 0,
    seq = { n = 4, hits = { true, true, true, true }, run = false } }
  footer{ k2 = "PAD", k3 = "ROUTE", e2 = "SLICE", e2v = "1", e3 = "PITCH" }
end)
shot("pads_2_play", function()
  header{ page = "PADS", focus = 1, sounds = T1 }
  pads{ sel = 2, lock = "GRAIN +5", lit = { [2] = true, [5] = true }, routed = true,
    voices = 8, used = 2, pitch = { [2] = 5, [6] = -12 }, slc = { [4] = true, [5] = true },
    seq = { n = 4, hits = { true, true, true, true }, run = false } }
  footer{ k2 = "PAD", k2on = true, k3 = "ROUTE", k3on = true, e2 = "SLICE", e2v = "3", e3 = "PITCH" }
end)
shot("pads_3_chop_seq", function()
  header{ page = "PADS", focus = 1, sounds = T1, flags = "SQ" }
  pads{ sel = 2, lock = "SLICE", lit = { [1] = true }, voices = 8, used = 1, word = "CHOP",
    cuts = { 0, 0.09, 0.21, 0.36, 0.44, 0.58, 0.71, 0.86, 1 }, slc = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true },
    seq = { n = 8, hits = { true, false, true, true, false, true, true, false }, step = 2, run = true } }
  footer{ k2 = "PAD", k3 = "ROUTE", e2 = "SLICE", e2v = "3", e3 = "PITCH" }
end)
print("done")
