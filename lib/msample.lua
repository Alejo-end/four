-- msample: AUTOSAMPLE. four plays other gear over MIDI and records what comes
-- back on the line input: every note of a range, one after another, into one
-- new take on the focused track. Each note lands in its own slice, cut on its
-- own attack, and a MIDI keyboard then plays the take as a multisample,
-- polyphonically: a key plays the slice of the nearest sampled note, retuned
-- by the difference (ctx.route_note, ctx.pad_trigger).
--
-- The wiring: a norns MIDI port (SYSTEM > DEVICES > MIDI: a synth on USB, a
-- USB MIDI interface with DIN or TRS jacks, or a shield's own TRS jack) to
-- the gear's MIDI in, and the gear's audio out to four's line input.
--
-- Two ways to space the notes (`as_wait`):
--   TIME   each note is held `as_hold`, then `as_tail` of its release is
--          recorded before the next note.
--   DECAY  each note is held `as_hold`, then the next note waits until the
--          level written falls under `as_floor` for QUIET seconds: the sound
--          has died away. `as_tail` is then the longest wait.
-- A track holds 60 s. A pass that runs out of room ends early with the notes
-- it has, and says so. Where a new take does not start at 0 (an engine older
-- than the forty-ninth change), the room is what is left after the head.
--
-- It runs on the frame clock (M.tick, once a frame), so a note is as long as
-- the frames that hold it: within one frame (67 ms) of what was asked. Where
-- a slice starts does not depend on that. Each cut is the time its note went
-- out, measured from the arm, and the scan after the pass moves it onto the
-- note's own attack. The same scan counts the notes that came back silent,
-- so the pass says when the MIDI or the audio is not wired.
--
-- ON DISK (the 138th change). When the scan has moved the cuts, the pass is
-- written to the card by itself (`as_save`): a folder for the instrument in
-- dust/audio/four, one stereo wav for each note that sounded
-- (<name>_<midi note>_<note name>.wav), the whole take (<name>.wav) and its
-- notes and cuts (<name>.four). The folder is `as_name`, or AUTO-001 and up
-- when the name is empty, and a folder that exists is never written into.
-- The files come from the scan's own dump of the take, cut by the wav layer
-- at `as_bits`, in the scan's background job: no engine command, and no frame
-- waits. Loading <name>.wav brings the notes and cuts back (M.loaded).
-- TAKE says which it is: MEM ONLY, or DISK and the folder (M.word).
--
-- For the pass the take records the line input alone and starts fresh at the
-- start of the track's buffer: overdub, resample and start on sound go to 0,
-- the source to IN, and all four come back after.

local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local C, pget

-- the first note goes out this long after the arm: the rec gate's 10 ms
-- ramp is open by then
local LEAD = 0.2
-- a cut sits this far before its note went out, so a sound that arrives
-- sooner than the engine starts to write is not cut off. The scan then
-- moves the cut onto the attack.
local EARLY = 0.02
-- and the scan leaves this much room before an attack it found
local ROOM = 0.002
-- DECAY: the level must stay under the floor this long
local QUIET = 0.15
-- the pass ends this far before the end of the track's buffer
local MARGIN = 1

local WAITS = { "TIME", "DECAY" }
local NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local function note_name(n) return NAMES[n % 12 + 1] .. (floor(n / 12) - 1) end

local M = { LEAD = LEAD, EARLY = EARLY, QUIET = QUIET, MARGIN = MARGIN }
-- where the passes are saved, under dust/audio
M.SUB = "four/"
M.BITS = { 16, 24, 32 }
-- WHAT COUNTS AS SOUND is measured, not fixed: before the first note (the
-- lead) the pass reads the input's own noise, and a note counts as heard
-- when it rises NOISE_X over that, and never under FLOOR. A quiet instrument
-- on a clean input is heard down to about -66 dB; a noisy input does not
-- pass its hiss off as notes. The live hint and the scan after the pass
-- (which keeps a file only for a note that was heard) use the same level.
local NOISE_X = 4          -- 12 dB over the noise
local FLOOR = 0.0005       -- about -66 dB
local CAP = 0.03          -- (a ringing tail in the lead must not deafen it)
local DEFAULT_HEARD = 0.004   -- (no noise reading: the scan's old floor, -48 dB)
function M.heard_level(noise)
  if not noise then return DEFAULT_HEARD end
  return min(CAP, max(FLOOR, noise * NOISE_X))
end
-- the autosample take the focused track holds, and where it is: `notes` is
-- its ctx.pad_notes (the same table while the take lives), `word` and
-- `short` what TAKE's title row reads, `saved` true once it is on the card
local disk
-- true while the files are written
local saving = false

-- the pass while it runs, else nil
local run

local function int(id, default) return floor(pget(id, default) + 0.5) end

local function now()
  return util.time and util.time() or (C.frame or 0) / C.FPS
end

local function say(msg, detail) C.take_say(msg, detail) end

local function decay_mode() return int("as_wait", 1) == 2 end

function M.bits() return M.BITS[int("as_bits", 2)] or 24 end
function M.root() return _path.audio .. M.SUB end

-- TAKE's title row: the word, its short form and its level, or nothing when
-- the take in the focus is not an autosample's
local function word()
  if not (disk and C.pad_notes ~= nil and C.pad_notes == disk.notes) then return nil end
  return disk.word, disk.short, disk.saved and C.ui.LAB or C.ui.HAND
end
local function mark(notes, name)
  disk = { notes = notes, word = name and ("DISK " .. name) or (saving and "SAVING" or "MEM ONLY"),
    short = name and "DISK" or (saving and "SAVING" or "MEM"), saved = name ~= nil }
end

-- the folder of the next pass: the name asked for (letters, digits, - and _
-- stay, anything else is _), then -002 and up when it exists. With no name,
-- AUTO-001 and up. nil when 999 are taken.
function M.next_name()
  local name = tostring(params:get("as_name") or ""):gsub("[^%w%-_]", "_"):sub(1, 16)
  local root = M.root()
  if name ~= "" and not util.file_exists(root .. name) then return name end
  local base = name ~= "" and name or "AUTO"
  for k = name ~= "" and 2 or 1, 999 do
    local stem = string.format("%s-%03d", base, k)
    if not util.file_exists(root .. stem) then return stem end
  end
end

local function make_dir(dir)
  if util.make_dir then util.make_dir(dir)
  else os.execute("mkdir -p '" .. dir .. "' 2>/dev/null") end
end

-- write the pass to the card: called by the scan, in its background job,
-- with the dump of the take still there. `quiet[k]` is true for a note that
-- came back silent: it gets no file. Says how it ended.
local function save(tmp, cuts, notes, quiet, silent)
  local n = #notes
  local name = M.next_name()
  if not name then
    say("AUTO: SAVE FAILED", "AUTOSAMPLE: 999 folders named like this in " .. M.root()
      .. ", nothing saved. Give the instrument another name")
    return
  end
  local dir = M.root() .. name .. "/"
  local bits = M.bits()
  local total = floor(C.BUF_SECS * C.SERVER_SR)
  saving = true
  mark(notes)
  C.auto_prog = 0
  say("SAVING " .. name, "AUTOSAMPLE: saving " .. (n - silent) .. " notes to " .. dir
    .. " at " .. bits .. " bit")
  local function work()
    make_dir(dir)
    local done = 0
    for k = 1, n do
      if not quiet[k] then
        local file = string.format("%s%s_%03d_%s.wav", dir, name, notes[k], note_name(notes[k]))
        local ok, err = C.wav.write_slice(tmp, file, cuts[k] * total, cuts[k + 1] * total,
          bits, C.task_yield)
        if not ok then return nil, err end
        done = done + 1
        C.auto_prog = done / (n - silent + 1)
      end
    end
    -- the whole take, from the buffer's start so the cuts keep their places,
    -- and beside it the notes and the cuts
    local ok, err = C.wav.write_slice(tmp, dir .. name .. ".wav", 0, cuts[n + 1] * total,
      bits, C.task_yield)
    if not ok then return nil, err end
    local f = io.open(dir .. name .. ".four", "w")
    if not f then return nil, "cannot write the notes file" end
    f:write("four autosample 1\nnotes")
    for k = 1, n do f:write(" ", notes[k]) end
    f:write("\ncuts")
    for k = 1, n + 1 do f:write(string.format(" %.9f", cuts[k])) end
    f:write("\n")
    f:close()
    return true
  end
  local okp, ok, err = pcall(work)
  saving = false
  C.auto_prog = nil
  if not (okp and ok) then
    mark(notes)
    say("AUTO: SAVE FAILED", "AUTOSAMPLE: the save to " .. dir .. " failed ("
      .. tostring(okp and err or ok) .. "). The take is in the track's memory only")
    return
  end
  mark(notes, name)
  local where = "AUTOSAMPLE: saved " .. (n - silent) .. " notes and the whole take in " .. dir
  if silent > 0 then
    say("SAVED " .. (n - silent) .. " NOTES, " .. silent .. " SILENT",
      where .. ". " .. silent .. " of " .. n .. " notes are silent (out of the gear's range?)")
  else
    say("SAVED " .. n .. " NOTES", where)
  end
end

-- a file that lands in a track: the whole take of a saved pass (<name>.wav
-- with <name>.four beside it) brings its notes and its cuts, and a keyboard
-- plays it again. Any other file changes nothing here.
function M.loaded(path)
  local stem = type(path) == "string" and path:match("^(.*)%.[Ww][Aa][Vv]$")
  local f = stem and io.open(stem .. ".four", "r")
  if not f then return end
  local head, l1, l2 = f:read("l"), f:read("l"), f:read("l")
  f:close()
  if not (head and head:find("^four autosample") and l1 and l2) then return end
  local notes, cuts = {}, {}
  for v in l1:gmatch("%-?%d+") do notes[#notes + 1] = tonumber(v) end
  for v in l2:gmatch("%d+%.%d+") do cuts[#cuts + 1] = tonumber(v) end
  local n = #notes
  if n < 1 or #cuts ~= n + 1 then return end
  for k = 1, n do
    if cuts[k + 1] <= cuts[k] or cuts[k] < 0 or cuts[k + 1] > 1 then return end
  end
  C.pad_cuts, C.pad_notes = cuts, notes
  for k = 0, min(n, C.pad_n) - 1 do C.pad_type[k], C.pad_pitch[k] = 1, 0 end
  C.pad_edit_sync()
  params:set("pad_input", 1)
  mark(notes, stem:match("([^/]+)$"))
  say("AUTO: " .. n .. " NOTES, KEYS PLAY", "AUTOSAMPLE: " .. stem .. ".wav brings its "
    .. n .. " notes, pad input on: a MIDI keyboard plays them")
end

-- the notes a pass plays, low to high: from the lowest note to the highest,
-- `as_step` apart (1 is every note)
function M.notes()
  local low, high, step = int("as_low", 48), int("as_high", 72), int("as_step", 1)
  local t = {}
  for note = low, max(low, high), step do t[#t + 1] = note end
  return t
end

-- the seconds a pass takes, the lead included. In DECAY the shortest it can
-- take, since each wait is the sound's own.
function M.length()
  local per = pget("as_hold", 1) + (decay_mode() and QUIET or pget("as_tail", 1))
  return LEAD + #M.notes() * per
end

function M.running() return run ~= nil end

local function note_off(r)
  if r.on then
    r.dev:note_off(r.on, 0, r.ch)
    r.on = nil
  end
end

local function restore(r)
  params:set("pre_level", r.saved[1])
  params:set("resample", r.saved[2])
  params:set("rec_wait", r.saved[3])
  params:set("rec_source", r.saved[4])
  params:set("rec_sync", r.saved[5] or 1)
end

local function abort(msg, detail)
  local r = run
  run = nil
  C.auto_prog = nil
  note_off(r)
  if pget("rec", 0) == 1 then params:set("rec", 0) end
  restore(r)
  say(msg, detail)
end

-- the scan after the pass: each cut onto its note's attack, and a count of
-- the notes that came back silent. `cuts` is the table the pass put on the
-- pads: when anything replaced it meanwhile (a CHOP, a new take), the scan
-- lands nothing.
local function refine(tmp, cuts, notes, heard)
  local B = C.BUF_SECS
  local out, silent, quiet = {}, 0, {}
  local n = #notes
  for k = 1, n do
    local a, b = cuts[k], cuts[k + 1]
    local first, err = C.wav.onset_bounds(tmp, a, b, B, heard, C.task_yield)
    if not first and err ~= "silence" then
      mark(notes)
      say("AUTO: NOT SAVED", "AUTOSAMPLE could not read the take (" .. tostring(err)
        .. "), nothing saved. The take is in the track's memory only")
      return
    end
    if not first then
      silent = silent + 1
      quiet[k] = true
      out[k] = a
    else
      -- an attack inside the slice moves the cut onto it. Sound at the
      -- slice's very start is the last note's release: the cut stays.
      out[k] = max(a, first - ROOM / B)
    end
  end
  out[n + 1] = cuts[n + 1]
  if C.pad_cuts ~= cuts then
    print("four: AUTOSAMPLE: the take changed before the scan landed, nothing saved")
    return
  end
  C.pad_cuts = out
  if silent < n and int("as_save", 2) == 2 then
    save(tmp, out, notes, quiet, silent)
    return
  end
  mark(notes)
  if silent == n then
    say("AUTO: NOTHING CAME BACK",
      "AUTOSAMPLE: all " .. n .. " notes are silent. Check the gear's audio into four's "
      .. "input, and its MIDI port and channel")
  elseif silent > 0 then
    say("AUTO: " .. (n - silent) .. " NOTES, " .. silent .. " SILENT",
      "AUTOSAMPLE: " .. silent .. " of " .. n .. " notes are silent (out of the gear's range?)")
  else
    say("AUTO: " .. n .. " NOTES, KEYS PLAY",
      "AUTOSAMPLE: " .. n .. " notes, each cut on its attack")
  end
end

local function finish(t)
  local r = run
  run = nil
  C.auto_prog = nil
  note_off(r)
  params:set("rec", 0)
  restore(r)
  local n = #r.sent
  if n == 0 then
    say("AUTO: NO ROOM", "AUTOSAMPLE: not one note fitted")
    return
  end
  local B = C.BUF_SECS
  local cuts, notes = {}, {}
  for k = 1, n do
    cuts[k] = r.arm + max(0, r.sent[k] - EARLY) / B
    notes[k] = r.notes[k]
  end
  cuts[n + 1] = r.arm + t / B
  -- a take that came round the end of the buffer (an engine older than the
  -- forty-ninth change starts a take where its head is) has no place for cuts
  if cuts[n + 1] > 1 then
    say("AUTO: TAKE WRAPPED", "AUTOSAMPLE: the take crossed the buffer's end, the pads "
      .. "stay even. SYSTEM > RESTART brings the engine that starts a take at 0")
    return
  end
  C.pad_cuts, C.pad_notes = cuts, notes
  -- a multisample plays each slice from its start, at its own pitch (a slice
  -- past the eighth pad is a SLICE voice already, see ctx.pad_trigger)
  for k = 0, min(n, C.pad_n) - 1 do C.pad_type[k], C.pad_pitch[k] = 1, 0 end
  C.pad_edit_sync()
  params:set("pad_input", 1)
  if n < #r.notes then
    say("AUTO: " .. n .. " OF " .. #r.notes .. " FIT", "AUTOSAMPLE: the track was full after "
      .. n .. " of " .. #r.notes .. " notes, up to " .. note_name(notes[n]))
  else
    say("AUTO: " .. n .. " NOTES, KEYS PLAY", "AUTOSAMPLE: " .. n
      .. " notes recorded, pad input on: a MIDI keyboard plays them")
  end
  -- then onto the attacks (the dump runs as a background job)
  mark(notes)
  if C.scan_take then
    C.scan_take("AUTOSAMPLE", function(tmp) refine(tmp, cuts, notes, r.heard) end, nil, function()
      if int("as_save", 2) == 2 and C.pad_notes == notes then
        say("AUTO: NOT SAVED", "AUTOSAMPLE: the take could not be read back, nothing "
          .. "saved. It is in the track's memory only: export take (wav) writes it")
      end
    end)
  end
end

-- the momentary param: start a pass, or stop the one that runs
function M.start()
  if C.show_take then C.show_take() end
  if run then
    abort("AUTO: STOPPED", "AUTOSAMPLE stopped by hand, the take is kept as it is")
    return
  end
  if saving then
    say("AUTO: STILL SAVING", "AUTOSAMPLE: the last pass is still being saved, wait for SAVED")
    return
  end
  if pget("stop_all", 0) == 1 then
    say("AUTO: STOP IS ON", "AUTOSAMPLE: everything is stopped, start it first")
    return
  end
  if pget("rec", 0) == 1 then
    say("AUTO: REC IS ON", "AUTOSAMPLE: a take is recording, stop it first")
    return
  end
  -- the norns's input level (PARAMS > LEVELS > input, in dB) at -inf
  -- records silence: the gear would play every note into nothing
  if pget("input_level", 0) <= -60 then
    say("AUTO: INPUT IS OFF", "AUTOSAMPLE: PARAMS > LEVELS > input is off, "
      .. "four would record silence. Turn it up first")
    return
  end
  local port = int("as_port", 1)
  local dev = midi.connect(port)
  if not (dev and dev.device) then
    say("AUTO: NO MIDI ON PORT " .. port, "AUTOSAMPLE: nothing on MIDI port " .. port
      .. " (SYSTEM > DEVICES > MIDI)")
    return
  end
  local notes = M.notes()
  local secs = M.length()
  -- the room is what is left of the buffer after the take's start: 0 where a
  -- new take puts the head at 0 (the forty-ninth change), else the head
  local at = (C.head_resets and C.head_resets()) and 0 or (C.rec_phase or 0)
  local room = (1 - at) * C.BUF_SECS - MARGIN
  if secs > room then
    say(string.format("AUTO: %.0f S, TOO LONG", secs), string.format(
      "AUTOSAMPLE: %d notes take %.1f s, the track has %.1f s. Fewer notes, a larger "
      .. "step or shorter notes", #notes, secs, room))
    return
  end
  -- the gear comes back on the line input: the take's source is IN for the
  -- pass, whatever RELAY left it on
  -- (and its arm and stop are at once: the pass times its notes itself)
  local saved = { pget("pre_level", 0), pget("resample", 0), pget("rec_wait", 0),
    pget("rec_source", 1), pget("rec_sync", 1) }
  params:set("pre_level", 0)
  params:set("resample", 0)
  params:set("rec_wait", 0)
  params:set("rec_source", 1)
  params:set("rec_sync", 1)
  params:set("rec", 1)
  if pget("rec", 0) ~= 1 then
    -- the arm was refused; its own words stay on the screen. One that waits
    -- for the UNDO copy is called off: a plain take must not start later
    -- in the autosample's place
    if C.arm_waiting then
      C.arm_waiting = false
      say("AUTO: KEEPING UNDO, AGAIN", "AUTOSAMPLE: the UNDO copy is still being written, press again")
    end
    restore({ saved = saved })
    return
  end
  run = {
    dev = dev, ch = int("as_ch", 1), vel = int("as_vel", 100),
    hold = pget("as_hold", 1), tail = pget("as_tail", 1),
    decay = decay_mode(), floor = pget("as_floor", 0.01),
    notes = notes, sent = {}, i = 0, on = nil, off_at = nil, quiet_at = nil,
    track = int("track_sel", 1), arm = C.rec_arm_phase or 0,
    t0 = now(), due = LEAD, saved = saved, room = room,
    secs = secs, peak = 0, quiet = 0,
  }
  C.auto_prog = 0
  say("AUTO: REC " .. #notes .. " NOTES", string.format(
    "AUTOSAMPLE: %d notes, %s to %s, on port %d channel %d, %s, at least %.1f s",
    #notes, note_name(notes[1]), note_name(notes[#notes]), port, run.ch,
    WAITS[run.decay and 2 or 1], secs))
end

-- DECAY: has the last note died away? The level written must stay under the
-- floor for QUIET seconds; `as_tail` after the note off is the longest wait.
local function decayed(r, t)
  if t - r.off_at >= r.tail then return true end
  if (C.rec_amp or 0) >= r.floor then
    r.quiet_at = nil
    return false
  end
  r.quiet_at = r.quiet_at or t
  return t - r.quiet_at >= QUIET
end

-- once a frame
function M.tick()
  local r = run
  if not r then
    -- the save holds its say as the pass does
    if saving then C.take_msg_at, C.say_at = C.frame, C.frame end
    return
  end
  -- anything else that ends the take ends the pass
  if pget("rec", 0) ~= 1 or pget("stop_all", 0) == 1 or int("track_sel", 1) ~= r.track then
    abort("AUTO: STOPPED", "AUTOSAMPLE stopped: the take was stopped or moved")
    return
  end
  C.take_msg_at, C.say_at = C.frame, C.frame   -- the progress stays in the say
  -- (a hair forward: frames counted in seconds must not miss a due time
  -- by a rounding of the division)
  local t = now() - r.t0 + 1e-6
  local room = r.room
  -- how far the pass is: by the clock in TIME, by the notes in DECAY
  C.auto_prog = min(1, r.decay and (r.i / #r.notes) or (t / r.secs))
  if (C.rec_amp or 0) > r.peak then r.peak = C.rec_amp end
  -- the lead, before the first note: what the input holds is its noise
  if r.i == 0 and C.rec_amp then r.noise = max(r.noise or 0, C.rec_amp) end
  if t >= room then finish(t); return end
  if r.on then
    if t < r.due then return end
    note_off(r)
    -- (a time kept for later is kept without the hair, or the next
    -- comparison carries it on both sides and misses by a rounding again)
    r.off_at, r.quiet_at = t - 1e-6, nil
    r.due = r.due + r.tail
    return
  end
  if r.i > 0 then
    if r.decay then
      if not decayed(r, t) then return end
    elseif t < r.due then
      return
    end
  elseif t < r.due then
    return
  end
  -- the next note, when one is left and its hold fits
  if r.i >= #r.notes or t + r.hold + (r.decay and QUIET or r.tail) > room then
    finish(t)
    return
  end
  -- the note that just ended: did anything come back? (a hint while the
  -- pass runs. The scan after it counts for good.)
  if r.i == 0 then r.heard = M.heard_level(r.noise) end
  if r.i > 0 and r.peak < r.heard then r.quiet = r.quiet + 1 end
  r.peak = 0
  r.i = r.i + 1
  local note = r.notes[r.i]
  r.dev:note_on(note, r.vel, r.ch)
  r.on = note
  r.sent[r.i] = t
  r.due = t - 1e-6 + r.hold
  local msg = "AUTO " .. r.i .. "/" .. #r.notes .. " " .. note_name(note)
  if r.quiet > 0 and r.quiet == r.i - 1 then msg = msg .. " - NO SOUND"
  elseif r.quiet > 0 then msg = msg .. " - " .. r.quiet .. " SILENT" end
  say(msg)
end

-- a key on the multisample: the slice (0-based) whose note is nearest, and
-- the semitones from that note. A tie takes the lower note.
function M.slice_of(note)
  local ns = C.pad_notes
  local best, bd = 0, math.huge
  for j = 1, #ns do
    local d = abs(note - ns[j])
    if d < bd then best, bd = j - 1, d end
  end
  return best, max(-24, min(24, note - ns[best + 1]))
end

function M.cleanup()
  if run then note_off(run) end
  run = nil
  C.auto_prog = nil
end

function M.init(ctx)
  C = ctx
  pget = ctx.pget
  ctx.auto_word = word
  ctx.msample = M
end

function M.add_params()
  -- (the names read as a list of steps since the 138th change: the ids stay)
  params:add_group("grp_auto", "take - autosample", 14)
  params:add_binary("as_go", "start / stop", "momentary", 0)
  params:set_action("as_go", function(v) if v == 1 then M.start() end end)
  -- the instrument's name is its folder in dust/audio/four. Empty: AUTO-001
  -- and up. (A text param: K3 on it opens norns's text entry)
  params:add_text("as_name", "instrument name", "")
  params:add_option("as_save", "save to disk", { "OFF", "ON" }, 2)
  params:add_option("as_bits", "bit depth (save, export)", { "16", "24", "32 float" }, 2)
  params:add_number("as_port", "midi port", 1, 16, 1)
  params:add_number("as_ch", "midi channel", 1, 16, 1)
  local function fmt_note(p) local v = p:get(); return note_name(v) .. " (" .. v .. ")" end
  params:add_number("as_low", "lowest note", 0, 127, 48, fmt_note)
  params:add_number("as_high", "highest note", 0, 127, 72, fmt_note)
  params:add_number("as_step", "sample every (semitones)", 1, 24, 1)
  params:add_number("as_vel", "velocity", 1, 127, 100)
  params:add_control("as_hold", "note length",
    controlspec.new(0.05, 10, "lin", 0.05, 1.0, "s"))
  params:add_option("as_wait", "next note after", WAITS, 1)
  params:add_control("as_tail", "release time",
    controlspec.new(0, 10, "lin", 0.05, 1.0, "s"))
  params:add_control("as_floor", "decay: quiet under",
    controlspec.new(0.001, 0.2, "exp", 0, 0.01, ""))
end

return M
