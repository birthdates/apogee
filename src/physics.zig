const std = @import("std");

pub const Vec2 = struct {
    x: f32,
    y: f32,

    pub fn add(a: Vec2, b: Vec2) Vec2 {
        return .{ .x = a.x + b.x, .y = a.y + b.y };
    }

    pub fn sub(a: Vec2, b: Vec2) Vec2 {
        return .{ .x = a.x - b.x, .y = a.y - b.y };
    }

    pub fn scale(a: Vec2, s: f32) Vec2 {
        return .{ .x = a.x * s, .y = a.y * s };
    }

    pub fn dot(a: Vec2, b: Vec2) f32 {
        return a.x * b.x + a.y * b.y;
    }

    pub fn lenSq(a: Vec2) f32 {
        return a.x * a.x + a.y * a.y;
    }

    pub fn len(a: Vec2) f32 {
        return @sqrt(a.lenSq());
    }

    pub fn norm(a: Vec2) Vec2 {
        const l = a.len();
        if (l < 1e-6) return .{ .x = 0, .y = 0 };
        return .{ .x = a.x / l, .y = a.y / l };
    }
};

pub const BodyKind = enum(u8) {
    planet = 0,
    star = 1,
    black_hole = 2,
    relay = 3,
    target = 4,
};

pub const Body = struct {
    x: f32 = 0,
    y: f32 = 0,
    radius: f32 = 24,
    mass: f32 = 12000,
    kind: BodyKind = .planet,
    orbit_center_x: f32 = 0,
    orbit_center_y: f32 = 0,
    orbit_radius: f32 = 0,
    orbit_speed: f32 = 0,
    orbit_angle: f32 = 0,
    active: bool = false,
};

pub const GRAVITY_G: f32 = 1.0;
pub const SOFTENING_SQ: f32 = 144.0;
pub const MAX_ACCEL: f32 = 950.0;

pub fn accelAt(pos: Vec2, bodies: []const Body) Vec2 {
    var ax: f32 = 0;
    var ay: f32 = 0;
    for (bodies) |b| {
        if (!b.active) continue;
        if (b.kind == .target) continue;
        const dx = b.x - pos.x;
        const dy = b.y - pos.y;
        const dist_sq = dx * dx + dy * dy + SOFTENING_SQ;
        const dist = @sqrt(dist_sq);
        const inv = 1.0 / (dist_sq * dist);
        const f = GRAVITY_G * b.mass * inv;
        ax += dx * f;
        ay += dy * f;
    }
    const mag_sq = ax * ax + ay * ay;
    if (mag_sq > MAX_ACCEL * MAX_ACCEL) {
        const s = MAX_ACCEL / @sqrt(mag_sq);
        ax *= s;
        ay *= s;
    }
    return .{ .x = ax, .y = ay };
}

pub const State = struct {
    pos: Vec2,
    vel: Vec2,
};

/// 4th-order Runge-Kutta integrator for stable curved orbital trajectories.
pub fn rk4Step(s: State, bodies: []const Body, dt: f32) State {
    const a1 = accelAt(s.pos, bodies);
    const k1_pos = s.vel;
    const k1_vel = a1;

    const p2 = s.pos.add(k1_pos.scale(dt * 0.5));
    const v2 = s.vel.add(k1_vel.scale(dt * 0.5));
    const a2 = accelAt(p2, bodies);
    const k2_pos = v2;
    const k2_vel = a2;

    const p3 = s.pos.add(k2_pos.scale(dt * 0.5));
    const v3 = s.vel.add(k2_vel.scale(dt * 0.5));
    const a3 = accelAt(p3, bodies);
    const k3_pos = v3;
    const k3_vel = a3;

    const p4 = s.pos.add(k3_pos.scale(dt));
    const v4 = s.vel.add(k3_vel.scale(dt));
    const a4 = accelAt(p4, bodies);
    const k4_pos = v4;
    const k4_vel = a4;

    const w = dt / 6.0;
    const next_pos = Vec2{
        .x = s.pos.x + w * (k1_pos.x + 2.0 * k2_pos.x + 2.0 * k3_pos.x + k4_pos.x),
        .y = s.pos.y + w * (k1_pos.y + 2.0 * k2_pos.y + 2.0 * k3_pos.y + k4_pos.y),
    };
    const next_vel = Vec2{
        .x = s.vel.x + w * (k1_vel.x + 2.0 * k2_vel.x + 2.0 * k3_vel.x + k4_vel.x),
        .y = s.vel.y + w * (k1_vel.y + 2.0 * k2_vel.y + 2.0 * k3_vel.y + k4_vel.y),
    };
    return .{ .pos = next_pos, .vel = next_vel };
}

pub fn updateOrbits(bodies: []Body, dt: f32) void {
    for (bodies) |*b| {
        if (!b.active or b.orbit_radius <= 0 or b.orbit_speed == 0) continue;
        b.orbit_angle += b.orbit_speed * dt;
        b.x = b.orbit_center_x + @cos(b.orbit_angle) * b.orbit_radius;
        b.y = b.orbit_center_y + @sin(b.orbit_angle) * b.orbit_radius;
    }
}

pub fn hitBody(pos: Vec2, radius: f32, bodies: []const Body) ?usize {
    for (bodies, 0..) |b, i| {
        if (!b.active) continue;
        const dx = pos.x - b.x;
        const dy = pos.y - b.y;
        const r = b.radius + radius;
        if (dx * dx + dy * dy <= r * r) {
            return i;
        }
    }
    return null;
}

/// Predict future trajectory points into `out` (x, y pairs).
pub fn predictTrajectory(
    start_pos: Vec2,
    start_vel: Vec2,
    bodies: []const Body,
    steps: usize,
    dt: f32,
    out: []Vec2,
) usize {
    var s = State{ .pos = start_pos, .vel = start_vel };
    var count: usize = 0;
    const max_steps = @min(steps, out.len);
    while (count < max_steps) : (count += 1) {
        s = rk4Step(s, bodies, dt);
        out[count] = s.pos;
        if (hitBody(s.pos, 3.0, bodies)) |idx| {
            _ = idx;
            count += 1;
            break;
        }
        if (s.pos.x < -80 or s.pos.x > 1360 or s.pos.y < -80 or s.pos.y > 800) {
            count += 1;
            break;
        }
    }
    return count;
}

test "vec2 basic ops" {
    const a = Vec2{ .x = 3, .y = 4 };
    try std.testing.expectApproxEqAbs(@as(f32, 5.0), a.len(), 1e-4);
    const n = a.norm();
    try std.testing.expectApproxEqAbs(@as(f32, 1.0), n.len(), 1e-4);
}

test "rk4 curves toward massive body" {
    const bodies = [_]Body{
        .{ .x = 640, .y = 360, .radius = 30, .mass = 900000, .kind = .star, .active = true },
    };
    const s0 = State{
        .pos = .{ .x = 640, .y = 200 },
        .vel = .{ .x = 120, .y = 0 },
    };
    const s1 = rk4Step(s0, &bodies, 0.05);
    // Gravity pulls downward (+y)
    try std.testing.expect(s1.vel.y > 0);
    try std.testing.expect(s1.pos.x > s0.pos.x);
}
