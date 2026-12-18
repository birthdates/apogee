const std = @import("std");
const physics = @import("physics.zig");

pub const Body = physics.Body;
pub const Vec2 = physics.Vec2;

pub const WORLD_W: f32 = 1280;
pub const WORLD_H: f32 = 720;
pub const MAX_BODIES: usize = 16;

pub const LevelDef = struct {
    id: u32,
    name: []const u8,
    par_shots: u32,
    launcher: Vec2,
    bodies: [MAX_BODIES]Body = std.mem.zeroes([MAX_BODIES]Body),
    body_count: usize = 0,

    pub fn addBody(self: *LevelDef, b: Body) void {
        if (self.body_count >= MAX_BODIES) return;
        var item = b;
        item.active = true;
        self.bodies[self.body_count] = item;
        self.body_count += 1;
    }
};

pub const CAMPAIGN_COUNT: usize = 6;

pub fn getCampaignLevel(index: usize) LevelDef {
    return switch (index % CAMPAIGN_COUNT) {
        0 => blk: {
            var lv = LevelDef{
                .id = 1,
                .name = "First Slingshot",
                .par_shots = 1,
                .launcher = .{ .x = 150, .y = 520 },
            };
            lv.addBody(.{ .x = 620, .y = 380, .radius = 42, .mass = 2400000, .kind = .planet });
            lv.addBody(.{ .x = 1060, .y = 240, .radius = 22, .mass = 0, .kind = .target });
            break :blk lv;
        },
        1 => blk: {
            var lv = LevelDef{
                .id = 2,
                .name = "Binary Drift",
                .par_shots = 2,
                .launcher = .{ .x = 130, .y = 360 },
            };
            lv.addBody(.{ .x = 540, .y = 230, .radius = 34, .mass = 1900000, .kind = .planet });
            lv.addBody(.{ .x = 700, .y = 490, .radius = 38, .mass = 2200000, .kind = .planet });
            lv.addBody(.{ .x = 1090, .y = 360, .radius = 22, .mass = 0, .kind = .target });
            lv.addBody(.{ .x = 960, .y = 175, .radius = 18, .mass = 0, .kind = .target });
            break :blk lv;
        },
        2 => blk: {
            var lv = LevelDef{
                .id = 3,
                .name = "Perihelion",
                .par_shots = 2,
                .launcher = .{ .x = 140, .y = 600 },
            };
            lv.addBody(.{ .x = 640, .y = 360, .radius = 52, .mass = 4600000, .kind = .star });
            lv.addBody(.{
                .x = 640,
                .y = 160,
                .radius = 20,
                .mass = 0,
                .kind = .target,
                .orbit_center_x = 640,
                .orbit_center_y = 360,
                .orbit_radius = 210,
                .orbit_speed = 0.55,
                .orbit_angle = -1.57,
            });
            lv.addBody(.{ .x = 1100, .y = 170, .radius = 22, .mass = 0, .kind = .target });
            break :blk lv;
        },
        3 => blk: {
            var lv = LevelDef{
                .id = 4,
                .name = "Event Horizon",
                .par_shots = 2,
                .launcher = .{ .x = 130, .y = 180 },
            };
            lv.addBody(.{ .x = 580, .y = 360, .radius = 32, .mass = 5200000, .kind = .black_hole });
            lv.addBody(.{ .x = 900, .y = 220, .radius = 26, .mass = 1200000, .kind = .relay });
            lv.addBody(.{ .x = 1090, .y = 540, .radius = 22, .mass = 0, .kind = .target });
            lv.addBody(.{ .x = 840, .y = 560, .radius = 18, .mass = 0, .kind = .target });
            break :blk lv;
        },
        4 => blk: {
            var lv = LevelDef{
                .id = 5,
                .name = "Lagrange Gate",
                .par_shots = 3,
                .launcher = .{ .x = 120, .y = 360 },
            };
            lv.addBody(.{ .x = 460, .y = 200, .radius = 30, .mass = 1800000, .kind = .planet });
            lv.addBody(.{ .x = 460, .y = 520, .radius = 30, .mass = 1800000, .kind = .planet });
            lv.addBody(.{
                .x = 760,
                .y = 360,
                .radius = 28,
                .mass = 2100000,
                .kind = .planet,
                .orbit_center_x = 760,
                .orbit_center_y = 360,
                .orbit_radius = 95,
                .orbit_speed = 0.72,
                .orbit_angle = 0.4,
            });
            lv.addBody(.{ .x = 1110, .y = 190, .radius = 20, .mass = 0, .kind = .target });
            lv.addBody(.{ .x = 1110, .y = 530, .radius = 20, .mass = 0, .kind = .target });
            lv.addBody(.{ .x = 960, .y = 360, .radius = 18, .mass = 0, .kind = .target });
            break :blk lv;
        },
        else => blk: {
            var lv = LevelDef{
                .id = 6,
                .name = "Kepler Citadel",
                .par_shots = 3,
                .launcher = .{ .x = 115, .y = 585 },
            };
            lv.addBody(.{ .x = 490, .y = 430, .radius = 38, .mass = 3600000, .kind = .star });
            lv.addBody(.{ .x = 810, .y = 240, .radius = 28, .mass = 4600000, .kind = .black_hole });
            lv.addBody(.{
                .x = 640,
                .y = 190,
                .radius = 22,
                .mass = 950000,
                .kind = .relay,
                .orbit_center_x = 490,
                .orbit_center_y = 430,
                .orbit_radius = 185,
                .orbit_speed = -0.5,
                .orbit_angle = 1.2,
            });
            lv.addBody(.{ .x = 1120, .y = 150, .radius = 20, .mass = 0, .kind = .target });
            lv.addBody(.{ .x = 1110, .y = 470, .radius = 20, .mass = 0, .kind = .target });
            lv.addBody(.{ .x = 760, .y = 590, .radius = 18, .mass = 0, .kind = .target });
            break :blk lv;
        },
    };
}

/// Deterministic PCG32 PRNG for reproducible procedural sectors.
pub const Pcg32 = struct {
    state: u64 = 0x853c49e6748fea9b,
    inc: u64 = 0xda3e39cb94b95bdb,

    pub fn init(seed: u64) Pcg32 {
        var r = Pcg32{
            .state = 0,
            .inc = (seed << 1) | 1,
        };
        _ = r.nextU32();
        r.state +%= seed;
        _ = r.nextU32();
        return r;
    }

    pub fn nextU32(self: *Pcg32) u32 {
        const old = self.state;
        self.state = old *% 6364136223846793005 +% self.inc;
        const xorshifted: u32 = @truncate(((old >> 18) ^ old) >> 27);
        const rot: u5 = @truncate(old >> 59);
        return (xorshifted >> rot) | (xorshifted << (0 -% rot));
    }

    pub fn nextF32(self: *Pcg32) f32 {
        return @as(f32, @floatFromInt(self.nextU32() >> 8)) / 16777216.0;
    }

    pub fn range(self: *Pcg32, lo: f32, hi: f32) f32 {
        return lo + self.nextF32() * (hi - lo);
    }
};

pub fn generateProceduralLevel(seed: u64) LevelDef {
    var rng = Pcg32.init(seed);
    var lv = LevelDef{
        .id = @truncate((seed % 900) + 100),
        .name = "Procedural Sector",
        .par_shots = 3,
        .launcher = .{ .x = 130, .y = rng.range(180, 540) },
    };
    const well_count: usize = 2 + @as(usize, rng.nextU32() % 2);
    for (0..well_count) |i| {
        const bx = 430.0 + @as(f32, @floatFromInt(i)) * 195.0 + rng.range(-35, 35);
        const by = rng.range(175, 545);
        const roll = rng.nextU32() % 5;
        const kind: physics.BodyKind = if (roll == 0) .black_hole else if (roll == 1) .star else .planet;
        const radius: f32 = if (kind == .star) rng.range(38, 48) else rng.range(26, 38);
        const mass: f32 = if (kind == .black_hole) rng.range(4200000, 5400000) else if (kind == .star) rng.range(3200000, 4600000) else rng.range(1600000, 2600000);
        lv.addBody(.{ .x = bx, .y = by, .radius = radius, .mass = mass, .kind = kind });
    }
    const target_count: usize = 2 + @as(usize, rng.nextU32() % 2);
    for (0..target_count) |i| {
        const tx = 960.0 + rng.range(-40, 165);
        const ty = 160.0 + @as(f32, @floatFromInt(i)) * 165.0 + rng.range(-30, 30);
        lv.addBody(.{ .x = tx, .y = @min(590.0, @max(120.0, ty)), .radius = 20, .mass = 0, .kind = .target });
    }
    return lv;
}

test "campaign levels valid" {
    for (0..CAMPAIGN_COUNT) |i| {
        const lv = getCampaignLevel(i);
        try std.testing.expect(lv.body_count >= 2);
        var targets: usize = 0;
        for (lv.bodies[0..lv.body_count]) |b| {
            if (b.active and b.kind == .target) targets += 1;
        }
        try std.testing.expect(targets >= 1);
    }
}

test "procedural generator deterministic" {
    const a = generateProceduralLevel(42);
    const b = generateProceduralLevel(42);
    try std.testing.expectEqual(a.body_count, b.body_count);
    try std.testing.expectApproxEqAbs(a.launcher.y, b.launcher.y, 1e-5);
}
