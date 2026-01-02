pub const Board = struct {
    candidate: [9 * 9]u16,
    values: [9 * 9]u8,

    pub fn init() Board {
        return Board{
            .candidate = [_]u16{0} ** (9 * 9),
            .values = [_]u8{0} ** (9 * 9),
        };
    }
};

