const std = @import("std");
const httpz = @import("httpz");
const helpers = @import("kanban_zig");

const index_template = helpers.loadTemplate("../../templates/index.html");
const board_template = helpers.loadTemplate("../../templates/board.html");

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var server = try httpz.Server(void).init(allocator, .{ .port = 8080 }, {});
    defer server.deinit();
    defer server.stop();

    var router = try server.router(.{});
    router.get("/", index, .{});
    router.get("/board", board, .{});

    std.debug.print("Server listening on http://localhost:8080\n", .{});
    try server.listen();
}

fn index(_: *httpz.Request, res: *httpz.Response) !void {
    index_template.render(res);
}

fn board(_: *httpz.Request, res: *httpz.Response) !void {
    board_template.render(res);
}
