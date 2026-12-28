// probe11: LIVE (mode 6, doc/dev/changelog.md). One score, _live.wav, 4 channels.
// A tone of 437.3 Hz on the input: the ring of 4 s does not hold a whole
// number of its cycles, so the place where the write head meets the oldest
// sample is a step, and before the ring is full it is a step into silence.
// A grain that reads across it clicks. Four LIVE tracks, each with its own
// buffer pair, writer and bus, the whole 4 s buffer as the window:
//   0: pitch 1, grain position 0 (the read as near the head as it may be)
//   1: pitch 2, grain position 0 (grains run into the head unless held off)
//   2: pitch 1, grain position 0.5, scan 0.5 (STRETCH: the read comes round)
//   3: pitch 0.5, grain position 0.3; its ring locks at 6 s (writer rec 0)
// The input fades out at 6.95 s: a locked ring plays on, an open one empties.
// KEEP THIS IN STEP WITH \four_live, \four_live_w and updateLive.
(
var dir = "BENCH_DIR".getenv, tag = "BENCH_TAG".getenv ? "run";
var s = FakeServer(\fake, NetAddr("127.0.0.1", 57998));
var ctx = (server: s, xg: Group.basicNew(s, 1),
    in_b: [Bus.audio(s, 1), Bus.audio(s, 1)], out_b: Bus.audio(s, 2));
Engine_Four.new(ctx, { arg eng;
    var def = { |n| var d = SynthDescLib.global[n]; d.notNil.if({ d.def.asBytes }) };
    var opts = ServerOptions.new.memSize_(262144).numBuffers_(64);
    var syn = [
        SynthDef(\sine2, { |out, freq = 437.3, amp = 0.25| Out.ar(out, SinOsc.ar(freq, 0, Lag.kr(amp, 0.03)) ! 2) }),
        SynthDef(\mono, { |bus, out| Out.ar(out, In.ar(bus, 2).sum * 0.5) })
    ];
    var std = syn.collect({ |d| [0.0, [\d_recv, d.asBytes]] })
        ++ [\four_live, \four_live_w].collect({ |n| [0.0, [\d_recv, def.(n)]] });
    var b = 600, score = [];
    var rows = [[1, 0, 1], [2, 0, 1], [1, 0.5, 0.5], [0.5, 0.3, 1]];
    ("COMMANDS " ++ eng.cmdNames.size).postln;
    ("UGENS four_live " ++ SynthDescLib.global[\four_live].def.children.size).postln;
    ("UGENS four_live_w " ++ SynthDescLib.global[\four_live_w].def.children.size).postln;
    "FOUR_PLUGIN_DIR".getenv.notNil.if({
        opts.ugenPluginsPath = [Platform.resourceDir +/+ "plugins", "FOUR_PLUGIN_DIR".getenv];
    });
    rows.do({ |r, i|
        var bl = 2 * i, br = (2 * i) + 1, wb = 10 + (2 * i), play = 700 + (2 * i);
        score = score ++ [
            [0.0, [\b_alloc, bl, 192000, 1]], [0.0, [\b_alloc, br, 192000, 1]],
            [0.002, [\s_new, \four_live_w, 1100 + i, 1, 0, \buf_l, bl, \buf_r, br,
                \in1, b, \in2, b + 1, \w_bus, wb]],
            [0.003, [\s_new, \four_live, 1200 + i, 1, 0, \buf_l, bl, \buf_r, br,
                \play_bus, play, \phase_out, 30 + i, \w_bus, wb,
                \pitch, r[0], \clouds_pos, r[1], \scan, r[2], \spread, 0]],
            [0.004, [\s_new, \mono, 1300 + i, 1, 0, \bus, play, \out, i]]
        ];
    });
    score = std ++ score ++ [
        [0.001, [\s_new, \sine2, 1000, 0, 0, \out, b]],
        [6.0, [\n_set, 1103, \rec, 0]],
        [6.95, [\n_set, 1000, \amp, 0]],
        [7.2, [\n_free, 1000]],
        [10.0, [\c_set, 0, 0]]
    ];
    score = score.sort({ |a, b| a[0] < b[0] });
    Score(score).recordNRT(dir +/+ tag ++ "_live.osc", dir +/+ tag ++ "_live.wav",
        sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
        options: opts.numOutputBusChannels_(4), duration: 10,
        action: { "done live".postln; "PROBE_DONE".postln; 0.exit });
});
)
