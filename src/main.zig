const std = @import("std");
const httpz = @import("httpz"); // 导入 httpz 库

const dist = @import("front_options").dist;
// 定义端口和前端文件目录
const PORT = 3000;
const PUBLIC_DIR = "public";

pub fn main() !void {
    const out = std.io.getStdOut().writer();
    var out_buffer = std.io.bufferedWriter(out);
    var out_writer = out_buffer.writer();
    try out_writer.print(
        \\CliUI start!
        \\dist num: {d}
        \\ui: http://localhost:{d}/
        \\
    , .{ dist.len, PORT });
    try out_buffer.flush();

    var server = try httpz.Server(void).init(std.heap.page_allocator, .{
        .port = PORT,
    }, {});
    var router = try server.router(.{});

    inline for (dist) |path| {
        router.get(path, staticFileHandler(path, &.{}), .{});
    }
    try server.listen();
}

fn staticFileHandler(path: []const u8, headers: []const struct { []const u8, []const u8 }) fn (req: *httpz.Request, res: *httpz.Response) anyerror!void {
    const gen = struct {
        fn handler(_: *httpz.Request, res: *httpz.Response) !void {
            res.content_type = comptime httpz.ContentType.forFile(path);
            res.body = @embedFile(path);
            inline for (headers) |header| res.headers.add(header[0], header[1]);
        }
    };
    return gen.handler;
}
