//! A small compatibility layer that maps the subset of the Firefly Zero
//! `ff` SDK used by peter.boo onto the vex console API.
//!
//! vex has no touchpad, clock, RNG, font files, stash, or audio graph, so
//! those are emulated here: the d-pad drives the pad, update() ticks a
//! 60 Hz clock, an xorshift PRNG stands in for the host RNG, text uses the
//! built-in 8x8 font, and the stash lives in memory for the session.

const vex = @import("vex");
const std = @import("std");

pub const width: i32 = vex.WIDTH;
pub const height: i32 = vex.HEIGHT;

const pi: f32 = 3.14159265358979323846264338327950288;
const tau: f32 = 6.28318530717958647692528676655900577;

pub const Vec = @Vector(2, f32);

pub const Point = struct {
    x: i32 = 0,
    y: i32 = 0,

    pub fn new(x: i32, y: i32) Point {
        return .{ .x = x, .y = y };
    }

    pub fn min() Point {
        return .{ .x = 0, .y = 0 };
    }

    pub fn max() Point {
        return .{ .x = width, .y = height };
    }

    pub fn center() Point {
        return .{ .x = width / 2, .y = height / 2 };
    }

    pub fn from_vec(v: Vec) Point {
        return .{
            .x = @intFromFloat(v[0]),
            .y = @intFromFloat(v[1]),
        };
    }

    pub fn add(self: Point, other: Point) Point {
        return .{ .x = self.x + other.x, .y = self.y + other.y };
    }

    pub fn sub(self: Point, other: Point) Point {
        return .{ .x = self.x - other.x, .y = self.y - other.y };
    }

    pub fn mul(self: Point, other: Point) Point {
        return .{ .x = self.x * other.x, .y = self.y * other.y };
    }

    pub fn eql(self: Point, other: Point) bool {
        return self.x == other.x and self.y == other.y;
    }

    pub fn dot(self: Point, other: Point) f32 {
        const p = self.mul(other);

        return @floatFromInt(p.x + p.y);
    }

    pub fn len(self: Point) f32 {
        return @sqrt(self.dot(self));
    }

    pub fn vec(self: Point) Vec {
        return .{ @floatFromInt(self.x), @floatFromInt(self.y) };
    }

    pub fn lerp(self: Point, other: Point, t: f32) Point {
        const from = self.vec();
        const to = other.vec();

        return from_vec(from + (to - from) * @as(Vec, @splat(t)));
    }

    pub fn scale(self: Point, scalar: f32) Point {
        return from_vec(self.vec() * @as(Vec, @splat(scalar)));
    }

    pub fn rect(self: Point, size: Size) Rect {
        return .{ .point = self, .size = size };
    }

    pub fn draw(self: Point, c: Color) void {
        drawPoint(self, c);
    }
};

pub const Size = struct {
    width: i32 = 1,
    height: i32 = 1,

    pub fn new(w: i32, h: i32) Size {
        return .{ .width = w, .height = h };
    }

    pub fn vec(self: Size) Vec {
        return .{ @floatFromInt(self.width), @floatFromInt(self.height) };
    }

    pub fn rect(self: Size, point: Point) Rect {
        return .{ .point = point, .size = self };
    }
};

pub const Rect = struct {
    point: Point = .{},
    size: Size = .{},

    pub fn new(x: i32, y: i32, w: i32, h: i32) Rect {
        return .{
            .point = .{ .x = x, .y = y },
            .size = .{ .width = w, .height = h },
        };
    }

    pub fn min(self: Rect) Point {
        return self.point;
    }

    pub fn max(self: Rect) Point {
        return self.point.add(.{
            .x = self.size.width,
            .y = self.size.height,
        });
    }

    pub fn contains(self: Rect, p: Point) bool {
        const tl = self.min();
        const br = self.max();

        return (p.x >= tl.x and p.x <= br.x and p.y >= tl.y and p.y <= br.y);
    }

    pub fn draw(self: Rect, s: Style) void {
        drawRect(self.point, self.size, s);
    }
};

pub const Angle = struct {
    radians: f32 = 0,

    pub const full_circle: Angle = .{ .radians = tau };
    pub const half_circle: Angle = .{ .radians = pi };
    pub const quarter_circle: Angle = .{ .radians = pi / 2.0 };
    pub const zero: Angle = .{ .radians = 0.0 };

    pub fn fromRadians(r: f32) Angle {
        return .{ .radians = r };
    }

    pub fn fromDegrees(d: f32) Angle {
        return .{ .radians = d * pi / 180.0 };
    }
};

pub const RGB = struct {
    r: u8 = 0,
    g: u8 = 0,
    b: u8 = 0,

    pub fn from_hex(hex: u32) RGB {
        return .{
            .r = @intCast(hex >> 16 & 0xFF),
            .g = @intCast(hex >> 8 & 0xFF),
            .b = @intCast(hex & 0xFF),
        };
    }
};

/// Same order as the ff SDK. `none` is index 0; the rest map to the 16 vex
/// palette entries as `vex_index = ff_index - 1`.
pub const Color = enum(i32) {
    none,
    black,
    purple,
    red,
    orange,
    yellow,
    light_green,
    green,
    dark_green,
    dark_blue,
    blue,
    light_blue,
    cyan,
    white,
    light_gray,
    gray,
    dark_gray,

    pub fn num(n: i32) Color {
        return @fromBackingInt(@intCast(n));
    }

    pub fn screen(self: Color) void {
        clearScreen(self);
    }

    pub fn set(self: Color, v: RGB) void {
        setColor(self, v);
    }

    pub fn hex(self: Color, h: u32) void {
        setColor(self, RGB.from_hex(h));
    }

    pub fn prev(self: Color) Color {
        const n: i32 = @backingInt(self);

        if (n <= 0) return .none;

        if (n == 1) return .dark_gray;

        return @fromBackingInt(@intCast(n - 1));
    }

    pub fn next(self: Color) Color {
        const n: i32 = @backingInt(self);

        if (n <= 0) return .none;

        if (n > 15) return .black;

        return @fromBackingInt(@intCast(n + 1));
    }
};

fn vexIndex(c: Color) i32 {
    return @backingInt(c) - 1;
}

pub const Palette = struct {
    black: u32 = 0x1A1C2C,
    purple: u32 = 0x5D275D,
    red: u32 = 0xB13E53,
    orange: u32 = 0xEF7D57,
    yellow: u32 = 0xFFCD75,
    light_green: u32 = 0xA7F070,
    green: u32 = 0x38B764,
    dark_green: u32 = 0x257179,
    dark_blue: u32 = 0x29366F,
    blue: u32 = 0x3B5DC9,
    light_blue: u32 = 0x41A6F6,
    cyan: u32 = 0x73EFF7,
    white: u32 = 0xF4F4F4,
    light_gray: u32 = 0x94B0C2,
    gray: u32 = 0x566C86,
    dark_gray: u32 = 0x333C57,

    pub fn set(self: Palette) void {
        inline for (@typeInfo(Palette).@"struct".field_names, 0..) |name, i| {
            vex.pal(@intCast(i), @intCast(@field(self, name)));
        }
    }
};

pub const Style = struct {
    fill_color: Color = .none,
    stroke_color: Color = .none,
    stroke_width: i32 = 0,
};

pub const LineStyle = struct {
    color: Color = .none,
    width: i32 = 1,
};

pub const File = []u8;
pub const Font = File;
pub const Image = File;
pub const Canvas = Image;
pub const String = []const u8;
pub const Stash = []u8;

pub const Pad = struct {
    x: i32,
    y: i32,

    pub fn toDPad(self: Pad) DPad {
        return .{
            .left = self.x <= -100,
            .right = self.x >= 100,
            .up = self.y >= 100,
            .down = self.y <= -100,
        };
    }

    pub fn radius(self: Pad) f32 {
        return @sqrt(@as(f32, @floatFromInt(self.x * self.x + self.y * self.y)));
    }

    pub fn azimuth(self: Pad) Angle {
        return .{
            .radians = std.math.atan2(
                @as(f32, @floatFromInt(self.y)),
                @as(f32, @floatFromInt(self.x)),
            ),
        };
    }
};

pub const DPad = struct {
    left: bool,
    right: bool,
    up: bool,
    down: bool,

    pub fn any(self: DPad) bool {
        return self.left or self.right or self.up or self.down;
    }
};

pub const Buttons = struct {
    s: bool,
    e: bool,
    w: bool,
    n: bool,
    menu: bool,
};

pub const Peer = struct {
    id: u8,

    pub const combined: Peer = .{ .id = 0xFF };

    pub fn eq(self: Peer, other: Peer) bool {
        return self.id == other.id;
    }
};

pub const Badge = u8;
pub const Board = u8;

pub const Progress = struct {
    done: u16,
    goal: u16,

    pub fn earned(self: Progress) bool {
        return self.done >= self.goal;
    }
};

/// A clock in microseconds, advanced one 60 Hz frame per `tick()`.
var frame: u64 = 0;

pub fn tick() void {
    frame += 1;
}

pub fn getTime() u64 {
    return frame * 1_000_000 / 60;
}

var rng_state: u32 = 0x1234_5678;

pub fn setSeed(seed: u32) void {
    rng_state = if (seed == 0) 1 else seed;
}

pub fn getRandom() u32 {
    var x = rng_state;

    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    rng_state = x;

    return x;
}

pub fn clearScreen(c: Color) void {
    const i = vexIndex(c);

    vex.cls(if (i < 0) 0 else i);
}

pub fn flipX() void {}
pub fn flipY() void {}

pub fn setColor(c: Color, v: RGB) void {
    const i = vexIndex(c);

    if (i < 0 or i > 15) return;

    const rgb = (@as(i32, v.r) << 16) | (@as(i32, v.g) << 8) | @as(i32, v.b);

    vex.pal(i, rgb);
}

pub fn setColorHex(c: Color, hex: u32) void {
    setColor(c, RGB.from_hex(hex));
}

pub fn drawPoint(p: Point, c: Color) void {
    const i = vexIndex(c);

    if (i < 0) return;

    vex.pset(p.x, p.y, i);
}

pub fn drawLine(a: Point, b: Point, s: LineStyle) void {
    const i = vexIndex(s.color);

    if (i < 0) return;

    // Width is ignored: vex only has 1px lines.
    vex.line(a.x, a.y, b.x, b.y, i);
}

pub fn drawRect(p: Point, b: Size, s: Style) void {
    const fi = vexIndex(s.fill_color);

    if (fi >= 0) fillRect(p.x, p.y, b.width, b.height, fi);

    const si = vexIndex(s.stroke_color);

    if (si >= 0 and s.stroke_width > 0) strokeRect(p, b, si, s.stroke_width);
}

/// Clip a rectangle to the framebuffer. The host mis-clips rects that start
/// off-screen with a width larger than the screen, so never pass one through.
fn fillRect(x: i32, y: i32, w: i32, h: i32, color: i32) void {
    if (w <= 0 or h <= 0) return;

    const x0 = @max(0, x);
    const y0 = @max(0, y);
    const x1 = @min(vex.WIDTH, x + w);
    const y1 = @min(vex.HEIGHT, y + h);

    if (x1 <= x0 or y1 <= y0) return;

    vex.rect(x0, y0, x1 - x0, y1 - y0, color);
}

fn strokeRect(p: Point, b: Size, color: i32, thickness: i32) void {
    var i: i32 = 0;

    while (i < thickness) : (i += 1) {
        const x = p.x + i;
        const y = p.y + i;
        const w = b.width - i * 2;
        const h = b.height - i * 2;

        if (w <= 0 or h <= 0) return;

        fillRect(x, y, w, 1, color);
        fillRect(x, y + h - 1, w, 1, color);
        fillRect(x, y, 1, h, color);
        fillRect(x + w - 1, y, 1, h, color);
    }
}

pub fn drawRoundedRect(p: Point, b: Size, corner: Size, s: Style) void {
    const fi = vexIndex(s.fill_color);
    const si = vexIndex(s.stroke_color);
    const sw = if (si >= 0) @max(0, s.stroke_width) else 0;

    if (si >= 0 and sw > 0) {
        roundedFill(p.x, p.y, b.width, b.height, corner.width, corner.height, si);

        if (fi >= 0) {
            roundedFill(
                p.x + sw,
                p.y + sw,
                b.width - sw * 2,
                b.height - sw * 2,
                @max(0, corner.width - sw),
                @max(0, corner.height - sw),
                fi,
            );
        }
    } else if (fi >= 0) {
        roundedFill(p.x, p.y, b.width, b.height, corner.width, corner.height, fi);
    }
}

fn roundedFill(x: i32, y: i32, w: i32, h: i32, cw: i32, ch: i32, color: i32) void {
    if (w <= 0 or h <= 0) return;

    const rx = @min(@max(0, cw), @divTrunc(w, 2));
    const ry = @min(@max(0, ch), @divTrunc(h, 2));

    var row: i32 = 0;

    while (row < h) : (row += 1) {
        var inset: i32 = 0;

        if (row < ry) {
            const t = @as(f32, @floatFromInt(ry - row)) / @as(f32, @floatFromInt(ry));

            inset = rx - @as(i32, @intFromFloat(@as(f32, @floatFromInt(rx)) * @sqrt(1.0 - t * t)));
        } else if (row >= h - ry) {
            const t = @as(f32, @floatFromInt(row - (h - ry - 1))) / @as(f32, @floatFromInt(ry));

            inset = rx - @as(i32, @intFromFloat(@as(f32, @floatFromInt(rx)) * @sqrt(1.0 - t * t)));
        }

        fillRect(x + inset, y + row, w - inset * 2, 1, color);
    }
}


pub fn drawCircle(p: Point, d: i32, s: Style) void {
    if (d <= 0) return;

    const fi = vexIndex(s.fill_color);
    const si = vexIndex(s.stroke_color);
    const sw = if (si >= 0) @max(0, s.stroke_width) else 0;

    if (si >= 0 and sw > 0) {
        circleFill(p.x, p.y, d, si);

        if (fi >= 0 and d - sw * 2 > 0) {
            circleFill(p.x + sw, p.y + sw, d - sw * 2, fi);
        }
    } else if (fi >= 0) {
        circleFill(p.x, p.y, d, fi);
    }
}

fn circleFill(x: i32, y: i32, d: i32, color: i32) void {
    const r = @divTrunc(d, 2);
    const cx = x + r;
    const cy = y + r;

    if (@mod(d, 2) != 0) {
        // vex.circ already spans exactly d pixels for odd diameters.
        vex.circ(cx, cy, r, color);
        return;
    }

    // Even diameter: vex.circ would be one pixel too wide, so sample the
    // pixel centers and fill the exact bounding box.
    var dy: i32 = -r;

    while (dy < r) : (dy += 1) {
        const yc = @as(f32, @floatFromInt(dy)) + 0.5;
        const inner = @as(f32, @floatFromInt(r * r)) - yc * yc;
        const half: f32 = @sqrt(if (inner > 0) inner else 0);

        const x0: i32 = @intFromFloat(@ceil(-half - 0.5));
        const x1: i32 = @intFromFloat(@floor(half - 0.5));

        fillRect(cx + x0, cy + dy, x1 - x0 + 1, 1, color);
    }
}

pub fn drawEllipse(p: Point, b: Size, s: Style) void {
    const fi = vexIndex(s.fill_color);

    if (fi < 0) return;

    const rx = @divTrunc(b.width, 2);
    const ry = @divTrunc(b.height, 2);

    const cx = p.x + rx;
    const cy = p.y + ry;

    const odd_w = @mod(b.width, 2) != 0;
    const odd_h = @mod(b.height, 2) != 0;

    // Span exactly the requested bounding box: an even size means the
    // center sits on a pixel boundary, so the row is one pixel narrower.
    const last_dy: i32 = if (odd_h) ry else ry - 1;

    var dy: i32 = -ry;

    while (dy <= last_dy) : (dy += 1) {
        const t = if (ry == 0) 0.0 else @as(f32, @floatFromInt(dy)) / @as(f32, @floatFromInt(ry));
        const span: f32 = @as(f32, @floatFromInt(rx)) * @sqrt(1.0 - t * t);
        const half: i32 = @intFromFloat(span);
        const row_w: i32 = if (odd_w) half * 2 + 1 else half * 2;

        fillRect(cx - half, cy + dy, row_w, 1, fi);
    }
}

pub fn drawTriangle(a: Point, b: Point, c: Point, s: Style) void {
    const fi = vexIndex(s.fill_color);

    if (fi >= 0) vex.tri(a.x, a.y, b.x, b.y, c.x, c.y, fi);

    const si = vexIndex(s.stroke_color);

    if (si >= 0 and s.stroke_width > 0) vex.trib(a.x, a.y, b.x, b.y, c.x, c.y, si);
}

var text_buf: [256]u8 = undefined;

pub fn drawText(t: String, f: Font, p: Point, c: Color) void {
    _ = f;

    const i = vexIndex(c);

    if (i < 0) return;

    const n = @min(t.len, text_buf.len - 1);

    @memcpy(text_buf[0..n], t[0..n]);

    text_buf[n] = 0;

    vex.text(@ptrCast(&text_buf), p.x, p.y, i);
}

pub fn readPad(p: Peer) ?Pad {
    _ = p;

    var x: i32 = 0;
    var y: i32 = 0;

    if (vex.down(vex.LEFT)) x -= 1000;

    if (vex.down(vex.RIGHT)) x += 1000;

    if (vex.down(vex.UP)) y += 1000;

    if (vex.down(vex.DOWN)) y -= 1000;

    return .{ .x = x, .y = y };
}

pub fn readButtons(p: Peer) Buttons {
    _ = p;

    return .{
        .s = false,
        .e = vex.down(vex.Z),
        .w = false,
        .n = vex.down(vex.X),
        .menu = false,
    };
}

pub fn getMe() Peer {
    return .{ .id = 0 };
}

pub fn getFileSize(path: String) u32 {
    _ = path;

    return 0;
}

pub fn loadFile(path: String, buf: []u8) []u8 {
    _ = path;

    return buf[0..0];
}

var stash: [64]u8 = undefined;
var stash_len: usize = 0;

pub fn saveStash(p: Peer, s: Stash) void {
    _ = p;

    stash_len = @min(s.len, stash.len);

    @memcpy(stash[0..stash_len], s[0..stash_len]);
}

pub fn loadStash(p: Peer, s: Stash) ?Stash {
    _ = p;

    if (stash_len == 0) return null;

    const n = @min(s.len, stash_len);

    @memcpy(s[0..n], stash[0..n]);

    return s[0..n];
}

pub fn addProgress(p: Peer, b: Badge, val: i32) Progress {
    _ = p;
    _ = b;
    _ = val;

    return .{ .done = 0, .goal = 1 };
}

pub fn addScore(p: Peer, b: Board, val: i16) i16 {
    _ = p;
    _ = b;
    _ = val;

    return 0;
}

/// The `ff.draw` namespace the game code uses.
pub const draw = struct {
    pub const Arc = drawArcUnsupported;
    pub const Circle = drawCircle;
    pub const Ellipse = drawEllipse;
    pub const FlipX = flipX;
    pub const FlipY = flipY;
    pub const Image = drawImageUnsupported;
    pub const Line = drawLine;
    pub const NineSlice = drawNineSliceUnsupported;
    pub const Point = drawPoint;
    pub const QR = drawQrUnsupported;
    pub const Rect = drawRect;
    pub const RoundedRect = drawRoundedRect;
    pub const Sector = drawSectorUnsupported;
    pub const SubImage = drawSubImageUnsupported;
    pub const SubTile = drawSubTileUnsupported;
    pub const Text = drawText;
    pub const Triangle = drawTriangle;

    pub fn circ(x: i32, y: i32, d: i32, s: Style) void {
        drawCircle(.{ .x = x, .y = y }, d, s);
    }

    pub fn elli(x: i32, y: i32, w: i32, h: i32, s: Style) void {
        drawEllipse(.{ .x = x, .y = y }, .{ .width = w, .height = h }, s);
    }

    pub fn line(x1: i32, y1: i32, x2: i32, y2: i32, ls: LineStyle) void {
        drawLine(.{ .x = x1, .y = y1 }, .{ .x = x2, .y = y2 }, ls);
    }

    pub fn rect(x: i32, y: i32, w: i32, h: i32, s: Style) void {
        drawRect(.{ .x = x, .y = y }, .{ .width = w, .height = h }, s);
    }

    pub fn rrect(x: i32, y: i32, w: i32, h: i32, cw: i32, ch: i32, s: Style) void {
        drawRoundedRect(
            .{ .x = x, .y = y },
            .{ .width = w, .height = h },
            .{ .width = cw, .height = ch },
            s,
        );
    }

    pub fn tri(x1: i32, y1: i32, x2: i32, y2: i32, x3: i32, y3: i32, s: Style) void {
        drawTriangle(.{ .x = x1, .y = y1 }, .{ .x = x2, .y = y2 }, .{ .x = x3, .y = y3 }, s);
    }
};

fn drawArcUnsupported(p: Point, d: i32, start: Angle, sweep: Angle, s: Style) void {
    _ = p;
    _ = d;
    _ = start;
    _ = sweep;
    _ = s;
}

fn drawSectorUnsupported(p: Point, d: i32, start: Angle, sweep: Angle, s: Style) void {
    drawArcUnsupported(p, d, start, sweep, s);
}

fn drawImageUnsupported(i: Image, p: Point) void {
    _ = i;
    _ = p;
}

fn drawSubImageUnsupported(i: SubImage, p: Point) void {
    _ = i;
    _ = p;
}

fn drawSubTileUnsupported(i: SubImage, p: Point, s: Size) void {
    _ = i;
    _ = p;
    _ = s;
}

fn drawNineSliceUnsupported(i: SubImage, p: Point, s: Size) void {
    _ = i;
    _ = p;
    _ = s;
}

fn drawQrUnsupported(t: String, p: Point, black: Color, white: Color) void {
    _ = t;
    _ = p;
    _ = black;
    _ = white;
}

pub const SubImage = struct {
    point: Point,
    size: Size,
    raw: []u8,
};
