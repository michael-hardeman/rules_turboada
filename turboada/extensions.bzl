"""Module extension that downloads TurboAda."""

load("//turboada/private:repositories.bzl", "RELEASES", "turboada_hub", "turboada_release")

def _turboada_impl(module_ctx):
    for os, release in RELEASES.items():
        turboada_release(
            name = "turboada_" + os,
            os = os,
            sha256 = release.sha256,
        )
    turboada_hub(name = "turboada_toolchains")

    return module_ctx.extension_metadata(reproducible = True)

turboada = module_extension(
    doc = "Downloads the TurboAda release of each platform that needs it.",
    implementation = _turboada_impl,
)
