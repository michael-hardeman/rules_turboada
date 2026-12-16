# rules_turboada

Bazel rules for building Ada with [TurboAda](https://github.com/AdaDoom3/TurboAda).

## Setup

There is no release in the Bazel Central Registry. Point `MODULE.bazel` at a checkout or a commit:

```python
bazel_dep(name = "rules_turboada", version = "0.1.0")
local_path_override(
    module_name = "rules_turboada",
    path = "../rules_turboada",
)
```

TurboAda 1.7 is downloaded from its GitHub release. The machine that builds needs two things of its own:

- **libLLVM**, 17 or later, which `ta` loads to generate code. Install your system's `llvm` package (`brew install llvm`
  on macOS). If `ta` does not find it, name the file with `--action_env=TURBOADA_LLVM_LIB=/path/to/libLLVM.so`. The
  Windows release includes it.
- **A C compiler**, which links. Programs link through Bazel's C/C++ toolchain. With MSVC, whose linker cannot link
  TurboAda's objects, `ta` looks for a MinGW `gcc` or `clang` on `PATH` instead.

Platforms: Linux x86_64, macOS arm64 and x86_64, Windows x86_64. Only Linux has been tested.

## Use

```python
load("@rules_turboada//turboada:defs.bzl", "turboada_binary", "turboada_library", "turboada_test")

turboada_library(
    name = "math",
    srcs = ["math.adb", "math.ads"],
)

turboada_binary(
    name = "main",
    srcs = ["main.adb"],
    deps = [":math"],
)

turboada_test(
    name = "math_test",
    srcs = ["math_test.adb"],
    deps = [":math"],
)
```

| Attribute | |
|---|---|
| `srcs` | Specifications, bodies and subunits (`.ads`, `.adb`), one unit to a file |
| `deps` | `turboada_library` targets |
| `data` | Files the program needs when it runs |
| `copts` | Options for compiling this target, such as `-Wno-unused-parameter` |
| `linkopts` | Linker options for every program that contains this target |
| `main` | Programs only: the main program, when more than one of the `srcs` is a body without a specification |

`-c fastbuild`, `-c opt` and `-c dbg` build programs at `-O1`, `-O2`, and `-O0` with debug information.

## Limits

- A library subprogram that another target uses needs a specification of its own (`say.ads` beside `say.adb`).
- `ta` 1.7 cannot link a program that calls a library procedure without parameters: both define `main`. Put the procedure
  in a package.
- The libraries TurboAda bundles for units such as `SDL` and `OpenAL` are not put beside the program. It uses the
  system's copies.

## Examples

- [`examples/simple`](examples/simple): a library, a program and a test.
- [`examples/sparrow`](examples/sparrow): the eight example programs of
  [Sparrow](https://github.com/michael-hardeman/sparrow-turboada), a web stack.
