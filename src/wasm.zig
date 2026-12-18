const engine = @import("engine.zig");
const physics = @import("physics.zig");

var g_engine: engine.Engine = .{};
var g_initialized: bool = false;

fn ensureInit() *engine.Engine {
    if (!g_initialized) {
        g_engine = engine.Engine.init();
        g_initialized = true;
    }
    return &g_engine;
}

export fn apogee_init() void {
    g_engine = engine.Engine.init();
    g_initialized = true;
}

export fn apogee_load_campaign(index: u32) void {
    ensureInit().loadCampaign(index);
}

export fn apogee_load_procedural(seed: u32) void {
    ensureInit().loadProcedural(@as(u64, seed));
}

export fn apogee_set_aim(angle: f32, power: f32) void {
    ensureInit().setAim(angle, power);
}

export fn apogee_fire() u32 {
    return if (ensureInit().fire()) 1 else 0;
}

export fn apogee_auto_aim() u32 {
    return if (ensureInit().autoAimHint()) 1 else 0;
}

export fn apogee_step(dt: f32) void {
    ensureInit().step(dt);
}

export fn apogee_add_body(x: f32, y: f32, kind: u8) u32 {
    const k: physics.BodyKind = switch (kind) {
        1 => .star,
        2 => .black_hole,
        3 => .relay,
        4 => .target,
        else => .planet,
    };
    return if (ensureInit().addCustomWell(x, y, k)) 1 else 0;
}

export fn apogee_get_status() u32 {
    return @intFromEnum(ensureInit().status);
}

export fn apogee_get_level_id() u32 {
    return ensureInit().level_id;
}

export fn apogee_get_par_shots() u32 {
    return ensureInit().par_shots;
}

export fn apogee_get_shots() u32 {
    return ensureInit().shots_fired;
}

export fn apogee_get_score() u32 {
    return ensureInit().score;
}

export fn apogee_get_total_score() u32 {
    return ensureInit().total_score;
}

export fn apogee_get_targets_left() u32 {
    return ensureInit().targets_left;
}

export fn apogee_get_event_seq() u32 {
    return ensureInit().event_seq;
}

export fn apogee_get_last_event() u32 {
    return @intFromEnum(ensureInit().last_event);
}

export fn apogee_get_launcher_x() f32 {
    return ensureInit().launcher.x;
}

export fn apogee_get_launcher_y() f32 {
    return ensureInit().launcher.y;
}

export fn apogee_get_aim_angle() f32 {
    return ensureInit().aim_angle;
}

export fn apogee_get_aim_power() f32 {
    return ensureInit().aim_power;
}

export fn apogee_get_proj_active() u32 {
    return if (ensureInit().proj.active) 1 else 0;
}

export fn apogee_get_proj_x() f32 {
    return ensureInit().proj.x;
}

export fn apogee_get_proj_y() f32 {
    return ensureInit().proj.y;
}

export fn apogee_get_proj_vx() f32 {
    return ensureInit().proj.vx;
}

export fn apogee_get_proj_vy() f32 {
    return ensureInit().proj.vy;
}

export fn apogee_get_body_count() u32 {
    return @intCast(ensureInit().body_count);
}

export fn apogee_get_body_active(i: u32) u32 {
    const e = ensureInit();
    if (i >= e.body_count) return 0;
    return if (e.bodies[i].active) 1 else 0;
}

export fn apogee_get_body_x(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.body_count) return 0;
    return e.bodies[i].x;
}

export fn apogee_get_body_y(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.body_count) return 0;
    return e.bodies[i].y;
}

export fn apogee_get_body_radius(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.body_count) return 0;
    return e.bodies[i].radius;
}

export fn apogee_get_body_kind(i: u32) u32 {
    const e = ensureInit();
    if (i >= e.body_count) return 0;
    return @intFromEnum(e.bodies[i].kind);
}

export fn apogee_get_predict_len() u32 {
    return @intCast(ensureInit().predict_len);
}

export fn apogee_get_predict_x(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.predict_len) return 0;
    return e.predict[i].x;
}

export fn apogee_get_predict_y(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.predict_len) return 0;
    return e.predict[i].y;
}

export fn apogee_get_trail_len() u32 {
    return @intCast(ensureInit().trail_len);
}

export fn apogee_get_trail_x(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.trail_len) return 0;
    return e.trail[i].x;
}

export fn apogee_get_trail_y(i: u32) f32 {
    const e = ensureInit();
    if (i >= e.trail_len) return 0;
    return e.trail[i].y;
}
