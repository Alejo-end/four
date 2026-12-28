-- mock2.lua: the second half of mock.lua (TRACKS to SCENE, the pops, the
-- opening). mock.lua loads it and hands it the kit.
return function(_ENV, K)
local R, vl, hl, frame, chip, tag, hash, clamp = K.R, K.vl, K.hl, K.frame, K.chip, K.tag, K.hash, K.clamp
local ease, lerp, env_at, header, footer, say = K.ease, K.lerp, K.env_at, K.header, K.footer, K.say
local page_pop, title, map, needle, flag, stereo = K.page_pop, K.title, K.map, K.needle, K.flag, K.stereo
local shot, anim, picker, voice, vs = K.shot, K.anim, K.picker, K.voice, K.vs
local text_w, ptext, ptext_c, ptext_r = K.text_w, K.ptext, K.ptext_c, K.ptext_r
local HAND, VAL, LAB, RAIL, HAIR = K.HAND, K.VAL, K.LAB, K.RAIL, K.HAIR
local T1, T12, T123, ALL = K.T1, K.T12, K.T123, K.ALL
local floor, sin, cos, abs, max, min, pi, exp, log, sqrt =
  math.floor, math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.exp, math.log, math.sqrt

local function wave(x0, x1, ym, half, l, lo, span, seed)
  for x = x0, x1 do
    local sec = lo + span * (x - x0) / max(1, x1 - x0)
    local a = max(1, floor(env_at(sec, seed) * half + 0.5))
    R(x, ym - a, 1, a * 2, l)
  end
end

-- ============================================================ THE ROW LAW
-- one row for TRACKS, the mix pop, MASTER and MOTION. Rows at y 12, 22, 32, 42.
--   x 1..8     the cell: a number, white when the row has the focus
--   x 12..36   the word
--   x 40..70   the strip: what the row holds (a window, a pan, a send)
--   x 73..77   the mark: a modulator moves this row
--   x 80..86   the pan
--   x 90..125  the bar: travel, meter, knob, 0 dB
local SX, SW, PX, BX, BW, ZERO = 40, 31, 80, 90, 36, 30
local function bar(y, knob, meter, sounds, peak)
  R(BX, y + 1, BW, 3, HAIR)
  if knob then R(BX, y + 1, floor(knob * BW), 3, RAIL) end
  if meter and meter > 0 then R(BX, y + 1, floor(meter * BW), 3, VAL) end
  if peak then R(BX + floor(peak * BW), y + 1, 1, 3, HAND) end
  if knob then R(BX + min(floor(knob * BW), BW - 1), y - 1, 1, 7, sounds and HAND or LAB) end
  R(BX + ZERO, y - 1, 1, 1, LAB)
  R(BX + ZERO, y + 5, 1, 1, LAB)
end
local function pan_small(y, pan, sounds)
  hl(PX, PX + 6, y + 2, HAIR)
  R(PX + 3 + floor(pan * 3 + 0.5), y + 1, 1, 3, pan == 0 and LAB or (sounds and VAL or LAB))
end
-- t: mode, lo, hi, head, knob, meter, sounds, mute, empty, lfo, src, pan, send
-- strip: "win" (TRACKS), "pan" or "send" (the mix pop)
local function track_row(n, t, focus, strip, mark)
  local y = 12 + (n - 1) * 10
  if n == focus then
    R(0, y - 2, 128, 9, HAIR)
    R(1, y - 2, 7, 9, HAND)
    ptext(mark or tostring(n), 3, y, 1, 0)
  else
    ptext(mark or tostring(n), 3, y, 1, t.sounds and HAND or LAB)
  end
  ptext(t.mode, 12, y, 1, t.mode == "OFF" and RAIL or (t.sounds and VAL or LAB))
  if strip == "pan" then
    hl(SX, SX + SW - 1, y + 2, RAIL)
    R(SX + 15, y, 1, 5, LAB)
    local px = SX + 15 + floor((t.pan or 0) * 15 + 0.5)
    if (t.pan or 0) ~= 0 then R(min(px, SX + 15), y + 1, abs(px - SX - 15) + 1, 3, n == focus and VAL or LAB) end
    R(px, y - 1, 1, 7, n == focus and HAND or VAL)
  elseif strip == "send" then
    R(SX, y + 1, SW, 3, HAIR)
    if (t.send or 0) > 0 then
      R(SX, y + 1, floor(t.send * SW), 3, t.sounds and VAL or LAB)
      R(SX + min(floor(t.send * SW), SW - 1), y - 1, 1, 7, n == focus and HAND or VAL)
    end
  elseif t.empty then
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
    screen.rect(73, y + 2, 1, 1) screen.rect(74, y + 1, 1, 1) screen.rect(75, y + 2, 1, 1)
    screen.rect(76, y + 3, 1, 1) screen.rect(77, y + 2, 1, 1)
    screen.fill()
  end
  if strip ~= "pan" then pan_small(y, t.pan or 0, t.sounds) end
  if t.mute then
    ptext("MUTE", BX, y, 1, n == focus and VAL or LAB)
  else
    bar(y, t.knob, t.meter, t.sounds, t.peak)
  end
end
local SET = {
  { mode = "PLAY", lo = 0.05, hi = 0.45, head = 0.2, knob = 0.84, meter = 0.71, sounds = true, pan = -0.4, send = 0.5 },
  { mode = "GRAIN", lo = 0.2, hi = 0.7, head = 0.45, knob = 0.92, meter = 0.58, sounds = true, pan = 0.6, send = 0 },
  { mode = "PV", lo = 0.05, hi = 0.3, head = 0.12, knob = 0.71, meter = 0.44, sounds = true, lfo = true, pan = 0, send = 0.8 },
  { mode = "OFF", empty = true, knob = 0.84, meter = 0, pan = 0, send = 0 },
}
local function with(t, more)
  local o = {}
  for k, v in pairs(t) do o[k] = v end
  for k, v in pairs(more) do o[k] = v end
  return o
end
shot("tracks", "TRACKS: the console. Cell, voice, window, pan, level", function()
  header{ page = "TRACKS", focus = 3, sounds = T123, flags = "LF" }
  for n = 1, 4 do track_row(n, SET[n], 3, "win") end
  footer{ k2 = "MUTE", k3 = "VOICE", e2 = "TRACK", e2v = "3", e3 = "LEVEL" }
end)
shot("tracks_level", "TRACKS: a level turning, track 2 muted, track 1 the source of a copy", function()
  header{ page = "TRACKS", focus = 3, sounds = { true, false, true, false }, flags = "LF" }
  track_row(1, SET[1], 3, "win", "C")
  track_row(2, with(SET[2], { mute = true, sounds = false }), 3, "win")
  track_row(3, with(SET[3], { knob = 0.62, meter = 0.36 }), 3, "win")
  track_row(4, SET[4], 3, "win")
  footer{ k2 = "MUTE", k3 = "VOICE", e2 = "TRACK", e2v = "3", e3 = "LEVEL", turn = 3, big = "-6.0DB" }
end)
-- the sends, K1 held: the same cells and words, six columns of where to
local function sends_grid(focus, cur, wet0)
  local X0, CW = 44, 13
  local cols = { "1", "2", "3", "4", "D", "R" }
  local V = { { 0, 0.7, 0, 0, 0.8, 0.9 }, { 0, 0, 0, 0, 0, 0 }, { 0.4, 0, 0, 0.3, 0, 0.35 }, { 0, 0, 0, 0, 0, 0 } }
  for r = 1, 4 do
    local y = 12 + (r - 1) * 10
    if r == focus then
      R(0, y - 2, 128, 9, HAIR)
      R(1, y - 2, 7, 9, HAND)
      ptext(tostring(r), 3, y, 1, 0)
    else
      ptext(tostring(r), 3, y, 1, SET[r].sounds and HAND or LAB)
    end
    ptext(SET[r].mode, 12, y, 1, SET[r].mode == "OFF" and RAIL or (SET[r].sounds and VAL or LAB))
    for c = 1, 6 do
      local x = X0 + (c - 1) * CW + (c > 4 and 4 or 0)
      if r == c then
        R(x + 4, y + 2, 2, 1, RAIL)
      else
        R(x, y, 10, 5, HAIR)
        local v = V[r][c]
        if v > 0 then
          local w = max(1, floor(v * 10 + 0.5))
          if c == wet0 then frame(x, y, w, 5, LAB) R(x + 1, y + 1, w - 2, 3, 0)
          else R(x, y, w, 5, SET[r].sounds and VAL or LAB) end
        end
        if cur and cur[1] == r and cur[2] == c then frame(x - 2, y - 2, 14, 9, HAND) end
      end
    end
  end
  -- the column heads sit on the floor line, under the grid
  for c = 1, 6 do
    local x = X0 + (c - 1) * CW + (c > 4 and 4 or 0)
    ptext_c(cols[c], x + 5, 50, 1, (cur and cur[2] == c) and HAND or LAB)
  end
  ptext("TO", 12, 50, 1, RAIL)
  vl(X0 + 4 * CW, 10, 54, HAIR)
end
shot("tracks_sends", "TRACKS, K1 held: the sends. A send into a silent effect is hollow", function()
  header{ page = "TRACKS", focus = 3, sounds = T123, flags = "LF" }
  sends_grid(3, { 3, 1 }, 5)
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "TO", e2v = "T1", e3 = "AMT", e3v = "40%", turn = 3 }
end)

-- THE MIX POP: K1 held, E1 turned. The TRACKS rows over any page.
local function mix_pop(focus, strip, tt)
  R(0, 8, 128, 46, 0)
  for n = 1, 4 do track_row(n, tt and tt[n] or SET[n], focus, strip) end
  hl(0, 127, 53, LAB)
end
shot("mixpop", "The mix pop over VOICE: K1+E1 picks the track, E2 pans it, E3 is its level", function()
  header{ page = "VOICE", focus = 2, sounds = T123, flags = "LF" }
  mix_pop(2, "pan")
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "PAN", e3 = "LEVEL", turn = 2, big = "R60" }
end)
shot("mixpop_send", "The mix pop over DELAY: there E2 is the track's send into the delay", function()
  header{ page = "DELAY", focus = 3, sounds = T123, flags = "LF" }
  mix_pop(3, "send")
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "SEND", e3 = "LEVEL", turn = 2, big = "80%" }
end)

-- ============================================================ 4 TAPE
-- s: lo, hi (the loop, seconds of the 60), head (0..1 of the loop), rate,
-- rev, rec, heard, t, empty
local function reel(cx, pack, ang, l)
  screen.level(RAIL) screen.circle(cx, 33, pack) screen.fill()
  screen.level(l) screen.circle(cx, 33, 9) screen.stroke()
  for k = 0, 2 do
    local a = ang + k * 2.094
    screen.level(l)
    screen.move(cx + cos(a) * 2.5, 33 + sin(a) * 2.5)
    screen.line(cx + cos(a) * (pack - 0.5), 33 + sin(a) * (pack - 0.5))
    screen.stroke()
  end
  R(cx - 1, 32, 3, 3, l)
end
local function tape(s)
  local heard = s.heard ~= false
  local ang = (s.t or 0) * 0.35 * (s.rate or 1) * (s.rev and -1 or 1)
  -- the tape winds from the left reel onto the right one as the loop goes round
  local ph = s.head or 0
  reel(11, 4 + (1 - ph) * 4, ang, heard and VAL or LAB)
  reel(116, 4 + ph * 4, ang, heard and VAL or LAB)
  local x0, x1 = 25, 102
  hl(21, 106, 23, RAIL) hl(21, 106, 43, RAIL)
  if s.empty then
    hl(x0, x1, 33, HAIR)
    R(28, 29, 72, 9, 0)
    ptext_c("EMPTY - K2 REC", 64, 31, 1, VAL)
  else
    local hx = x0 + floor(ph * (x1 - x0))
    for x = x0, x1 do
      local sec = s.lo + (x - x0) / (x1 - x0) * (s.hi - s.lo)
      local a = max(1, floor(env_at(sec, 8) * 8 + 0.5))
      if s.silent then a = 0 end
      local l = heard and VAL or LAB
      if s.rec then
        local d = hx - x
        if d >= 0 and d < 10 then l = HAND - floor(d / 2) end
        if d < 0 and s.first then a = 0 end
      end
      if a > 0 then R(x, 33 - a, 1, a * 2, l) else R(x, 33, 1, 1, HAIR) end
    end
    if s.rec then
      R(hx - 2, 21, 5, 5, HAND) vl(hx, 24, 42, HAND)
    else
      vl(hx, 24, 42, heard and HAND or VAL)
    end
  end
  if s.empty then hl(2, 125, 49, HAIR) else map{ mat = s.mat or 1, lo = s.lo / 60, hi = s.hi / 60, head = (s.lo + ph * (s.hi - s.lo)) / 60, dim = not heard } end
end
shot("tape", "TAPE: the loop between the reels. The tape winds as the loop goes round", function()
  header{ page = "TAPE", focus = 1, sounds = ALL }
  title{ chip = "PLAY", tags = { { "WET", LAB } }, state = "4.8S" }
  tape{ lo = 12, hi = 16.8, head = 0.62, t = 7, mat = 0.5 }
  footer{ k2 = "REC", k3 = "REV", e2 = "RATE", e3 = "LOOP" }
end)
shot("tape_rec", "TAPE records what four plays: the source is a tag, always", function()
  header{ page = "TAPE", focus = 1, sounds = ALL, flags = "T" }
  title{ chip = "REC", tags = { { "WET", VAL } }, state = "2.9S" }
  tape{ lo = 0, hi = 8, head = 0.36, t = 11, rec = true, first = true, mat = 0.05 }
  footer{ k2 = "REC", k2on = true, k3 = "REV", e2 = "RATE", e3 = "LOOP" }
end)
shot("tape_nosound", "TAPE: a pass that hears nothing says so, and says where the knob is", function()
  header{ page = "TAPE", focus = 1, sounds = { false, false, false, false }, flags = "T" }
  title{ chip = "REC", tags = { { "WET", VAL } }, state = "6.0S" }
  say("NO SOUND - K1+E3 SOURCE")
  tape{ lo = 0, hi = 8, head = 0.75, t = 11, rec = true, first = true, mat = 0.1, silent = true }
  footer{ k2 = "REC", k2on = true, k3 = "REV", e2 = "RATE", e3 = "LOOP" }
end)
shot("tape_silent", "TAPE plays but MASTER has thrown it away: flat and dim, with the reason", function()
  header{ page = "TAPE", focus = 1, sounds = ALL }
  title{ dimchip = "PLAY", tags = { { "DRY", VAL } }, words = { "REV" }, state = "SEE MASTER", state_l = VAL }
  tape{ lo = 12, hi = 16.8, head = 0.3, t = 3, mat = 0.5, heard = false, rev = true }
  footer{ k2 = "REC", k3 = "REV", k3on = true, e2 = "RATE", e3 = "LOOP" }
end)
shot("tape_empty", "TAPE, empty", function()
  header{ page = "TAPE", focus = 1, sounds = ALL }
  title{ dimchip = "STOP", tags = { { "WET", LAB } } }
  tape{ empty = true, lo = 0, hi = 60, mat = 0 }
  footer{ k2 = "REC", k3 = "REV", e2 = "RATE", e3 = "LOOP" }
end)
anim("tape", 30, { 0, 7, 14, 21, 28 }, "TAPE: the reels turn at the rate, the tape winds from left to right once a loop", function(t)
  header{ page = "TAPE", focus = 1, sounds = ALL }
  title{ chip = "PLAY", tags = { { "WET", LAB } }, state = "4.8S" }
  tape{ lo = 12, hi = 16.8, head = (0.1 + t / 30) % 1, t = t * 2, mat = 0.5 }
  footer{ k2 = "REC", k3 = "REV", e2 = "RATE", e3 = "LOOP" }
end)

-- ============================================================ THE EFFECT PAGES
-- 5 FILTER. s: ft (1 LP 2 HP 3 BP), cut (Hz), res, drv, crush, sounds, t,
-- ghost = { cut, res } (the carved tone under an OPEN throw)
local FY = {}
local function filt_curve(ft, cut, res)
  local rq = max(1 - res * 0.92, 0.05)
  for x = 0, 127 do
    local f = 20 * 1000 ^ (x / 127)
    local w = f / cut
    local w2 = w * w
    local d = (1 - w2) ^ 2 + w2 * rq * rq
    local h2
    if ft == 1 then h2 = 1 / d
    elseif ft == 2 then h2 = (w2 * w2) / d
    else local u = w + w local u4 = u ^ 4 h2 = (1 / d) * u4 / (1 + u4) end
    FY[x] = clamp(29 - 4.342944819 * log(h2) * 0.5, 23, 44)
  end
end
local function fx_x(hz) return floor(log(hz / 20) / log(1000) * 127 + 0.5) end
local function filter_stage(s)
  if s.ghost then
    filt_curve(s.ft, s.ghost[1], s.ghost[2])
    for x = 1, 127 do
      local a, b = floor(FY[x - 1]), floor(FY[x])
      R(x, min(a, b), 1, abs(a - b) + 1, LAB)
    end
  end
  filt_curve(s.ft, s.cut, s.res)
  for x = 0, 127 do
    local y = floor(FY[x])
    if y < 44 then R(x, y, 1, 44 - y + 1, s.ghost and HAIR or RAIL) end
  end
  -- the sound under the curve: it moves only while the track sounds
  for x = 1, 127, 4 do
    local under = 44 - FY[x]
    if under > 2 then
      local th = (s.sounds and hash(x, 3, floor((s.t or 0) / 2)) or 0.25) * under * 0.8
      R(x, 44 - floor(th), 1, floor(th) + 1, s.sounds and LAB or RAIL + 1)
    end
  end
  if (s.crush or 0) > 0.005 then
    local sx, sy = 1 + floor(s.crush * 7), 1 + floor(s.crush * 3)
    for x = 0, 127, sx do
      R(x, floor(FY[x] / sy + 0.5) * sy, min(sx, 128 - x), 1, VAL)
    end
  else
    for x = 1, 127 do
      local a, b = floor(FY[x - 1]), floor(FY[x])
      R(x, min(a, b), 1, abs(a - b) + 1, VAL)
    end
  end
  if (s.drv or 0) > 0.005 then
    for x = 0, 127, 2 do
      if hash(x, 9, floor((s.t or 0) / 2)) < s.drv * 0.35 then
        R(x, FY[x] - 2 - hash(x, 11) * 2, 1, 1, VAL)
      end
    end
  end
  local nx = clamp(fx_x(s.cut), 1, 126)
  R(nx - 1, floor(FY[nx]) - 1, 3, 3, HAND)
  -- the floor: the frequency rail
  hl(0, 127, 46, HAIR)
  for _, f in ipairs({ { 100, "100" }, { 1000, "1K" }, { 10000, "10K" } }) do
    vl(fx_x(f[1]), 45, 47, LAB)
    ptext_c(f[2], fx_x(f[1]), 49, 1, LAB)
  end
end
local FNAME = { "LP", "HP", "BP" }
local function filter_page(s, o)
  o = o or {}
  header{ page = "FILTER", focus = o.focus or 1, sounds = o.sounds or T1 }
  title{ chip = FNAME[s.ft], words = o.words,
    chain = { here = { F = true }, on = o.on or { ["1"] = true, D = true } } }
  filter_stage(s)
  local f = { k2 = "OPEN", k3 = "TYPE", e2 = "CUTOFF", e3 = "RESO" }
  for a, b in pairs(o.foot or {}) do f[a] = b end
  footer(f)
end
shot("filter", "FILTER: the curve, the node E2 moves, the chain at the top right", function()
  filter_page{ ft = 1, cut = 1400, res = 0.45, sounds = true, t = 4 }
end)
shot("filter_color", "FILTER, K1 held: drive is grit on the curve, crush is stairs", function()
  filter_page({ ft = 3, cut = 900, res = 0.6, drv = 0.6, crush = 0.5, sounds = true, t = 8 },
    { words = { { "DRIVE", VAL }, { "CRUSH", VAL } },
      foot = { alt = true, k2 = "STOP", k3 = "DRY", e2 = "DRIVE", e3 = "CRUSH", turn = 3, big = "50%" } })
end)
shot("filter_open", "FILTER, OPEN thrown: the carved tone stays as a ghost to come back to", function()
  filter_page({ ft = 1, cut = 20000, res = 0, sounds = true, t = 4, ghost = { 1400, 0.45 } },
    { words = { { "OPEN", HAND } }, foot = { k2on = true } })
end)
shot("filter_pick", "FILTER, K3 held: the same picker", function()
  header{ page = "FILTER", focus = 1, sounds = T1 }
  picker{ list = { "LP", "HP", "BP" }, sel = 2, desc = { "HIGH PASS", "CUTS THE LOW" }, e2 = "CUTOFF", e3 = "RESO" }
  footer{ k2 = "OPEN", k3 = "TYPE", k3on = true, e3 = "TYPE", turn = 3 }
end)
anim("filter_open", 10, { 0, 1, 2, 3, 6, 9 }, "FILTER: the OPEN throw. The node flies out in 3 frames, the ghost stays, a second tap flies back", function(t)
  local k = t <= 5 and ease(3, t) or 1 - ease(3, t - 6)
  local cut = 1400 * (20000 / 1400) ^ k
  filter_page({ ft = 1, cut = cut, res = 0.45 * (1 - k), sounds = true, t = t * 2, ghost = (t >= 1 and t <= 8) and { 1400, 0.45 } or nil },
    { words = (t >= 1 and t <= 6) and { { "OPEN", HAND } } or nil, foot = { k2on = t >= 1 and t <= 6 } })
end)

-- 6 EFFECT: one wire through two slots. Each slot bends it its own way.
local EY = {}
local function trace(x0, x1, l)
  for x = x0, x1 do
    local a = floor(EY[x] + 0.5)
    local b = floor((EY[x - 1] or EY[x]) + 0.5)
    if x == x0 then b = a end
    R(x, min(a, b), 1, abs(a - b) + 1, l)
  end
end
local function fx_fill(x0, x1, fn) for x = x0 - 1, x1 do EY[x] = 33 + fn(x - x0) end end
local WK = 0.27
local function fx_draw(kind, x0, x1, a, r, t, live)
  local hi, lo = live and VAL or LAB, live and LAB or RAIL
  local tt = t / 15
  if kind == "OFF" then
    hl(x0, x1, 33, RAIL)
  elseif kind == "CHORUS" then
    local d = (2 + a * 6) * sin(tt * 6.2832 * 0.1 * 60 ^ r * 0.25)
    fx_fill(x0, x1, function(x) return 8 * sin(x * WK) end) trace(x0, x1, lo)
    fx_fill(x0, x1, function(x) return 8 * sin((x - d) * WK) end) trace(x0, x1, hi)
    fx_fill(x0, x1, function(x) return 8 * sin((x + d) * WK) end) trace(x0, x1, hi)
  elseif kind == "FLANGE" then
    local d = 2.5 + 2 * sin(tt * 6.2832 * 0.05 * 100 ^ r * 0.25)
    local hgt = 8
    for k = 1 + floor(a * 3 + 0.5), 1, -1 do
      local hk = hgt * (0.45 + a * 0.3) ^ k
      fx_fill(x0, x1, function(x) return hk * sin((x - d * k) * WK) end) trace(x0, x1, lo)
    end
    fx_fill(x0, x1, function(x) return hgt * sin(x * WK) end) trace(x0, x1, hi)
  elseif kind == "WOBBLE" then
    local w = tt * (1 + r * 4)
    fx_fill(x0, x1, function(x) return 8 * sin((x + a * 14 * sin(w + x * 0.08)) * WK) end) trace(x0, x1, hi)
  elseif kind == "RESON" then
    local n = 1 + floor(r * 5 + 0.5)
    local ring = (0.35 + a * 0.65) * (0.6 + 0.4 * cos(tt * 9))
    fx_fill(x0, x1, function(x) return 10 * ring * sin(x * pi * n / (x1 - x0)) end) trace(x0, x1, hi)
    vl(x0, 30, 36, lo) vl(x1, 30, 36, lo)
  elseif kind == "RING" then
    local k = 0.3 + r * 1.6
    fx_fill(x0, x1, function(x) return 9 * sin(x * WK) * ((1 - a) + a * sin(x * k + tt * 3)) end) trace(x0, x1, hi)
  elseif kind == "ECHO" then
    local gap = 8 + r * 22
    local g = 1
    hl(x0, x1, 33, lo)
    -- the burst and its repeats: the one that sounds now is the bright one
    local now = floor(t / max(2, gap * 0.3)) % 5
    for n = 0, 4 do
      local bx = x0 + 2 + floor(n * gap)
      if bx > x1 - 5 or g < 0.08 then break end
      for x = bx, bx + 5 do
        local hh = floor(9 * g * sin((x - bx) * 0.52) + 0.5)
        if hh > 0 then R(x, 33 - hh, 1, 2 * hh + 1, (live and n == now) and HAND or (n == 0 and hi or lo)) end
      end
      g = g * (0.2 + a * 0.65)
    end
  end
end
-- s: s1, s2 = { kind, amt, rate }, hand (1 or 2), live, t
local function effect_page(s, o)
  o = o or {}
  header{ page = "EFFECT", focus = o.focus or 1, sounds = o.sounds or T1 }
  local x = 2
  for i, sl in ipairs({ s.s1, s.s2 }) do
    local off = sl[1] == "OFF"
    if i == s.hand and not off then x = x + chip(sl[1], x, 11)
    elseif i == s.hand then x = x + tag(sl[1], x, 11, VAL)
    else x = x + tag(sl[1], x, 11, off and RAIL + 1 or LAB) end
    if i == 1 then ptext(">", x + 2, 13, 1, LAB) x = x + 8 end
  end
  K.title{ chain = { here = { [tostring(s.hand)] = true },
    on = { F = true, ["1"] = s.s1[1] ~= "OFF", ["2"] = s.s2[1] ~= "OFF", R = true } } }
  local reg = { { 2, 59 }, { 68, 125 } }
  hl(60, 67, 33, s.live and LAB or RAIL)
  for i, sl in ipairs({ s.s1, s.s2 }) do
    local x0, x1 = reg[i][1], reg[i][2]
    fx_draw(sl[1], x0, x1, sl[2], sl[3], s.t or 0, s.live)
    -- the floor: the slot's two knobs, in the footer's order
    local on = sl[1] ~= "OFF"
    local hand = i == s.hand
    for j = 1, 2 do
      local bx = x0 + (j - 1) * 30
      R(bx, 48, 27, 3, HAIR)
      if on then
        R(bx, 48, floor(sl[j + 1] * 27), 3, hand and VAL or LAB)
        if hand then R(bx + min(26, floor(sl[j + 1] * 27)), 46, 1, 7, HAND) end
      end
    end
  end
  local f = { k2 = "ON", k2on = s.s1[1] ~= "OFF", k3 = "TYPE", e2 = "AMOUNT", e3 = "RATE" }
  for a, b in pairs(o.foot or {}) do f[a] = b end
  footer(f)
end
shot("effect", "EFFECT: one wire through two slots. Slot 1 is in the hand", function()
  effect_page{ s1 = { "CHORUS", 0.6, 0.4 }, s2 = { "ECHO", 0.5, 0.45 }, hand = 1, live = true, t = 9 }
end)
shot("effect_slot2", "EFFECT, K1 held: the hand moves to slot 2", function()
  effect_page({ s1 = { "CHORUS", 0.6, 0.4 }, s2 = { "ECHO", 0.5, 0.45 }, hand = 2, live = true, t = 9 },
    { foot = { alt = true, k2 = "STOP", k2on = false, k3 = "DRY", e2 = "AMT 2", e3 = "RATE 2", turn = 3, big = "350MS" } })
end)
shot("effect_one", "EFFECT with slot 2 off: the wire runs through it flat", function()
  effect_page{ s1 = { "WOBBLE", 0.7, 0.3 }, s2 = { "OFF", 0, 0 }, hand = 1, live = true, t = 5 }
end)
shot("effect_reson", "EFFECT: RESON into RING", function()
  effect_page{ s1 = { "RESON", 0.8, 0.5 }, s2 = { "RING", 0.7, 0.4 }, hand = 1, live = true, t = 2 }
end)
shot("effect_flange", "EFFECT: FLANGE alone, on a track that is silent: dim", function()
  effect_page({ s1 = { "FLANGE", 0.8, 0.5 }, s2 = { "OFF", 0, 0 }, hand = 1, live = false, t = 2 }, { focus = 2 })
end)
shot("effect_off", "EFFECT, both slots off: the wire alone", function()
  effect_page{ s1 = { "OFF", 0, 0 }, s2 = { "OFF", 0, 0 }, hand = 1, live = true, t = 2 }
end)
shot("effect_pick", "EFFECT, K3 held: E2 picks the slot, E3 its type. Slot 2 has a key at last", function()
  header{ page = "EFFECT", focus = 1, sounds = T1 }
  picker{ list = { "OFF", "CHORUS", "FLANGE", "WOBBLE", "RESON", "RING", "ECHO" }, sel = 7,
    desc = { "A DELAY OF", "ITS OWN" }, e2 = "AMOUNT", e3 = "TIME", side = { "SLOT", { "1", "2" }, 2 } }
  footer{ k2 = "ON", k3 = "TYPE", k3on = true, e2 = "SLOT", e3 = "TYPE", turn = 3 }
end)
anim("effect", 30, { 0, 6, 12, 18, 24 }, "EFFECT: each slot bends the wire the way it bends the sound. The echo that sounds is the bright one", function(t)
  effect_page{ s1 = { "CHORUS", 0.6, 0.6 }, s2 = { "ECHO", 0.6, 0.45 }, hand = 1, live = true, t = t * 2 }
end)

-- THE SENDS ROW: the floor of DELAY and REVERB. Who feeds this effect.
-- v = the four sends, snd = who sounds, focus
local function sends_row(v, snd, focus, live)
  for n = 1, 4 do
    local x = 2 + (n - 1) * 32
    local on = live and v[n] > 0 and snd[n]
    ptext(tostring(n), x, 48, 1, on and HAND or (v[n] > 0 and LAB or RAIL + 1))
    if n == focus then hl(x - 1, x + 3, 54, on and HAND or LAB) end
    R(x + 7, 49, 20, 3, HAIR)
    if v[n] > 0 then R(x + 7, 49, max(1, floor(v[n] * 20)), 3, on and VAL or LAB) end
  end
end
local function fed(v, snd) for n = 1, 4 do if v[n] > 0 and snd[n] then return true end end return false end
local function any(v) for n = 1, 4 do if v[n] > 0 then return true end end return false end

-- 7 DELAY. s: wet, time (seconds), fb (the real coefficient), sync (a word or
-- nil), sends, snd, focus, t, inf, kill
local function delay_page(s, o)
  o = o or {}
  local live = s.wet > 0.005
  header{ page = "DELAY", focus = s.focus or 1, sounds = s.snd }
  local name = s.sync or string.format("%dMS", floor(s.time * 1000 + 0.5))
  local words = {}
  if s.inf then words[#words + 1] = { "INF", HAND } end
  if s.kill then words[#words + 1] = { "KILL", HAND } end
  if s.rev then words[#words + 1] = ">REV" end
  title{ chip = live and name or nil, dimchip = (not live) and name or nil, words = words,
    chain = { here = { D = true }, on = o.on or { F = true, ["1"] = true } } }
  local feeding = live and fed(s.sends, s.snd)
  hl(2, 125, 44, live and LAB or RAIL)
  if not live then
    R(6, 39, 2, 5, LAB)
  else
    local pps = 49
    for i = 1, 2 do vl(6 + i * pps, 45, 46, LAB) end
    local sp = max(s.time * pps, 5)
    -- the pulse: one echo is bright at a time, at the delay's own pace
    local per = max(1, s.time * 15)
    local now = feeding and floor((s.t or 0) / per) % 8 or -1
    R(6, 23, 2, 21, (now == 0 or not feeding) and (feeding and HAND or VAL) or VAL)
    local hgt = 20 * (0.4 + s.wet * 0.6)
    local x, k = 6 + sp, 1
    while x <= 124 and hgt >= 1.5 do
      local l = max(RAIL + 1, floor(3 + (hgt / 20) * 6))
      if k == now then l = HAND end
      if not feeding then l = min(l, LAB) end
      R(floor(x), 44 - floor(hgt), 2, floor(hgt), l)
      hgt = hgt * s.fb
      x = x + sp
      k = k + 1
    end
    if not any(s.sends) then
      R(22, 26, 84, 9, 0)
      ptext_c("NO SEND - K1+E1", 64, 28, 1, VAL)
    end
  end
  sends_row(s.sends, s.snd, s.focus or 1, live)
  local f = { k2 = "INF", k2on = s.inf, k3 = "KILL", k3on = s.kill, e2 = "WET", e3 = "FEEDBACK" }
  for a, b in pairs(o.foot or {}) do f[a] = b end
  footer(f)
end
local DSEND = { 0.5, 0, 0.8, 0 }
shot("delay", "DELAY: the echoes, and on the floor who sends into them", function()
  delay_page{ wet = 0.7, time = 0.3, fb = 0.72, sends = DSEND, snd = T123, focus = 3, t = 9 }
end)
shot("delay_sync", "DELAY on the clock, K1 held: the chip is its time", function()
  delay_page({ wet = 0.7, time = 0.375, fb = 0.6, sync = "1/8.", sends = DSEND, snd = T123, focus = 3, t = 2, rev = true },
    { foot = { alt = true, k2 = "STOP", k3 = "DRY", e2 = "TIME", e3 = "SYNC", turn = 3, big = "1/8." } })
end)
shot("delay_inf", "DELAY, INF held: the echoes do not fall", function()
  delay_page{ wet = 0.7, time = 0.3, fb = 0.98, sends = DSEND, snd = T123, focus = 3, t = 14, inf = true }
end)
shot("delay_nosend", "DELAY is up and nothing feeds it: the page says how to feed it", function()
  delay_page{ wet = 0.7, time = 0.3, fb = 0.72, sends = { 0, 0, 0, 0 }, snd = T123, focus = 2, t = 9 }
end)
shot("delay_off", "DELAY at wet 0: flat and dim, nothing white", function()
  delay_page{ wet = 0, time = 0.3, fb = 0.72, sends = DSEND, snd = T123, focus = 3, t = 9 }
end)
anim("delay", 30, { 0, 4, 9, 13, 18, 22 }, "DELAY: while a track that sends is sounding, the light walks the echoes at the delay's own time", function(t)
  delay_page{ wet = 0.7, time = 0.3, fb = 0.72, sends = DSEND, snd = T123, focus = 3, t = t }
end)

-- 8 REVERB: four rooms, one inside the other. s: wet, size (0..1), decay
-- (seconds), damp, shim, sends, snd, focus, t, wash
local function reverb_page(s, o)
  o = o or {}
  local live = s.wet > 0.005
  header{ page = "REVERB", focus = s.focus or 1, sounds = s.snd }
  local name = string.format("%.1fS", s.decay)
  local words = {}
  if s.wash then words[#words + 1] = { "WASH", HAND } end
  if (s.shim or 0) > 0 then words[#words + 1] = "SHIM" end
  title{ chip = live and name or nil, dimchip = (not live) and name or nil, words = words,
    chain = { here = { R = true }, on = o.on or { F = true, ["1"] = true, D = true } } }
  local feeding = live and fed(s.sends, s.snd)
  local tau = max(s.decay, 0.1) * 15 / 6.9
  local period = 16
  local p = (s.t or 0) % period
  local GAP = { 4, 3, 2, 1 }
  for k = 1, 4 do
    local hx = floor(k * (9 + 5 * s.size) + 0.5)
    local hy = floor(k * (2 + 0.75 * s.size) + 0.5)
    local lv = live and RAIL + 1 or HAIR
    if feeding then
      local age = (p - 2 * k) % period
      lv = floor(3 + 12 * (0.25 + 0.75 * s.wet) * exp(-age / tau) + 0.5)
    end
    lv = clamp(lv, 1, 15 - (k - 1) * 2)
    local g = GAP[k]
    for d = -hx, hx, g do
      R(64 + d, 33 - hy, 1, 1, lv) R(64 + d, 33 + hy, 1, 1, lv)
      if s.damp > 0.5 and k > 2 then R(64 + d, 33 - hy + 1, 1, 1, RAIL + 1) R(64 + d, 33 + hy - 1, 1, 1, RAIL + 1) end
    end
    for d = -hy, hy, max(1, g - 1) do
      R(64 - hx, 33 + d, 1, 1, lv) R(64 + hx, 33 + d, 1, 1, lv)
    end
  end
  R(63, 32, 2, 2, feeding and HAND or (live and LAB or RAIL))
  if live and (s.shim or 0) > 0.01 then
    local hx = floor(4 * (9 + 5 * s.size) + 0.5)
    for i = 1, 3 + floor(s.shim * 6) do
      local mx = 64 - hx + 3 + floor(hash(i, 3) * 2 * (hx - 3))
      local ph = ((s.t or 0) * 0.7 + hash(i, 5) * 100) % 20
      R(mx, 43 - floor(ph), 1, 2, ph < 14 and HAND or LAB)
    end
  end
  if live and not any(s.sends) then
    R(22, 29, 84, 9, 0)
    ptext_c("NO SEND - K1+E1", 64, 31, 1, VAL)
  end
  sends_row(s.sends, s.snd, s.focus or 1, live)
  local f = { k2 = "WASH", k2on = s.wash, k3 = "BLOOM", k3on = s.bloom, e2 = "WET", e3 = "DECAY" }
  for a, b in pairs(o.foot or {}) do f[a] = b end
  footer(f)
end
local RSEND = { 0.9, 0.3, 0.35, 0 }
shot("reverb", "REVERB: four rooms. A pulse leaves the middle while a track feeds it", function()
  reverb_page{ wet = 0.6, size = 0.6, decay = 2.4, damp = 0.3, sends = RSEND, snd = T123, focus = 1, t = 5 }
end)
shot("reverb_shimmer", "REVERB, BLOOM: the shimmer climbs through the room", function()
  reverb_page{ wet = 0.8, size = 1, decay = 6, damp = 0.7, shim = 0.7, bloom = true, sends = RSEND, snd = T123, focus = 1, t = 9 }
end)
shot("reverb_small", "REVERB, K1 held: SIZE is the size of the rooms", function()
  reverb_page({ wet = 0.6, size = 0.1, decay = 0.9, damp = 0.3, sends = RSEND, snd = T123, focus = 1, t = 3 },
    { foot = { alt = true, k2 = "STOP", k3 = "DRY", e2 = "SIZE", e3 = "DAMP", turn = 2, big = "0.9" } })
end)
shot("reverb_off", "REVERB at wet 0: flat and dim", function()
  reverb_page{ wet = 0, size = 0.6, decay = 2.4, damp = 0.3, sends = RSEND, snd = T123, focus = 1, t = 5 }
end)
anim("reverb", 32, { 0, 2, 4, 6, 9, 13 }, "REVERB: the pulse reaches each room later and each room glows as long as the decay", function(t)
  reverb_page{ wet = 0.7, size = 0.7, decay = 2.4, damp = 0.3, sends = RSEND, snd = T123, focus = 1, t = t }
end)

-- ============================================================ 9 MASTER
local function master(o)
  local y = 12
  ptext("IN", 3, y, 1, o.inl > 0 and VAL or LAB)
  ptext("MON", SX, y, 1, o.mon > 0 and VAL or RAIL)
  ptext("DRY", SX + 19, y, 1, o.dry > 0 and VAL or RAIL)
  stereo(BX, y, BW, o.inl, o.inr, o.inl > 0 and o.inl + 0.08, o.inr > 0 and o.inr + 0.05)
  local ge, gt = min(1, 2 * (1 - o.mix)), min(1, 2 * o.mix)
  y = 22
  ptext("ENG", 3, y, 1, ge > 0 and VAL or RAIL)
  if ge > 0 then
    wave(SX, SX + 43, y + 2, 3, ge > 0.5 and VAL or LAB, 2, 5, 1)
    R(SX + 9 + (o.t or 0), y - 1, 1, 7, HAND)
  else R(SX, y + 2, 44, 1, HAIR) end
  R(BX, y + 1, BW, 3, HAIR) R(BX, y + 1, floor(ge * BW), 3, ge > 0 and VAL or HAIR)
  y = 32
  ptext("TAPE", 3, y, 1, gt > 0 and VAL or RAIL)
  if gt > 0 then
    wave(SX, SX + 43, y + 2, 3, gt > 0.5 and VAL or LAB, 12, 4.8, 8)
    R(SX + 24 + (o.t or 0), y - 1, 1, 7, HAND)
  else R(SX, y + 2, 44, 1, HAIR) end
  R(BX, y + 1, BW, 3, HAIR) R(BX, y + 1, floor(gt * BW), 3, gt > 0 and VAL or HAIR)
  -- the crossfade, between the two bars it feeds
  R(BX, 29, BW, 1, RAIL)
  R(BX + floor(o.mix * (BW - 3)), 27, 3, 5, HAND)
  y = 42
  ptext("OUT", 3, y, 1, VAL)
  stereo(SX, y, 44, o.outl, o.outr, o.outl + 0.1, o.outr + 0.07)
  bar(y, o.out, max(o.outl, o.outr), true)
end
shot("master", "MASTER (was MIX): input, engine, tape, output, on the TRACKS rows", function()
  header{ page = "MASTER", focus = 1, sounds = ALL }
  master{ inl = 0.42, inr = 0.38, mon = 0, dry = 0.7, mix = 0.5, outl = 0.63, outr = 0.58, out = 0.78 }
  footer{ k2 = "ENG", k3 = "TAPE", e2 = "MIX", e3 = "OUT" }
end)
shot("master_tape", "MASTER thrown to the tape: the engine lies flat", function()
  header{ page = "MASTER", focus = 1, sounds = { false, false, false, false } }
  master{ inl = 0, inr = 0, mon = 0, dry = 0.7, mix = 1, outl = 0.5, outr = 0.47, out = 0.78 }
  footer{ k2 = "ENG", k3 = "TAPE", k3on = true, e2 = "MIX", e3 = "OUT" }
end)
shot("master_input", "MASTER, K1 held: the input's two ways out", function()
  header{ page = "MASTER", focus = 1, sounds = ALL }
  ptext("IN", 3, 12, 1, VAL)
  stereo(BX, 12, BW, 0.42, 0.38, 0.5, 0.43)
  local rows = { { "MON", 0.45, "NORNS" }, { "DRY", 0.7, "FOUR" } }
  for i, r in ipairs(rows) do
    local y = 22 + (i - 1) * 10
    if i == 2 then R(0, y - 2, 128, 9, HAIR) end
    ptext(r[1], 3, y, 1, VAL)
    ptext(r[3], 24, y, 1, LAB)
    R(54, y + 1, 72, 3, HAIR)
    R(54, y + 1, floor(r[2] * 72), 3, VAL)
    R(54 + floor(r[2] * 72), y - 1, 1, 7, HAND)
  end
  ptext("BOTH UP: HEARD TWICE", 3, 42, 1, VAL)
  ptext("NO FILTER OR FX ON EITHER", 3, 49, 1, LAB)
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "MON", e3 = "DRY/WET", turn = 3 }
end)
anim("master", 12, { 0, 3, 6, 9, 11 }, "MASTER: E2 moves one handle and two bars. In the middle both decks are full", function(t)
  header{ page = "MASTER", focus = 1, sounds = ALL }
  master{ inl = 0.42, inr = 0.38, mon = 0, dry = 0.7, mix = t / 11, outl = 0.63, outr = 0.58, out = 0.78, t = t }
  footer{ k2 = "ENG", k3 = "TAPE", e2 = "MIX", e3 = "OUT", turn = 2 }
end)

-- ============================================================ 10 PADS
local function pads(o)
  local x = 2 + chip("PAD " .. (o.sel + 1), 2, 11) + 4
  ptext(o.lock, x, 13, 1, VAL)
  local n = o.voices or 8
  for i = 1, n do R(127 - (n - i + 1) * 2, 13, 1, 5, i <= (o.used or 0) and HAND or RAIL) end
  local rx = 127 - n * 2 - 4
  local kw = text_w("KEYS", 1)
  if o.routed then R(rx - kw - 3, 11, kw + 5, 9, VAL) ptext("KEYS", rx - kw, 13, 1, 0)
  else ptext("KEYS", rx - kw, 13, 1, RAIL) end
  if o.word then ptext_r(o.word, rx - kw - 8, 13, 1, LAB) end
  local bx0, bw = 4, 120
  for i = 0, 7 do
    local e0 = o.cuts and o.cuts[i + 1] or i / 8
    local e1 = o.cuts and o.cuts[i + 2] or (i + 1) / 8
    local tx0 = bx0 + floor(e0 * bw + 0.5)
    local tx1 = bx0 + floor(e1 * bw + 0.5) - 2
    local cur, lit = i == o.sel, o.lit and o.lit[i]
    if lit then
      -- a pad that sounds: white on the hit, then VAL while it rings
      R(tx0, 23, tx1 - tx0 + 1, 18, (cur or lit == 2) and HAND or VAL)
      wave(tx0 + 1, tx1 - 1, 32, 7, 0, 2.1 + e0 * 6.2, (e1 - e0) * 6.2, 1)
    else
      R(tx0, 23, tx1 - tx0 + 1, 18, HAIR)
      wave(tx0 + 1, tx1 - 1, 32, 7, cur and HAND or LAB, 2.1 + e0 * 6.2, (e1 - e0) * 6.2, 1)
    end
    if cur then frame(tx0 - 1, 22, tx1 - tx0 + 3, 20, HAND) end
    local cx = floor((tx0 + tx1) / 2)
    if o.pitch and o.pitch[i] then R(tx1 - 2, 24, 2, 2, lit and 0 or HAND) end
    ptext(tostring(i + 1), cx - 1, 45, 1, cur and HAND or LAB)
    if o.slc and o.slc[i] then R(tx0, 43, tx1 - tx0 + 1, 1, cur and HAND or LAB) end
  end
  if o.head then R(bx0 + floor(o.head * bw), 22, 1, 20, HAND) end
  local q = o.seq
  if q then
    local sw = floor(120 / q.n)
    for s = 0, q.n - 1 do
      local now = q.run and s == q.step
      if q.hits[s + 1] then R(4 + s * sw, now and 51 or 52, sw - 2, now and 3 or 2, now and HAND or (q.run and VAL or RAIL))
      else R(4 + s * sw + floor(sw / 2) - 1, 52, 1, 2, now and HAND or RAIL) end
    end
  end
end
shot("pads", "PADS at rest: the take as eight tiles", function()
  header{ page = "PADS", focus = 1, sounds = T1 }
  pads{ sel = 0, lock = "GRAIN", head = 0.83, voices = 8, used = 0,
    seq = { n = 4, hits = { true, true, true, true }, run = false } }
  footer{ k2 = "PAD", k3 = "ROUTE", e2 = "SLICE", e2v = "1", e3 = "PITCH" }
end)
shot("pads_play", "PADS: two pads sound, the keys play the pads, one pad is pitched", function()
  header{ page = "PADS", focus = 1, sounds = T1 }
  pads{ sel = 2, lock = "GRAIN +5", lit = { [2] = 1, [5] = 1 }, routed = true,
    voices = 8, used = 2, pitch = { [2] = 5, [6] = -12 }, slc = { [4] = true, [5] = true },
    seq = { n = 4, hits = { true, true, true, true }, run = false } }
  footer{ k2 = "PAD", k2on = true, k3 = "ROUTE", k3on = true, e2 = "SLICE", e2v = "3", e3 = "PITCH" }
end)
local CUTS = { 0, 0.09, 0.21, 0.36, 0.44, 0.58, 0.71, 0.86, 1 }
local ALLS = { [0] = true, true, true, true, true, true, true, true }
shot("pads_chop", "PADS after a chop, the sequencer running: the tiles are the real slices", function()
  header{ page = "PADS", focus = 1, sounds = T1, flags = "SQ" }
  pads{ sel = 2, lock = "SLICE", lit = { [1] = 1 }, voices = 8, used = 1, word = "CHOP", cuts = CUTS, slc = ALLS,
    seq = { n = 8, hits = { true, false, true, true, false, true, true, false }, step = 2, run = true } }
  footer{ k2 = "PAD", k3 = "ROUTE", e2 = "SLICE", e2v = "3", e3 = "PITCH" }
end)
anim("pads", 16, { 0, 1, 2, 4, 8, 9 }, "PADS: the sequencer steps. A tile is white on its hit for one frame, then stays lit while it rings", function(t)
  local step = floor(t / 4) % 8
  local hits = { true, false, true, true, false, true, true, false }
  local lit = {}
  if hits[step + 1] then lit[step] = (t % 4 == 0) and 2 or ((t % 4) < 3 and 1 or nil) end
  header{ page = "PADS", focus = 1, sounds = T1, flags = "SQ" }
  pads{ sel = 5, lock = "SLICE", lit = lit, voices = 8, used = next(lit) and 1 or 0, word = "CHOP", cuts = CUTS, slc = ALLS,
    seq = { n = 8, hits = hits, step = step, run = true } }
  footer{ k2 = "PAD", k3 = "ROUTE", e2 = "SLICE", e2v = "6", e3 = "PITCH" }
end)

-- ============================================================ 11 MOTION
-- the row law with a title row: three rows at y 24, 34, 44.
-- rows: { cell, word, kind = "lane" | "mod" | "off", seed, depth, shape, src, wr }
local MX0, MX1 = 50, 122
local function motion(o)
  title{ chip = o.chip, dimchip = o.dimchip, tags = o.tags, words = o.words, state = o.state, state_l = LAB }
  for i, r in ipairs(o.rows) do
    local y = 24 + (i - 1) * 10
    local sel = i == o.sel
    if sel then
      R(0, y - 2, 125, 9, HAIR)
      R(1, y - 2, 7, 9, HAND)
      ptext(r.cell, 3, y, 1, 0)
    else
      ptext(r.cell, 3, y, 1, r.kind == "off" and RAIL + 1 or LAB)
    end
    ptext(r.word, 12, y, 1, r.kind == "off" and RAIL + 1 or (sel and HAND or VAL))
    if r.kind == "lane" then
      hl(MX0, MX1, y + 5, HAIR)
      local py
      local hx = o.head and MX0 + floor(o.head * (MX1 - MX0))
      for x = MX0, MX1 do
        local u = (x - MX0) / (MX1 - MX0)
        local v = 0.5 + 0.35 * sin(u * 6.3 * (1 + r.seed % 2) + r.seed) + 0.15 * sin(u * 17 + r.seed * 3)
        local yy = y + 5 - floor(clamp(v, 0, 1) * 6 + 0.5)
        local l = sel and VAL or LAB
        if r.wr and hx then
          local d = hx - x
          if d < 0 then l = nil elseif d < 8 then l = HAND end
        end
        if l then R(x, min(yy, py or yy), 1, abs(yy - (py or yy)) + 1, l) end
        py = yy
      end
    elseif r.kind == "mod" then
      hl(MX0, MX1, y + 2, HAIR)
      local per = 36
      local ph = ((o.t or 0) * (r.rate or 1) * 2) % per
      local function wv(x)
        local u = ((x - MX0) % per) / per
        if r.shape == "SQR" then return u < 0.5 and 1 or -1 end
        if r.shape == "RAMP" then return u * 2 - 1 end
        return sin(u * 6.2832)
      end
      if r.shape == "ENV" then
        -- a follower: its level as a bar, and the track it listens to
        local e = 0.3 + 0.5 * abs(sin((o.t or 0) * 0.5 + 1))
        R(MX0, y + 1, MX1 - MX0 - 14, 3, HAIR)
        R(MX0, y + 1, floor(e * (MX1 - MX0 - 14)), 3, VAL)
        ptext_r(r.src or "IN", MX1, y, 1, LAB)
      else
        local py
        for x = MX0, MX1 do
          local yy = y + 2 - floor(wv(x) * 3 * r.depth + 0.5)
          R(x, min(yy, py or yy), 1, abs(yy - (py or yy)) + 1, sel and VAL or LAB)
          py = yy
        end
        local dx = MX0 + floor(ph)
        while dx <= MX1 do
          R(dx - 1, y + 2 - floor(wv(dx) * 3 * r.depth + 0.5) - 1, 3, 3, HAND)
          dx = dx + per
        end
      end
    else
      hl(MX0, MX1, y + 2, HAIR)
    end
  end
  -- the loop's head crosses the lanes it plays
  if o.head and o.nlane and o.nlane > 0 then
    vl(MX0 + floor(o.head * (MX1 - MX0)), 22, 22 + o.nlane * 10 - 2, HAND)
  end
  -- where the three rows are in the stack
  if o.scroll then
    vl(127, 22, 52, HAIR)
    R(126, 22 + floor(o.scroll[1] * 30), 2, max(3, floor(o.scroll[2] * 30)), LAB)
  end
end
local MROWS = {
  { cell = "1", word = "CUT", kind = "lane", seed = 1 },
  { cell = "-", word = "ECHO", kind = "lane", seed = 4 },
  { cell = "1", word = "1>CUT", kind = "mod", shape = "SIN", depth = 0.8, rate = 1 },
}
shot("motion", "MOTION: the lanes of the loop and the modulators, on the row law", function()
  header{ page = "MOTION", focus = 1, sounds = T1, flags = "LF" }
  motion{ chip = "PLAY", words = { "2 BARS" }, state = "LOOP 4.0S", rows = MROWS, sel = 1, head = 0.4, nlane = 2,
    scroll = { 0, 0.5 }, t = 3 }
  footer{ k2 = "REC", k3 = "PLAY", k3on = true, e2 = "LANE", e2v = "CUT", e3 = "DEPTH" }
end)
shot("motion_mods", "MOTION, further down: a follower on track 2, a square, a modulator that is off", function()
  header{ page = "MOTION", focus = 1, sounds = T12, flags = "LF" }
  motion{ chip = "PLAY", words = { "2 BARS" }, state = "LOOP 4.0S", sel = 2, t = 5, scroll = { 0.5, 0.5 },
    rows = { { cell = "1", word = "2>LEVEL", kind = "mod", shape = "ENV", src = "T2", depth = 1 },
      { cell = "3", word = "3>PAN", kind = "mod", shape = "SQR", depth = 0.9, rate = 0.5 },
      { cell = "", word = "4 OFF", kind = "off" } } }
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "PERIOD", e3 = "TARGET", turn = 2, big = "2.0S" }
end)
shot("motion_rec", "MOTION records: the lane a hand moves is written bright behind the head", function()
  header{ page = "MOTION", focus = 1, sounds = T1, flags = "M" }
  motion{ chip = "REC", words = { "2 BARS" }, state = "LOOP 4.0S", sel = 1, head = 0.55, nlane = 2, scroll = { 0, 0.5 },
    rows = { with(MROWS[1], { wr = true }), MROWS[2], MROWS[3] }, t = 3 }
  footer{ k2 = "REC", k2on = true, k3 = "PLAY", k3on = true, e2 = "LANE", e2v = "CUT", e3 = "DEPTH" }
end)
shot("motion_armed", "MOTION armed with no lane yet: the invitation, the modulators under it", function()
  header{ page = "MOTION", focus = 1, sounds = T1, flags = "M" }
  motion{ tags = { { "REC", HAND } }, words = { { "MOVE A KNOB", VAL } }, state = "FREE", sel = 0, t = 3,
    rows = { { cell = "", word = "1 OFF", kind = "off" }, { cell = "", word = "2 OFF", kind = "off" },
      { cell = "", word = "3 OFF", kind = "off" } }, scroll = { 0, 0.75 } }
  footer{ k2 = "REC", k2on = true, k3 = "PLAY", e2 = "LANE", e2v = "--", e3 = "DEPTH" }
end)
shot("motion_empty", "MOTION, empty", function()
  header{ page = "MOTION", focus = 1, sounds = T1 }
  motion{ dimchip = "STOP", state = "EMPTY - K2 ARM", sel = 0, t = 3,
    rows = { { cell = "", word = "1 OFF", kind = "off" }, { cell = "", word = "2 OFF", kind = "off" },
      { cell = "", word = "3 OFF", kind = "off" } }, scroll = { 0, 0.75 } }
  footer{ k2 = "REC", k3 = "PLAY", e2 = "LANE", e2v = "--", e3 = "DEPTH" }
end)
anim("motion", 30, { 0, 7, 14, 21, 28 }, "MOTION: the head crosses the lanes, the dot rides each modulator's wave at its own rate", function(t)
  header{ page = "MOTION", focus = 1, sounds = T1, flags = "LF" }
  motion{ chip = "PLAY", words = { "2 BARS" }, state = "LOOP 4.0S", rows = MROWS, sel = 1, head = (t / 30) % 1, nlane = 2,
    scroll = { 0, 0.5 }, t = t }
  footer{ k2 = "REC", k3 = "PLAY", k3on = true, e2 = "LANE", e2v = "CUT", e3 = "DEPTH" }
end)

-- ============================================================ 12 SCENE
local function scene(o)
  if o.msg then
    say(o.msg)
  elseif o.orbit then
    title{ chip = "ORBIT", state = o.right or "NOW", state_l = LAB }
  else
    local w = ptext(o.tempo or "120", 2, 13, 1, VAL)
    ptext(o.clock or "BPM", 2 + w + 4, 13, 1, LAB)
    ptext_r(o.right or "NOW", 126, 13, 1, o.right_l or LAB)
  end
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
    if i == o.plays then frame(x + 1, 23, 10, 11, 0) end
    if i == o.a then R(x, 36, 12, 2, o.a_wait and LAB or VAL) end
    if i == o.nxt then R(x + 4, 19, 4, 1, VAL) end
  end
  if o.say then ptext_c(o.say, 64, 43, 1, VAL) return end
  local amt = o.amt or 0
  local la, lb = amt < 0.5 and HAND or LAB, amt >= 0.5 and HAND or LAB
  ptext("A", 2, 40, 2, la)
  ptext(o.a == 0 and "LIVE" or tostring(o.a), 13, 45, 1, la)
  ptext_r("B", 126, 40, 2, lb)
  ptext_r(tostring(o.b), 115, 45, 1, lb)
  local x0, x1 = 38, 104
  R(x0, 45, x1 - x0 + 1, 1, RAIL)
  local hx = x0 + floor(amt * (x1 - x0))
  if amt > 0 then R(x0, 44, hx - x0, 3, VAL) end
  R(x0 - 1, 43, 1, 5, VAL)
  R(x1 + 1, 43, 1, 5, amt >= 1 and VAL or RAIL)
  -- the middle: where the switches cross
  R(x0 + floor((x1 - x0) / 2), 50, 1, 2, LAB)
  R(hx - 2, 40, 5, 11, HAND)
  R(hx, 42, 1, 7, 0)
  if o.plusk2 then ptext_r("+K2", 126, 51, 1, VAL) end
end
local FILLED = { true, false, false, true, false, false, true, false }
shot("scene", "SCENE at rest: the bank, and the fade from A to B", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = FILLED, a = 0, b = 4, amt = 0, plays = 1, safe = true }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "4" }
end)
shot("scene_fade", "SCENE, K1+E3: a fade at 62% from 1 to 4", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = FILLED, a = 1, b = 4, amt = 0.62, plays = 1, safe = true, plusk2 = true, right = "BAR" }
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "TEMPO", e3 = "FADE", turn = 3, big = "62%" }
end)
shot("scene_chain", "SCENE, a chain: 4 plays, 7 is next in 3 bars, MIDI clock", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = FILLED, a = 0, b = 7, amt = 0, plays = 4, nxt = 7, safe = true, right = "NEXT 3", right_l = VAL,
    tempo = "96", clock = "MIDI" }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "7" }
end)
shot("scene_saved", "SCENE: a capture says what it did", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = { true, false, false, true, false, true, true, false }, a = 0, b = 6, amt = 0, plays = 6, safe = true,
    msg = "SAVED 6" }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "6" }
end)
shot("scene_orbit", "SCENE, the orbit runs: the handle moves by itself", function()
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = FILLED, a = 0, b = 7, amt = 0.34, plays = 1, safe = true, orbit = true }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "7" }
end)
shot("scene_empty", "SCENE, an empty bank", function()
  header{ page = "SCENE", focus = 1, sounds = T1 }
  scene{ filled = {}, a = 0, b = 1, amt = 0, say = "EMPTY - K3 CAP" }
  footer{ k2 = "RCL", k3 = "CAP", e2 = "A", e2v = "LIVE", e3 = "B", e3v = "1" }
end)
anim("scene_fade", 14, { 0, 3, 6, 7, 10, 13 }, "SCENE: the fade. The bar grows behind the handle, and the bright end swaps at the middle, where the switches cross", function(t)
  header{ page = "SCENE", focus = 1, sounds = ALL }
  scene{ filled = FILLED, a = 1, b = 4, amt = t / 13, plays = 1, safe = true, plusk2 = true }
  footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "TEMPO", e3 = "FADE", turn = 3 }
end)

-- ============================================================ THE POPS
local function filter_under(cut, t, o)
  header{ page = "FILTER", focus = 1, sounds = T1 }
  title{ chip = "LP", chain = { here = { F = true }, on = { ["1"] = true, D = true } } }
  filter_stage{ ft = 1, cut = cut, res = 0.45, sounds = true, t = t }
  local f = { k2 = "OPEN", k3 = "TYPE", e2 = "CUTOFF", e3 = "RESO" }
  for a, b in pairs(o or {}) do f[a] = b end
  footer(f)
end
shot("pop_value", "The value pop: a framed number at 2x over the footer, on every page", function()
  filter_under(1400, 4, { turn = 2, big = "1.4K" })
end)
shot("pop_page", "The page pop: the name at 2x and its place in the twelve", function()
  filter_under(1400, 4)
  page_pop("FILTER", 5, 2)
end)
shot("pop_say", "The say: what the page just did, in the title row, for a second", function()
  header{ page = "TAKE", focus = 1, sounds = T1 }
  say("SNAP - WHOLE BUFFER")
  K.take_stage{ view = 12.4, mat = 12.4, lo = 0, hi = 12.4, head = 4.4, nxt = 0 }
  K.take_map{ mat = 12.4, lo = 0, hi = 12.4, head = 4.4 }
  footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END" }
end)
shot("pop_stop", "STOP (K1+K2): the title is a white chip, every head stands", function()
  header{ page = "TAKE", focus = 1, sounds = { false, false, false, false }, stop = true }
  title{ tags = { { "IN", VAL } }, words = { "UNDO" }, state = "6.2S" }
  K.take_stage(K.TAKE_REST)
  K.take_map(K.TAKE_REST)
  footer{ alt = true, k2 = "STOP", k2on = true, k3 = "DRY", e2 = "MOVE", e3 = "SRC", e3v = "IN" }
end)
shot("pop_notice", "The notice: what the player must do, once", function()
  header{ page = "TAKE", focus = 1, sounds = T1 }
  title{ tags = { { "IN", LAB } } }
  hl(2, 125, 33, HAIR)
  R(18, 20, 92, 28, 0)
  frame(18, 20, 92, 28, VAL)
  ptext_c("PLUGIN INSTALLED", 64, 26, 1, HAND)
  ptext_c("SYSTEM > RESTART", 64, 36, 1, HAND)
  footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END" }
end)
anim("pop_value", 10, { 0, 1, 4, 7, 8, 9 }, "The value pop: there on the first detent, steady while the knob turns, it leaves in 2 frames (dim, gone)", function(t)
  local cut = 1400 * 1.12 ^ min(t, 5)
  local big = (t >= 1 and t <= 8) and string.format("%.1fK", cut / 1000) or nil
  filter_under(cut, t * 2, { turn = (t >= 1 and t <= 5) and 2 or nil, big = big, bigl = t == 8 and LAB or nil })
end)
anim("pop_page", 8, { 0, 1, 4, 6, 7 }, "The page pop: E1 turns from EFFECT to DELAY. The page is there on frame 1, the pop rests over it and leaves", function(t)
  if t == 0 then
    effect_page{ s1 = { "CHORUS", 0.6, 0.4 }, s2 = { "ECHO", 0.5, 0.45 }, hand = 1, live = true, t = 9 }
  else
    delay_page{ wet = 0.7, time = 0.3, fb = 0.72, sends = DSEND, snd = T123, focus = 3, t = t }
    if t <= 6 then page_pop("DELAY", 7) end
  end
end)
anim("mixpop", 10, { 0, 1, 3, 5, 8, 9 }, "The mix pop over DELAY: K1+E1 opens it and picks track 3, E2 turns its send, K1 up closes it", function(t)
  local s = { wet = 0.7, time = 0.3, fb = 0.72, sends = { 0.5, 0, t >= 3 and min(0.8, (t - 2) * 0.2) or 0, 0 }, snd = T123, focus = t >= 1 and 3 or 2, t = t }
  if t == 0 or t == 9 then
    delay_page(s, t == 0 and { foot = { alt = true, k2 = "STOP", k3 = "DRY", e2 = "TIME", e3 = "SYNC", k2on = false } } or nil)
  else
    header{ page = "DELAY", focus = 3, sounds = T123 }
    local tt = {}
    for n = 1, 4 do tt[n] = with(SET[n], { send = s.sends[n] }) end
    mix_pop(3, "send", tt)
    footer{ alt = true, k2 = "STOP", k3 = "DRY", e2 = "SEND", e3 = "LEVEL", turn = t >= 3 and t <= 6 and 2 or nil,
      big = (t >= 3 and t <= 7) and string.format("%d%%", floor(s.sends[3] * 100 + 0.5)) or nil }
  end
end)

-- ============================================================ THE OPENING
-- 24 frames. Four bars rise (the four tracks), the name lands on them, and
-- the bars fly up into the four cells of the header. Then the first page.
local function opening(t)
  if t >= 22 then
    header{ page = "TAKE", focus = 1, sounds = { false, false, false, false } }
    title{ tags = { { "IN", LAB } } }
    hl(2, 125, 33, HAIR)
    R(20, 26, 88, 15, 0)
    ptext_c("EMPTY - K2 REC", 64, 27, 1, t == 22 and LAB or VAL)
    ptext_c("OR PARAMS > LOAD", 64, 35, 1, t == 22 and RAIL or LAB)
    hl(2, 125, 49, HAIR)
    footer{ k2 = "REC", k3 = "SNAP", e2 = "START", e3 = "END" }
    return
  end
  local fly = t >= 16 and ease(4, t - 15) or 0
  for k = 0, 3 do
    local g = clamp((t - k * 2) / 5, 0, 1)
    if g > 0 then
      local hgt = floor(22 * g * (2 - g) + 0.5)
      local x, y, w = 37 + k * 14, 40 - hgt, 10
      if fly > 0 then
        x = floor(lerp(x, k * 6, fly) + 0.5)
        y = floor(lerp(y, 0, fly) + 0.5)
        w = floor(lerp(w, 6, fly) + 0.5)
        hgt = floor(lerp(hgt, 8, fly) + 0.5)
      end
      R(x, y, w, hgt, t < 11 and VAL or (fly > 0 and (k == 0 and HAND or LAB) or RAIL + 1))
    end
  end
  if t >= 10 and t < 19 then
    local b = clamp((t - 10) / 4, 0, 1)
    local out = t >= 16 and (19 - t) / 3 or 1
    local w = text_w("FOUR", 3)
    R(64 - floor(w / 2) - 2, 20, w + 4, 19, 0)
    ptext_c("FOUR", 64, 22, 3, max(1, floor((4 + 11 * b) * out)))
  end
end
shot("opening", "The opening, frame 14 of 24: the four tracks, the name", function() opening(14) end)
anim("opening", 26, { 4, 9, 14, 17, 19, 22 }, "The opening, 1.6 s: four bars rise, the name lands, the bars fly up and become the four track cells", function(t)
  opening(t)
end)
end
