const std = @import("std");
const physics = @import("physics.zig");
const levels = @import("levels.zig");
const ai = @import("ai.zig");

pub const Vec2 = physics.Vec2;
pub const Body = physics.Body;
pub const MAX_BODIES = levels.MAX_BODIES;
pub const MAX_TRAIL: usize = 160;
pub const MAX_PREDICT: usize = 96;

pub const GameStatus = enum(u8) {
    aiming = 0,
    flying = 1,
    won = 2,
    lost = 3,
};

pub const EventKind = enum(u8) {
    none = 0,
    launch = 1,
    target_hit = 2,
    crash = 3,
    relay_boost = 4,
    sector_clear = 5,
};

pub const Projectile = struct {
    x: f32 = 0,
    y: f32 = 0,
    vx: f32 = 0,
    vy: f32 = 0,
    radius: f32 = 6,
    active: bool = false,
    life: f32 = 0,
    slingshot_peak: f32 = 0,
};

pub const Engine = struct {
    level_index: usize = 0,
    level_id: u32 = 1,
    par_shots: u32 = 1,
    shots_fired: u32 = 0,
    score: u32 = 0,
    total_score: u32 = 0,
    targets_left: u32 = 0,
    status: GameStatus = .aiming,
    last_event: EventKind = .none,
    event_seq: u32 = 0,
    time_elapsed: f32 = 0,
    launcher: Vec2 = .{ .x = 150, .y = 520 },
    aim_angle: f32 = -0.55,
    aim_power: f32 = 520,
    bodies: [MAX_BODIES]Body = std.mem.zeroes([MAX_BODIES]Body),
    body_count: usize = 0,
    proj: Projectile = .{},
    trail: [MAX_TRAIL]Vec2 = std.mem.zeroes([MAX_TRAIL]Vec2),
    trail_len: usize = 0,
    predict: [MAX_PREDICT]Vec2 = std.mem.zeroes([MAX_PREDICT]Vec2),
    predict_len: usize = 0,
    seed: u64 = 1337,

    pub fn init() Engine {
        var e = Engine{};
        e.loadCampaign(0);
        return e;
    }

    pub fn loadCampaign(self: *Engine, index: usize) void {
        self.level_index = index % levels.CAMPAIGN_COUNT;
        const lv = levels.getCampaignLevel(self.level_index);
        self.applyLevel(lv);
    }

    pub fn loadProcedural(self: *Engine, seed: u64) void {
        self.seed = seed;
        const lv = levels.generateProceduralLevel(seed);
        self.applyLevel(lv);
    }

    pub fn applyLevel(self: *Engine, lv: levels.LevelDef) void {
        self.level_id = lv.id;
        self.par_shots = lv.par_shots;
        self.launcher = lv.launcher;
        self.bodies = lv.bodies;
        self.body_count = lv.body_count;
        self.shots_fired = 0;
        self.score = 0;
        self.status = .aiming;
        self.proj = .{};
        self.trail_len = 0;
        self.recountTargets();
        self.recomputePrediction();
    }

    fn recountTargets(self: *Engine) void {
        var c: u32 = 0;
        for (self.bodies[0..self.body_count]) |b| {
            if (b.active and b.kind == .target) c += 1;
        }
        self.targets_left = c;
    }

    fn pushEvent(self: *Engine, ev: EventKind) void {
        self.last_event = ev;
        self.event_seq +%= 1;
    }

    pub fn setAim(self: *Engine, angle: f32, power: f32) void {
        self.aim_angle = @max(-1.45, @min(1.45, angle));
        self.aim_power = @max(180.0, @min(880.0, power));
        self.recomputePrediction();
    }

    pub fn recomputePrediction(self: *Engine) void {
        const vel = Vec2{
            .x = @cos(self.aim_angle) * self.aim_power,
            .y = @sin(self.aim_angle) * self.aim_power,
        };
        self.predict_len = physics.predictTrajectory(
            self.launcher,
            vel,
            self.bodies[0..self.body_count],
            MAX_PREDICT,
            0.032,
            &self.predict,
        );
    }

    pub fn fire(self: *Engine) bool {
        if (self.status == .won) return false;
        self.proj = .{
            .x = self.launcher.x,
            .y = self.launcher.y,
            .vx = @cos(self.aim_angle) * self.aim_power,
            .vy = @sin(self.aim_angle) * self.aim_power,
            .radius = 6,
            .active = true,
            .life = 0,
            .slingshot_peak = self.aim_power,
        };
        self.trail_len = 1;
        self.trail[0] = self.launcher;
        self.shots_fired += 1;
        self.status = .flying;
        self.pushEvent(.launch);
        return true;
    }

    pub fn autoAimHint(self: *Engine) bool {
        for (self.bodies[0..self.body_count], 0..) |b, i| {
            if (b.active and b.kind == .target) {
                const sol = ai.findSolution(self.launcher, i, self.bodies[0..self.body_count]);
                self.setAim(sol.angle, sol.speed);
                return sol.hit;
            }
        }
        return false;
    }

    pub fn step(self: *Engine, dt_raw: f32) void {
        const dt = @min(0.05, @max(0.001, dt_raw));
        self.time_elapsed += dt;
        physics.updateOrbits(self.bodies[0..self.body_count], dt);

        if (self.status == .aiming) {
            self.recomputePrediction();
            return;
        }
        if (!self.proj.active) return;

        // Sub-step physics for crisp high-speed collision accuracy
        const substeps: usize = 3;
        const sub_dt = dt / @as(f32, @floatFromInt(substeps));
        var i: usize = 0;
        while (i < substeps) : (i += 1) {
            const s = physics.rk4Step(
                .{
                    .pos = .{ .x = self.proj.x, .y = self.proj.y },
                    .vel = .{ .x = self.proj.vx, .y = self.proj.vy },
                },
                self.bodies[0..self.body_count],
                sub_dt,
            );
            self.proj.x = s.pos.x;
            self.proj.y = s.pos.y;
            self.proj.vx = s.vel.x;
            self.proj.vy = s.vel.y;
            self.proj.life += sub_dt;

            const speed = s.vel.len();
            if (speed > self.proj.slingshot_peak) {
                self.proj.slingshot_peak = speed;
            }

            if (physics.hitBody(s.pos, self.proj.radius, self.bodies[0..self.body_count])) |hit_idx| {
                const b = &self.bodies[hit_idx];
                if (b.kind == .target) {
                    b.active = false;
                    self.recountTargets();
                    const bonus: u32 = @intFromFloat(@min(600.0, self.proj.slingshot_peak * 0.4));
                    self.score += 500 + bonus;
                    self.total_score += 500 + bonus;
                    if (self.targets_left == 0) {
                        self.proj.active = false;
                        self.status = .won;
                        if (self.shots_fired <= self.par_shots) {
                            self.score += 350;
                            self.total_score += 350;
                        }
                        self.pushEvent(.sector_clear);
                    } else {
                        self.pushEvent(.target_hit);
                    }
                    return;
                } else if (b.kind == .relay) {
                    // Slingshot relay boosts projectile tangent speed
                    self.proj.vx *= 1.18;
                    self.proj.vy *= 1.18;
                    const n = Vec2{ .x = self.proj.x - b.x, .y = self.proj.y - b.y };
                    const nn = n.norm();
                    self.proj.x = b.x + nn.x * (b.radius + self.proj.radius + 3.0);
                    self.proj.y = b.y + nn.y * (b.radius + self.proj.radius + 3.0);
                    self.pushEvent(.relay_boost);
                } else {
                    self.proj.active = false;
                    self.status = .aiming;
                    self.pushEvent(.crash);
                    return;
                }
            }
        }

        if (self.trail_len < MAX_TRAIL) {
            self.trail[self.trail_len] = .{ .x = self.proj.x, .y = self.proj.y };
            self.trail_len += 1;
        } else {
            var j: usize = 1;
            while (j < MAX_TRAIL) : (j += 1) {
                self.trail[j - 1] = self.trail[j];
            }
            self.trail[MAX_TRAIL - 1] = .{ .x = self.proj.x, .y = self.proj.y };
        }

        if (self.proj.life > 9.0 or
            self.proj.x < -120 or self.proj.x > levels.WORLD_W + 120 or
            self.proj.y < -120 or self.proj.y > levels.WORLD_H + 120)
        {
            self.proj.active = false;
            self.status = .aiming;
        }
    }

    pub fn addCustomWell(self: *Engine, x: f32, y: f32, kind: physics.BodyKind) bool {
        if (self.body_count >= MAX_BODIES) return false;
        const radius: f32 = switch (kind) {
            .star => 40,
            .black_hole => 28,
            .relay => 22,
            .target => 20,
            .planet => 32,
        };
        const mass: f32 = switch (kind) {
            .star => 3800000,
            .black_hole => 4800000,
            .relay => 1000000,
            .target => 0,
            .planet => 2000000,
        };
        self.bodies[self.body_count] = .{
            .x = x,
            .y = y,
            .radius = radius,
            .mass = mass,
            .kind = kind,
            .active = true,
        };
        self.body_count += 1;
        self.recountTargets();
        self.recomputePrediction();
        return true;
    }
};

test "engine lifecycle fire and reset" {
    var e = Engine.init();
    try std.testing.expectEqual(GameStatus.aiming, e.status);
    try std.testing.expect(e.fire());
    try std.testing.expectEqual(GameStatus.flying, e.status);
    e.step(0.016);
    try std.testing.expect(e.trail_len >= 1);
}

test "engine auto aim computes solution" {
    var e = Engine.init();
    _ = e.autoAimHint();
    try std.testing.expect(e.predict_len > 2);
}
