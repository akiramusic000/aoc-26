const std = @import("std");
const Reader = std.Io.Reader;
const Dir = std.Io.Dir;
const ArrayList = std.ArrayList;
const HashMap = std.AutoHashMap;
const Allocator = std.mem.Allocator;

const phase2 = true;

const Command = union(enum) {
    num: u8,
    mul: u8,
    div: u8,
    trans: struct { u8, u8 },
    oct: void,
    bksp: void,
};

fn apply(command: Command, num: usize) usize {
    const out = num: switch (command) {
        .num => |n| break :num num * 10 + n,
        .mul => |n| break :num num * n,
        .div => |n| break :num @divFloor(num, n),
        .trans => |trans| {
            const start, const new = trans;

            var buffer: [16]u8 = undefined;
            const num_str = std.mem.print(&buffer, "{}", .{num}) catch unreachable;
            std.mem.replaceScalar(u8, num_str, start + '0', new + '0');
            break :num std.fmt.parseInt(usize, num_str, 10) catch unreachable;
        },
        .oct => {
            var buffer: [16]u8 = undefined;
            const num_str = std.mem.print(&buffer, "{o}", .{num}) catch unreachable;
            break :num std.fmt.parseInt(usize, num_str, 10) catch unreachable;
        },
        .bksp => break :num @divFloor(num, 10),
    };

    if (phase2 and out > 9999) {
        return num;
    } else {
        return out;
    }
}

fn readByte(reader: *Reader) Reader.ShortError!?u8 {
    return reader.takeByte() catch |e| switch (e) {
        error.EndOfStream => null,
        error.ReadFailed => return error.ReadFailed,
    };
}

fn search(commands: []const Command, gpa: Allocator) !HashMap(usize, usize) {
    var map: HashMap(usize, usize) = .init(gpa);
    try map.put(0, 0);
    try searchInner(commands, &map, 0, 1);

    return map;
}

fn searchInner(commands: []const Command, hash_map: *HashMap(usize, usize), start: usize, level: usize) !void {
    if (level == 4 and !phase2) {
        return;
    }

    for (commands) |command| {
        // for (0..(level - 1)) |_| std.debug.print("    ", .{});
        // std.debug.print("{}\n", .{command});

        const new = apply(command, start);
        const result = try hash_map.getOrPut(new);

        if (phase2 and result.found_existing) continue;

        if (result.found_existing and result.value_ptr.* <= level) {
            // std.debug.print("{}\n", .{new});
            continue;
        }

        result.value_ptr.* = level;

        // for (0..(level - 1)) |_| std.debug.print("    ", .{});
        std.debug.print("{}\n", .{new});

        try searchInner(commands, hash_map, new, level + 1);
    }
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

    var buffer: [1024]u8 = undefined;
    var reader = input_file.reader(io, &buffer);

    var commands = ArrayList(Command).empty;
    defer commands.deinit(gpa);

    parse: while (true) {
        bracket: while (true) {
            if (try readByte(&reader.interface)) |c| {
                if (c == '[') break :bracket;
            } else break :parse;
        }

        switch (try readByte(&reader.interface) orelse break :parse) {
            '0'...'9' => |c| {
                switch (try reader.interface.peekByte()) {
                    ']' => try commands.append(gpa, .{
                        .num = c - '0',
                    }),
                    '-' => {
                        const arrow = try reader.interface.take(2);
                        if (!std.mem.eql(u8, arrow, "->")) @panic("parse error!");
                        try commands.append(gpa, .{
                            .trans = .{ c - '0', try reader.interface.takeByte() - '0' },
                        });
                    },
                    else => @panic("parse error!"),
                }
            },
            '/' => try commands.append(gpa, .{
                .div = try reader.interface.takeByte() - '0',
            }),
            '*' => try commands.append(gpa, .{
                .mul = try reader.interface.takeByte() - '0',
            }),
            'o' => {
                const ct = try reader.interface.take(2);
                if (std.mem.eql(u8, ct, "ct")) try commands.append(gpa, .{ .oct = {} });
            },
            'b' => {
                const ksp = try reader.interface.take(3);
                if (std.mem.eql(u8, ksp, "ksp")) try commands.append(gpa, .{ .bksp = {} });
            },
            else => @panic("parse error!"),
        }
    }

    var map = try search(commands.items, gpa);
    defer map.deinit();

    var iter = map.keyIterator();
    var out: usize = 0;
    while (iter.next()) |key| {
        out += key.*;
    }

    std.debug.print("{}\n", .{out});
}
