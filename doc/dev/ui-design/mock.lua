-- mock.lua: the pages of doc/dev/ui-design.md, as real pixels.
-- It draws with the offscreen norns's own screen stub (test/uisim/env.lua)
-- and the script's own font (lib/mfont.lua). Nothing of four.lua is loaded:
-- these are pictures of a design, not of code that exists.
--
-- usage: lua mock.lua <repo> <outdir>
-- It writes r_<nn>_<name>.pgm (pages at rest and their states),
-- a_<name>_<nn>.pgm (the frames of each animation), rest.txt and anims.txt
-- (the two lists that sheets.py reads).

local REPO, OUT = arg[1], arg[2]
local env = dofile(REPO .. "/test/uisim/env.lua")
local real_print = print
print = function() end
local h = env.install{ dir = OUT }
local F = dofile(REPO .. "/lib/mfont.lua")
local text_w, ptext, ptext_c, ptext_r = F.text_w, F.ptext, F.ptext_c, F.ptext_r
local floor, sin, cos, abs, max, min, pi, exp, log, sqrt =
  math.floor, math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.exp, math.log, math.sqrt

-- THE FIVE GREYS
local HAND, VAL, LAB, RAIL, HAIR = 15, 10, 5, 2, 1

local function R(x, y, w, hh, l)
  if w < 1 or hh < 1 then return end
  screen.level(l) screen.rect(x, y, w, hh) screen.fill()
end
local function vl(x, y0, y1, l) R(x, y0, 1, y1 - y0 + 1, l) end
local function hl(x0, x1, y, l) R(x0, y, x1 - x0 + 1, 1, l) end
local function frame(x, y, w, hh, l)
  R(x, y, w, 1, l) R(x, y + hh - 1, w, 1, l) R(x, y, 1, hh, l) R(x + w - 1, y, 1, hh, l)
end
local function chip(str, x, y, l)
  local w = text_w(str, 1) + 5
  R(x, y, w, 9, l or 15)
  ptext(str, x + 3, y + 2, 1, 0)
  return w
end
local function tag(str, x, y, l)
  local w = text_w(str, 1) + 5
  frame(x, y, w, 9, l)
  ptext(str, x + 3, y + 2, 1, l)
  return w
end
local function hash(a, b, c)
  local v = sin(a * 12.9898 + b * 78.233 + (c or 0) * 37.719) * 43758.5453
  return v - floor(v)
end
local function clamp(v, a, b) return max(a, min(b, v)) end
-- THE EASE: where a move of n frames stands at frame i (built once in the kit)
local EASE = { [2] = { 0.6, 1 }, [3] = { 0.5, 0.85, 1 }, [4] = { 0.4, 0.7, 0.9, 1 } }
local function ease(n, i) if i <= 0 then return 0 end return EASE[n][min(i, n)] end
local function lerp(a, b, k) return a + (b - a) * k end

-- a believable take: its level 0..1 at second `sec`
local function env_at(sec, seed)
  local s = seed or 0
  local t = sec / 11
  local e = 0.55 + 0.25 * sin(t * 9 + s) + 0.2 * sin(t * 23 + s * 2)
  local burst = (hash(floor(sec * 14), s, 1) - 0.5) * 0.35
  return max(0.08, min(1, e * (0.7 + 0.3 * abs(sin(t * 4 + s))) + burst))
end

-- ---------------------------------------------------------------- chrome
local PAGES = { "TAKE", "VOICE", "TRACKS", "TAPE", "FILTER", "EFFECT", "DELAY",
  "REVERB", "MASTER", "PADS", "MOTION", "SCENE" }
local PIDX = {}
for i, n in ipairs(PAGES) do PIDX[n] = i end
local OWN = { TAKE = 1, VOICE = 1, FILTER = 1, EFFECT = 1, TRACKS = 1 }

-- o: page, focus, sounds = {bool x4}, flags = "FZ", rec (the cell that records,
-- with blink = true for its lit phase), stop
local function header(o)
  local page = o.page
  for n = 1, 4 do
    local x = (n - 1) * 6
    local s = o.sounds and o.sounds[n]
    if n == o.rec then
      if o.blink then R(x, 0, 6, 8, 15) ptext(tostring(n), x + 1, 1, 1, 0)
      else frame(x, 0, 6, 8, 15) ptext(tostring(n), x + 1, 1, 1, 15) end
    elseif n == o.focus and OWN[page] then
      R(x, 0, 6, 8, 15)
      ptext(tostring(n), x + 1, 1, 1, 0)
    elseif n == o.focus then
      ptext(tostring(n), x + 1, 1, 1, s and 15 or 5)
      R(x + 1, 7, 4, 1, 15)
    else
      ptext(tostring(n), x + 1, 1, 1, s and VAL or RAIL + 1)
    end
  end
  if o.stop then
    R(25, 0, text_w(page, 1) + 5, 8, 15)
    ptext(page, 27, 1, 1, 0)
  else
    ptext(page, 27, 1, 1, LAB + 3)
  end
  if o.flags then ptext(o.flags, 27 + text_w(page, 1) + 4, 1, 1, VAL) end
  local dx0 = 127 - ((#PAGES - 1) * 3 + 2)
  for i = 1, #PAGES do
    R(dx0 + (i - 1) * 3, 4, 2, 2, i == PIDX[page] and 15 or 2)
  end
end

-- o: k2, k3 (words), k2on, k3on, e2, e3 (words), e2v, e3v (a selector's
-- value), alt (K1 held), turn = 2 or 3, big (the value pop), bigl (its
-- frame's level: the pop leaves by dimming), arc (0..1, on k3)
local function footer(o)
  local FY, x = 58, 2
  if o.alt then R(0, 57, 2, 6, 15) x = 5 end
  local function key(lab, on, arc)
    local w = text_w(lab, 1)
    if on then R(x - 2, 56, w + 5, 8, 15) ptext(lab, x, FY, 1, 0)
    else ptext(lab, x, FY, 1, arc and HAND or LAB + 1) end
    x = x + w + 4
    if arc then
      -- the hold arc: a ring of eight pips that fills
      local cx, cy = x + 3, 60
      for i = 0, 7 do
        local a = -pi / 2 + i * pi / 4
        R(floor(cx + cos(a) * 3 + 0.5), floor(cy + sin(a) * 3 + 0.5), 1, 1, (i / 8) < arc and HAND or RAIL)
      end
      x = x + 8
    end
    x = x + 5
  end
  key(o.k2 or "--", o.k2on)
  key(o.k3 or "--", o.k3on, o.arc)
  local function word(lab, val, rx, lvl)
    local tot = text_w(lab, 1) + 3 + (val and text_w(val, 1) or 0)
    local wx = rx - tot
    ptext(lab, wx, FY, 1, lvl)
    R(wx + text_w(lab, 1) + 1, FY + 2, 1, 1, lvl)
    if val then ptext(val, wx + text_w(lab, 1) + 3, FY, 1, lvl) end
    return wx
  end
  local e3x = 126
  if o.e3 then e3x = word(o.e3, o.e3v, 126, o.turn == 3 and 15 or LAB + 1) end
  if o.e2 then word(o.e2, o.e2v, e3x - 9, o.turn == 2 and 15 or LAB + 1) end
  if o.big then
    local w = text_w(o.big, 2) + 9
    local bx = 126 - w
    R(bx, 40, w + 2, 15, 0)
    frame(bx, 40, w + 2, 15, o.bigl or VAL)
    ptext(o.big, bx + 5, 43, 2, o.bigl and o.bigl < VAL and LAB or 15)
  end
end

-- THE SAY: what the page just did, in the title row, for a second
local function say(str, age)
  R(0, 10, 128, 11, 0)
  R(0, 10, 128, 11, RAIL)
  ptext_c(str, 64, 13, 1, (age and age >= 1) and LAB or HAND)
end

-- THE PAGE POP: the page's name at 2x, and where it is in the twelve
local function page_pop(name, idx, track)
  local s = track and (track .. " " .. name) or name
  local w = max(text_w(s, 2) + 12, 60)
  local x = floor(64 - w / 2)
  R(x, 20, w, 26, 0)
  frame(x, 20, w, 26, VAL)
  ptext_c(s, 64, 24, 2, 15)
  local dx = 64 - floor((12 * 4 - 2) / 2)
  for i = 1, 12 do
    if i == idx then R(dx + (i - 1) * 4 - 1, 38, 4, 4, 15)
    else R(dx + (i - 1) * 4, 39, 2, 2, LAB) end
  end
end

-- THE CHAIN: the focused track's path, on the four effect pages.
-- F the filter, 1 and 2 the effect slots, D and R the two sends.
-- o.here = the stages this page edits, o.on = the stages that sound
local CH = { { "F", 97 }, { "1", 103 }, { "2", 109 }, { "D", 116 }, { "R", 122 } }
local function chain(o)
  for _, c in ipairs(CH) do
    local k, x = c[1], c[2]
    local here = o.here[k]
    ptext(k, x, 13, 1, here and HAND or (o.on[k] and VAL or RAIL))
    if here then R(x - (k == "1" and 0 or 0), 19, k == "1" and 3 or 4, 1, HAND) end
  end
  R(114, 15, 1, 1, LAB)
end

-- THE TITLE ROW. o: chip, dimchip (a tag where nothing sounds), tags,
-- words (strings, or { str, level }), state, state_l, chain
local function title(o)
  local x = 2
  if o.chip then x = x + chip(o.chip, x, 11) + 2 end
  if o.dimchip then x = x + tag(o.dimchip, x, 11, o.dim_l or LAB) + 2 end
  for _, t in ipairs(o.tags or {}) do
    if type(t) == "table" then x = x + tag(t[1], x, 11, t[2]) + 2
    else x = x + tag(t, x, 11, VAL) + 2 end
  end
  x = x + 2
  for _, w in ipairs(o.words or {}) do
    local s, l = w, LAB
    if type(w) == "table" then s, l = w[1], w[2] end
    ptext(s, x, 13, 1, l)
    x = x + text_w(s, 1) + 5
  end
  if o.state then ptext_r(o.state, 126, 13, 1, o.state_l or VAL) end
  if o.chain then chain(o.chain) end
end

-- THE MAP (the floor of every page that holds material): the whole 60 s,
-- what is recorded, the window or loop, the head.
-- o: mat (0..1), lo, hi, head, dim
local function map(o)
  local function X(v) return 2 + floor(clamp(v, 0, 1) * 123 + 0.5) end
  hl(2, 125, 49, HAIR)
  if o.mat then R(2, 49, max(1, X(o.mat) - 2), 1, LAB) end
  if o.lo then R(X(o.lo), 48, max(2, X(o.hi) - X(o.lo)), 3, o.dim and LAB or VAL) end
  if o.head then vl(X(o.head), 47, 51, HAND) end
end

-- the two heads: READ is a needle, WRITE is a flag
local function needle(x, l) vl(x, 23, 43, l or HAND) end
local function flag(x, solid, l)
  if solid then
    R(x - 2, 21, 5, 5, HAND)
    vl(x, 26, 44, HAND)
  else
    R(x - 2, 21, 5, 5, 0)
    frame(x - 2, 21, 5, 5, l or VAL)
  end
end

-- a stereo meter: two 2 px bars and their peak pips
local function stereo(x, y, w, l, r, pl, pr)
  R(x, y, w, 2, HAIR) R(x, y + 3, w, 2, HAIR)
  if l > 0 then R(x, y, floor(l * w), 2, VAL) end
  if r > 0 then R(x, y + 3, floor(r * w), 2, VAL) end
  if pl then R(x + floor(min(pl, 0.99) * w), y, 1, 2, HAND) end
  if pr then R(x + floor(min(pr, 0.99) * w), y + 3, 1, 2, HAND) end
end

local NAMES, ANIMS = {}, {}
local nshot = 0
local function shot(name, cap, draw)
  nshot = nshot + 1
  local fn = string.format("r_%02d_%s", nshot, name)
  screen.clear()
  draw()
  h.export(fn)
  NAMES[#NAMES + 1] = fn .. "|" .. cap
end
-- an animation: draw(t) for t = 0 .. n - 1, `keys` are the frames of the strip
local function anim(name, n, keys, cap, draw)
  for t = 0, n - 1 do
    screen.clear()
    draw(t)
    h.export(string.format("a_%s_%02d", name, t))
  end
  ANIMS[#ANIMS + 1] = name .. "|" .. n .. "|" .. table.concat(keys, ",") .. "|" .. cap
end

local T1 = { true, false, false, false }
local T12 = { true, true, false, false }
local T123 = { true, true, true, false }
local ALL = { true, true, true, true }

-- ============================================================ 1 TAKE
-- s: view (seconds the stage shows), mat (seconds recorded), lo, hi, head,
-- wr (the write head while a pass runs), nxt (where the next pass writes),
-- hand ("lo" or "hi"), erase (0..1), nowin
local TX0, TX1, TYM, THALF = 2, 125, 33, 9
local function take_stage(s)
  local function X(sec) return TX0 + floor(clamp(sec / s.view, 0, 1) * (TX1 - TX0) + 0.5) end
  local wrx = s.wr and X(s.wr)
  local ex = s.erase and TX0 + floor(s.erase * (TX1 - TX0)) or -1
  for x = TX0, TX1 do
    local sec = (x - TX0) / (TX1 - TX0) * s.view
    if sec <= s.mat then
      local a = max(1, floor(env_at(sec, s.seed or 1) * THALF + 0.5))
      local l = VAL
      if not s.nowin and (sec < s.lo or sec > s.hi) then l = LAB end
      if wrx then
        local d = wrx - x
        if d >= 0 and d < 10 then l = HAND - floor(d / 2) end
      end
      if x <= ex then l = RAIL end
      R(x, TYM - a, 1, a * 2, l)
      if x <= ex then
        for y = TYM - a, TYM + a - 1 do
          if (x + y) % 3 == 0 then R(x, y, 1, 1, VAL) end
        end
      end
    else
      R(x, TYM, 1, 1, HAIR)
    end
  end
  if not s.nowin then
    for k = 1, 2 do
      local bx = X(k == 1 and s.lo or s.hi)
      if s.bk then bx = floor(lerp(k == 1 and TX0 or TX1, bx, s.bk) + 0.5) end
      local hand = (k == 1 and s.hand == "lo") or (k == 2 and s.hand == "hi")
      local l = (s.hand and not hand) and VAL or HAND
      local dir = k == 1 and 1 or -1
      vl(bx, 22, 44, l)
      if hand then vl(bx - dir, 22, 44, l) end
      R(k == 1 and bx or bx - 2, 22, 3, 1, l)
      R(k == 1 and bx or bx - 2, 44, 3, 1, l)
    end
  end
  if s.head then needle(X(s.head)) end
  if s.nxt then flag(X(s.nxt), false) end
  if wrx then flag(wrx, true) end
  return X
end
-- the input meter of a pass: the clean zone above it, the threshold while it waits
local function in_meter(l, r, thresh)
  ptext("IN", 2, 48, 1, LAB)
  stereo(13, 48, 60, l, r, l > 0 and l + 0.07, r > 0 and r + 0.05)
  hl(13 + 36, 13 + 52, 46, LAB)
  R(13 + 36, 46, 1, 2, LAB) R(13 + 52, 46, 1, 2, LAB)
  if thresh then vl(13 + floor(thresh * 60), 46, 53, HAND) end
end
local TAKE_REST = { view = 12.4, mat = 12.4, lo = 2.1, hi = 8.3, head = 4.4, nxt = 0 }
local function take_map(s)
  map{ mat = s.mat / 60, lo = s.lo / 60, hi = s.hi / 60, head = s.head and s.head / 60 }
end

shot("take_rest", "TAKE at rest: the take fills the stage, the map under it", function()
  header{ page = "TAKE", focus = 1, sounds = T1 }
  title{ tags = { { "IN", VAL } }, words = { "UNDO" }, state = "6.2S" }
  take_stage(TAKE_REST)
  take_map(TAKE_REST)
  footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END" }
end)
shot("take_edit", "TAKE: E3 turns the END, the bracket in the hand is thick", function()
  header{ page = "TAKE", focus = 1, sounds = T1 }
  title{ tags = { { "IN", VAL } }, words = { "UNDO" }, state = "5.4S" }
  local s = { view = 12.4, mat = 12.4, lo = 2.1, hi = 7.5, head = 3.1, hand = "hi" }
  take_stage(s)
  take_map(s)
  footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END", turn = 3, big = "7.50" }
end)
local function take_rec(t, o)
  -- a new take: the pass fills the stage from the left, 8 s at least
  local el = 1.2 + t / 15 * (o and o.speed or 1)
  local s = { view = max(8, el * 1.15), mat = el, wr = el, nowin = true, seed = 3, lo = 0, hi = 0 }
  header{ page = "TAKE", focus = 2, sounds = T1, rec = 2, blink = (t % 4) < 2 }
  title{ chip = "REC", tags = { { "IN", VAL } }, words = o and o.words }
  take_stage(s)
  local a = 0.45 + 0.25 * abs(sin(t * 0.9)) + 0.1 * hash(t, 1)
  in_meter(a, a * 0.9)
  ptext_r(string.format("%.1fS", el), 126, 45, 2, HAND)
  footer{ k2 = "REC", k2on = true, k3 = "SNAP", e2 = "START", e3 = "END" }
end
shot("take_rec", "TAKE records: the flag writes, the count, the input", function() take_rec(48) end)
shot("take_wait", "TAKE waits for sound: the tick on the meter is the threshold", function()
  header{ page = "TAKE", focus = 2, sounds = T1, rec = 2, blink = false }
  title{ tags = { { "REC", HAND }, { "IN", VAL } }, words = { { "ON SND", VAL } } }
  take_stage{ view = 8, mat = 0, nowin = true, lo = 0, hi = 0, nxt = 0 }
  in_meter(0.08, 0.06, 0.22)
  ptext_r("WAIT", 126, 45, 2, VAL)
  footer{ k2 = "REC", k2on = true, k3 = "SNAP", e2 = "START", e3 = "END" }
end)
local function beat_pips(now)
  for i = 1, 4 do
    local x = 126 - (5 - i) * 9 + 2
    if i < now then R(x, 46, 7, 7, VAL)
    elseif i == now then R(x, 46, 7, 7, HAND)
    else frame(x, 46, 7, 7, RAIL) end
  end
end
shot("take_onbar", "TAKE on the clock: the four pips count to the bar line", function()
  header{ page = "TAKE", focus = 2, sounds = T1, rec = 2, blink = false }
  title{ tags = { { "REC", HAND }, { "IN", VAL } }, words = { { "ON BAR", VAL } }, state = "120" }
  take_stage{ view = 8, mat = 0, nowin = true, lo = 0, hi = 0, nxt = 0 }
  in_meter(0.3, 0.28)
  beat_pips(3)
  footer{ k2 = "REC", k2on = true, k3 = "SNAP", e2 = "START", e3 = "END" }
end)
shot("take_erase", "TAKE, K1+K3 held: the hatch fills with the arc", function()
  header{ page = "TAKE", focus = 1, sounds = T1 }
  title{ tags = { { "IN", VAL } }, words = { "UNDO" }, state = "6.2S" }
  local s = { view = 12.4, mat = 12.4, lo = 2.1, hi = 8.3, erase = 0.6 }
  take_stage(s)
  take_map(s)
  footer{ alt = true, k2 = "STOP", k3 = "ERASE", arc = 0.6, e2 = "MOVE", e3 = "SRC", e3v = "IN" }
end)
shot("take_src", "TAKE, K1+E3: the source of the next take is a track", function()
  header{ page = "TAKE", focus = 2, sounds = T12 }
  title{ tags = { { "T1", HAND } }, words = { "DUB", "1 BAR" }, state = "2.0S" }
  local s = { view = 8, mat = 4.0, lo = 0, hi = 2.0, head = 1.3, nxt = 1.3, seed = 5 }
  take_stage(s)
  take_map(s)
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "MOVE", e3 = "SRC", e3v = "T1", turn = 3 }
end)
shot("take_empty", "TAKE, empty: the invitation", function()
  header{ page = "TAKE", focus = 3, sounds = T12 }
  title{ tags = { { "IN", LAB } } }
  hl(2, 125, 33, HAIR)
  R(20, 26, 88, 15, 0)
  ptext_c("EMPTY - K2 REC", 64, 27, 1, VAL)
  ptext_c("OR PARAMS > LOAD", 64, 35, 1, LAB)
  hl(2, 125, 49, HAIR)
  footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END" }
end)

anim("take_rec", 24, { 0, 8, 16, 23 }, "TAKE: a pass. The flag writes, the fresh sound is bright behind it, the stage widens when the pass outgrows it", function(t)
  take_rec(t * 4, { speed = 1 })
end)
anim("take_land", 8, { 0, 1, 2, 3, 7 }, "TAKE: the pass closes. The stage zooms onto the take in 3 frames and the brackets come in from the edges", function(t)
  local el = 5.2
  local k = ease(3, t)
  local view = lerp(8, el, k)
  header{ page = "TAKE", focus = 2, sounds = T12 }
  title{ tags = { { "IN", VAL } }, words = { "UNDO" }, state = "5.2S" }
  if t < 6 then say("TAKE 5.2S", t - 4) end
  local s = { view = view, mat = el, lo = 0, hi = el, seed = 3, head = (t / 15) % el, nxt = 0, bk = k,
    nowin = t == 0 }
  take_stage(s)
  take_map(s)
  footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END" }
end)

-- ============================================================ 2 VOICE
-- the stage is the WINDOW: what the voice plays. s: voice, src, win (seconds),
-- off (the window's start in the take), head (0..1 of the window), t (frame)
local VX0, VX1 = 2, 125
local function win_wave(s, l, x0, x1, half)
  for x = (x0 or VX0), (x1 or VX1) do
    local sec = s.off + (x - VX0) / (VX1 - VX0) * s.win
    local a = max(1, floor(env_at(sec, s.seed or 1) * (half or 9) + 0.5))
    R(x, 33 - a, 1, a * 2, l)
  end
end
local function head_x(s) return VX0 + floor(s.head * (VX1 - VX0) + 0.5) end
local function tex_play(s, dim)
  win_wave(s, dim or VAL)
  local hx = head_x(s)
  if not dim then
    -- the comet: the sound that just passed the head, as long as it is fast
    local n = floor(4 + (s.speed or 1) * 6)
    for d = 1, n do
      local x = hx - d * (s.rev and -1 or 1)
      if x >= VX0 and x <= VX1 then
        local sec = s.off + (x - VX0) / (VX1 - VX0) * s.win
        local a = max(1, floor(env_at(sec, s.seed or 1) * 9 + 0.5))
        R(x, 33 - a, 1, a * 2, HAND - floor(d * 5 / n))
      end
    end
    -- erosion: the take loses pieces
    if s.erode then
      for x = VX0, VX1 do
        if hash(x, 7, s.gen or 1) < s.erode then
          R(x, 33 - floor(hash(x, 3) * 9), 1, 2 + floor(hash(x, 5) * 5), 0)
        end
      end
    end
  end
end
local function tex_grain(s, dim)
  if not dim and not s.noground then win_wave(s, RAIL) end
  local hx = s.rx or head_x(s)
  local n = s.dens or 22
  local life = 6
  for k = 1, n do
    local born = floor((s.t + k * 1.7) / life)
    local age = (s.t + k * 1.7) % life
    local x = hx + (hash(k, born, 1) * 2 - 1) * (s.reach or 14)
    local y = 33 + floor((hash(k, born, 2) * 2 - 1) * 9 + 0.5)
    local len = (s.size or 4) + floor(hash(k, born, 3) * 4)
    local l = dim and RAIL + 1 or max(3, floor(HAND - age * 2 - hash(k, born, 4) * 3))
    R(floor(x - len / 2), y, len, 1, l)
  end
end
local function lens(cx, w, l, fill_s)
  for x = cx - w, cx + w do
    if x >= VX0 and x <= VX1 then
      local a = floor(9 * cos((x - cx) / w * pi / 2) + 0.5)
      R(x, 33 - a, 1, 1, l) R(x, 33 + a, 1, 1, l)
    end
  end
end
local function tex_warp(s, dim)
  if not dim then win_wave(s, RAIL) end
  local hx = head_x(s)
  local w = s.ww or 16
  local hop = w / 2
  -- four windows overlap; the one the head is in reads now
  local base = floor(hx / hop) * hop
  for k = -2, 1 do
    local cx = floor(base + k * hop + hop / 2 + (hash(k + base, 9) - 0.5) * (s.rand or 0) * 14)
    local now = k == 0
    if not dim and now then
      win_wave(s, VAL, max(VX0, cx - w + 2), min(VX1, cx + w - 2), 7)
    end
    lens(cx, w, dim and RAIL + 1 or (now and HAND or LAB))
  end
end
local function tex_pv(s, dim)
  local hx = head_x(s)
  for x = VX0 + 1, VX1, 4 do
    local sec = s.off + (x - VX0) / (VX1 - VX0) * s.win
    local e = env_at(sec, s.seed or 1)
    local d = abs(x - hx)
    local wob = (d < 6 and not dim) and hash(x, s.t, 3) * 0.3 or 0
    local a = max(2, floor((e * (0.55 + 0.45 * hash(x, 4)) + wob) * 20))
    local l = dim and RAIL + 1 or (d < 3 and HAND or (d < 10 and VAL or LAB))
    R(x, 44 - a, 2, a, l)
  end
end
local function tex_cloud(s, dim)
  if not dim and not s.noground then win_wave(s, RAIL) end
  local hx = s.rx or head_x(s)
  local life = 9
  for k = 1, (s.dens or 26) do
    local born = floor((s.t + k * 2.3) / life)
    local age = (s.t + k * 2.3) % life
    local x = floor(hx + (hash(k, born, 1) * 2 - 1) * (s.reach or 24))
    local y = 33 + floor((hash(k, born, 2) * 2 - 1) * 9 + 0.5)
    local sz = 1 + floor(hash(k, born, 3) * 4)
    -- a blob swells and fades: Clouds' grains are soft
    local sw = age < 3 and age / 3 or (life - age) / (life - 3)
    local l = dim and RAIL + 1 or max(2, floor(3 + 12 * sw))
    R(x - floor(sz / 2), y - floor(sz / 2), sz, sz, l)
  end
end
-- GRAIN (or CLOUD) on the input: the ring, the flag that writes, the distance
local function tex_ring(s)
  local wx = VX0 + floor(s.wh * (VX1 - VX0))
  local rx = wx - s.pos
  win_wave(s, RAIL)
  if not s.locked then
    -- what it just wrote: the input, fading behind the flag
    for i = 1, 30 do
      local x = wx - i
      if x >= VX0 then
        local a = max(1, floor(env_at((s.t + 200 - i) / 6, 4) * 7))
        R(x, 33 - a, 1, a * 2, max(RAIL + 1, 8 - floor(i / 5)))
      end
    end
  end
  -- POS: how far behind the flag the grains read
  hl(rx, wx - 3, 23, LAB)
  vl(rx, 22, 24, LAB)
  flag(wx, not s.locked, VAL)
  if s.locked then vl(wx, 26, 44, LAB) end
  s.rx, s.reach = rx, 7
  s.noground = true
  if s.cloud then tex_cloud(s) else tex_grain(s) end
end
local TEX = { PLAY = tex_play, GRAIN = tex_grain, WARP = tex_warp, PV = tex_pv, CLOUD = tex_cloud }
local VKEYS = {
  PLAY = { "FRZ", "SPEED", "PITCH" }, GRAIN = { "FRZ", "SIZE", "DENSITY" },
  WARP = { "FRZ", "WIN", "RANDOM" }, PV = { "FRZ", "SPEED", "PITCH" },
  CLOUD = { "FRZ", "SIZE", "DENSITY" }, OFF = { "FRZ", "SPEED", "PITCH" },
}
-- o: focus, sounds, flags, s (the stage), words, state, state_l, src, foot (overrides)
local function voice(o)
  local s = o.s
  header{ page = "VOICE", focus = o.focus or 1, sounds = o.sounds or T1, flags = o.flags }
  title{ chip = s.voice, tags = o.src and { { o.src, HAND } }, words = o.words, state = o.state, state_l = o.state_l }
  if o.ring then tex_ring(s)
  else
    if o.under then TEX[o.under](s, o.under_l or LAB) end
    TEX[s.voice](s)
    needle(head_x(s))
  end
  map{ mat = (o.mat or 12.4) / 60, lo = s.off / 60, hi = (s.off + s.win) / 60,
    head = o.ring and (s.off + s.wh * s.win) / 60 or (s.off + s.head * s.win) / 60 }
  local k = VKEYS[s.voice]
  local f = { k2 = k[1], k3 = "VOICE", e2 = k[2], e3 = k[3] }
  for a, b in pairs(o.foot or {}) do f[a] = b end
  footer(f)
end
local function vs(voice_name, t, more)
  local s = { voice = voice_name, win = 6.2, off = 2.1, t = t, head = ((t * 0.011) + 0.31) % 1, seed = 1 }
  for a, b in pairs(more or {}) do s[a] = b end
  return s
end

shot("voice_play", "VOICE, PLAY: the window fills the stage, the comet is the speed", function()
  voice{ s = vs("PLAY", 12), foot = { k2 = "HEAL" } }
end)
shot("voice_erode", "VOICE, PLAY with erosion on track 1: the take loses pieces", function()
  voice{ s = vs("PLAY", 30, { erode = 0.18, gen = 3 }), words = { "ERODE" }, state = "GEN 3",
    foot = { alt = true, k2 = "STOP", k3 = "DRY", e2 = "ERODE", e3 = "WEAR", turn = 2 } }
end)
shot("voice_grain", "VOICE, GRAIN: the take lies dim, the grains are the sound", function()
  voice{ focus = 2, sounds = T12, s = vs("GRAIN", 20), words = { "OCT", "REV" } }
end)
shot("voice_grain_held", "VOICE, GRAIN held, SIZE turning", function()
  voice{ focus = 2, sounds = T12, flags = "FZ", s = vs("GRAIN", 20, { size = 9 }), words = { "OCT", "REV" },
    state = "HELD", state_l = HAND,
    foot = { k2on = true, turn = 2, big = "180MS" } }
end)
shot("voice_warp", "VOICE, WARP: four windows overlap, the one that reads is bright", function()
  voice{ s = vs("WARP", 40) }
end)
shot("voice_pv", "VOICE, PV: the take as frames of spectrum", function()
  voice{ s = vs("PV", 26) }
end)
shot("voice_cloud", "VOICE, CLOUD: soft blobs that swell and fade", function()
  voice{ focus = 3, sounds = T123, s = vs("CLOUD", 33) }
end)
shot("voice_in_writing", "VOICE, GRAIN on the input: the flag writes the ring", function()
  voice{ focus = 3, sounds = T123, ring = true, src = "IN", words = { "FB", "1/4" }, state = "WRITING",
    s = { voice = "GRAIN", win = 4, off = 0, wh = 0.66, pos = 30, t = 40 }, mat = 4,
    foot = { k2 = "LOCK", e2 = "SIZE", e3 = "POS" } }
end)
shot("voice_in_locked", "VOICE, GRAIN on the input, locked: a ring that is a take", function()
  voice{ focus = 3, sounds = T123, flags = "FZ", ring = true, src = "IN", state = "LOCKED", state_l = HAND,
    s = { voice = "GRAIN", win = 4, off = 0, wh = 0.66, pos = 30, t = 40, locked = true, seed = 6 }, mat = 4,
    foot = { k2 = "LOCK", k2on = true, e2 = "SIZE", e3 = "POS" } }
end)
shot("voice_cloud_in", "VOICE, CLOUD on the input (later): the same ring, Clouds' blobs", function()
  voice{ focus = 4, sounds = ALL, ring = true, src = "IN", state = "WRITING",
    s = { voice = "CLOUD", win = 4, off = 0, wh = 0.42, pos = 22, t = 12, cloud = true }, mat = 4,
    foot = { k2 = "LOCK", e2 = "SIZE", e3 = "POS" } }
end)
shot("voice_empty", "VOICE on an empty track", function()
  header{ page = "VOICE", focus = 4, sounds = T123 }
  title{ dimchip = "PLAY" }
  hl(2, 125, 33, HAIR)
  R(14, 29, 100, 9, 0)
  ptext_c("EMPTY - REC ON TAKE", 64, 31, 1, VAL)
  hl(2, 125, 49, HAIR)
  footer{ k2 = "FRZ", k3 = "VOICE", e2 = "SPEED", e3 = "PITCH" }
end)
shot("voice_off", "VOICE, OFF: nothing is white", function()
  header{ page = "VOICE", focus = 4, sounds = T123 }
  title{ dimchip = "OFF" }
  win_wave({ off = 2.1, win = 6.2, seed = 2 }, RAIL, nil, nil, 5)
  map{ mat = 12.4 / 60, lo = 2.1 / 60, hi = 8.3 / 60, dim = true }
  footer{ k2 = "FRZ", k3 = "VOICE", e2 = "SPEED", e3 = "PITCH" }
end)

-- THE PICKER: K3 held. The list is a wheel under a fixed middle line. The
-- choice lands ONCE, at the release.
-- o: list, sel, desc = {l1, l2}, e2, e3 (the knobs the choice brings),
-- side = { label, options, at } (a second choice, on E2)
local function picker(o)
  local ys = { [-2] = 12, [-1] = 19, [1] = 41, [2] = 48 }
  for d = -2, 2 do
    local w = o.list[o.sel + d]
    if w and d ~= 0 then ptext(w, 6, ys[d], 1, abs(d) == 1 and LAB or RAIL) end
  end
  R(0, 26, 2, 12, HAND)
  ptext(o.list[o.sel], 6, 27, 2, HAND)
  vl(64, 12, 52, RAIL)
  ptext(o.desc[1], 69, 13, 1, VAL)
  if o.desc[2] then ptext(o.desc[2], 69, 20, 1, VAL) end
  if o.e2 then ptext("E2", 69, 31, 1, RAIL) ptext(o.e2, 81, 31, 1, LAB) end
  if o.e3 then ptext("E3", 69, 38, 1, RAIL) ptext(o.e3, 81, 38, 1, LAB) end
  if o.side then
    ptext(o.side[1], 69, 47, 1, LAB)
    local x = 69 + text_w(o.side[1], 1) + 4
    for i, sname in ipairs(o.side[2]) do
      if i == o.side[3] then x = x + chip(sname, x, 45) + 2
      else ptext(sname, x + 3, 47, 1, LAB) x = x + text_w(sname, 1) + 7 end
    end
  end
end
local VOICES = { "OFF", "PLAY", "GRAIN", "WARP", "PV", "CLOUD" }
local VDESC = {
  OFF = { "SILENT", "FREES CPU", nil, nil },
  PLAY = { "CLEAN LOOP", "EXACT PITCH", "SPEED", "PITCH" },
  GRAIN = { "A CLOUD OF", "SMALL BITS", "SIZE", "DENSITY" },
  WARP = { "ANY SPEED", "SAME PITCH", "WIN", "RANDOM" },
  PV = { "SPECTRAL", "STRETCH", "SPEED", "PITCH" },
  CLOUD = { "CLOUDS", "SOFT GRAINS", "SIZE", "DENSITY" },
}
local function voice_pick(sel, src)
  local v = VOICES[sel]
  local d = VDESC[v]
  local live = src == 2
  header{ page = "VOICE", focus = 1, sounds = T1 }
  picker{ list = VOICES, sel = sel,
    desc = live and { "GRAINS OF", "THE INPUT" } or d,
    e2 = d[3], e3 = live and "POS" or d[4],
    side = (v == "GRAIN" or v == "CLOUD") and { "SRC", { "TAKE", "IN" }, src or 1 } or nil }
  footer{ k2 = live and "LOCK" or "FRZ", k3 = "VOICE", k3on = true,
    e2 = (v == "GRAIN" or v == "CLOUD") and "SRC" or nil, e3 = "VOICE", turn = src == 2 and 2 or 3 }
end
shot("voice_pick", "VOICE, K3 held: the picker. E3 turns the wheel", function() voice_pick(3, 1) end)
shot("voice_pick_in", "The picker: E2 turns the source to IN", function() voice_pick(3, 2) end)

for _, v in ipairs({ "PLAY", "GRAIN", "WARP", "PV", "CLOUD" }) do
  anim("voice_" .. v:lower(), 30, { 0, 7, 14, 21 }, "VOICE, " .. v .. ": what moves is what sounds", function(t)
    voice{ s = vs(v, t * 2), foot = v == "PLAY" and { k2 = "HEAL" } or nil }
  end)
end
anim("voice_in", 30, { 0, 9, 18, 27 }, "VOICE, GRAIN on the input: the flag writes, the grains follow at POS", function(t)
  voice{ focus = 3, sounds = T123, ring = true, src = "IN", state = "WRITING",
    s = { voice = "GRAIN", win = 4, off = 0, wh = (0.2 + t / 30 * 0.7) % 1, pos = 30, t = t * 2 }, mat = 4,
    foot = { k2 = "LOCK", e2 = "SIZE", e3 = "POS" } }
end)
anim("voice_change", 8, { 0, 1, 3, 5, 7 }, "VOICE: PLAY to GRAIN. The old voice fades under the new one for as long as the sound crosses", function(t)
  local s = vs(t == 0 and "PLAY" or "GRAIN", 20 + t)
  voice{ s = s, under = (t >= 1 and t <= 5) and "PLAY" or nil, under_l = ({ 8, 6, 5, 4, 3 })[t],
    foot = t == 0 and { k2 = "HEAL" } or nil }
end)
anim("voice_pick", 12, { 0, 2, 4, 6, 9, 11 }, "VOICE: K3 held opens the picker, E3 turns to CLOUD, the release lands it once", function(t)
  if t < 2 then voice{ s = vs("PLAY", 20 + t), foot = { k2 = "HEAL", k3on = t == 1 } }
  elseif t < 4 then voice_pick(2)
  elseif t < 6 then voice_pick(3)
  elseif t < 7 then voice_pick(4)
  elseif t < 8 then voice_pick(5)
  elseif t < 10 then voice_pick(6)
  else voice{ s = vs("CLOUD", 20 + t), under = t == 10 and "PLAY" or nil } end
end)

dofile((arg[0]:match("(.*/)") or "./") .. "mock2.lua")(_ENV, {
  R = R, vl = vl, hl = hl, frame = frame, chip = chip, tag = tag, hash = hash, clamp = clamp,
  ease = ease, lerp = lerp, env_at = env_at, header = header, footer = footer, say = say,
  page_pop = page_pop, title = title, map = map, needle = needle, flag = flag, stereo = stereo,
  shot = shot, anim = anim, picker = picker, voice = voice, vs = vs, take_stage = take_stage,
  take_map = take_map, TAKE_REST = TAKE_REST, win_wave = win_wave, text_w = text_w, ptext = ptext,
  ptext_c = ptext_c, ptext_r = ptext_r, HAND = HAND, VAL = VAL, LAB = LAB, RAIL = RAIL, HAIR = HAIR,
  T1 = T1, T12 = T12, T123 = T123, ALL = ALL, PAGES = PAGES,
})

local f = io.open(OUT .. "/rest.txt", "w") f:write(table.concat(NAMES, "\n"), "\n") f:close()
f = io.open(OUT .. "/anims.txt", "w") f:write(table.concat(ANIMS, "\n"), "\n") f:close()
real_print("done: " .. #NAMES .. " shots, " .. #ANIMS .. " animations")
