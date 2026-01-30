const std = @import("std");
const zqlite = @import("zqlite");

pub const Card = struct {
    id: i64,
    title: []const u8,
    column: []const u8,
    position: i64,
};

pub const Db = struct {
    conn: zqlite.Conn,

    pub fn init() !Db {
        var conn = try zqlite.open("kanban.db", zqlite.OpenFlags.Create | zqlite.OpenFlags.ReadWrite);
        errdefer conn.close();

        try conn.exec(
            \\CREATE TABLE IF NOT EXISTS cards (
            \\    id INTEGER PRIMARY KEY AUTOINCREMENT,
            \\    title TEXT NOT NULL,
            \\    column TEXT NOT NULL DEFAULT 'todo',
            \\    position INTEGER NOT NULL DEFAULT 0
            \\)
        , .{});

        return .{ .conn = conn };
    }

    pub fn deinit(self: *Db) void {
        self.conn.close();
    }

    pub fn getCards(self: *Db, allocator: std.mem.Allocator) ![]Card {
        var cards: std.ArrayList(Card) = .{};
        errdefer cards.deinit(allocator);

        var rows = try self.conn.rows(
            "SELECT id, title, column, position FROM cards ORDER BY column, position",
            .{},
        );
        defer rows.deinit();

        while (rows.next()) |row| {
            try cards.append(allocator, .{
                .id = row.get(i64, 0),
                .title = try allocator.dupe(u8, row.get([]const u8, 1)),
                .column = try allocator.dupe(u8, row.get([]const u8, 2)),
                .position = row.get(i64, 3),
            });
        }

        if (rows.err) |_| {
            return error.DatabaseError;
        }

        return cards.toOwnedSlice(allocator);
    }

    pub fn getCard(self: *Db, allocator: std.mem.Allocator, id: i64) !?Card {
        const row = self.conn.row(
            "SELECT id, title, column, position FROM cards WHERE id = ?",
            .{id},
        ) catch return error.DatabaseError;

        if (row) |r| {
            defer r.deinit();
            return .{
                .id = r.get(i64, 0),
                .title = try allocator.dupe(u8, r.get([]const u8, 1)),
                .column = try allocator.dupe(u8, r.get([]const u8, 2)),
                .position = r.get(i64, 3),
            };
        }
        return null;
    }

    pub fn createCard(self: *Db, title: []const u8, column: []const u8) !i64 {
        // Get the max position for this column
        const max_pos = blk: {
            const row = self.conn.row(
                "SELECT COALESCE(MAX(position), -1) FROM cards WHERE column = ?",
                .{column},
            ) catch break :blk @as(i64, 0);
            if (row) |r| {
                defer r.deinit();
                break :blk r.get(i64, 0) + 1;
            }
            break :blk @as(i64, 0);
        };

        self.conn.exec(
            "INSERT INTO cards (title, column, position) VALUES (?, ?, ?)",
            .{ title, column, max_pos },
        ) catch return error.DatabaseError;

        return self.conn.lastInsertedRowId();
    }

    pub fn moveCard(self: *Db, id: i64, new_column: []const u8, new_position: i64) !void {
        self.conn.exec(
            "UPDATE cards SET column = ?, position = ? WHERE id = ?",
            .{ new_column, new_position, id },
        ) catch return error.DatabaseError;
    }

    pub fn deleteCard(self: *Db, id: i64) !void {
        self.conn.exec(
            "DELETE FROM cards WHERE id = ?",
            .{id},
        ) catch return error.DatabaseError;
    }

    pub fn reorderColumn(self: *Db, column: []const u8) !void {
        // Reorder all cards in a column to have sequential positions
        var rows = try self.conn.rows(
            "SELECT id FROM cards WHERE column = ? ORDER BY position",
            .{column},
        );
        defer rows.deinit();

        var pos: i64 = 0;
        while (rows.next()) |row| {
            const card_id = row.get(i64, 0);
            self.conn.exec(
                "UPDATE cards SET position = ? WHERE id = ?",
                .{ pos, card_id },
            ) catch return error.DatabaseError;
            pos += 1;
        }
    }
};
