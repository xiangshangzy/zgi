const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "CliUi",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    const dist_dir = "dist";
    var dir = std.fs.cwd().openDir(dist_dir, .{ .iterate = true }) catch @panic("Failed to open assets directory");
    defer dir.close();
    var walker = dir.walk(b.allocator) catch @panic("");
    defer walker.deinit();
    var file_urls = std.ArrayList(struct { []const u8, []const u8 }).init(b.allocator);
    defer file_urls.deinit();
    while (walker.next() catch @panic("Failed to iter dir")) |entry| {
        if (entry.kind == .file) {
            const path = b.allocator.dupe(u8, entry.path) catch @panic("");
            _ = std.mem.replace(u8, entry.path, std.fs.path.sep_str, std.fs.path.sep_str_posix, path);
            const is_html = std.mem.eql(u8, ".html", std.fs.path.extension(path));
            const url = if (!is_html) path else path[0 .. path.len - 5];
            file_urls.append(.{ url, path }) catch @panic("");
        }
    }
    file_urls.append(.{ "/", "index.html" }) catch @panic("");
    for (file_urls.items) |item| {
        exe.root_module.addAnonymousImport(
            item.@"0",
            .{ .root_source_file = b.path(std.fmt.allocPrint(b.allocator, "{s}{s}{s}", .{ dist_dir, std.fs.path.sep_str, item.@"1" }) catch @panic("")) },
        );
    }
    const build_options_module = b.addOptions();
    var urls = std.ArrayList([]const u8).initCapacity(b.allocator, file_urls.items.len) catch @panic("");
    for (file_urls.items) |item| {
        urls.appendAssumeCapacity(item.@"0");
    }
    build_options_module.addOption([]const []const u8, "dist", urls.items);
    exe.root_module.addOptions(
        "front_options",
        build_options_module,
    );
    const httpz = b.dependency("httpz", .{
        .target = target,
        .optimize = optimize,
    });

    exe.root_module.addImport("httpz", httpz.module("httpz"));

    b.installArtifact(exe);
    const run_step = b.step("run", "Run the app");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }
}
