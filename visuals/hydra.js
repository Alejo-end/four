// four for Hydra, served by visuals/bridge.js at http://127.0.0.1:8080
// (index.html loads this file). Start `node visuals/bridge.js` first.
//
// m   = the latest value of every field the norns sends (see fields.json),
//       with a smoothed copy in s.
// a   = Hydra's own audio analysis. Set the browser's audio input to the
//       RETURN from the norns (see README.md), not to the Ableton output.
//
// The picture is one graded tape. The bed (o4) is the news, toned in the two
// colours of the scene's palette, with fine scanlines, grain and a smear of
// the last frame. A reactive LOOK (o1, o2) is drawn on top in the palette's
// ink: its black is see-through. Track 2 gets a column of its own (o7). The
// tape's faults stay small and come up on a scene change, a flash or a
// freeze. The display (o0 last) is drawn crisp, after the faults.
//
// Which look is chosen by the norns param "visuals look" (PARAMS > visuals
// out). It is stored in presets and in scenes, so a scene can bring its own
// look. AUTO picks one by the page. A change of look is a dissolve, and a
// change of scene glides to that scene's palette.

const WS_URL = "ws://" + (location.host || "127.0.0.1:8080");   // the host that served the page
const m = { page: 1, page_name: "TAKE", scene: 1, look: 1, flash: 0, mode: 5, rec: 0, freeze: 0, beat: 0, tempo: 120,
  env: 0, lfo1: 0.5, lfo2: 0.5, morph: 0, in_l: 0, in_r: 0, out_l: 0, out_r: 0,
  play: 0, rec_phase: 0, win_start: 0, win_end: 1, size: 0.5, density: 0.5,
  spread: 0.5, jitter: 0, pitch: 0.5, cutoff: 1, resonance: 0, drive: 0,
  dry_wet: 0.5, delay_mix: 0, rev_mix: 0,
  // track 2 (four only; mangler never sends these, so the layer stays dark)
  t2_on: 0, t2_mode: 1, t2_level: 1, t2_play: 0, t2_win_start: 0, t2_win_end: 1,
  t2_size: 0.5, t2_density: 0.5, t2_pitch: 0.5, t2_cutoff: 1,
  // the four tracks, for the strip in the display (four only)
  focus: 1, t3_mode: 1, t4_mode: 1, lvl1: 0, lvl2: 0, lvl3: 0, lvl4: 0, mrec: 0, mplay: 0 };
const s = Object.assign({}, m);          // smoothed copy
let flash = 0, linked = false, lastMsg = 0;
// a page opened over the network has no audio input (the browser gives a
// microphone only to a secure page). The page on the computer with the norns
// return sends its four audio bands through the bridge, 20 times a second,
// and every other page reacts to those instead.
const HAS_AUDIO = window.isSecureContext;
const farFft = [0, 0, 0, 0];
let farAt = 0;
let otText = "", otAt = 0;                    // the last MIDI event, for the display
let sceneDir = 0, sceneAt = 0, pageAt = 0;   // for the display: FF, REW and the page name

// ---- the link, with its own reconnect --------------------------------------
let sock = null;
function connect() {
  const ws = new WebSocket(WS_URL);
  sock = ws;
  ws.onopen = () => { linked = true; };
  ws.onmessage = (e) => {
    lastMsg = Date.now();
    const j = JSON.parse(e.data);
    if (j.ev) { onEvent(j.ev, j.a || []); return; }
    if (j.fft) { if (!HAS_AUDIO) { for (let i = 0; i < 4; i++) farFft[i] = +j.fft[i] || 0; farAt = Date.now(); } return; }
    if (j.state) Object.assign(m, j.state);
    else if (j.k in m) {
      if (j.k === "scene" && j.v !== m.scene) {            // a scene change
        flash = 1; sceneDir = j.v > m.scene ? 1 : -1; sceneAt = Date.now();
      }
      if (j.k === "page" && j.v !== m.page) { flash = Math.max(flash, 0.35); pageAt = Date.now(); }
      m[j.k] = j.v;
    }
  };
  ws.onclose = () => { linked = false; setTimeout(connect, 1000); };
  ws.onerror = () => ws.close();
}
connect();

// solid(r, g, b, a) adds and multiplies all four channels, so a grey level
// is solid(x, x, x, 1), never solid(1, 1, 1, x)
const grey = (f) => solid(f, f, f, 1);
// Hydra makes no `a` when it detects no audio (a page opened over the
// network). Without this stand-in, a.setBins threw and the whole page stopped
// right here: connected to the bridge, drawing nothing.
if (typeof a === "undefined" || !a || !a.setBins) {
  window.a = { fft: [0, 0, 0, 0], setBins() {}, setSmooth() {}, setScale() {}, setCutoff() {} };
}
a.setBins(4); a.setSmooth(0.8); a.setScale(6); a.setCutoff(1);
// band i of the return audio: this page's own, or the one sent from the page
// that hears it (silence if that page has been quiet for a second)
const fftBand = (i) => HAS_AUDIO ? a.fft[i] : (Date.now() - farAt < 1000 ? farFft[i] : 0);
const hz = () => fftBand(0) + fftBand(1);       // low half of the return audio
if (HAS_AUDIO) setInterval(() => {
  if (sock && sock.readyState === 1)
    sock.send(JSON.stringify({ fft: [0, 1, 2, 3].map((i) => +(a.fft[i] || 0).toFixed(3)) }));
}, 50);

// ---- the palettes -------------------------------------------------------------
// One per scene slot. s = the shadow and l = the light of the toned news,
// i = the ink the looks and the display are drawn in, k = the accent (the
// playhead, the focus track). The picture glides to the scene's palette.
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);
const PALETTES = [
  { s: "#0f1519", l: "#efe2c6", i: "#f3dcae", k: "#eea24a" },   // 1 faded kodak
  { s: "#160f1f", l: "#eed4cf", i: "#f4bcae", k: "#e0675a" },   // 2 dusk
  { s: "#061619", l: "#d9eee5", i: "#a9e2d5", k: "#43b9a8" },   // 3 sea
  { s: "#1a0d05", l: "#ffd9a2", i: "#ffc679", k: "#ff8b2c" },   // 4 sodium
  { s: "#0a1021", l: "#dfeaff", i: "#bcd6ff", k: "#6b9dff" },   // 5 ice
  { s: "#0d1409", l: "#e6ebc6", i: "#d3e38f", k: "#a1c43c" },   // 6 moss
  { s: "#1a0a12", l: "#ffe1e9", i: "#ffb6cb", k: "#ff5d8c" },   // 7 rose
  { s: "#0b0b0b", l: "#ecebe6", i: "#ffffff", k: "#ff4b3a" },   // 8 silver
].map((p) => ({ s: hex(p.s), l: hex(p.l), i: hex(p.i), k: hex(p.k) }));
const palOf = (n) => PALETTES[((Math.round(n) || 1) - 1 + 8) % 8];
const P = JSON.parse(JSON.stringify(palOf(m.scene)));   // the palette on screen, eased
const pc = (key, i) => () => P[key][i];
// tint a chain (white becomes the colour of P[key])
const tint = (c, key) => c.color(pc(key, 0), pc(key, 1), pc(key, 2), 1);
// tone a chain in two colours: its black becomes the shadow, its white the light
const duo = (c) => c.saturate(0)
  .color(() => P.l[0] - P.s[0], () => P.l[1] - P.s[1], () => P.l[2] - P.s[2], 1)
  .add(solid(pc("s", 0), pc("s", 1), pc("s", 2), 0));
const REC_RED = [1, 0.29, 0.24];

// the news picture, or a slow toned drift when there is none
const vid = document.getElementById("news");
const HAVE_VIDEO = !!(vid && vid.dataset.on === "1");
if (HAVE_VIDEO) s0.init({ src: vid });
// the news is zoomed a little, so its ticker falls below the display
const newsPic = () => HAVE_VIDEO ? src(s0).scale(1.08, 1, 1, 0.5, 0.56)
  : noise(1.2, 0.02).add(osc(2, 0.01, 0).rotate(0.6), 0.3).brightness(-0.15);

// the screen is 16:9: this squeezes x so a circle stays round
const AR = 1080 / 1920;
// thin outline of a polygon (hydra has no stroke: a shape less a smaller one)
const outline = (sides, r, w) => shape(sides, r, 0.004).diff(shape(sides, () => (typeof r === "function" ? r() : r) - w, 0.004));

// ---- the looks --------------------------------------------------------------
// Each takes the buffer it will be drawn into (for feedback) and returns a
// chain. Index = the option number of "visuals look" on the norns, in this
// order. AUTO is 1 and is not a look of its own. They are one family: thin
// lines and soft light, in the palette's ink, the accent only for the head.
const NAMES = ["AUTO", "BARS", "FILTER", "SHAPES", "RINGS", "MOSAIC", "TUNNEL", "WAVES", "FACETS"];
const AUTO_BY_PAGE = { TAKE: 5, VOICE: 2, TAPE: 5, LAYERS: 5, PADS: 2,
  FILTER: 3, EFFECT: 3, MIX: 3, DELAY: 7, REVERB: 7, MOTION: 8, SCENE: 4,
  TRACK2: 2, TRACKS: 4 };   // four: its track pages

const LOOKS = {
  // BARS: the grains as thin columns of light. density = how many, size =
  // how thick, jitter = how unsteady, the input = how tall.
  2: (self) => src(self).mult(grey(0.8)).add(tint(
    osc(() => 80 + s.density * 320, 0.004, 0)
      .thresh(() => 0.82 + (1 - s.size) * 0.15, 0.02)
      .modulateScrollX(noise(() => 2 + s.jitter * 10, 0.2), () => s.jitter * 0.01)
      .mult(shape(4, 1, 0.6).scale(1, 1.6, () => 0.25 + s.env * 0.5 + hz() * 0.2)), "i"), 0.5),

  // FILTER: the take as a strip. The window is a faint band with fine
  // edges, the playhead a beam in the accent. The cutoff opens the beam, the
  // resonance brightens its core, the delay mix lengthens its trail.
  3: (self) => src(self).mult(grey(() => 0.8 + s.delay_mix * 0.17))
    .add(tint(shape(4, 1, 0.001)
      .scale(1, () => Math.max(0.004, s.win_end - s.win_start), 1)
      .scrollX(() => 0.5 - (s.win_start + s.win_end) / 2), "i"), 0.05)
    .add(tint(shape(4, 1, 0.001).scale(1, 0.002, 1).scrollX(() => 0.5 - s.win_start), "i"), 0.5)
    .add(tint(shape(4, 1, 0.001).scale(1, 0.002, 1).scrollX(() => 0.5 - s.win_end), "i"), 0.5)
    .add(tint(shape(4, 1, 1).scale(1, () => 0.01 + s.cutoff * 0.05, 1).scrollX(() => 0.5 - s.play), "k"), 0.12)
    .add(tint(shape(4, 1, 0.001).scale(1, 0.003, 1).scrollX(() => 0.5 - s.play), "k"), () => 0.6 + s.resonance * 0.4),

  // SHAPES: one polygon, its sides from the scene, its size from the morph,
  // turned by the first lfo. It leaves echoes that grow outwards.
  4: (self) => src(self).scale(1.03).mult(grey(0.84))
    .add(tint(outline(() => 3 + s.scene, () => 0.2 + s.morph * 0.25 + s.env * 0.06, 0.005)
      .rotate(() => s.lfo1 * 6.283).scale(1, AR, 1), "i"), 0.9),

  // RINGS: fine rings from the middle that breathe with the input.
  // density = how many, size = how thick.
  5: () => tint(osc(() => 50 + s.density * 150, -0.02, 0)
    .kaleid(200)
    .thresh(() => 0.9 + (1 - s.size) * 0.08, 0.02)
    .scale(() => 0.9 + s.env * 0.25 + hz() * 0.08)
    .mult(shape(100, 0.55, 0.5))
    .scale(1, AR, 1), "i"),

  // MOSAIC: the news in toned tiles with fine gaps. density = the tile size,
  // the low end of the return audio lifts the light.
  6: () => duo(newsPic().pixelate(() => 16 + s.density * 64, () => 9 + s.density * 36).contrast(1.25))
    .mult(shape(4, 0.82, 0.05).repeat(() => 16 + s.density * 64, () => 9 + s.density * 36))
    .brightness(() => hz() * 0.15 - 0.05),

  // TUNNEL: a square frame that falls inwards through itself. The lfos
  // steer the turn, the input pushes a new frame out.
  7: (self) => src(self).scale(() => 0.94 - s.lfo1 * 0.02).rotate(() => (s.lfo2 - 0.5) * 0.05).mult(grey(0.86))
    .add(tint(outline(4, () => 0.5 + s.env * 0.12, 0.004).rotate(() => time * 0.04).scale(1, AR, 1), "i"), 0.8),

  // WAVES: fine lines that ripple like a scope. The input bends them, the
  // playhead scrolls them, they fade to the edges.
  8: () => tint(osc(() => 90 + s.density * 200, 0.03, 0)
    .rotate(1.5708)
    .modulate(osc(2.5, 0.05, 0).rotate(1.5708), () => 0.05 + s.env * 0.4)
    .modulate(noise(2, 0.08), () => 0.02 + s.jitter * 0.15)
    .thresh(0.95, 0.015)
    .scrollY(() => s.play)
    .mult(shape(4, 0.9, 0.5).scale(1, 1.2, 1)), "i"),

  // FACETS: the news as flat toned shards. density = how many, size = how
  // far they slide, the second lfo = how fast they drift.
  9: () => duo(newsPic()
    .modulate(voronoi(() => 4 + s.density * 10, () => 0.03 + s.lfo2 * 0.12, 0), () => 0.04 + s.size * 0.16)
    .posterize(() => 6 - s.size * 2, 0.9)
    .contrast(1.2))
    .brightness(() => hz() * 0.08 - 0.03),
};

const nowLook = () => m.look > 1 ? Math.round(m.look) : (AUTO_BY_PAGE[m.page_name] ?? 5);

// two buffers, one showing and one filling: a change of look is built into
// the idle one and dissolved in
const bufs = [o1, o2];
const wb = [1, 0];
let ci = 0, curLook = nowLook(), trans = null;
const build = (i, look) => (LOOKS[look] || LOOKS[5])(bufs[i]).out(bufs[i]);
build(0, curLook);
const ease = (t) => t * t * (3 - 2 * t);

const PAGE_ID = Math.random().toString(36).slice(2, 8);
let frames = 0;
update = () => {
  frames++;
  for (const k in s) if (typeof m[k] === "number") s[k] += (m[k] - s[k]) * 0.15;
  const goal = palOf(m.scene);
  for (const key of ["s", "l", "i", "k"]) for (let c = 0; c < 3; c++) P[key][c] += (goal[key][c] - P[key][c]) * 0.04;
  const want = nowLook();
  if (!trans && want !== curLook) {
    build(1 - ci, want);
    trans = { to: want, t: 0 };
  }
  if (trans) {
    trans.t = Math.min(1, trans.t + 0.025);
    wb[ci] = 1 - ease(trans.t);
    wb[1 - ci] = ease(trans.t);
    if (trans.t >= 1) { ci = 1 - ci; curLook = trans.to; trans = null; }
  }
  flash *= 0.93;
  if (m.flash > 0.5) flash = Math.min(1.5, flash + 0.25);   // the FLASH pad on the grid: held, it keeps hitting
};

// the looks go to o5, each buffer scaled by its weight; a freeze holds the
// picture a little closer
src(o1).mult(grey(() => wb[0]))
  .add(src(o2).mult(grey(() => wb[1])))
  .scale(() => 1 - m.freeze * 0.02)
  .out(o5);

// track 2's layer, in o7 (four): a second voice gets a second mark. Its
// head is a dashed line in the accent; the dashes run faster with its
// density. It fades in when track 2 sounds and out when
// it stops, over the look and under the display.
src(o7).mult(grey(0.75))
  .add(tint(shape(4, 1, 0.001).scale(1, 0.0022, 1)
      .mult(osc(120, () => 0.05 + s.t2_density * 0.3, 0).rotate(1.5708).thresh(0.5, 0.02))
      .scrollX(() => 0.5 - s.t2_play), "k")
    .mult(grey(() => s.t2_on * Math.min(1, s.t2_level))), 0.6)
  .out(o7);

// the bed, in o4: the news toned in the palette, a touch of its own colour
// left in, a slow wobble, fine scanlines and grain, a smear of the last
// frame, and a warm leak of light that drifts along the edge
const scan = () => osc(540, 0, 0).rotate(1.5708).color(0.06, 0.06, 0.06, 0).add(solid(0.94, 0.94, 0.94, 1));
const leak = () => tint(shape(100, 0.5, 0.9).scale(1, 0.6, 1.4)
  .scrollX(() => 0.55 * Math.sin(time * 0.05) + (s.lfo2 - 0.5) * 0.2).scrollY(0.35), "k");
duo(newsPic().contrast(1.15))
  .blend(newsPic().saturate(0.5).contrast(1.1), 0.25)
  .modulate(noise(1.6, 0.04), () => 0.0015 + s.lfo1 * 0.002)
  .add(leak(), () => 0.1 + s.rev_mix * 0.1)
  .mult(grey(() => 0.72 + hz() * 0.05))
  .mult(scan())
  .add(noise(800, 2).color(0.025, 0.025, 0.025, 0))
  .blend(src(o4), 0.3)
  .out(o4);

// ---- the display ---------------------------------------------------------------
// The tape's own marks, drawn crisp on a canvas and laid over the picture
// after its faults: the transport, a counter, the source and the date, the
// four tracks, the look and the scene, and the page name when it changes.
const W = 1920, H = 1080, MG = 84;
const FONT = '"IBM Plex Mono", "Courier New", monospace';
const osd = document.createElement("canvas");
osd.width = W; osd.height = H;
const ox = osd.getContext("2d");
const t0 = Date.now();
const MODES = ["OFF", "GRAIN", "WARP", "PV", "PLAY", "CLOUD", "LIVE"];
const pad2 = (n) => String(n).padStart(2, "0");
const MONTHS = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
const rgba = (c, al) => "rgba(" + c.map((v) => Math.round(Math.max(0, Math.min(1, v)) * 255)).join(",") + "," + al + ")";
// how much a passing message shows: in fast, held, then out slowly
const fadeOf = (since, hold) => {
  const t = Date.now() - since;
  if (t < 0 || t > hold + 700) return 0;
  return Math.min(1, t / 160) * (t > hold ? 1 - (t - hold) / 700 : 1);
};
function put(txt, x, y, o) {
  o = o || {};
  const size = o.size || 30;
  ox.font = (o.weight || 500) + " " + size + "px " + FONT;
  ox.letterSpacing = Math.round((o.track ?? 0.08) * size) + "px";
  ox.textAlign = o.align || "left";
  ox.textBaseline = o.base || "alphabetic";
  ox.fillStyle = rgba(o.color || P.i, o.alpha ?? 1);
  ox.fillText(txt, x, y);
  return ox.measureText(txt).width;
}
// the transport marks, drawn rather than typed, so they look the same in any font
function mark(kind, x, y, sz, col, al) {
  ox.fillStyle = rgba(col, al);
  ox.beginPath();
  const tri = (dx) => { ox.moveTo(x + dx, y - sz / 2); ox.lineTo(x + dx + sz * 0.8, y); ox.lineTo(x + dx, y + sz / 2); ox.closePath(); };
  const back = (dx) => { ox.moveTo(x + dx + sz * 0.8, y - sz / 2); ox.lineTo(x + dx, y); ox.lineTo(x + dx + sz * 0.8, y + sz / 2); ox.closePath(); };
  if (kind === "rec") ox.arc(x + sz / 2, y, sz / 2, 0, 6.2832);
  else if (kind === "play") tri(0);
  else if (kind === "ff") { tri(0); tri(sz * 0.75); }
  else if (kind === "rew") { back(0); back(sz * 0.75); }
  else if (kind === "pause") { ox.rect(x, y - sz / 2, sz * 0.28, sz); ox.rect(x + sz * 0.5, y - sz / 2, sz * 0.28, sz); }
  ox.fill();
  return kind === "ff" || kind === "rew" ? sz * 1.6 : sz;
}
function drawOsd() {
  ox.clearRect(0, 0, W, H);
  ox.shadowColor = "rgba(0,0,0,0.55)"; ox.shadowBlur = 12; ox.shadowOffsetY = 2;
  const now = Date.now();
  const el = Math.floor((now - t0) / 1000);
  const d = new Date();
  const recent = now - sceneAt < 1400;
  const top = MG + 30;

  // top left: the transport
  let kind = "play", label = "PLAY", col = P.i;
  if (m.rec) { kind = "rec"; label = "REC"; col = REC_RED; }
  else if (m.freeze) { kind = "pause"; label = "PAUSE"; }
  else if (recent && sceneDir > 0) { kind = "ff"; label = "FF"; }
  else if (recent && sceneDir < 0) { kind = "rew"; label = "REW"; }
  const al = m.rec ? 0.55 + 0.45 * Math.cos(now / 300) : 1;
  const w = mark(kind, MG, top - 13, 30, col, al);
  put(label, MG + w + 18, top, { size: 40, weight: 600, color: col });
  // under it: the tempo, with a dot on the beat
  const tw = put(Math.round(m.tempo || 0) + " BPM", MG, top + 44, { size: 22, alpha: 0.7 });
  ox.fillStyle = rgba(P.k, 0.25 + 0.75 * Math.pow(1 - (m.beat || 0), 4));
  ox.beginPath(); ox.arc(MG + tw + 14, top + 36, 6, 0, 6.2832); ox.fill();
  if (m.mrec || m.mplay) put(m.mrec ? "MOTION REC" : "MOTION", MG + tw + 36, top + 44, { size: 22, alpha: 0.7, color: m.mrec ? REC_RED : P.i });

  // top right: the counter and the source
  put("SP " + Math.floor(el / 3600) + ":" + pad2(Math.floor(el / 60) % 60) + ":" + pad2(el % 60), W - MG, top, { size: 40, weight: 600, align: "right", track: 0.04 });
  put(((window.NEWS && window.NEWS.name) || "NO SOURCE"), W - MG, top + 44, { size: 22, alpha: 0.7, align: "right" });

  // bottom left: the four tracks, then the look and the scene
  const modes = [m.mode, m.t2_mode, m.t3_mode, m.t4_mode];
  const lv = [s.lvl1, s.lvl2, s.lvl3, s.lvl4];
  const rowH = 34, y0 = H - MG - 70 - rowH * 3;
  for (let i = 0; i < 4; i++) {
    const y = y0 + i * rowH;
    const mode = MODES[Math.round(modes[i] || 1) - 1] || "";
    const on = mode !== "OFF" && mode !== "";
    const foc = Math.round(m.focus) === i + 1;
    const c = foc ? P.k : P.i;
    put(String(i + 1), MG, y, { size: 20, weight: 600, color: c, alpha: on || foc ? 1 : 0.45 });
    put(mode, MG + 32, y, { size: 20, color: c, alpha: on ? 0.9 : 0.4 });
    ox.shadowBlur = 0;
    ox.fillStyle = rgba(P.i, 0.18); ox.fillRect(MG + 150, y - 9, 200, 3);
    ox.fillStyle = rgba(c, on ? 0.9 : 0.3); ox.fillRect(MG + 150, y - 9, 200 * Math.max(0, Math.min(1, lv[i] || 0)), 3);
    ox.shadowBlur = 12;
  }
  put(NAMES[nowLook() - 1] + (m.look > 1 ? "" : " (AUTO)") + "   SCENE " + m.scene, MG, H - MG, { size: 26, weight: 600 });

  // bottom right: the date
  put(MONTHS[d.getMonth()] + " " + pad2(d.getDate()) + " " + d.getFullYear(), W - MG, H - MG, { size: 26, weight: 600, align: "right" });

  // the middle: the page name when it changes, the last MIDI event, and the
  // link, only when something is wrong
  const pf = fadeOf(pageAt, 1300);
  if (pf > 0) {
    const pw = put(String(m.page_name), W / 2, H / 2 + 22, { size: 64, weight: 600, align: "center", track: 0.3, alpha: pf });
    ox.fillStyle = rgba(P.i, pf * 0.6);
    ox.fillRect(W / 2 - pw / 2 - 110, H / 2, 80, 2);
    ox.fillRect(W / 2 + pw / 2 + 30, H / 2, 80, 2);
  }
  const of = fadeOf(otAt, 1200);
  if (of > 0) put(otText, W / 2, H / 2 + (pf > 0 ? 96 : 22), { size: 30, align: "center", alpha: of * 0.85, track: 0.2 });
  if (now - lastMsg > 4000)
    put(linked ? "WAITING FOR THE NORNS" : "NO BRIDGE", W / 2, H / 2 - 60, { size: 30, align: "center", track: 0.2, alpha: 0.6 + 0.4 * Math.cos(now / 500) });
}
drawOsd();
setInterval(drawOsd, 50);
if (document.fonts && document.fonts.load) document.fonts.load("600 40px " + FONT).then(drawOsd, () => {});
s1.init({ src: osd, dynamic: true });

// ---- the doodles ---------------------------------------------------------------
// Drawings that draw themselves in and fade, and the words of a sampler's
// screen that type themselves out. They come ONLY from a played event: the
// Octatrack (or any MIDI source on the norns) makes them. A note draws a
// shape (the track picks the column, the colour and the kind; the pitch picks
// the height; the velocity the size), a program change types the pattern (A01
// to H16), a CC types its number and value, start and stop type PLAY and
// STOP. With no MIDI, nothing is drawn: the looks and the tape do the moving.
// The canvas is full HD and drawn in a 960 by 540 frame, scaled by two.
const dd = document.createElement("canvas");
dd.width = W; dd.height = H;
const dx = dd.getContext("2d");
dx.scale(W / 960, H / 540);
const actors = [];
const rnd = (a, b) => a + Math.random() * (b - a);
const TAU = Math.PI * 2;
// one colour per track: the palette's ink, its accent, and six mixes of the two
const inkOf = (ch) => {
  const t = [0, 1, 0.5, 0.25, 0.75, 0.15, 0.6, 0.9][(ch - 1) % 8];
  return rgba(P.i.map((v, i) => v + (P.k[i] - v) * t), 1);
};
const KINDS = ["rings", "mesh", "spiral", "burst", "lattice", "scribble"];
let lastCcText = 0;
function addActor(a) {
  a.t = 0;
  if (a.kind === "scribble") a.pts = Array.from({ length: 22 }, () => [rnd(-100, 100), rnd(-100, 100)]);
  if (a.kind === "mesh") {          // a low-poly shard: a ring of uneven points around a centre
    const n = 7 + Math.floor(Math.random() * 4);
    a.pts = Array.from({ length: n }, (_, i) => {
      const ang = (i / n) * TAU + rnd(-0.25, 0.25), r = rnd(0.55, 1);
      return [Math.cos(ang) * r, Math.sin(ang) * r];
    });
    a.core = [rnd(-0.2, 0.2), rnd(-0.2, 0.2)];
  }
  if (a.kind === "burst") a.rays = Array.from({ length: 16 }, (_, i) => [(i / 16) * TAU + rnd(-0.1, 0.1), rnd(0.4, 1)]);
  actors.push(a);
  if (actors.length > 40) actors.shift();
}
function doodle(kind, x, y, size, life, ch) { addActor({ kind, x, y, size, life: life || 360, ch: ch || 1 }); }
function phrase(text, x, y, size, life) { addActor({ kind: "text", x, y, size, life: life || 300, text, ch: 1 }); }
const noteName = (n) => ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"][n % 12] + (Math.floor(n / 12) - 1);

function onEvent(name, a) {
  const now = Date.now();
  if (name === "note") {
    const ch = a[0] | 0, note = a[1] | 0, vel = a[2] | 0;
    const x = 80 + ((ch - 1) % 8) * 100 + rnd(-20, 20);       // the track picks the column
    const y = 540 - 60 - ((note % 48) / 48) * 400;            // the pitch picks the height
    doodle(KINDS[(ch - 1 + (note % 2)) % KINDS.length], x, y, 50 + vel * 0.9, 300, ch);
    if (Math.random() < 0.3) phrase("TRK " + ch + "  " + noteName(note), x, y - 30, 18, 200);
    flash = Math.max(flash, vel / 127 * 0.3);
    otText = "TRK " + ch + "  " + noteName(note); otAt = now;
  } else if (name === "pc") {
    const p = a[1] | 0;
    const pat = String.fromCharCode(65 + Math.floor(p / 16) % 8) + pad2(p % 16 + 1);
    phrase("PTN " + pat, rnd(120, 480), rnd(120, 360), 80, 420);
    flash = 1; sceneDir = 1; sceneAt = now;
    otText = "PTN " + pat; otAt = now;
  } else if (name === "cc") {
    const cc = a[1] | 0, val = a[2] | 0;
    // a knob sends many values: the display shows each, a word is typed at most 4 times a second
    if (now - lastCcText > 250) { lastCcText = now; phrase("CC" + cc + " " + val, rnd(80, 760), rnd(80, 440), 20, 160); }
    otText = "CC" + cc + "  " + val; otAt = now;
  } else if (name === "run") {
    phrase(a[0] ? "PLAY" : "STOP", 400, 250, 80, 300);
    otText = a[0] ? "PLAY" : "STOP"; otAt = now;
  }
}

function drawDoodles() {
  // the old marks fade, they do not vanish
  dx.globalCompositeOperation = "destination-out";
  dx.fillStyle = "rgba(0,0,0,0.05)";
  dx.fillRect(0, 0, 960, 540);
  dx.globalCompositeOperation = "source-over";
  dx.lineCap = "round"; dx.lineJoin = "round";
  for (const d of actors) {
    d.t++;
    const p = ease(Math.min(d.t / 90, 1));                   // the draw-in
    const breathe = 1 + 0.03 * Math.sin(d.t * 0.03);
    const fade = Math.min(1, (d.life - d.t) / 60);            // the fade out at the end
    const R = d.size * 0.5 * breathe;
    dx.globalAlpha = Math.max(0, fade) * 0.8;
    dx.strokeStyle = dx.fillStyle = inkOf(d.ch);
    if (d.kind === "text") {
      dx.font = "600 " + Math.round(d.size) + "px " + FONT;
      dx.letterSpacing = Math.round(d.size * 0.12) + "px";
      dx.textBaseline = "top";
      const n = Math.floor(Math.min(d.t / 40, 1) * d.text.length);
      dx.fillText(d.text.slice(0, n) + (d.t % 40 < 20 && n < d.text.length ? "_" : ""), d.x, d.y);
    } else if (d.kind === "rings") {
      // three rings that close one after another, with tick marks on the outer one
      dx.lineWidth = 1.4;
      for (let i = 0; i < 3; i++) {
        const q = Math.min(1, Math.max(0, p * 1.6 - i * 0.3));
        dx.beginPath(); dx.arc(d.x, d.y, R * (1 - i * 0.28), -1.57, -1.57 + q * TAU); dx.stroke();
      }
      dx.lineWidth = 1;
      for (let i = 0; i < 24 * p; i++) {
        const ang = (i / 24) * TAU + d.t * 0.004;
        dx.beginPath();
        dx.moveTo(d.x + Math.cos(ang) * R * 1.08, d.y + Math.sin(ang) * R * 1.08);
        dx.lineTo(d.x + Math.cos(ang) * R * 1.18, d.y + Math.sin(ang) * R * 1.18); dx.stroke();
      }
    } else if (d.kind === "mesh") {
      // a low-poly shard: a faint fill, the outline, the spokes to the core, a dot on each corner
      const n = d.pts.length, shown = Math.max(2, Math.ceil(p * n));
      dx.lineWidth = 1.4;
      dx.beginPath();
      for (let i = 0; i < shown; i++) {
        const px = d.x + d.pts[i][0] * R, py = d.y + d.pts[i][1] * R;
        if (i === 0) dx.moveTo(px, py); else dx.lineTo(px, py);
      }
      if (p >= 1) dx.closePath();
      dx.globalAlpha *= 0.15; dx.fill(); dx.globalAlpha /= 0.15; dx.stroke();
      dx.lineWidth = 0.7;
      for (let i = 0; i < shown; i++) {
        const px = d.x + d.pts[i][0] * R, py = d.y + d.pts[i][1] * R;
        dx.beginPath(); dx.moveTo(d.x + d.core[0] * R, d.y + d.core[1] * R); dx.lineTo(px, py); dx.stroke();
        dx.fillRect(px - 1.5, py - 1.5, 3, 3);
      }
    } else if (d.kind === "spiral") {
      dx.lineWidth = 1.4; dx.beginPath();
      const turns = 3.2 * p;
      for (let a = 0; a <= turns * TAU; a += 0.12) {
        const r = R * (a / (3.2 * TAU));
        const px = d.x + Math.cos(a + d.t * 0.006) * r, py = d.y + Math.sin(a + d.t * 0.006) * r;
        if (a === 0) dx.moveTo(px, py); else dx.lineTo(px, py);
      }
      dx.stroke();
    } else if (d.kind === "burst") {
      dx.lineWidth = 1.4;
      for (const [ang, len] of d.rays) {
        dx.beginPath();
        dx.moveTo(d.x + Math.cos(ang) * R * 0.25, d.y + Math.sin(ang) * R * 0.25);
        dx.lineTo(d.x + Math.cos(ang) * R * (0.25 + len * 0.9 * p), d.y + Math.sin(ang) * R * (0.25 + len * 0.9 * p));
        dx.stroke();
      }
      dx.beginPath(); dx.arc(d.x, d.y, R * 0.18, 0, TAU); dx.stroke();
    } else if (d.kind === "lattice") {
      // a square of crossing lines, drawn from the left, with a diagonal through it
      dx.lineWidth = 0.8;
      const n = 6, w = R * 1.6;
      for (let i = 0; i <= n * p; i++) {
        const o = (i / n) * w - w / 2;
        dx.beginPath(); dx.moveTo(d.x + o, d.y - w / 2); dx.lineTo(d.x + o, d.y + w / 2); dx.stroke();
        dx.beginPath(); dx.moveTo(d.x - w / 2, d.y + o); dx.lineTo(d.x + w / 2, d.y + o); dx.stroke();
      }
      dx.lineWidth = 1.6;
      dx.beginPath(); dx.moveTo(d.x - w / 2, d.y - w / 2); dx.lineTo(d.x - w / 2 + w * p, d.y - w / 2 + w * p); dx.stroke();
    } else {
      dx.lineWidth = 1.4;
      dx.beginPath();
      const n = 2 + Math.floor(p * (d.pts.length - 2));
      for (let i = 0; i < n; i++) {
        const px = d.x + d.pts[i][0] * breathe * d.size / 100, py = d.y + d.pts[i][1] * breathe * d.size / 100;
        if (i === 0) dx.moveTo(px, py); else dx.lineTo(px, py);
      }
      dx.stroke();
    }
  }
  dx.globalAlpha = 1;
  for (let i = actors.length - 1; i >= 0; i--) if (actors[i].t >= actors[i].life) actors.splice(i, 1);
}
setInterval(drawDoodles, 33);
s2.init({ src: dd, dynamic: true });

// the pulse of the norns clock: 1 on the beat, falling away
const pulse = () => Math.pow(1 - (m.beat || 0), 5);

// ---- the picture, in two steps --------------------------------------------------
// o6: the bed, the look on top of it, track 2's column and the doodles
src(o4).layer(src(o5).luma(0.05, 0.1)).layer(src(o7).luma(0.05, 0.1))
  .layer(src(s2))
  .out(o6);

// o0: the tape's faults, then the display. The colour channels slip apart a
// little (more when the input is loud), a tracking band tears the picture
// on a scene change, a flash or a freeze, the corners fall into shadow, and
// the whole thing breathes on the beat. The display goes on last, so it
// stays sharp. (a Hydra chain changes when you add to it, so every use
// builds its own)
const band = () => osc(1, 0, 0).rotate(1.5708).scrollY(() => time * 0.05).thresh(0.97, 0.01);
const grade = () => src(o6);
const slip = () => 0.001 + s.env * 0.003 + flash * 0.004;
grade().color(1, 0, 0, 1).scrollX(() => slip())
  .add(grade().color(0, 1, 0, 1))
  .add(grade().color(0, 0, 1, 1).scrollX(() => -slip()))
  .modulateScrollX(band(), () => 0.002 + flash * 0.05 + m.freeze * 0.02)
  .add(band().mult(noise(300, 3)), () => 0.02 + flash * 0.1)
  .add(solid(1, 1, 1, 0), () => flash * 0.06)
  .brightness(() => pulse() * 0.025)
  .scale(() => 1 + pulse() * 0.003)
  .mult(shape(100, 1.1, 0.9).scale(1, 0.62, 1.1), 1)
  .layer(src(s1))
  .out(o0);

render(o0);

// a report to the bridge every 5 seconds: what the picture and the sound are
// doing, so that doctor.command (and anyone looking at /status) can tell
// without seeing the screen
setInterval(() => {
  const v = document.getElementById("news");
  const rep = { id: PAGE_ID, t: Date.now(), visible: document.visibilityState === "visible", fps: Math.round(frames / 5), playing: !!(v && !v.paused && v.readyState > 2),
    muted: !!(v && v.muted), vt: v ? +v.currentTime.toFixed(1) : 0,
    src: (window.NEWS && window.NEWS.name) || "none", fails: window.NEWS ? window.NEWS.fails : 0,
    audio: +(fftBand(0) + fftBand(1) + fftBand(2) + fftBand(3)).toFixed(3), has_audio: HAS_AUDIO,
    look: m.look, scene: m.scene, page: m.page_name,
    heap_mb: performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1048576) : null,
    up_s: Math.round((Date.now() - t0) / 1000) };
  frames = 0;
  if (sock && sock.readyState === 1) sock.send(JSON.stringify({ diag: rep }));
  // a page that has grown very large starts again (a few seconds of black)
  if (rep.heap_mb && rep.heap_mb > 700 && rep.up_s > 3600) location.reload();
}, 5000);
