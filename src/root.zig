const std = @import("std");
const httpz = @import("httpz");
pub const Db = @import("db.zig").Db;
pub const Card = @import("db.zig").Card;

pub const Template = struct {
    content: []const u8,

    pub fn render(self: Template, res: *httpz.Response) void {
        res.content_type = .HTML;
        res.body = self.content;
    }
};

pub fn loadTemplate(comptime path: []const u8) Template {
    return .{
        .content = @embedFile(path),
    };
}

pub fn notFound(res: *httpz.Response) void {
    res.status = 404;
    res.content_type = .HTML;
    res.body = "<h1>404 - Not Found</h1>";
}

pub fn serverError(res: *httpz.Response, msg: []const u8) void {
    res.status = 500;
    res.content_type = .TEXT;
    res.body = msg;
}

pub fn renderBoard(res: *httpz.Response, cards: []const Card) void {
    var buf: std.ArrayList(u8) = .{};
    const writer = buf.writer(res.arena);

    // Filter cards by column
    var todo_cards: std.ArrayList(Card) = .{};
    var progress_cards: std.ArrayList(Card) = .{};
    var done_cards: std.ArrayList(Card) = .{};

    for (cards) |card| {
        if (std.mem.eql(u8, card.column, "todo")) {
            todo_cards.append(res.arena, card) catch continue;
        } else if (std.mem.eql(u8, card.column, "in-progress")) {
            progress_cards.append(res.arena, card) catch continue;
        } else if (std.mem.eql(u8, card.column, "done")) {
            done_cards.append(res.arena, card) catch continue;
        }
    }

    // Render columns
    renderColumn(writer, "todo", "To Do", todo_cards.items) catch {};
    renderColumn(writer, "in-progress", "In Progress", progress_cards.items) catch {};
    renderColumn(writer, "done", "Done", done_cards.items) catch {};

    res.content_type = .HTML;
    res.body = buf.toOwnedSlice(res.arena) catch "";
}

fn renderColumn(writer: anytype, column_id: []const u8, title: []const u8, cards: []const Card) !void {
    try writer.print(
        \\<div class="column">
        \\    <h2>{s}</h2>
        \\    <div id="{s}" class="cards" data-column="{s}">
    , .{ title, column_id, column_id });

    for (cards) |card| {
        try renderCardHtml(writer, card);
    }

    try writer.print(
        \\    </div>
        \\    <form class="add-card-form" hx-post="/cards" hx-target="#{s}" hx-swap="beforeend" hx-on::after-request="this.reset()">
        \\        <input type="hidden" name="column" value="{s}">
        \\        <input type="text" name="title" placeholder="Add a card..." required>
        \\        <button type="submit">+</button>
        \\    </form>
        \\</div>
    , .{ column_id, column_id });
}

fn renderCardHtml(writer: anytype, card: Card) !void {
    try writer.print(
        \\<div class="card" id="card-{d}" data-id="{d}" hx-delete="/cards/{d}" hx-trigger="delete" hx-swap="outerHTML">
        \\    <span class="card-title">{s}</span>
        \\    <button class="delete-btn" onclick="htmx.trigger(this.parentElement, 'delete')">×</button>
        \\</div>
    , .{ card.id, card.id, card.id, card.title });
}

pub fn renderCard(res: *httpz.Response, card: Card) void {
    var buf: std.ArrayList(u8) = .{};
    const writer = buf.writer(res.arena);

    renderCardHtml(writer, card) catch {};

    res.content_type = .HTML;
    res.body = buf.toOwnedSlice(res.arena) catch "";
}
