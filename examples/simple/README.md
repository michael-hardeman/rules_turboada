# examples/simple

A `turboada_library`, a `turboada_binary` that uses it and a `turboada_test` that checks it.

```bash
cd examples/simple
bazel run //:main
bazel test //...
```

`MODULE.bazel` uses the checkout this folder is in, through `local_path_override`.
