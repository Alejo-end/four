// probe14: LIVE's feedback (the 109th change). Two parts.
// 1. THE WRITER AND A VOICE CHANGE THAT WAITS, with the feedback at 0.5 (in
//    sclang, no audio): probe12's six voice changes. The feedback must not be
//    a reason for a writer to live. Each line says whether track 1 has one.
// 2. ONE SCORE, _fb.wav, 7 channels, 120 s. Five LIVE tracks, each with its
//    own buffer pair, writer and bus; the writer reads the drone's own bus
//    (fb_bus), as updateLive sets it. A tone of 437.3 Hz on the input.
//   0, 1: fb 1, the tone for 2 s then 118 s of silence (the drone's bus, L R)
//   2:    fb 0.5, the same input (the sum of the bus)
//   3:    fb 0, the same input
//   4:    fb 0.7, probe11's row 0: the tone to 6.95 s, pitch 1, grain position 0
//   5:    fb from 0 to 1 at 3 s while the tone plays (a glide of 20 ms)
//   6:    the input alone (the tone of 2 s), for reference
// It prints COMMANDS and the UGens of the writer.
// KEEP THIS IN STEP WITH \four_live, \four_live_w and updateLive.
(
var dir = "BENCH_DIR".getenv, tag = "BENCH_TAG".getenv ? "run";
var s = FakeServer(\fake, NetAddr("127.0.0.1", 57998));
var ctx = (server: s, xg: Group.basicNew(s, 1),
    in_b: [Bus.audio(s, 1), Bus.audio(s, 1)], out_b: Bus.audio(s, 2));
Engine_Four.new(ctx, { arg eng;
    var def = { |n| var d = SynthDescLib.global[n]; d.notNil.if({ d.def.asBytes }) };
    var opts = ServerOptions.new.memSize_(262144).numBuffers_(64);
    var w = { eng.instVarAt(\liveW)[0].notNil };
    var fz = { |v| eng.playParams[\pv_freeze] = v; eng.updateLive(0) };
    var say = { |what| ("LIVE fb writer " ++ what ++ ": " ++ w.value).postln };
    ("COMMANDS " ++ eng.cmdNames.size).postln;
    ("UGENS four_live_w " ++ SynthDescLib.global[\four_live_w].def.children.size).postln;
    "FOUR_PLUGIN_DIR".getenv.notNil.if({
        opts.ugenPluginsPath = [Platform.resourceDir +/+ "plugins", "FOUR_PLUGIN_DIR".getenv];
    });
    fork {
        var syn, std, score = [];
        // [clouds_fb, input bus, pitch, clouds_pos, output channel(s)]
        var rows = [[1, 600, 1, 0.5, [0, 1]], [0.5, 600, 1, 0.5, [2]], [0, 600, 1, 0.5, [3]],
            [0.7, 610, 1, 0, [4]], [0, 610, 1, 0.5, [5]]];
        0.5.wait;
        eng.playParams[\clouds_fb] = 0.5;
        eng.playParams[\size] = 0.8;
        eng.setMode(4); 1.0.wait;
        fz.(1); eng.setMode(6);
        say.("entering LIVE locked");
        0.1.wait;
        eng.setMode(4); fz.(0);
        say.("just after leaving a locked LIVE");
        0.2.wait; say.("200 ms after leaving a locked LIVE");
        0.5.wait; say.("700 ms after leaving a locked LIVE");
        eng.setMode(6); 1.0.wait;
        say.("once an open LIVE plays");
        eng.setMode(4);
        say.("just after leaving an open LIVE");
        1.0.wait;

        syn = [
            SynthDef(\tone14, { |out, len = 2|
                Out.ar(out, SinOsc.ar(437.3, 0, 0.25 * EnvGen.ar(Env([1, 1, 0], [len, 0.03]))) ! 2) }),
            SynthDef(\copy14, { |bus, out| Out.ar(out, In.ar(bus, 2)) }),
            SynthDef(\mono14, { |bus, out| Out.ar(out, In.ar(bus, 2).sum * 0.5) })
        ];
        std = syn.collect({ |d| [0.0, [\d_recv, d.asBytes]] })
            ++ [\four_live, \four_live_w].collect({ |n| [0.0, [\d_recv, def.(n)]] });
        rows.do({ |r, i|
            var bl = 2 * i, br = (2 * i) + 1, wb = 10 + (2 * i), play = 700 + (2 * i);
            score = score ++ [
                [0.0, [\b_alloc, bl, 192000, 1]], [0.0, [\b_alloc, br, 192000, 1]],
                [0.002, [\s_new, \four_live_w, 1100 + i, 1, 0, \buf_l, bl, \buf_r, br,
                    \in1, r[1], \in2, r[1] + 1, \w_bus, wb, \fb_bus, play, \clouds_fb, r[0]]],
                [0.003, [\s_new, \four_live, 1200 + i, 1, 0, \buf_l, bl, \buf_r, br,
                    \play_bus, play, \phase_out, 30 + i, \w_bus, wb,
                    \pitch, r[2], \clouds_pos, r[3]]],
                (r[4].size == 2).if({
                    [0.004, [\s_new, \copy14, 1300 + i, 1, 0, \bus, play, \out, r[4][0]]]
                }, {
                    [0.004, [\s_new, \mono14, 1300 + i, 1, 0, \bus, play, \out, r[4][0]]]
                })
            ];
        });
        score = std ++ score ++ [
            [0.001, [\s_new, \tone14, 1000, 0, 0, \out, 600, \len, 2]],
            [0.001, [\s_new, \tone14, 1001, 0, 0, \out, 610, \len, 6.95]],
            [0.005, [\s_new, \mono14, 1399, 1, 0, \bus, 600, \out, 6]],
            [3.0, [\n_set, 1104, \clouds_fb, 1]],
            [120.0, [\c_set, 0, 0]]
        ];
        score = score.sort({ |a, b| a[0] < b[0] });
        Score(score).recordNRT(dir +/+ tag ++ "_fb.osc", dir +/+ tag ++ "_fb.wav",
            sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
            options: opts.numOutputBusChannels_(7), duration: 120,
            action: { "done fb".postln; "PROBE_DONE".postln; 0.exit });
    };
});
)
