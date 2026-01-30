const std = @import("std");
const httpz = @import("httpz");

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
    res.status = .not_found;
    res.content_type = .HTML;
    res.body = "<h1>404 - Not Found</h1>";
}

pub fn serverError(res: *httpz.Response, msg: []const u8) void {
    res.status = .internal_server_error;
    res.content_type = .TEXT;
    res.body = msg;
}
