const std = @import("std");
const httpz = @import("httpz");
const zqlite = @import("zqlite");
const helpers = @import("kanban_zig");
const Db = helpers.Db;

const index_template = helpers.loadTemplate("../../templates/index.html");

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var db = try Db.init();
    defer db.deinit();

    var server = try httpz.Server(*Db).init(allocator, .{
        .port = 8080,
        .request = .{
            .max_form_count = 8,
        },
    }, &db);
    defer server.deinit();
    defer server.stop();

    var router = try server.router(.{});
    router.get("/", index, .{});
    router.get("/board", board, .{});
    router.post("/cards", createCard, .{});
    router.put("/cards/:id/move", moveCard, .{});
    router.delete("/cards/:id", deleteCard, .{});

    std.debug.print("Server listening on http://localhost:8080\n", .{});
    try server.listen();
}

fn index(_: *Db, _: *httpz.Request, res: *httpz.Response) !void {
    index_template.render(res);
}

fn board(db: *Db, _: *httpz.Request, res: *httpz.Response) !void {
    const cards = db.getCards(res.arena) catch {
        helpers.serverError(res, "Failed to load cards");
        return;
    };

    helpers.renderBoard(res, cards);
}

fn createCard(db: *Db, req: *httpz.Request, res: *httpz.Response) !void {
    const form = try req.formData();
    const title = form.get("title") orelse {
        res.status = 400;
        res.body = "Missing title";
        return;
    };
    const column = form.get("column") orelse "todo";

    const id = db.createCard(title, column) catch {
        helpers.serverError(res, "Failed to create card");
        return;
    };

    const card = db.getCard(res.arena, id) catch {
        helpers.serverError(res, "Failed to fetch card");
        return;
    };

    if (card) |c| {
        helpers.renderCard(res, c);
    } else {
        helpers.serverError(res, "Card not found after creation");
    }
}

fn moveCard(db: *Db, req: *httpz.Request, res: *httpz.Response) !void {
    const id_str = req.param("id") orelse {
        res.status = 400;
        res.body = "Missing id";
        return;
    };

    const id = std.fmt.parseInt(i64, id_str, 10) catch {
        res.status = 400;
        res.body = "Invalid id";
        return;
    };

    const form = try req.formData();
    const column = form.get("column") orelse {
        res.status = 400;
        res.body = "Missing column";
        return;
    };

    const position_str = form.get("position") orelse "0";
    const position = std.fmt.parseInt(i64, position_str, 10) catch 0;

    db.moveCard(id, column, position) catch {
        helpers.serverError(res, "Failed to move card");
        return;
    };

    const card = db.getCard(res.arena, id) catch {
        helpers.serverError(res, "Failed to fetch card");
        return;
    };

    if (card) |c| {
        helpers.renderCard(res, c);
    } else {
        res.status = 404;
        res.body = "Card not found";
    }
}

fn deleteCard(db: *Db, req: *httpz.Request, res: *httpz.Response) !void {
    const id_str = req.param("id") orelse {
        res.status = 400;
        res.body = "Missing id";
        return;
    };

    const id = std.fmt.parseInt(i64, id_str, 10) catch {
        res.status = 400;
        res.body = "Invalid id";
        return;
    };

    db.deleteCard(id) catch {
        helpers.serverError(res, "Failed to delete card");
        return;
    };

    res.status = 200;
    res.body = "";
}
