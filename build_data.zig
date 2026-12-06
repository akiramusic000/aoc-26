const std = @import("std");
const Build = std.Build;
const Options = Build.Step.Options;

const build = @import("build.zig");

pub const mod_names = [_][]const u8{};
pub const exe_names = [_][]const u8{ "day1", "day2", "day2phase2", "day3", "day3phase2", "day4", "day5" };

pub fn options(b: *Build, o: *Options) void {
    _ = b;
    _ = o;
}

pub fn callback(b: *Build, mods: build.Mods) void {
    _ = b;
    _ = mods;
}
