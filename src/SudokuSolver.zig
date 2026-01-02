const std = @import("std");
const Sudoku = @import("Sudoku.zig");

pub const SolveNode = struct {
    node: std.SinglyLinkedList.Node = .{},
    board: Sudoku.CandidateSet = Sudoku.CandiateEmptyBoard,
    offset: usize = 0,
    candidate: [9]u8 = .{ 1, 2, 3, 4, 5, 6, 7, 8, 9 },
};

pool: std.heap.MemoryPool(SolveNode),
const Self = @This();
pub fn init(allocator: std.mem.Allocator) Self {
    return Self{
        .pool = .init(allocator),
    };
}

pub fn deinit(self: *Self) void {
    self.pool.deinit();
}

pub fn reset(self: *Self) void {
    self.pool.reset(.retain_capacity);
}

pub fn Solve(self: *Self, candidates: Sudoku.CandidateSet, options: struct {
    randomize: bool = false,
    seed: u64 = 0,
}) !?Sudoku.CandidateSet {
    var random: std.Random.DefaultPrng = .init(options.seed);
    var collection: std.SinglyLinkedList = .{};
    const initial_node: *SolveNode = try self.pool.create();
    initial_node.* = .{
        .board = candidates,
    };
    if (options.randomize) {
        random.random().shuffle(u8, &initial_node.candidate);
    }
    collection.prepend(&initial_node.node);

    new_round: while (collection.popFirst()) |node| {
        const candidate: *SolveNode = @fieldParentPtr("node", node);
        if (Sudoku.findBestCandidate(candidate.board)) |best_index| {
            while (candidate.offset < candidate.candidate.len) : (candidate.offset += 1) {
                const digit = candidate.candidate[candidate.offset];
                const bit: u16 = Sudoku.digitToCandidateBit(digit);
                if ((bit & candidate.board[best_index]) != 0) {
                    const pos = Sudoku.fromIndex(best_index);
                    const new_candidate: *SolveNode = try self.pool.create();
                    new_candidate.* = .{
                        .board = Sudoku.tryEliminateCandidate(candidate.board, pos.row, pos.col, digit).?,
                        .candidate = candidate.candidate,
                    };
                    collection.prepend(&new_candidate.node);
                    continue :new_round;
                }
            }
            // No candidates led to a solution, discard this path
            self.pool.destroy(candidate);
        } else if(Sudoku.isSolvedCandidateBoard(candidate.board)) {
            return candidate.board;
        }
    }
    return null;
}

pub fn SolveAll(self: *Self, candidates: Sudoku.CandidateSet, max_solutions: usize) std.SinglyLinkedList {
    var collection: std.SinglyLinkedList = .{};
    var completed_solutions: std.SinglyLinkedList = .{};
    var solution_count: usize = 0;
    const initial_node = try self.pool.create(SolveNode{
        .board = candidates,
    });
    collection.prepend(&self.pool, &initial_node.node);

    new_round: while (collection.popFirst()) |node| {
        if (solution_count >= max_solutions) break;
        const candidate: SolveNode = @fieldParentPtr("node", node);
        if (Sudoku.findBestCandidate(candidate.board)) |best_index| {
            while (candidate.offset < candidate.candidate.len) : (candidate.offset += 1) {
                const digit = candidate.candidate[candidate.offset];
                const bit: u16 = Sudoku.digitToCandidateBit(digit);
                if ((bit & candidate.board[best_index]) != 0) {
                    const pos = Sudoku.fromIndex(best_index);
                    const new_candidate = try self.pool.create(SolveNode{
                        .board = Sudoku.tryEliminateCandidate(candidate.board, pos.row, pos.col, digit).?,
                    });
                    collection.prepend(&self.pool, &new_candidate.node);
                    continue :new_round;
                }
            }
            // No candidates led to a solution, discard this path
            self.pool.destroy(candidate);
        } else {
            completed_solutions.prepend(&self.pool, &candidate.node);
            solution_count += 1;
        }
    }
    return completed_solutions;
}
