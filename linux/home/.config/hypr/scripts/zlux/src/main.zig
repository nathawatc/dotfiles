const std = @import("std");

const BL_DIR = "/sys/class/backlight/amdgpu_bl1/";
const CUR_FILE = BL_DIR ++ "brightness";
const MAX_VAL: u32 = 64764;

pub fn panic(msg: []const u8, error_return_trace: ?*std.builtin.StackTrace, ret_addr: ?usize) noreturn {
    _ = msg;
    _ = error_return_trace;
    _ = ret_addr;
    std.posix.exit(1);
}

pub fn main() void {
    if (std.os.argv.len < 2) return;

    const arg = std.os.argv[1];
    if (arg[0] == 0) return;
    const is_up = arg[0] == 'u';
    const is_down = arg[0] == 'd';
    if (!is_up and !is_down) return;

    const fd = std.posix.openZ(CUR_FILE, .{ .ACCMODE = .RDWR }, 0) catch return;
    defer std.posix.close(fd);

    var cur_buf: [16]u8 = undefined;
    const cur_len = std.posix.pread(fd, &cur_buf, 0) catch return;

    var cur_val: u32 = 0;
    for (cur_buf[0..cur_len]) |c| {
        if (c < '0' or c > '9') break;
        cur_val = cur_val * 10 + (c - '0');
    }

    var cur_step = (cur_val * 20 + (MAX_VAL / 2)) / MAX_VAL;

    if (is_up) {
        if (cur_step < 20) cur_step += 1;
    } else {
        if (cur_step > 0) cur_step -= 1;
    }

    var new_val = (cur_step * MAX_VAL + 19) / 20;
    if (new_val > MAX_VAL) new_val = MAX_VAL;
    if (new_val < 1) new_val = 1;

    var out_buf: [16]u8 = undefined;
    var i: usize = 15;
    out_buf[i] = '\n';

    var temp = new_val;
    while (temp > 0) {
        i -= 1;
        out_buf[i] = @as(u8, @intCast(temp % 10)) + '0';
        temp /= 10;
    }

    _ = std.posix.pwrite(fd, out_buf[i..16], 0) catch return;
}
