const std = @import("std");
const Dir = std.Io.Dir;

const Table = struct {
    array: []bool,
    line_len: usize,

    fn get(self: Table, row: usize, column: usize) bool {
        const index = row * self.line_len + column;
        if (index < self.array.len) {
            return self.array[index];
        } else {
            return false;
        }
    }
};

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

    var input_buffer: [1024]u8 = undefined;
    var reader = input_file.reader(io, &input_buffer);

    const first = try reader.interface.peekGreedy(1);
    const line_len = std.mem.find(u8, first, "\n").?;

    const table_slice = try gpa.alloc(bool, line_len * line_len);
    defer gpa.free(table_slice);
    @memset(table_slice, false);

    {
        var i: usize = 0;

        while (reader.interface.takeByte() catch |e| switch (e) {
            error.EndOfStream => null,
            else => return e,
        }) |c| : (i += 1) {
            if (i >= table_slice.len) break;
            if (c == '\n') i -= 1;
            if (c == '#') table_slice[i] = true;
        }
    }

    const table = Table{
        .array = table_slice,
        .line_len = line_len,
    };

    var squares: usize = 0;

    for (0..line_len) |row| {
        for (0..line_len) |column| {
            if (table.get(row, column)) {
                for ((column + 1)..line_len) |n| {
                    if (table.get(row, n)) {
                        const offset = n - column;

                        const down = table.get(row + offset, column);
                        const corner = table.get(row + offset, column + offset);

                        if (down and corner) {
                            std.debug.print("{}x{} {}\n", .{ row, column, offset });
                            squares += 1;
                        }
                    }
                }
            }
        }
    }

    std.debug.print("{}\n", .{squares});
}
