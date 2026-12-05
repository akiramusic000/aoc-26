const std = @import("std");
const Dir = std.Io.Dir;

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

    while (reader.interface.takeByte() catch |e|
        switch (e) {
            error.EndOfStream => null,
            else => return e,
        }) |c|
    {
        while (true) {
            count += 1;
            if (buffer[count % buffer.len] == c) break;
        }
    }

    std.debug.print("{}\n", .{count});
}
