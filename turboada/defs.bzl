"""Public API of rules_turboada."""

load(
    "//turboada/private:rules.bzl",
    _TurboAdaInfo = "TurboAdaInfo",
    _turboada_binary = "turboada_binary",
    _turboada_library = "turboada_library",
    _turboada_test = "turboada_test",
)
load("//turboada/private:toolchain.bzl", _turboada_toolchain = "turboada_toolchain")

TurboAdaInfo = _TurboAdaInfo
turboada_binary = _turboada_binary
turboada_library = _turboada_library
turboada_test = _turboada_test
turboada_toolchain = _turboada_toolchain
