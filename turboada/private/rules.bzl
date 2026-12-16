"""turboada_library, turboada_binary and turboada_test.

Each target is one `ta` action, from Ada to textual LLVM IR. A program has one
more, which optimizes the IR of every unit together and links it through the
C/C++ toolchain.
"""

load("@rules_cc//cc:action_names.bzl", "ACTION_NAMES")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load(":toolchain.bzl", "TOOLCHAIN_TYPE")

_CC_TOOLCHAIN_TYPE = "@rules_cc//cc:toolchain_type"

# These link with link.exe, and TurboAda's Windows objects need a MinGW driver.
_MSVC_COMPILERS = ["msvc-cl", "clang-cl"]

_OPTIMIZATION = {
    "dbg": ["-O0"],
    "fastbuild": ["-O1"],
    "opt": ["-O2"],
}

TurboAdaInfo = provider(
    doc = "What a TurboAda library gives the targets that depend on it.",
    fields = {
        "includes": "depset[str]: the folders of `interface`.",
        "interface": "depset[File]: Ada sources and .ali files. Bodies are included: a client expands generics from them.",
        "linkopts": "depset[tuple[str]]: the linker options of each target.",
        "modules": "depset[File]: the LLVM IR of every unit.",
    },
)

_PROJECT = """\
project Target is
   for Source_Dirs use ({source_dirs});
   for Source_Files use ({source_files});
   for Object_Dir use "{object_dir}";
   package Compiler is
      for Default_Switches ("Ada") use ({switches});
   end Compiler;
end Target;
"""

def _ada_list(strings):
    return ", ".join(['"{}"'.format(string.replace('"', '""')) for string in strings])

def _unique(strings):
    return {string: True for string in strings}.keys()

def _stem(file):
    return file.basename.removesuffix("." + file.extension)

def _compile(ctx, srcs):
    """Compiles `srcs` with one `ta` action, which orders the units itself.

    Args:
        ctx: The rule context.
        srcs: list[File]: The target's own sources.

    Returns:
        tuple[TurboAdaInfo, dict[str, File]]: The target merged with its deps,
        and the LLVM IR of its own units by file name, without the suffix.
    """
    toolchain = ctx.toolchains[TOOLCHAIN_TYPE]
    deps = [dep[TurboAdaInfo] for dep in ctx.attr.deps]
    dep_includes = depset(transitive = [dep.includes for dep in deps])
    dep_interface = depset(transitive = [dep.interface for dep in deps])
    dep_modules = depset(transitive = [dep.modules for dep in deps])

    # `ta` compiles a specification on its own only when it has no body.
    stems = _unique([_stem(src) for src in srcs])
    object_dir = "_turboada/" + ctx.label.name
    modules = {stem: ctx.actions.declare_file("{}/{}.ll".format(object_dir, stem)) for stem in stems}
    alis = [ctx.actions.declare_file("{}/{}.ali".format(object_dir, stem)) for stem in stems]

    if srcs:
        # Paths in a project file start at its folder, and switches at the execroot.
        project = ctx.actions.declare_file(object_dir + ".gpr")
        execroot = "../" * len(project.dirname.split("/"))
        switches = ["-g"] if ctx.var["COMPILATION_MODE"] == "dbg" else []
        switches += ["-I" + include for include in dep_includes.to_list()]
        ctx.actions.write(project, _PROJECT.format(
            object_dir = ctx.label.name,
            source_dirs = _ada_list(_unique([execroot + src.dirname for src in srcs])),
            source_files = _ada_list([src.basename for src in srcs]),
            switches = _ada_list(switches + ctx.attr.copts),
        ))

        args = ctx.actions.args()
        args.add("-P", project)
        args.add("-c")
        args.add("-f")
        ctx.actions.run(
            executable = toolchain.compiler,
            arguments = [args],
            # `ta` takes a unit as compiled when its .ll is beside its .ali.
            # Otherwise it compiles the unit's body again into this target.
            inputs = depset(srcs + [project], transitive = [dep_interface, dep_modules]),
            tools = toolchain.runtime,
            outputs = modules.values() + alis,
            mnemonic = "TurboAdaCompile",
            progress_message = "Compiling Ada units of %{label}",
            toolchain = TOOLCHAIN_TYPE,
        )

    info = TurboAdaInfo(
        includes = depset([file.dirname or "." for file in srcs + alis], transitive = [dep_includes]),
        interface = depset(srcs + alis, transitive = [dep_interface]),
        linkopts = depset([tuple(ctx.attr.linkopts)], transitive = [dep.linkopts for dep in deps], order = "topological"),
        modules = depset(modules.values(), transitive = [dep_modules]),
    )
    return info, modules

def _cc_linker(ctx):
    """Finds the C/C++ toolchain's linker driver.

    Args:
        ctx: The rule context.

    Returns:
        struct(env, flags, files): What to link with. Empty when there is no
        toolchain `ta` can link with, and `ta` then looks for a driver itself.
    """
    toolchain = ctx.toolchains[_CC_TOOLCHAIN_TYPE]
    cc = getattr(toolchain, "cc", None) if toolchain else None
    if not cc or cc.compiler in _MSVC_COMPILERS:
        return struct(env = {}, flags = [], files = depset())

    features = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )
    request = {
        "action_name": ACTION_NAMES.cpp_link_executable,
        "feature_configuration": features,
    }
    variables = cc_common.create_link_variables(
        cc_toolchain = cc,
        feature_configuration = features,
        user_link_flags = ctx.fragments.cpp.linkopts,
    )
    env = cc_common.get_environment_variables(variables = variables, **request)
    return struct(
        env = env | {"CC": cc_common.get_tool_for_action(**request)},
        flags = cc_common.get_memory_inefficient_command_line(variables = variables, **request),
        files = cc.all_files,
    )

def _runfiles(ctx):
    return ctx.runfiles(files = ctx.files.data).merge_all([
        target[DefaultInfo].default_runfiles
        for target in ctx.attr.data + ctx.attr.deps
    ])

def _library_impl(ctx):
    info, modules = _compile(ctx, ctx.files.srcs)
    return [
        info,
        DefaultInfo(files = depset(modules.values()), runfiles = _runfiles(ctx)),
    ]

def _main_source(ctx):
    """The source of the main program: `main`, or the only body without a specification."""
    if ctx.file.main:
        return ctx.file.main
    specs = {_stem(src): True for src in ctx.files.srcs if src.extension == "ads"}
    candidates = [src for src in ctx.files.srcs if src.extension == "adb" and _stem(src) not in specs]
    if len(candidates) != 1:
        fail("{}: set `main`: {} of the `srcs` could be the main program".format(ctx.label, len(candidates)))
    return candidates[0]

def _program_impl(ctx):
    toolchain = ctx.toolchains[TOOLCHAIN_TYPE]
    main = _main_source(ctx)
    srcs = ctx.files.srcs + ([main] if main not in ctx.files.srcs else [])
    info, modules = _compile(ctx, srcs)
    main_module = modules[_stem(main)]
    linker = _cc_linker(ctx)

    windows = ctx.target_platform_has_constraint(ctx.attr._windows[platform_common.ConstraintValueInfo])
    executable = ctx.actions.declare_file(ctx.label.name + (".exe" if windows else ""))

    args = ctx.actions.args()
    args.add_all(_OPTIMIZATION[ctx.var["COMPILATION_MODE"]])

    # `ta` knows -largs as one of GNAT's flags.
    args.add("--gnat")
    args.add(main_module)
    args.add_all([module for module in info.modules.to_list() if module != main_module])
    args.add("-o", executable)
    args.add("-largs")
    for linkopts in info.linkopts.to_list():
        args.add_all(linkopts)
    args.add_all(linker.flags)

    ctx.actions.run(
        executable = toolchain.compiler,
        arguments = [args],
        inputs = depset(transitive = [info.modules, linker.files]),
        tools = toolchain.runtime,
        outputs = [executable],
        env = linker.env | {"TA_TARGET_CPU": toolchain.target_cpu},
        # For PATH, and TURBOADA_LLVM_LIB from --action_env.
        use_default_shell_env = True,
        mnemonic = "TurboAdaLink",
        progress_message = "Linking Ada program %{label}",
        toolchain = TOOLCHAIN_TYPE,
    )
    return [DefaultInfo(executable = executable, runfiles = _runfiles(ctx))]

_LIBRARY_ATTRS = {
    "copts": attr.string_list(
        doc = "Options for compiling this target, such as `-Wno-unused-parameter`.",
    ),
    "data": attr.label_list(
        doc = "Files the program needs when it runs.",
        allow_files = True,
    ),
    "deps": attr.label_list(
        doc = "The `turboada_library` targets whose units `srcs` name.",
        providers = [TurboAdaInfo],
    ),
    "linkopts": attr.string_list(
        doc = "Linker options for every program that contains this target.",
    ),
    "srcs": attr.label_list(
        doc = "Ada sources: specifications, bodies and subunits, one unit to a file.",
        allow_files = [".adb", ".ads"],
    ),
}

_PROGRAM_ATTRS = _LIBRARY_ATTRS | {
    "main": attr.label(
        doc = "The main program. Needed when more than one of the `srcs` is a body without a specification.",
        allow_single_file = [".adb"],
    ),
    "_windows": attr.label(default = "@platforms//os:windows"),
}

_PROGRAM_TOOLCHAINS = [
    TOOLCHAIN_TYPE,
    config_common.toolchain_type(_CC_TOOLCHAIN_TYPE, mandatory = False),
]

turboada_library = rule(
    doc = "Compiles Ada units for other targets to use.",
    implementation = _library_impl,
    attrs = _LIBRARY_ATTRS,
    provides = [TurboAdaInfo],
    toolchains = [TOOLCHAIN_TYPE],
)

turboada_binary = rule(
    doc = "Builds an Ada program.",
    implementation = _program_impl,
    attrs = _PROGRAM_ATTRS,
    executable = True,
    fragments = ["cpp"],
    toolchains = _PROGRAM_TOOLCHAINS,
)

turboada_test = rule(
    doc = "Builds an Ada program that `bazel test` runs. It fails when an exception ends it.",
    implementation = _program_impl,
    attrs = _PROGRAM_ATTRS,
    fragments = ["cpp"],
    test = True,
    toolchains = _PROGRAM_TOOLCHAINS,
)
