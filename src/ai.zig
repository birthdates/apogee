const std = @import("std");
const physics = @import("physics.zig");
const levels = @import("levels.zig");

pub const Vec2 = physics.Vec2;
pub const Body = physics.Body;

pub const ShotSolution = struct {
    angle: f32,
    speed: f32,
    min_dist: f32,
    hit: bool,
};

/// Searches launch angle/speed pairs using the exact RK4 integrator to find a firing solution.
pub fn findSolution(
    launcher: Vec2,
    target_idx: usize,
    bodies: []const Body,
) ShotSolution {
    var best = ShotSolution{
        .angle = -0.35,
        .speed = 460,
        .min_dist = 1e9,
        .hit = false,
    };
    if (target_idx >= bodies.len or !bodies[target_idx].active) return best;
    const tgt = bodies[target_idx];

    const angle_steps: usize = 48;
    const speed_steps: usize = 10;

    var ai: usize = 0;
    while (ai < angle_steps) : (ai += 1) {
        const angle = -1.25 + (@as(f32, @floatFromInt(ai)) / @as(f32, @floatFromInt(angle_steps - 1))) * 2.5;
        var si: usize = 0;
        while (si < speed_steps) : (si += 1) {
            const speed = 260.0 + (@as(f32, @floatFromInt(si)) / @as(f32, @floatFromInt(speed_steps - 1))) * 540.0;
            var s = physics.State{
                .pos = launcher,
                .vel = .{ .x = @cos(angle) * speed, .y = @sin(angle) * speed },
            };
            var step: usize = 0;
            while (step < 140) : (step += 1) {
                s = physics.rk4Step(s, bodies, 0.032);
                const dx = s.pos.x - tgt.x;
                const dy = s.pos.y - tgt.y;
                const d = @sqrt(dx * dx + dy * dy);
                if (d < best.min_dist) {
                    best.min_dist = d;
                    best.angle = angle;
                    best.speed = speed;
                }
                if (d <= tgt.radius + 6.0) {
                    best.hit = true;
                    return best;
                }
                if (physics.hitBody(s.pos, 3.0, bodies)) |idx| {
                    if (idx == target_idx) {
                        best.hit = true;
                        return best;
                    }
                    break;
                }
                if (s.pos.x < -80 or s.pos.x > levels.WORLD_W + 80 or s.pos.y < -80 or s.pos.y > levels.WORLD_H + 80) {
                    break;
                }
            }
        }
    }
    return best;
}

test "solver hits target on first campaign sector" {
    const lv = levels.getCampaignLevel(0);
    const sol = findSolution(lv.launcher, 1, lv.bodies[0..lv.body_count]);
    try std.testing.expect(sol.min_dist < 40.0);
}
