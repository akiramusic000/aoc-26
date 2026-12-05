const std = @import("std");
const Dir = std.Io.Dir;

const Table = struct {
    array: []bool,
    line_len: usize,

    fn get(self: Table, row: usize, column: usize) bool {
        if (row >= self.line_len or column >= self.line_len) return false;

        const index = row * self.line_len + column;
        if (index < self.array.len) {
            return self.array[index];
        } else {
            return false;
        }
    }

    fn checkSquare(self: Table, row1: usize, column1: usize, row2: usize, column2: usize) bool {
        const line = Line.init(row1, column1, row2, column2);
        // ignore zero-sized lines
        if (row1 == row2 and column1 == column2) return false;
        // only count one permutation of a square
        if (column1 == column2) return false;

        const downright_row, const downright_column = line.rotate().apply(row2, column2) orelse return false;
        const downleft_row, const downleft_column = line.rotate().rotate().apply(downright_row, downright_column) orelse return false;

        const out = self.get(downright_row, downright_column) and //
            self.get(downleft_row, downleft_column);

        if (out) {
            std.debug.print("({}, {}), ({}, {})\n({}, {}), ({}, {})\n\n", .{
                column1, row1, //
                column2, row2, //
                downleft_column, downleft_row, //
                downright_column, downright_row, //
            });
        }

        return out;
    }
};

const Line = struct {
    x: isize,
    y: isize,

    fn init(row1: usize, column1: usize, row2: usize, column2: usize) Line {
        return Line{
            .x = @as(isize, @intCast(column2)) - @as(isize, @intCast(column1)),
            .y = @as(isize, @intCast(row2)) - @as(isize, @intCast(row1)),
        };
    }

    fn apply(self: Line, row: usize, column: usize) ?struct { usize, usize } {
        // check for underflow
        if (row < -self.y) return null;
        if (column < -self.x) return null;

        return .{
            @intCast(@as(isize, @intCast(row)) + self.y),
            @intCast(@as(isize, @intCast(column)) + self.x),
        };
    }

    fn rotate(self: Line) Line {
        return Line{
            .x = self.y,
            .y = -self.x,
        };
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

    for (0..line_len) |row1| {
        for (0..line_len) |column1| {
            if (table.get(row1, column1)) {
                for (row1..line_len) |row2| {
                    for (column1..line_len) |column2| {
                        if (table.get(row2, column2)) {
                            if (table.checkSquare(row1, column1, row2, column2)) {
                                squares += 1;
                            }
                        }
                    }
                }
            }
        }
    }

    std.debug.print("{}\n", .{squares});
}
