"""Repositories holding the TurboAda releases and their toolchains."""

_VERSION = "1.7"

_URL = "https://github.com/AdaDoom3/TurboAda/releases/download/v{version}/bin-{os}.zip"

# `target_cpu` is what TurboAda's own portable builds use. Left unset, `ta`
# tunes for the processor it runs on, which a shared cache must not hold.
RELEASES = {
    "linux": struct(
        sha256 = "112e826fd5c58d7945da91bf57a0cb775e4a601a077fd13f1208373ce995ec36",
        cpus = ["x86_64"],
        target_cpu = "x86-64-v2",
    ),
    "macos": struct(
        sha256 = "d47a741ec2669bfb5918929e4b563aa95a380477b8939ea78f0934d51841a65f",
        cpus = ["aarch64", "x86_64"],
        target_cpu = "generic",
    ),
    "windows": struct(
        sha256 = "1370caffbf9f9ea93e9eda2660c8b715318f52c8a396d4b73cb32597c4faaf23",
        cpus = ["x86_64"],
        target_cpu = "x86-64-v2",
    ),
}

_RELEASE_BUILD = """\
load("@rules_turboada//turboada:defs.bzl", "turboada_toolchain")

# `ta` reads its runtime sources, and on Windows LLVM-C.dll, from its own folder.
turboada_toolchain(
    name = "toolchain",
    compiler = "{compiler}",
    runtime = glob(
        ["turboada-runtime*.ada", "LLVM-C.dll"],
        allow_empty = True,
    ),
    target_cpu = "{target_cpu}",
    visibility = ["//visibility:public"],
)
"""

def _turboada_release_impl(repository_ctx):
    os = repository_ctx.attr.os
    repository_ctx.download_and_extract(
        url = _URL.format(version = _VERSION, os = os),
        sha256 = repository_ctx.attr.sha256,
    )

    # The example game and the editor extension are most of the archive.
    for path in repository_ctx.path(".").readdir():
        if path.basename.startswith("turboada-example-game") or path.basename == "turboada.vsix":
            repository_ctx.delete(path)

    repository_ctx.file("BUILD.bazel", _RELEASE_BUILD.format(
        compiler = "ta.exe" if os == "windows" else "ta",
        target_cpu = RELEASES[os].target_cpu,
    ))

turboada_release = repository_rule(
    doc = "Downloads one platform's TurboAda release.",
    implementation = _turboada_release_impl,
    attrs = {
        "os": attr.string(mandatory = True, values = RELEASES.keys()),
        "sha256": attr.string(mandatory = True),
    },
)

_TOOLCHAIN = """\
toolchain(
    name = "{os}_{cpu}",
    exec_compatible_with = {constraints},
    target_compatible_with = {constraints},
    toolchain = "@turboada_{os}//:toolchain",
    toolchain_type = "@rules_turboada//turboada:toolchain_type",
)
"""

def _turboada_hub_impl(repository_ctx):
    repository_ctx.file("BUILD.bazel", "\n".join([
        _TOOLCHAIN.format(
            os = os,
            cpu = cpu,
            constraints = ["@platforms//os:" + os, "@platforms//cpu:" + cpu],
        )
        for os, release in RELEASES.items()
        for cpu in release.cpus
    ]))

turboada_hub = repository_rule(
    doc = "Declares a toolchain for every release, so only the one in use is downloaded.",
    implementation = _turboada_hub_impl,
)
