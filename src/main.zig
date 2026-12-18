const std = @import("std");
const engine = @import("engine.zig");
const levels = @import("levels.zig");

pub fn main() !void {
    std.debug.print("Apogee Orbital Artillery Engine (Zig)\n", .{});
    std.debug.print("=====================================\n", .{});

    var e = engine.Engine.init();
    var total_cleared: usize = 0;

    for (0..levels.CAMPAIGN_COUNT) |i| {
        e.loadCampaign(i);
        const lv = levels.getCampaignLevel(i);
        const hit = e.autoAimHint();
        if (hit) total_cleared += 1;
        std.debug.print(
            "Sector {d}: {s:<18} | par={d} | bodies={d} | angle={d:.2} rad | power={d:.0} | solver={s}\n",
            .{
                lv.id,
                lv.name,
                lv.par_shots,
                lv.body_count,
                e.aim_angle,
                e.aim_power,
                if (hit) "LOCK" else "MISS",
            },
        );
    }

    std.debug.print("-------------------------------------\n", .{});
    std.debug.print("Solver locked {d}/{d} campaign sectors.\n", .{ total_cleared, levels.CAMPAIGN_COUNT });
}

test {
    _ = @import("physics.zig");
    _ = @import("levels.zig");
    _ = @import("ai.zig");
    _ = @import("engine.zig");
}
