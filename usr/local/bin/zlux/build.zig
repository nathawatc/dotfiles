const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{
        .preferred_optimize_mode = .fast,
    });
    const brightness_control = b.option(bool, "brightness-control", "Enable direct brightness up/down control") orelse false;
    const options = b.addOptions();
    options.addOption(bool, "brightness_control", brightness_control);

    const exe = b.addExecutable(.{
        .name = "zlux",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = false,
        }),
    });

    exe.root_module.addOptions("build_options", options);
    exe.root_module.strip = true;
    exe.lto = if (optimize == .debug) .none else .full;

    b.installArtifact(exe);

    const unit_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    unit_tests.root_module.addOptions("build_options", options);
    const run_unit_tests = b.addRunArtifact(unit_tests);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_unit_tests.step);
}
