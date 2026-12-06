const std = @import("std");

const day1 = @import("bin/day1.zig");
const day2 = @import("bin/day2.zig");
const day2phase2 = @import("bin/day2phase2.zig");
const day3 = @import("bin/day3.zig");
const day3phase2 = @import("bin/day3phase2.zig");
const day4 = @import("bin/day4.zig");
const day5 = @import("bin/day5.zig");

pub fn main(init: std.process.Init) !void {
    try day1.main(init);
    try day2.main(init);
    try day2phase2.main(init);
    try day3.main(init);
    try day4.main(init);
    try day5.main(init);
}
