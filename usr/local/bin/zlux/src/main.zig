const std = @import("std");
const build_options = @import("build_options");

const BL_DIR = "/sys/class/backlight/amdgpu_bl1/";
const CUR_FILE = BL_DIR ++ "brightness";
const MAX_FILE = BL_DIR ++ "max_brightness";
const STATE_FILE = "/run/user/1000/zlux-brightness";

pub fn main(init: std.process.Init.Minimal) void {
    var args = init.args.iterate();
    _ = args.next(); // skip program name
    const arg = args.next() orelse return;
    if (arg.len == 0) return;
    const is_up = arg[0] == 'u';
    const is_down = arg[0] == 'd';
    const is_save = arg[0] == 's';
    const is_restore = arg[0] == 'r';
    if (comptime build_options.brightness_control) {
        if (!is_up and !is_down and !is_save and !is_restore) return;
    } else {
        if (!is_save and !is_restore) return;
    }

    if (is_restore) {
        const state_fd = std.os.linux.open(STATE_FILE, .{ .ACCMODE = .RDONLY }, 0);
        if (std.os.linux.errno(state_fd) != .SUCCESS) return;
        defer _ = std.os.linux.close(@as(i32, @intCast(state_fd)));

        var state_buf: [16]u8 = undefined;
        const state_len = std.os.linux.pread(@as(i32, @intCast(state_fd)), &state_buf, state_buf.len, 0);
        if (std.os.linux.errno(state_len) != .SUCCESS or state_len == 0) return;

        const fd = std.os.linux.open(CUR_FILE, .{ .ACCMODE = .WRONLY }, 0);
        if (std.os.linux.errno(fd) != .SUCCESS) return;
        defer _ = std.os.linux.close(@as(i32, @intCast(fd)));

        _ = std.os.linux.pwrite(@as(i32, @intCast(fd)), state_buf[0..state_len].ptr, state_len, 0);
        _ = std.os.linux.unlink(STATE_FILE);
        return;
    }

    const fd = std.os.linux.open(CUR_FILE, .{ .ACCMODE = .RDWR }, 0);
    if (std.os.linux.errno(fd) != .SUCCESS) return;
    defer _ = std.os.linux.close(@as(i32, @intCast(fd)));

    var cur_buf: [16]u8 = undefined;
    const cur_len = std.os.linux.pread(@as(i32, @intCast(fd)), &cur_buf, cur_buf.len, 0);
    if (std.os.linux.errno(cur_len) != .SUCCESS or cur_len == 0) return;

    if (is_save) {
        const state_fd = std.os.linux.open(STATE_FILE, .{
            .ACCMODE = .WRONLY,
            .CREAT = true,
            .EXCL = true, // never clobber a save: a second save would record 0
        }, 0o600);
        if (std.os.linux.errno(state_fd) != .SUCCESS) return;
        defer _ = std.os.linux.close(@as(i32, @intCast(state_fd)));

        const saved = std.os.linux.pwrite(@as(i32, @intCast(state_fd)), cur_buf[0..cur_len].ptr, cur_len, 0);
        if (std.os.linux.errno(saved) != .SUCCESS or saved != cur_len) return; // do not blank without a save
        _ = std.os.linux.pwrite(@as(i32, @intCast(fd)), "0\n", 2, 0);
        return;
    }

    if (comptime build_options.brightness_control) {
        if (is_up or is_down) {
            const max = readMax();
            if (max == 0) return;
            changeBrightness(@as(i32, @intCast(fd)), is_up, cur_buf[0..cur_len], max);
        }
    }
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

fn changeBrightness(fd: i32, is_up: bool, cur_buf: []const u8, max: u32) void {
    const cur_val = parseNum(cur_buf);

    var cur_step = (cur_val * 20 + (max / 2)) / max;

    if (is_up) {
        if (cur_step < 20) cur_step += 1;
    } else {
        if (cur_step > 0) cur_step -= 1;
    }

    var new_val = (cur_step * max + 19) / 20;
    if (new_val > max) new_val = max;
    if (new_val < 1) new_val = 1;

    var out_buf: [16]u8 = undefined;
    var i: usize = 15;
    out_buf[i] = '\n';

    var temp = new_val;
    if (temp == 0) {
        i -= 1;
        out_buf[i] = '0';
    } else {
        while (temp > 0) {
            i -= 1;
            out_buf[i] = @as(u8, @intCast(temp % 10)) + '0';
            temp /= 10;
        }
    }

    _ = std.os.linux.pwrite(fd, out_buf[i..16].ptr, out_buf.len - i, 0);
}

test "brightness step calculation" {
    const max: u32 = 64764;
    const cur_val: u32 = max;
    const cur_step = (cur_val * 20 + (max / 2)) / max;
    try std.testing.expectEqual(@as(u32, 20), cur_step);

    const step_down = cur_step - 1;
    const new_val = (step_down * max + 19) / 20;
    try std.testing.expect(new_val < max and new_val > 0);
}
