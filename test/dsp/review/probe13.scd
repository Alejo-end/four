// probe13: the three grain randoms of GRAIN and LIVE (the 108th change).
// One render for each row, one channel each, _<name>.wav. Every render seeds
// the server's random numbers before its material and again before its drone,
// so two renders that differ only in a knob draw the same grains: a knob
// that does nothing gives the same samples.
// GRAIN reads a 4 s buffer pair that a writer fills from 0 to 4 s:
//   up, down: a chirp of 500 to 4000 Hz, grains of 0.25 s at 2 a second,
//             the head standing (scan 0); grain_rev 0 and 1
//   oct:      a tone of 437.3 Hz, OCT, pitch spread 12, grains of 0.5 s
//   lv0, rev, amp: white noise, the default cloud; grain_rev 1, grain_amp 1
// LIVE (probe11's tone and probe12's sweep), grain_rev 1:
//   lp1, lp2: probe11's rows 0 and 1, pitch 1 and 2 at grain position 0
//   lsw:      probe12's row 2, a ring of 0.5 s at density 113.7
// It prints COMMANDS and the UGens of the two defs.
// KEEP THIS IN STEP WITH \four_grain, \four_live, \four_live_w and grainRandoms.
(
var dir = "BENCH_DIR".getenv, tag = "BENCH_TAG".getenv ? "run";
var s = FakeServer(\fake, NetAddr("127.0.0.1", 57998));
var ctx = (server: s, xg: Group.basicNew(s, 1),
    in_b: [Bus.audio(s, 1), Bus.audio(s, 1)], out_b: Bus.audio(s, 2));
Engine_Four.new(ctx, { arg eng;
    var def = { |n| var d = SynthDescLib.global[n]; d.notNil.if({ d.def.asBytes }) };
    var opts = ServerOptions.new.memSize_(262144).numBuffers_(64).numOutputBusChannels_(1);
    var syn = [
        SynthDef(\fill13, { |bl, br, kind = 0|
            var x = Select.ar(kind, [SinOsc.ar(Line.ar(500, 4000, 4), 0, 0.5),
                SinOsc.ar(437.3, 0, 0.5), WhiteNoise.ar(0.3)]);
            RecordBuf.ar(x, bl, loop: 0);
            RecordBuf.ar(x, br, loop: 0, doneAction: 2) }),
        SynthDef(\seed13, { RandSeed.ir(1, 1913); FreeSelf.kr(Impulse.kr(0)) }),
        SynthDef(\sine13, { |out, freq = 437.3, amp = 0.25| Out.ar(out, SinOsc.ar(freq, 0, Lag.kr(amp, 0.03)) ! 2) }),
        SynthDef(\sweep13, { |out| Out.ar(out, SinOsc.ar(Line.ar(300, 9300, 10), 0, 0.25) ! 2) }),
        SynthDef(\mono13, { |bus, out| Out.ar(out, In.ar(bus, 2).sum * 0.5) })
    ];
    var std = syn.collect({ |d| [0.0, [\d_recv, d.asBytes]] })
        ++ [\four_grain, \four_live, \four_live_w].collect({ |n| [0.0, [\d_recv, def.(n)]] })
        ++ [[0.0, [\b_alloc, 20, 45, 1]], [0.0001, [\b_setn, 20, 0, 45] ++ eng.grainScaleRows]]
        ++ [[0.0, [\b_alloc, 0, 192000, 1]], [0.0, [\b_alloc, 1, 192000, 1]]];
    // a GRAIN render: material `kind`, then the drone at 4.2 s with `args`
    var grain = { |kind, args| [
        [0.001, [\s_new, \seed13, 900, 0, 0]],
        [0.002, [\s_new, \fill13, 901, 1, 0, \bl, 0, \br, 1, \kind, kind]],
        [4.19, [\s_new, \seed13, 902, 0, 0]],
        [4.2, [\s_new, \four_grain, 1000, 1, 0, \buf_l, 0, \buf_r, 1, \play_bus, 700,
            \phase_out, 30, \scale_buf, 20, \level, 1] ++ args],
        [4.201, [\s_new, \mono13, 1300, 1, 0, \bus, 700, \out, 0]]
    ] };
    // a LIVE render: the input `src` from 0, the writer and the drone at once
    var live = { |src, args, wargs| [
        [0.0005, [\s_new, \seed13, 900, 0, 0]],
        [0.001, [\s_new, src, 1001, 0, 0, \out, 600]],
        [0.002, [\s_new, \four_live_w, 1100, 1, 0, \buf_l, 0, \buf_r, 1,
            \in1, 600, \in2, 601, \w_bus, 10] ++ wargs],
        [0.003, [\s_new, \four_live, 1200, 1, 0, \buf_l, 0, \buf_r, 1,
            \play_bus, 700, \phase_out, 30, \w_bus, 10, \scale_buf, 20, \grain_rev, 1,
            \spread, 0] ++ args],
        [0.004, [\s_new, \mono13, 1300, 1, 0, \bus, 700, \out, 0]]
    ] };
    var chirp = [\scan, 0, \pos_start, 0.3, \pos_end, 0.5, \size, 0.25, \density, 2,
        \spread, 0, \grain_jitter, 0];
    var noise = [\pos_start, 0.05, \pos_end, 0.95];
    var renders = [
        [\up, 13, grain.(0, chirp)],
        [\down, 13, grain.(0, chirp ++ [\grain_rev, 1])],
        [\oct, 14, grain.(1, [\scan, 0, \pos_start, 0.1, \pos_end, 0.9, \size, 0.5, \density, 10,
            \spread, 0, \grain_scale, 1, \grain_pitch_spread, 12])],
        [\lv0, 14, grain.(2, noise)],
        [\rev, 14, grain.(2, noise ++ [\grain_rev, 1])],
        [\amp, 14, grain.(2, noise ++ [\grain_amp, 1])],
        [\lp1, 7, live.(\sine13, [\pitch, 1, \clouds_pos, 0], [])],
        [\lp2, 7, live.(\sine13, [\pitch, 2, \clouds_pos, 0], [])],
        [\lsw, 10, live.(\sweep13, [\pos_end, 0.125, \pitch, 1, \clouds_pos, 0.3, \scan, 1,
            \density, 113.7, \size, 0.06], [\pos_end, 0.125])]
    ];
    var next;
    ("COMMANDS " ++ eng.cmdNames.size).postln;
    ("UGENS four_grain " ++ SynthDescLib.global[\four_grain].def.children.size).postln;
    ("UGENS four_live " ++ SynthDescLib.global[\four_live].def.children.size).postln;
    "FOUR_PLUGIN_DIR".getenv.notNil.if({
        opts.ugenPluginsPath = [Platform.resourceDir +/+ "plugins", "FOUR_PLUGIN_DIR".getenv];
    });
    next = { |i|
        (i >= renders.size).if({ "PROBE_DONE".postln; 0.exit }, {
            var r = renders[i];
            var score = (std ++ r[2] ++ [[r[1], [\c_set, 0, 0]]]).sort({ |a, b| a[0] < b[0] });
            Score(score).recordNRT(dir +/+ tag ++ "_" ++ r[0] ++ ".osc", dir +/+ tag ++ "_" ++ r[0] ++ ".wav",
                sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
                options: opts, duration: r[1],
                action: { ("done " ++ r[0]).postln; next.(i + 1) });
        });
    };
    next.(0);
});
)
