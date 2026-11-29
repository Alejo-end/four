// probe12: LIVE's review fixes (the ninetieth change). Two parts.
// 1. THE WRITER AND A VOICE CHANGE THAT WAITS (in sclang, no audio). A voice
//    change that doubles a drone waits for the crossfade (whenFree). The script
//    sends the unlock right after it, and the engine made a writer while the
//    old voice was still LIVE: it wrote the input over the take. Each line
//    says whether track 1 has a writer.
// 2. ONE SCORE, _r.wav, 4 channels, a sweep of 900 Hz a second on the input
//    (300 Hz at 0 s). The output's frequency says how far behind the input the
//    read is. Writer before drone, as updateLive puts it (addToHead).
//   0: ring 4 s, grain position 0.5 (1.0 s), open from 0, locked from 3.0 to
//      4.3 s, then open again: the read is 1.0 s behind again
//   1: the same, the drone from 0 and its ring first open at 1.5 s
//   2: ring 0.5 s, grain position 0.3, density 113.7: a grain born in the
//      block where the ring wraps read from anywhere (the K2A ramp)
//   3: the same at density 131.1
// KEEP THIS IN STEP WITH \four_live, \four_live_w, updateLive and setMode.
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
    var say = { |what| ("LIVE writer " ++ what ++ ": " ++ w.value).postln };
    ("COMMANDS " ++ eng.cmdNames.size).postln;
    "FOUR_PLUGIN_DIR".getenv.notNil.if({
        opts.ugenPluginsPath = [Platform.resourceDir +/+ "plugins", "FOUR_PLUGIN_DIR".getenv];
    });
    fork {
        var syn, std, b = 600, score = [];
        var rows = [[1, 0.5, 40, 0.05, 0.002], [1, 0.5, 40, 0.05, 1.5],
            [0.125, 0.3, 113.7, 0.06, 0.002], [0.125, 0.3, 131.1, 0.06, 0.002]];
        0.5.wait;
        // a long grain: the crossfade of a voice change takes 0.4 s
        eng.playParams[\size] = 0.8;
        eng.setMode(4); 1.0.wait;
        // a track with a take enters LIVE locked: "fz 1, mode 6"
        fz.(1); eng.setMode(6);
        say.("entering LIVE locked");
        0.1.wait;
        // K3 again 100 ms later: "mode 4, fz 0" while the change into LIVE waits
        eng.setMode(4); fz.(0);
        say.("just after leaving a locked LIVE");
        0.2.wait; say.("200 ms after leaving a locked LIVE");
        0.5.wait; say.("700 ms after leaving a locked LIVE");
        // an open LIVE: the writer comes once the voice is LIVE...
        eng.setMode(6); 1.0.wait;
        say.("once an open LIVE plays");
        // ...and stops at once when another voice is asked for
        eng.setMode(4);
        say.("just after leaving an open LIVE");
        1.0.wait;

        syn = [
            SynthDef(\sweep, { |out| Out.ar(out, SinOsc.ar(Line.ar(300, 9300, 10), 0, 0.25) ! 2) }),
            SynthDef(\mono, { |bus, out| Out.ar(out, In.ar(bus, 2).sum * 0.5) })
        ];
        std = syn.collect({ |d| [0.0, [\d_recv, d.asBytes]] })
            ++ [\four_live, \four_live_w].collect({ |n| [0.0, [\d_recv, def.(n)]] });
        // [pos_end, clouds_pos, density, size, the writer's start]
        rows.do({ |r, i|
            var bl = 2 * i, br = (2 * i) + 1, wb = 10 + (2 * i), play = 700 + (2 * i);
            score = score ++ [
                [0.0, [\b_alloc, bl, 192000, 1]], [0.0, [\b_alloc, br, 192000, 1]],
                [0.002, [\s_new, \four_live, 1200 + i, 0, 1, \buf_l, bl, \buf_r, br,
                    \play_bus, play, \phase_out, 30 + i, \w_bus, wb, \pos_end, r[0],
                    \pitch, 1, \clouds_pos, r[1], \scan, 1, \spread, 0,
                    \density, r[2], \size, r[3]]],
                [r[4], [\s_new, \four_live_w, 1100 + i, 0, 1, \buf_l, bl, \buf_r, br,
                    \in1, b, \in2, b + 1, \w_bus, wb, \pos_end, r[0]]],
                [0.005, [\s_new, \mono, 1300 + i, 1, 1, \bus, play, \out, i]]
            ];
        });
        score = std ++ score ++ [
            [0.001, [\s_new, \sweep, 1000, 0, 0, \out, b]],
            [3.0, [\n_set, 1100, \rec, 0]],
            [4.3, [\s_new, \four_live_w, 1150, 0, 1, \buf_l, 0, \buf_r, 1,
                \in1, b, \in2, b + 1, \w_bus, 10, \pos_end, 1]],
            [10.0, [\c_set, 0, 0]]
        ];
        score = score.sort({ |a, b| a[0] < b[0] });
        Score(score).recordNRT(dir +/+ tag ++ "_r.osc", dir +/+ tag ++ "_r.wav",
            sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
            options: opts.numOutputBusChannels_(4), duration: 10,
            action: { "done r".postln; "PROBE_DONE".postln; 0.exit });
    };
});
)
