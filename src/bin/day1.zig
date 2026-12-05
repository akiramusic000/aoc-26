const std = @import("std");
const HashMap = std.AutoArrayHashMapUnmanaged;
const Io = std.Io;
const Dir = Io.Dir;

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

    var reader = input_file.reader(io, &.{});

    var preserve: usize = 0;
    var input_buffer: [1024]u8 = undefined;

    var map = HashMap(u32, u32).empty;
    defer map.deinit(gpa);

    while (true) {
        const len = try reader.interface.readSliceShort(input_buffer[preserve..]);
        if (len == 0) break;

        var start: usize = 0;
        var i: usize = preserve;
        while (i < len) : (i += 1) {
            if (input_buffer[i] == '\n') {
                const int = try std.fmt.parseInt(u32, input_buffer[start..i], 10);
                const result = try map.getOrPut(gpa, int);
                if (result.found_existing) {
                    result.value_ptr.* += 1;
                } else {
                    result.value_ptr.* = 1;
                }

                start = i + 1;
            }
        }

        preserve = i - start;
        @memmove(input_buffer[0..preserve], input_buffer[0..len][start..]);
    }

    const C = struct {
        values: []u32,

        pub fn lessThan(ctx: @This(), a_index: usize, b_index: usize) bool {
            if (phase2) {
                return ctx.values[a_index] < ctx.values[b_index];
            } else {
                return ctx.values[a_index] > ctx.values[b_index];
            }
        }
    };

    map.sort(C{ .values = map.values() });

    var product: u64 = 1;

    for (0..3) |i| {
        const entry = map.entries.get(i);

        std.debug.print("{} {}\n", .{ entry.key, entry.value });

        product *= entry.key;
    }

    std.debug.print("{}\n", .{product});
}
