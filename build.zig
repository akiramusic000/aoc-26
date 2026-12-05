const std = @import("std");
const Build = std.Build;
const Module = Build.Module;

const data = @import("build_data.zig");

const ModsStruct = struct {
    target: Build.ResolvedTarget,
    optimize: std.builtin.Optimize,
};

pub const Mods = @Struct(
    .auto,
    null,
    &data.mod_names ++ @typeInfo(ModsStruct).@"struct".field_names,
    &@as([data.mod_names.len]type, @splat(*Module)) ++ @typeInfo(ModsStruct).@"struct".field_types,
    &@splat(.{}),
);

var mods: Mods = undefined;

pub fn sourceName(comptime name: []const u8) [name.len]u8 {
    var buffer: [name.len]u8 = undefined;
    for (name, 0..name.len) |c, i| {
        buffer[i] = switch (c) {
            '-' => '_',
            else => c,
        };
    }

    return buffer;
}

pub fn importMods(mod: *Module) void {
    inline for (data.mod_names) |import| {
        const import_mod: *Module = @field(mods, import);

        mod.addImport(import, import_mod);
    }
}

pub fn makeExe(b: *Build, comptime name: []const u8) void {
    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/bin/" ++ sourceName(name) ++ ".zig"),
        .target = mods.target,
        .optimize = mods.optimize,
    });

    inline for (data.mod_names) |mod_name| {
        exe_mod.addImport(mod_name, @field(mods, mod_name));
    }

    const exe = b.addExecutable(.{
        .name = name,
        .root_module = exe_mod,
    });

    b.installArtifact(exe);

    const run_step = b.step(name, "Run " ++ name ++ " executable");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    run_cmd.addPassthruArgs();
}

pub fn build(b: *Build) void {
    mods.target = b.standardTargetOptions(.{});
    mods.optimize = b.standardOptimizeOption(.{});

    const options = b.addOptions();

    data.options(b, options);

    const option_mod = options.createModule();

    inline for (data.mod_names) |name| {
        @field(mods, name) = b.addModule(name, .{
            .root_source_file = b.path("src/" ++ name ++ "/root.zig"),
            .target = mods.target,
            .optimize = mods.optimize,
        });
    }

    inline for (data.mod_names) |name| {
        const mod: *Module = @field(mods, name);

        mod.addImport("config", option_mod);

        importMods(mod);
    }

    data.callback(b, mods);

    inline for (data.exe_names) |name| {
        makeExe(b, name);
    }

    comptime var src: []const u8 = "";
    inline for (data.mod_names) |name| {
        src = src ++ "pub const " ++ name ++ " = @import(\"" ++ name ++ "\");\n";
    }
    src = src ++
        \\
        \\test {
        \\    @import("std").testing.refAllDecls(@This());
        \\}
        \\
    ;

    const docs = b.addTempFiles();
    const docs_mod = b.addModule("telehaven", .{
        .target = mods.target,
        .optimize = mods.optimize,
        .root_source_file = docs.add("docs.zig", src),
    });

    importMods(docs_mod);

    const mod_tests = b.addTest(.{
        .root_module = docs_mod,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);

    const telehaven_obj = b.addObject(.{
        .name = "telehaven",
        .root_module = docs_mod,
    });

    const check_exe = b.addExecutable(.{
        .name = "check",
        .root_module = b.addModule("check", .{
            .root_source_file = b.path("src/check.zig"),
            .target = mods.target,
            .optimize = mods.optimize,
        }),
    });

    inline for (data.mod_names) |import| {
        const import_mod: *Module = @field(mods, import);

        check_exe.root_module.addImport(import, import_mod);
    }

    const check = b.step("check", "Check if telehaven compiles");
    check.dependOn(&check_exe.step);

    const docs_step = b.step("docs", "Emit docs");

    const docs_install = b.addInstallDirectory(.{
        .install_dir = .prefix,
        .install_subdir = "docs",
        .source_dir = telehaven_obj.getEmittedDocs(),
    });
    docs_step.dependOn(&docs_install.step);
}
