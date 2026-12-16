"""The TurboAda toolchain."""

TOOLCHAIN_TYPE = str(Label("//turboada:toolchain_type"))

def _turboada_toolchain_impl(ctx):
    return [platform_common.ToolchainInfo(
        compiler = ctx.executable.compiler,
        runtime = depset(ctx.files.runtime),
        target_cpu = ctx.attr.target_cpu,
    )]

turboada_toolchain = rule(
    doc = "A TurboAda compiler and its runtime.",
    implementation = _turboada_toolchain_impl,
    attrs = {
        "compiler": attr.label(
            doc = "The `ta` executable.",
            allow_single_file = True,
            cfg = "exec",
            executable = True,
            mandatory = True,
        ),
        "runtime": attr.label_list(
            doc = "Files `ta` reads from its own folder.",
            allow_files = True,
            cfg = "exec",
        ),
        "target_cpu": attr.string(
            doc = "The LLVM name of the processor to generate code for (`TA_TARGET_CPU`).",
            mandatory = True,
        ),
    },
)
