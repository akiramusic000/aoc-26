const std = @import("std");
const Dir = std.Io.Dir;

const phase2 = true;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var args = try init.minimal.args.iterateAllocator(gpa);
    defer args.deinit();

    _ = args.next(); // skip executable

    const filename = args.next() orelse {
        std.debug.print("Missing input!\n", .{});
        return;
    };

    const cwd = Dir.cwd();

    const input_file = try cwd.openFile(io, filename, .{});
    defer input_file.close(io);

    var reader_buffer: [1024]u8 = undefined;
    var reader = input_file.reader(io, &reader_buffer);

    var count: usize = 0;
    const buffer = "roygbv".*;
    var counts: [buffer.len]usize = @splat(0);

    while (reader.interface.takeByte() catch |e|
        switch (e) {
            error.EndOfStream => null,
            else => return e,
        }) |c|
    {
        for (buffer, 0..buffer.len) |bc, bi| {
            if (c == bc) {
                counts[bi] += 1;
            }
        }
    }

    for (0..6) |i| {
        const ci = (6 - i) % 6;
        const ccount = counts[ci];
        const c = buffer[ci];

        for (0..ccount) |_| {
            std.debug.print("{c}", .{c});

            while (true) {
                count += 1;
                if (buffer[count % buffer.len] == c) break;
            }
        }
    }
    std.debug.print("\n", .{});

    std.debug.print("{}\n", .{count});
}
