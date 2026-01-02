const std = @import("std");

// represents the Sudoku board as a flat array of 81 u8 values
pub const Digits = [81]u8;
// Each bit represents a candidate digit (1-9)
// single bit set means only one candidate
// multiple bits set means multiple candidates possible
pub const CandidateSet = [81]u16;
pub const MaxCandidates = 0x1FF; // 9 bits set
pub const CandiateEmptyBoard: CandidateSet = .{MaxCandidates} ** 81;
pub fn toIndex(row: usize, col: usize) usize {
    std.debug.assert(row < 9);
    std.debug.assert(col < 9);
    return row * 9 + col;
}

pub fn fromIndex(index: usize) struct { row: u8, col: u8 } {
    std.debug.assert(index < 81);
    return .{ .row = @intCast(index / 9), .col = @intCast(index % 9) };
}

pub fn digitToCandidateBit(digit: u8) u16 {
    if (digit == 0) return 0;
    std.debug.assert(digit >= 0 and digit <= 9);
    return @as(u16, 1) << @intCast(digit - 1);
}

pub fn isSolvedCandidateBoard(candidates: CandidateSet) bool {
    for (candidates) |c| {
        if (c == 0) {
            return false;
        }
    }
    return true;
}

// Try to set a single value in the candidate set at (row, column) to digit.
pub fn tryEliminateCandidate(values: CandidateSet, row: u8, column: u8, digit: u8) ?CandidateSet {
    if (values[toIndex(row, column)] & digitToCandidateBit(digit) == 0) {
        return null; // digit already eliminated
    }

    const bit: u16 = digitToCandidateBit(digit);
    var res = values;
    for (0..9) |i| {
        res[toIndex(row, i)] = values[toIndex(row, i)] & ~bit; // eliminate in row
        res[toIndex(i, column)] = values[toIndex(i, column)] & ~bit; // eliminate in column
    }
    const box_start_row: u8 = (row / 3) * 3;
    const box_start_col: u8 = (column / 3) * 3;
    for (0..3) |i| {
        for (0..3) |j| {
            res[toIndex(box_start_row + i, box_start_col + j)] = values[toIndex(box_start_row + i, box_start_col + j)] & ~bit; // eliminate in box
        }
    }
    res[toIndex(row, column)] = bit; // set only this candidate
    return res;
}

pub fn restoreCandidate(values: CandidateSet, row: u8, column: u8) CandidateSet {
    var res = values;
    const bit = res[toIndex(row, column)];
    if (@popCount(bit) != 1) {
        return res; // not a single value, nothing to clear
    }
    var accum: u16 = 0;
    for (0..9) |i| {
        if(@popCount(res[toIndex(row, i)]) > 1) {
            res[toIndex(row, i)] = values[toIndex(row, i)] | bit; // add back in row 
            accum |= res[toIndex(row, i)];
        }
        if(@popCount(res[toIndex(i, column)]) > 1) {
            res[toIndex(i, column)] = values[toIndex(i, column)] | bit; // add back in column
            accum |= res[toIndex(i, column)];
        }
    }
    const box_start_row: u8 = (row / 3) * 3;
    const box_start_col: u8 = (column / 3) * 3;
    for (0..3) |i| {
        for (0..3) |j| {
            if(@popCount(res[toIndex(box_start_row + i, box_start_col + j)]) > 1) {
                res[toIndex(box_start_row + i, box_start_col + j)] = values[toIndex(box_start_row + i, box_start_col + j)] | bit; // add back in box
                accum |= res[toIndex(box_start_row + i, box_start_col + j)];
            }
        }
    }
    res[toIndex(row, column)] = accum; // set to all possible candidates
    return res;
}

pub fn DigitsToCandidates(digits: Digits) CandidateSet {
    var candidates: CandidateSet = [_]u16{0} ** (9 * 9);
    for (0..81) |i| {
        const val = digits[i];
        if (val == 0) {
            candidates[i] = 0x1FF; // all candidates possible
        } else {
            candidates[i] = 1 << (val - 1); // only one candidate
        }
    }
    return candidates;
}

pub fn CandidatesToDigits(candidates: CandidateSet) Digits {
    var digits: Digits = [_]u8{0} ** (9 * 9);
    for (0..81) |i| {
        const bits = candidates[i];
        if (@popCount(bits) == 1) {
            // only one candidate
            digits[i] = @as(u8, @ctz(bits) + 1);
        } else {
            digits[i] = 0; // multiple candidates or none
        }
    }
    return digits;
}

pub fn findBestCandidate(candidates: CandidateSet) ?usize {
    var min_size: u16 = 0xFFFF;
    var best_index: ?usize = null;
    for (candidates, 0..) |c, idx| {
        const num_candidates: u16 = @popCount(c);
        if (num_candidates < min_size and num_candidates > 1) {
            min_size = num_candidates;
            best_index = idx;
        }
    }
    return best_index;
}

pub fn boardWrite(digits: Digits, writer: *std.io.Writer) std.Io.Writer.Error!void {
    try writer.print("\n+---------+---------+---------+\n", .{});
    for (0..9) |i| {
        try writer.print("|", .{});
        for (0..9) |j| {
            const val = digits[toIndex(i, j)];
            if (val == 0) {
                try writer.print(" . ", .{});
            } else {
                try writer.print(" {d} ", .{val});
            }
            if (j % 3 == 2) {
                try writer.print("|", .{});
            }
        }
        try writer.print("\n", .{});
        if (i % 3 == 2) {
            try writer.print("+---------+---------+---------+\n", .{});
        }
    }
}

pub fn fmtBoard(digits: Digits) std.fmt.Alt(Digits, boardWrite) {
    return .{.data = digits};
}


//pub fn evaluate(board: Digits) bool {
//    // check rows
//    for (0..8) |i| {
//        // check columns
//        {
//            var seen: u16 = 0;
//            for (0..8) |j| {
//                const val = board[to_index(i, j)];
//                if (val == 0) return false; // incomplete board
//                const bit: u16 = 1 << (val - 1);
//                if ((seen & bit) != 0)
//                    return false; // duplicate found
//                seen |= bit;
//            }
//        }
//        // check rows
//        {
//            var seen: u16 = 0;
//            for (0..8) |j| {
//                const val = board[to_index(j, i)];
//                if (val == 0) return false; // incomplete board
//                const bit: u16 = 1 << (val - 1);
//                if ((seen & bit) != 0)
//                    return false; // duplicate found
//                seen |= bit;
//            }
//        }
//    }
//    // check boxes
//    for (0..2) |box_row| {
//        for (0..2) |box_col| {
//            const start_row = box_row * 3;
//            const start_col = box_col * 3;
//            var seen: u16 = 0;
//            for (0..2) |i| {
//                for (0..2) |j| {
//                    const val = board[to_index(start_row + i, start_col + j)];
//                    if (val == 0) return false; // incomplete board
//                    const bit: u16 = 1 << (val - 1);
//                    if ((seen & bit) != 0)
//                        return false; // duplicate found
//                    seen |= bit;
//                }
//            }
//        }
//    }
//    return true; // no duplicates found
//}

test "eliminate candidates" {
    var candidates = CandiateEmptyBoard;
    candidates = tryEliminateCandidate(candidates, 0, 0, 5).?;
    std.debug.assert(candidates[toIndex(0, 0)] == 1 << (5 - 1));
    std.debug.assert((candidates[toIndex(0, 1)] & (1 << (5 - 1))) == 0);
    std.debug.assert((candidates[toIndex(1, 0)] & (1 << (5 - 1))) == 0);
    std.debug.assert((candidates[toIndex(1, 1)] & (1 << (5 - 1))) == 0);
}
