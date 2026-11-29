-- mui: THE KIT (doc/ui-design.md, section 2). The shared objects of every
-- page: the five greys, the chip, the tag and the quiet word of the title
-- row, the say, the map, the needle, the flag, the stereo meter, the level
-- bar, the row law, the chain, the sends row, the picker, the ease tables
-- and the string tables.
-- Nothing here allocates in the redraw path: every string a page shows is
-- built once, below.
-- `include` has no module cache: four.lua includes this module once, hands
-- it ctx through M.init, and lib/mpages.lua receives the instance as ctx.ui.

local floor, min, max, abs = math.floor, math.min, math.max, math.abs

local C
local ptext, ptext_c, ptext_r, text_w

local M = {}

-- THE FIVE GREYS (2.2). RAIL is 3: at 2 it did not separate from HAIR in a
-- dark room (doc/ui-design-review.md, finding 9).
local HAND, VAL, LAB, RAIL, HAIR = 15, 10, 5, 3, 1
M.HAND, M.VAL, M.LAB, M.RAIL, M.HAIR = HAND, VAL, LAB, RAIL, HAIR

-- THE GRID (2.1)
M.TITLE_Y = 13        -- the title row's text (its chip is y 11 to 19)
M.STAGE_Y0, M.STAGE_Y1, M.STAGE_YM = 22, 44, 33
M.FLOOR_Y = 49        -- the floor's line
M.X0, M.X1 = 2, 125   -- the left margin and the right edge of a stage

-- ---- primitives --------------------------------------------------------
local function R(x, y, w, h, l)
  if w < 1 or h < 1 then return end
  screen.level(l)
  screen.rect(x, y, w, h)
  screen.fill()
end
local function vl(x, y0, y1, l) R(x, y0, 1, y1 - y0 + 1, l) end
local function hl(x0, x1, y, l) R(x0, y, x1 - x0 + 1, 1, l) end
-- a 1 px frame (four fills: a stroke's corners land half a pixel off)
local function frame(x, y, w, h, l)
  if w < 1 or h < 1 then return end
  screen.level(l)
  screen.rect(x, y, w, 1)
  screen.rect(x, y + h - 1, w, 1)
  screen.rect(x, y, 1, h)
  screen.rect(x + w - 1, y, 1, h)
  screen.fill()
end
M.R, M.vl, M.hl, M.frame = R, vl, hl, frame

-- A CHIP: a box with black text, the one state of a page while it sounds
function M.chip(str, x, y, l)
  local w = text_w(str, 1) + 5
  R(x, y, w, 9, l or HAND)
  ptext(str, x + 3, y + 2, 1, 0)
  return w
end
-- A TAG: a 1 px frame with text in it, a second fact beside the chip
function M.tag(str, x, y, l)
  local w = text_w(str, 1) + 5
  frame(x, y, w, 9, l)
  ptext(str, x + 3, y + 2, 1, l)
  return w
end

-- ---- the ease tables (2.9): where a move of n frames stands at frame i ---
M.EASE = { [2] = { 0.6, 1 }, [3] = { 0.5, 0.85, 1 }, [4] = { 0.4, 0.7, 0.9, 1 } }
function M.ease(n, i)
  if i <= 0 then return 0 end
  return M.EASE[n][min(i, n)]
end

-- ---- THE FADE (the 121st change): one law for a thing that appears,
-- leaves, starts or stops. Its light climbs or falls over the greys in four
-- steps instead of popping. What is drawn is true on the first frame; only
-- how bright it is lags, and never more than four frames (267 ms).
-- M.LIT[k] is the share of the way at step k (0 to 4).
M.LIT = { [0] = 0, 0.2, 0.45, 0.75, 1 }
function M.tween(lo, hi, k) return floor(lo + (hi - lo) * M.LIT[k] + 0.5) end
-- M.fade(slot, on, rise, fall): a STATE that turns on and off (a chip, a
-- stage of the chain, a track that sounds). Returns its step, 0 to 4. rise
-- and fall are steps a frame: 1 is over four frames, 4 at once (the result
-- of a hand is right at once: a key's pill rises at 4 and falls at 1). A
-- slot not read for more than 8 frames (a page away) takes its state at
-- once: a fade is seen only where it happens.
-- M.appear(slot): a thing that APPEARS (the invitation): 1 to 4 over the
-- frames since it was first drawn without a gap.
-- The slots are numbers (M.SLOT below), so a read allocates nothing.
local FV, FF, AF, AL = {}, {}, {}, {}
M.SLOT = { CHIP = 100, CHAIN = 200, CELL = 300, KEY = 400, INVITE = 500, SEND = 600,
  VOICE = 700, ROW = 800, FED = 900 }
-- M.still (the tests and the gallery): every fade stands at its end, so a
-- shot taken right after a change shows the settled state
M.still = false
function M.fade(slot, on, rise, fall)
  if M.still then return on and 4 or 0 end
  local f = C.frame or 0
  local v, last = FV[slot], FF[slot]
  local tgt = on and 4 or 0
  if v == nil or f - last > 8 or f < last then
    v = tgt
  elseif f > last then
    local dt = f - last
    if v < tgt then v = min(tgt, v + dt * (rise or 1))
    elseif v > tgt then v = max(tgt, v - dt * (fall or 1)) end
  end
  FV[slot], FF[slot] = v, f
  return v
end
function M.appear(slot)
  if M.still then return 4 end
  local f = C.frame or 0
  local last = AL[slot]
  if last == nil or f - last > 1 or f < last then AF[slot] = f end
  AL[slot] = f
  return min(4, f - AF[slot] + 1)
end
-- (the tests forget every slot, so a fade starts from a known state)
function M.fade_reset()
  for k in pairs(FV) do FV[k], FF[k] = nil, nil end
  for k in pairs(AF) do AF[k], AL[k] = nil, nil end
end

-- ---- THE BEAT (the 121st change): the clock, as frames since its last
-- beat (0 on the beat) and the beat's number in the bar (1 to 4). The norns
-- clock's beats, or in the offscreen norns a count from the frames.
function M.beat()
  local b = C.beats and C.beats() or 0
  local fpb = 60 / max(20, C.tempo and C.tempo() or 120) * (C.FPS or 15)
  local i = floor(b)
  return floor((b - i) * fpb), i % 4 + 1, fpb
end
-- a flash that falls over the greys: `age` frames after its hit, from
-- `peak` down to `base` over four frames
function M.flash(base, peak, age)
  if age < 0 or age > 3 then return base end
  return M.tween(base, peak, 4 - age)
end

-- ---- the string tables --------------------------------------------------
-- seconds in tenths, 0.0S to 60.0S
M.SECS = {}
for i = 0, 600 do M.SECS[i] = string.format("%d.%dS", i // 10, i % 10) end
function M.secs(s)
  return M.SECS[max(0, min(600, floor(s * 10 + 0.5)))]
end
M.PCT = {}
for i = 0, 100 do M.PCT[i] = i .. "%" end
function M.pct(v) return M.PCT[max(0, min(100, floor(v * 100 + 0.5)))] end
M.NUM = {}
for i = 0, 999 do M.NUM[i] = tostring(i) end
-- milliseconds, 0MS to 2000MS
M.MS = {}
for i = 0, 2000 do M.MS[i] = i .. "MS" end
function M.ms(s) return M.MS[max(0, min(2000, floor(s * 1000 + 0.5)))] end
-- a level in half dB steps, -40.0DB to +6.0DB, keyed by the step (2 * dB)
M.DB = {}
for k = -80, 12 do
  M.DB[k] = string.format("%s%d.%dDB", k < 0 and "-" or (k > 0 and "+" or ""),
    abs(k) // 2, (abs(k) % 2) * 5)
end
M.DB_OFF = "-INF"
function M.db(v)
  if v <= 0 then return M.DB_OFF end
  local k = floor(40 * math.log(v, 10) + 0.5)
  if k < -80 then return M.DB_OFF end
  return M.DB[min(12, k)]
end
-- the same number without its unit, for a column whose head says DB
-- (the mix pop's rows: -12.5, 0.0, +6.0, -INF)
M.DBN = {}
for k = -80, 12 do M.DBN[k] = M.DB[k]:sub(1, -3) end
function M.dbn(v)
  if v <= 0 then return M.DB_OFF end
  local k = floor(40 * math.log(v, 10) + 0.5)
  if k < -80 then return M.DB_OFF end
  return M.DBN[min(12, k)]
end
-- the pan in words a player knows
M.PAN = {}
for i = -100, 100 do
  M.PAN[i] = i == 0 and "PAN C" or ((i < 0 and "PAN L" or "PAN R") .. abs(i))
end
-- round half away from 0
local function rnd(x) return x < 0 and -floor(-x + 0.5) or floor(x + 0.5) end
function M.pan(v) return M.PAN[max(-100, min(100, rnd(v * 100)))] end
-- the same without its word, for a footer that already says PAN: C, L60, R60
M.PANV = {}
for i = -100, 100 do M.PANV[i] = M.PAN[i]:sub(5) end
function M.panv(v) return M.PANV[max(-100, min(100, rnd(v * 100)))] end
M.TRACK = { "1", "2", "3", "4" }

-- ---- THE TITLE ROW (2.1, 2.4) -------------------------------------------
-- A page builds its row left to right: M.title() starts it, then one chip
-- (white only while its state sounds), tags and quiet words. The state word
-- is right-aligned at x 126.
M.tx = 2
function M.title() M.tx, M.t_gap, M.t_n = 2, false, 0 end
-- the chip lights as its state starts to sound and goes out as it stops,
-- over THE FADE: between the two the box fills with light inside the tag's
-- frame (the text is black once the box is brighter than the text)
function M.t_chip(str, sounds)
  M.t_n = M.t_n + 1
  local k = M.fade(M.SLOT.CHIP + (C.page or 0) * 4 + M.t_n, sounds)
  if k >= 4 then M.tx = M.tx + M.chip(str, M.tx, 11, HAND) + 2
  elseif k <= 0 then M.tx = M.tx + M.tag(str, M.tx, 11, LAB) + 2
  else
    local w = text_w(str, 1) + 5
    local l = M.tween(0, HAND, k)
    R(M.tx, 11, w, 9, l)
    frame(M.tx, 11, w, 9, max(l, LAB))
    ptext(str, M.tx + 3, 13, 1, l >= 8 and 0 or LAB)
    M.tx = M.tx + w + 2
  end
end
function M.t_tag(str, l)
  M.tx = M.tx + M.tag(str, M.tx, 11, l or VAL) + 2
end
function M.t_word(str, l)
  if M.tx > 2 and not M.t_gap then M.tx = M.tx + 2 end
  M.t_gap = true
  ptext(str, M.tx, 13, 1, l or LAB)
  M.tx = M.tx + text_w(str, 1) + 5
end
-- THE BAR (the 121st change): a line under the word just written (the
-- tempo), in four parts, one for each beat of the bar. The beat that falls
-- now flashes white and fades over the greys before the next one. The rhythm
-- the recall quantize, the chains and the takes on the clock wait for.
-- `x0` and `w`: the word's left edge and width.
function M.t_beat(x0, w)
  if M.still then return end
  local age, n = M.beat()
  local q = floor((w + 1) / 4)
  for i = 1, 4 do
    R(x0 + (i - 1) * q, 19, q - 1, 1, i == n and M.flash(RAIL, HAND, age) or RAIL)
  end
end
function M.t_state(str, l) ptext_r(str, 126, 13, 1, l or VAL) end

-- ---- THE SAY (2.8) --------------------------------------------------------
-- What the page just did, in the title row, for 1.2 s. One place on every
-- page. M.say arms it (and prints the story to the log); M.draw_say draws it
-- while it lives; M.say_band draws a sentence that holds as long as its cause.
M.SAY_FRAMES = 18
function M.say(msg, detail)
  C.say_text, C.say_at, C.say_page = msg, C.frame or 0, C.page
  if detail ~= false then print("four: " .. (detail or msg)) end
end
function M.say_band(str, l, band)
  R(0, 10, 128, 11, band or RAIL)
  ptext_c(str, 64, 13, 1, l or HAND)
end
-- the say that lives now, or nil
function M.saying()
  local s = C.say_text
  if not s then return nil end
  local age = C.frame - (C.say_at or -1e9)
  if age < 0 or age >= M.SAY_FRAMES or C.say_page ~= C.page then return nil end
  return s, age
end
-- It comes in over two frames and leaves over three, on THE FADE
-- (M.SAY_LV[age]: VAL, then HAND, and at its end VAL, LAB, RAIL).
M.SAY_LV = {}
for a = 0, M.SAY_FRAMES - 1 do
  local left = M.SAY_FRAMES - 1 - a
  M.SAY_LV[a] = a == 0 and VAL or (left >= 3 and HAND or ({ [2] = VAL, [1] = LAB, [0] = RAIL })[left])
end
function M.draw_say()
  local s, age = M.saying()
  if not s then return false end
  M.say_band(s, M.SAY_LV[age], age == M.SAY_FRAMES - 1 and HAIR or RAIL)
  return true
end

-- ---- THE MAP (2.5): the floor of a page that holds material ---------------
-- The 60 s are a HAIR rail. mat (0..1): the recorded part, at LAB. lo, hi:
-- the window or loop, 3 px high. head: a HAND tick. All fractions of the
-- whole, nil for what is not there.
-- `span` (0..1, nil for all of it) zooms the map onto the start of the buffer:
-- TAPE shows as far as its material or its loop reach (the 117th change).
local vspan = 1
local function map_x(v) return 2 + floor(max(0, min(1, v / vspan)) * 123 + 0.5) end
M.map_x = map_x
function M.map(mat, lo, hi, head, dim, span)
  vspan = (span and span > 0.0001) and min(span, 1) or 1
  hl(2, 125, 49, HAIR)
  if mat and mat > 0 then R(2, 49, max(1, map_x(mat) - 2), 1, LAB) end
  if lo then R(map_x(lo), 48, max(2, map_x(hi) - map_x(lo)), 3, dim and LAB or VAL) end
  if head then vl(map_x(head), 47, 51, HAND) end
end

-- ---- the two heads --------------------------------------------------------
-- THE NEEDLE reads. THE FLAG writes: solid while a pass runs, hollow where
-- the next pass starts, hollow and dim on a locked ring.
function M.needle(x, l) vl(x, 23, 43, l or HAND) end
function M.flag(x, solid, l)
  if solid then
    R(x - 2, 21, 5, 5, HAND)
    vl(x, 26, 44, HAND)
  else
    R(x - 2, 21, 5, 5, 0)
    frame(x - 2, 21, 5, 5, l or VAL)
  end
end

-- ---- THE STEREO METER: two 2 px bars with peak pips ----------------------
function M.stereo(x, y, w, l, r, pl, pr)
  R(x, y, w, 2, HAIR)
  R(x, y + 3, w, 2, HAIR)
  if l > 0 then R(x, y, floor(min(l, 1) * w), 2, VAL) end
  if r > 0 then R(x, y + 3, floor(min(r, 1) * w), 2, VAL) end
  if pl and pl > 0 then R(x + floor(min(pl, 0.99) * w), y, 1, 2, HAND) end
  if pr and pr > 0 then R(x + floor(min(pr, 0.99) * w), y + 3, 1, 2, HAND) end
end

-- ---- THE ROW LAW (2.6) ------------------------------------------------------
-- Rows are 10 px apart. The text of a row is at y, its band y - 2 to y + 6.
M.ROW_Y = { 12, 22, 32, 42 }
M.COL = {
  CELL = 1, WORD = 12, STRIP = 40, STRIP_W = 31, MARK = 73,
  PAN = 80, BAR = 90, BAR_W = 36, ZERO = 30,
}
-- THE FOCUS BAND and the white cell of the row in the hand
function M.row_cell(str, y, focus, lit)
  if focus then
    R(0, y - 2, 128, 9, HAIR)
    R(1, y - 2, 7, 9, HAND)
    ptext(str, 3, y, 1, 0)
  else
    ptext(str, 3, y, 1, lit and HAND or LAB)
  end
end
-- THE LEVEL BAR: travel at RAIL, meter at VAL, the knob a tick, two dots at
-- 0 dB. knob and meter in pixels of the bar (nil for none), zero the 0 dB
-- pixel (nil for none).
function M.level_bar(x, y, w, knob, meter, zero, bright)
  R(x, y + 1, w, 3, HAIR)
  if knob and knob > 0 then R(x, y + 1, min(knob, w), 3, RAIL) end
  if meter and meter > 0 then R(x, y + 1, min(meter, w), 3, VAL) end
  if knob then R(x + min(max(knob, 0), w - 1), y - 1, 1, 7, bright and HAND or LAB) end
  if zero then
    R(x + zero, y - 1, 1, 1, LAB)
    R(x + zero, y + 5, 1, 1, LAB)
  end
end
-- the pan: a pip on a 7 px rail. v is -1..1
function M.pan_pip(x, y, v, lit)
  hl(x, x + 6, y + 2, HAIR)
  local off = max(-3, min(3, rnd(v * 3)))
  R(x + 3 + off, y + 1, 1, 3, (abs(v) < 0.005 or not lit) and LAB or VAL)
end
-- the mark of a modulator that moves this row
function M.mod_mark(x, y, l)
  screen.level(l)
  screen.rect(x, y + 2, 1, 1) screen.rect(x + 1, y + 1, 1, 1)
  screen.rect(x + 2, y + 2, 1, 1) screen.rect(x + 3, y + 3, 1, 1)
  screen.rect(x + 4, y + 2, 1, 1)
  screen.fill()
end

-- ---- THE CHAIN (2.5): the focused track's path --------------------------
-- `F 1 2` and, a step lower, `D R`, at x 96 to 126 of the title row. `here` is the stage this
-- page edits ("F", "1", "2", "D", "R"): at HAND with a line under it. A
-- stage that sounds is at VAL, one that does not is at LAB.
-- M.chain_on[k] is what the last call drew, for the tests.
local CH_K = { "F", "1", "2", "D", "R" }
local CH_X = { 96, 102, 108, 117, 123 }
M.CH_K, M.CH_X = CH_K, CH_X
M.chain_on = {}
function M.chain_state()
  local on, tid, pget = M.chain_on, C.tid, C.pget
  local ft = pget(tid("filt_type"), 1)
  local cut = pget(tid("cutoff"), 20000)
  local open = (ft == 1 and cut >= 19000) or (ft == 2 and cut <= 21)
  on.F = not open or pget(tid("resonance"), 0) > 0.02
    or pget(tid("drive"), 0) > 0.001 or pget(tid("crush"), 0) > 0.001
  on["1"] = pget(tid("effect"), 1) ~= 1
  on["2"] = pget(tid("effect2"), 1) ~= 1
  on.D = pget(tid("fx_dly"), 0) > 0.001 and pget("delay_mix", 0) > 0.001
  on.R = pget(tid("fx_rev"), 0) > 0.001 and pget("rev_mix", 0) > 0.001
  return on
end
-- THE DESCENT (the 121st change): D and R stand 1 px lower than F 1 2, after
-- a step down: the sends leave the track's own path for the shared effects.
-- (Their line is at y 20, inside the title row: THE SAY covers it.)
-- THE SIGNAL: while the focused track sounds, a light runs the chain once a
-- beat, F, 1, 2, the step, then D and R together (two taps of one sound). A
-- stage that works flashes white; a stage that lets the sound through as it
-- is (an open filter, an empty slot) flashes to VAL; a send that is shut is
-- not reached and stays dark. A stage turning on or off fades (THE FADE).
M.CH_Y = { 13, 13, 13, 14, 14 }
M.CH_T = { 0, 1, 2, 4, 4 }     -- the frame of the beat at which the light reaches it
function M.chain(here, flow)
  local on = M.chain_state()
  local fb = (flow and not M.still) and (M.beat()) or -9
  for i = 1, 5 do
    local k, x, y = CH_K[i], CH_X[i], M.CH_Y[i]
    local f = M.fade(M.SLOT.CHAIN + i, on[k])
    local age = fb - M.CH_T[i]
    local series = i <= 3
    if k == here then
      -- the stage this page edits: at HAND while it works, at VAL while it
      -- does not (a page that does nothing has no white), always above the
      -- others (the 111th change: on the OLED a RAIL letter did not read)
      local l = M.tween(VAL, HAND, f)
      if series or on[k] then l = M.flash(l, HAND, age) end
      ptext(k, x, y, 1, l)
      R(x, y + 6, k == "1" and 3 or 4, 1, l)
    else
      local l = M.tween(LAB, VAL, f)
      if on[k] then l = M.flash(l, HAND, age)
      elseif series then l = M.flash(l, VAL, age) end
      ptext(k, x, y, 1, l)
    end
  end
  -- the step down, lit as the light passes it on its way to a send
  local sl = (on.D or on.R) and M.flash(RAIL, VAL, fb - 3) or RAIL
  screen.level(sl)
  screen.rect(113, 14, 1, 1)
  screen.rect(114, 15, 1, 1)
  screen.rect(115, 16, 1, 1)
  screen.fill()
end

-- ---- THE SENDS ROW (2.5): the floor of the two shared effects -------------
-- For each track its number and a 20 px bar of its send. Bright while that
-- track sounds. A line under the focused track's number.
-- ids: the four send params. sounds(n): does track n sound. live: the effect
-- is up. M.SEND_X[n] is the bar's left edge, M.SEND_W its travel.
M.SEND_X, M.SEND_W = { 9, 41, 73, 105 }, 20
-- THE FLOW (the 121st change): while a track sends and sounds, light runs
-- along its bar toward the effect, a pip every 5 px at 1 px a frame: the
-- sound going down into the shared effect, as much of it as the bar is long.
-- A send that opens or shuts fades (THE FADE). `hand` (or nil): the track
-- whose send K3 held turns (the 122nd change): its number is a white cell
-- and its bar is at HAND.
function M.sends_row(ids, focus, sounds, live, hand)
  local pget, f = C.pget, C.frame or 0
  for n = 1, 4 do
    local x = 2 + (n - 1) * 32
    local v = pget(ids[n], 0)
    local on = live and v > 0.001 and sounds(n)
    local k = M.fade(M.SLOT.SEND + (C.page or 0) * 4 + n, on)
    local w = v > 0.001 and max(1, floor(min(v, 1) * 20)) or 0
    if n == hand then
      R(x - 1, 46, 6, 9, HAND)
      ptext(M.TRACK[n], x, 48, 1, 0)
    else
      ptext(M.TRACK[n], x, 48, 1, M.tween(v > 0.001 and LAB or RAIL + 1, HAND, k))
      if n == focus then hl(x - 1, x + 3, 54, M.tween(LAB, HAND, k)) end
    end
    R(x + 7, 49, 20, 3, HAIR)
    if w > 0 then
      R(x + 7, 49, w, 3, n == hand and HAND or M.tween(LAB, VAL, k))
      if k > 0 and w > 2 and n ~= hand then
        screen.level(M.tween(VAL, HAND, k))
        for p = f % 5, w - 2, 5 do screen.rect(x + 7 + p, 49, 1, 3) end
        screen.fill()
      end
    end
  end
end

-- ---- THE PICKER (2.8): K3 held ------------------------------------------
-- The body becomes a wheel: the choice at 2x, two neighbours each way, and
-- at the right what the choice is and the two knobs it brings (no encoder
-- names: doc/ui-design-review.md, finding 3).
-- list: the words. sel: the choice. d1, d2: what it is. b1, b2: the knobs it
-- brings (or nil). side, opts, at: a second choice on E2 (or nil).
M.PICK_Y = { [-2] = 12, [-1] = 19, [1] = 41, [2] = 48 }
M.BRINGS = "BRINGS"
function M.picker(list, sel, d1, d2, b1, b2, side, opts, at)
  R(0, 9, 128, 46, 0)
  for d = -2, 2 do
    local w = list[sel + d]
    if w and d ~= 0 then ptext(w, 6, M.PICK_Y[d], 1, abs(d) == 1 and LAB or RAIL) end
  end
  R(0, 26, 2, 12, HAND)
  -- (a word of six letters at 2x ends at x 63: the rail stands clear of it)
  ptext(list[sel] or "--", 4, 27, 2, HAND)
  vl(66, 12, 52, RAIL)
  if d1 then ptext(d1, 69, 13, 1, VAL) end
  if d2 then ptext(d2, 69, 20, 1, VAL) end
  if b1 then
    ptext(M.BRINGS, 69, 29, 1, RAIL + 1)
    ptext(b1, 69, 36, 1, LAB)
    if b2 then ptext(b2, 69 + text_w(b1, 1) + 5, 36, 1, LAB) end
  end
  if side then
    -- the options' width; the label goes when they would not fit by x 126
    -- (the footer's E2 word names it too)
    local ow = 0
    for i = 1, #opts do ow = ow + text_w(opts[i], 1) + (i == at and 7 or 7) end
    local x = 69
    if 69 + text_w(side, 1) + 4 + ow <= 127 then
      ptext(side, 69, 47, 1, LAB)
      x = 69 + text_w(side, 1) + 4
    end
    for i = 1, #opts do
      if i == at then x = x + M.chip(opts[i], x, 45) + 2
      else
        ptext(opts[i], x + 3, 47, 1, LAB)
        x = x + text_w(opts[i], 1) + 7
      end
    end
  end
end

-- the invitation in the middle of a stage: one voice on every page. Its box
-- of black stands 6 px clear of the words each side and 3 px over and under
-- them, so a stage behind it (the hair line of an empty page) stops short of
-- the words instead of touching them.
function M.invite(l1, l2, lvl)
  local w = text_w(l1, 1)
  if l2 then w = max(w, text_w(l2, 1)) end
  R(64 - floor(w / 2) - 6, l2 and 24 or 28, w + 12, l2 and 19 or 11, 0)
  -- it comes up over the greys (THE FADE): the page asks, it does not flash
  local k = M.appear(M.SLOT.INVITE)
  if l2 then
    ptext_c(l1, 64, 27, 1, M.tween(0, lvl or VAL, k))
    ptext_c(l2, 64, 35, 1, M.tween(0, LAB, k))
  else
    ptext_c(l1, 64, 31, 1, M.tween(0, lvl or VAL, k))
  end
end

function M.init(ctx)
  C = ctx
  local F = ctx.font
  ptext, ptext_c, ptext_r, text_w = F.ptext, F.ptext_c, F.ptext_r, F.text_w
end

return M
