const std = @import("std");
const SudokuSolver = @import("SudokuSolver.zig");
const Sudoku = @import("Sudoku.zig");

// This example show how to upgrade a request to websocket.
pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .{};
    defer if (gpa.deinit() == .leak) @panic("found memory leaks");
    const allocator = gpa.allocator();

    var solver: SudokuSolver = .init(allocator);
    defer solver.deinit();
    if (try solver.Solve(Sudoku.CandiateEmptyBoard, .{
        .randomize = true,
        .seed = @intCast(std.time.milliTimestamp()),
    })) |res| {
        std.log.info("Random Board: {f}", .{Sudoku.fmtBoard(Sudoku.CandidatesToDigits(res))});
    } else {
        std.log.err("Failed to solve sudoku", .{});
    }
}
