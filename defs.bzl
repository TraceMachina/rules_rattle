"""Bazel entry points for Rattle crates and their intermediate artifacts."""

load("@rattle//bazel:rules.bzl", _CrateInfo = "CrateInfo", _binary = "rattle_binary", _exports = "rattle_exports", _join = "rattle_join", _library = "rattle_library", _test = "rattle_test")

RattleInfo = _CrateInfo
rattle_library = _library
rattle_binary = _binary
rattle_test = _test
rattle_exports = _exports
rattle_join = _join

def _check_impl(ctx):
    files = []
    for target in ctx.attr.crates:
        crate = target[RattleInfo]
        files.extend([crate.interface, crate.codegen_interface])
    return [DefaultInfo(files = depset(files))]

rattle_check = rule(
    implementation = _check_impl,
    doc = "Build signatures and layouts without linking or checking proofs.",
    attrs = {
        "crates": attr.label_list(mandatory = True, allow_empty = False, providers = [RattleInfo]),
    },
)

def _mir_impl(ctx):
    return [DefaultInfo(files = ctx.attr.crate[RattleInfo].mir)]

rattle_mir = rule(
    implementation = _mir_impl,
    doc = "Collect the crate and its transitive dependencies as MIR files.",
    attrs = {"crate": attr.label(mandatory = True, providers = [RattleInfo])},
)

def _run_test_impl(ctx):
    program = ctx.executable.binary
    script = ctx.actions.declare_file(ctx.label.name + ".sh")
    ctx.actions.write(
        script,
        """#!/bin/sh
set -eu
program="$TEST_SRCDIR/$TEST_WORKSPACE/"'{}'
"$program" "$@" > "$TEST_TMPDIR/stdout"
printf %s '{}' | diff -u - "$TEST_TMPDIR/stdout"
""".format(program.short_path.replace("'", "'\\''"), ctx.attr.stdout.replace("'", "'\\''")),
        is_executable = True,
    )
    runfiles = ctx.runfiles(files = [program]).merge(ctx.attr.binary[DefaultInfo].default_runfiles)
    return [DefaultInfo(executable = script, runfiles = runfiles)]

rattle_run_test = rule(
    implementation = _run_test_impl,
    test = True,
    doc = "Require exit status zero and exact stdout, including trailing newlines.",
    attrs = {
        "binary": attr.label(mandatory = True, executable = True, cfg = "target"),
        "stdout": attr.string(default = ""),
    },
)
