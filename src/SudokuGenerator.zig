const std = @import("std");
const SudokuSolver = @import("SudokuSolver.zig");
const Sudoku = @import("Sudoku.zig");

const Self = @This();

solver: SudokuSolver,

pub fn init(allocator: std.mem.Allocator) !Self {
    return Self{
        .solver = try SudokuSolver.init(allocator),
    };
}

pub fn reset(self: *Self) void {
    self.solver.reset();
}

pub fn deinit(self: *Self) void {
    self.solver.deinit();
}

pub fn generate(self: *Self) Sudoku.Digits {
    var empty_board: Sudoku.CandidateSet = Sudoku.CandiateEmptyBoard;
    var clear_index: [81]u8 = undefined;
    for (0..81) |i| {
        clear_index[i] = @intCast(i);
    }
    

    std.rand.shuffle(u8, &clear_index, &std.rand.DefaultPrng.init(0));
    for (clear_index) |index| {
        const pos = Sudoku.fromIndex(@as(usize, index));
        const current_candidates = empty_board[@as(usize, index)];
        var candidates: [9]u8 = undefined;
        var candidate_count: usize = 0;
        for (1..9) |digit| {
            const bit = Sudoku.digitToCandidateBit(digit);
            if ((current_candidates & bit) != 0) {
                candidates[candidate_count] = digit;
                candidate_count += 1;
            }
        }
        std.rand.shuffle(u8, candidates[0..candidate_count], &std.rand.DefaultPrng.init(0));
        var cleared = false;
        for (candidates[0..candidate_count]) |digit| {
            const new_board = Sudoku.tryEliminateCandidate(empty_board, pos.row, pos.col, digit);
            if (new_board) |candidate_set| {
                // Check if unique solution remains
                const solutions = self.solver.SolveAll(candidate_set, 2);
                if (solutions.getCount() == 1) {
                    empty_board = candidate_set;
                    cleared = true;
                    break;
                }
            }
        }
        if (!cleared) {
            // restore candidates
            empty_board = Sudoku.restoreCandidate(empty_board, pos.row, pos.col);
        }
    }


}
