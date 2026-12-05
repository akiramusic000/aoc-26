const std = @import("std");
const Dir = std.Io.Dir;
const Allocator = std.mem.Allocator;

fn check(commands: []const u8, pattern: []const u8) bool {
    var i: usize = 0;
    for (pattern) |c| {
        const command = commands[i % commands.len];
        if (command != c and c != '?') return false;

        i += 1;
    }

    return true;
}

fn length(pattern: []const u8, gpa: Allocator) Allocator.Error!usize {
    var i: usize = 1;
    const buffer = try gpa.alloc(?u8, pattern.len);
    defer gpa.free(buffer);

    while (true) : (i += 1) {
        if (try checkLength(pattern, i, buffer)) return i;
    }
}

fn checkLength(pattern: []const u8, len: usize, required: []?u8) Allocator.Error!bool {
    @memset(required, null);

    for (pattern, 0..pattern.len) |p, i| {
        if (p != '?') {
            if (required[i % len]) |existing| {
                if (existing != p) return false;
            }

            required[i % len] = p;
        }
    }

    std.debug.print(": ", .{});

    for (0..len) |i| {
        if (required[i]) |c| {
            std.debug.print("{c}", .{c});
        } else {
            std.debug.print("?", .{});
        }
    }

    std.debug.print("\n", .{});

    return true;
}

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

    var reader = input_file.reader(io, &.{});

    var input = try reader.interface.readAllocAll(gpa, try reader.getSize());
    defer gpa.free(input);

    var out: usize = 0;
    var total: usize = 0;

    var start: usize = 0;
    for (0..input.len) |i| {
        if (input[i] == '\n') {
            total += 1;

            const line = input[start..i];
            // std.debug.print("{s}", .{line});
            out += try length(line, init.gpa);

            start = i + 1;
        }
    }

    std.debug.print("{} {}\n", .{ out, total });
}
