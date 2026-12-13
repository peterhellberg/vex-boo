//! vex port of the Firefly Zero audio graph: the same cues, played as
//! short square-wave tones on the console's four channels.

const ff = @import("ff");
const vex = @import("vex");

const Sound = @This();

pub fn init() Sound {
    return .{};
}

pub fn follow(self: *Sound) void {
    const now = ff.getTime() / 1000;

    if (now < self.follow_gate_ms) return;

    self.follow_gate_ms = now + 90;

    vex.play(.{
        .channel = 0,
        .freq = 329, // e4
        .sustain = 3,
        .release = 6,
        .volume = 30,
        .mode = vex.TONE_MODE1,
    });
}

pub fn burial(self: *Sound) void {
    _ = self;

    vex.play(.{
        .channel = 1,
        .freq = 220,
        .sustain = 4,
        .release = 20,
        .volume = 40,
        .wave = vex.TONE_TRI,
    });
}

pub fn clear(self: *Sound) void {
    _ = self;

    // C major arpeggio spread across the four voices. Triangles and a low
    // octave keep it soft on vex's square-leaning synth.
    const notes = [_]i32{ 262, 330, 392, 523 };

    for (notes, 0..) |freq, ch| {
        vex.play(.{
            .channel = @intCast(ch),
            .freq = freq,
            .attack = 3,
            .decay = 2,
            .sustain = 6,
            .release = 18,
            .volume = 12,
            .wave = vex.TONE_TRI,
        });
    }
}

pub fn dawn(self: *Sound) void {
    _ = self;

    vex.play(.{
        .channel = 0,
        .freq = 220,
        .sustain = 20,
        .release = 30,
        .volume = 35,
        .wave = vex.TONE_TRI,
    });

    vex.play(.{
        .channel = 1,
        .freq = 165,
        .sustain = 24,
        .release = 30,
        .volume = 30,
        .wave = vex.TONE_TRI,
    });
}

follow_gate_ms: u64 = 0,
