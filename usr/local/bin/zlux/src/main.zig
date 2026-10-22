const std = @import("std");
const build_options = @import("build_options");

const BL_DIR = "/sys/class/backlight/amdgpu_bl1/";
const CUR_FILE = BL_DIR ++ "brightness";
const MAX_FILE = BL_DIR ++ "max_brightness";

const Save = enum { saved, exists, failed };

pub fn main(init: std.process.Init.Minimal) void {
    var args = init.args.iterate();
    _ = args.next(); // skip program name
    const arg = args.next() orelse fail();

    const is_up = std.mem.eql(u8, arg, "u");
    const is_down = std.mem.eql(u8, arg, "d");
    const is_save = std.mem.eql(u8, arg, "s");
    const is_restore = std.mem.eql(u8, arg, "r");
    if (comptime build_options.brightness_control) {
        if (!is_up and !is_down and !is_save and !is_restore) fail();
    } else {
        if (!is_save and !is_restore) fail();
    }

    var path_buf: [256]u8 = undefined;
    const state_path = statePath(init.environ, &path_buf);

    if (is_restore) {
        const path = state_path orelse fail();
        const fd = std.os.linux.open(CUR_FILE, .{ .ACCMODE = .WRONLY }, 0);
        if (std.os.linux.errno(fd) != .SUCCESS) fail();
        defer _ = std.os.linux.close(@as(i32, @intCast(fd)));
        _ = std.os.linux.flock(@as(i32, @intCast(fd)), std.posix.LOCK.EX);
        if (!restoreState(path, @intCast(fd))) fail();
        return;
    }

    const fd = std.os.linux.open(CUR_FILE, .{ .ACCMODE = .RDWR }, 0);
    if (std.os.linux.errno(fd) != .SUCCESS) fail();
    defer _ = std.os.linux.close(@as(i32, @intCast(fd)));
    _ = std.os.linux.flock(@as(i32, @intCast(fd)), std.posix.LOCK.EX); // key repeat starts overlapping processes

    var cur_buf: [16]u8 = undefined;
    const cur_len = std.os.linux.pread(@as(i32, @intCast(fd)), &cur_buf, cur_buf.len, 0);
    if (std.os.linux.errno(cur_len) != .SUCCESS or cur_len == 0) fail();

    if (is_save) {
        const path = state_path orelse fail();
        switch (saveState(path, cur_buf[0..cur_len])) {
            .saved => {},
            .exists => return, // keep the save already on disk
            .failed => fail(),
        }
        _ = std.os.linux.pwrite(@as(i32, @intCast(fd)), "0\n", 2, 0);
        return;
    }

    if (comptime build_options.brightness_control) {
        const max = readMax();
        if (max == 0) fail();
        if (!changeBrightness(@as(i32, @intCast(fd)), is_up, cur_buf[0..cur_len], max)) fail();
    }
}

fn fail() noreturn {
    std.process.exit(1);
}

fn statePath(env: std.process.Environ, buf: *[256]u8) ?[:0]const u8 {
    const runtime_dir = env.getPosix("XDG_RUNTIME_DIR") orelse return null;
    return std.fmt.bufPrintSentinel(buf, "{s}/zlux-brightness", .{runtime_dir}, 0) catch null;
}

fn saveState(path: [:0]const u8, cur_buf: []const u8) Save {
    const fd = std.os.linux.open(path, .{
        .ACCMODE = .WRONLY,
        .CREAT = true,
        .EXCL = true, // a second save would record 0 and lose the real value
    }, 0o600);
    if (std.os.linux.errno(fd) == .EXIST) return .exists;
    if (std.os.linux.errno(fd) != .SUCCESS) return .failed;
    defer _ = std.os.linux.close(@as(i32, @intCast(fd)));

    const saved = std.os.linux.pwrite(@as(i32, @intCast(fd)), cur_buf.ptr, cur_buf.len, 0);
    return if (std.os.linux.errno(saved) == .SUCCESS and saved == cur_buf.len) .saved else .failed;
}

fn restoreState(path: [:0]const u8, fd: i32) bool {
    const state_fd = std.os.linux.open(path, .{ .ACCMODE = .RDONLY }, 0);
    if (std.os.linux.errno(state_fd) != .SUCCESS) return false;
    defer _ = std.os.linux.close(@as(i32, @intCast(state_fd)));

    var state_buf: [16]u8 = undefined;
    const len = std.os.linux.pread(@as(i32, @intCast(state_fd)), &state_buf, state_buf.len, 0);
    if (std.os.linux.errno(len) != .SUCCESS or len == 0) return false;

    const wrote = std.os.linux.pwrite(fd, state_buf[0..len].ptr, len, 0);
    if (std.os.linux.errno(wrote) != .SUCCESS or wrote != len) return false; // keep the save for a retry
    _ = std.os.linux.unlink(path);
    return true;
}

fn parseNum(buf: []const u8) u32 {
    var val: u32 = 0;
    for (buf) |c| {
        if (c < '0' or c > '9') break;
        val = val * 10 + (c - '0');
    }
    return val;
}

fn readMax() u32 {
    const fd = std.os.linux.open(MAX_FILE, .{ .ACCMODE = .RDONLY }, 0);
    if (std.os.linux.errno(fd) != .SUCCESS) return 0;
    defer _ = std.os.linux.close(@as(i32, @intCast(fd)));

    var buf: [16]u8 = undefined;
    const len = std.os.linux.pread(@as(i32, @intCast(fd)), &buf, buf.len, 0);
    if (std.os.linux.errno(len) != .SUCCESS or len == 0) return 0;
    return parseNum(buf[0..len]);
}

/// Brightness after one u/d press, in twentieths of `max`. Never 0, never above `max`.
fn nextValue(cur: u32, max: u32, up: bool) u32 {
    var step = (cur * 20 + (max / 2)) / max;
    if (up) {
        if (step < 20) step += 1;
    } else {
        if (step > 0) step -= 1;
    }

    var val = (step * max + 19) / 20;
    if (val > max) val = max;
    if (val < 1) val = 1;
    return val;
}

fn changeBrightness(fd: i32, is_up: bool, cur_buf: []const u8, max: u32) bool {
    var out_buf: [16]u8 = undefined;
    const out = std.fmt.bufPrint(&out_buf, "{d}\n", .{nextValue(parseNum(cur_buf), max, is_up)}) catch return false;
    const wrote = std.os.linux.pwrite(fd, out.ptr, out.len, 0);
    return std.os.linux.errno(wrote) == .SUCCESS and wrote == out.len;
}

test "nextValue steps in twentieths and never dims at max" {
    const max: u32 = 65535;
    try std.testing.expectEqual(@as(u32, 3277), nextValue(0, max, true)); // one step up from off
    try std.testing.expectEqual(@as(u32, 6554), nextValue(3277, max, true));
    try std.testing.expectEqual(max, nextValue(max, max, true)); // up at max must not dim
    try std.testing.expectEqual(@as(u32, 1), nextValue(1, max, false)); // floor is 1, never 0
}

test "save is never clobbered, restore consumes it" {
    const state: [:0]const u8 = "/tmp/zlux-test-state";
    const screen: [:0]const u8 = "/tmp/zlux-test-screen";
    _ = std.os.linux.unlink(state);
    _ = std.os.linux.unlink(screen);

    const fd = std.os.linux.open(screen, .{ .ACCMODE = .RDWR, .CREAT = true, .TRUNC = true }, 0o600);
    try std.testing.expectEqual(std.os.linux.E.SUCCESS, std.os.linux.errno(fd));
    defer _ = std.os.linux.close(@as(i32, @intCast(fd)));
    const sfd: i32 = @intCast(fd);

    try std.testing.expectEqual(Save.saved, saveState(state, "40000\n"));
    try std.testing.expectEqual(Save.exists, saveState(state, "0\n")); // second save must be refused
    _ = std.os.linux.pwrite(sfd, "0\n", 2, 0); // a save blanks the screen

    try std.testing.expect(restoreState(state, sfd));
    var buf: [16]u8 = undefined;
    const n = std.os.linux.pread(sfd, &buf, buf.len, 0);
    try std.testing.expectEqualStrings("40000\n", buf[0..n]);

    const gone = std.os.linux.open(state, .{ .ACCMODE = .RDONLY }, 0);
    try std.testing.expectEqual(std.os.linux.E.NOENT, std.os.linux.errno(gone));
}
