# examples/sparrow

Builds the eight example programs of [Sparrow](https://github.com/michael-hardeman/sparrow-turboada), an HTTP server and
web stack written for TurboAda. Bazel downloads Sparrow 1.1.0; [`sparrow.BUILD.bazel`](sparrow.BUILD.bazel) is its build
file.

```bash
cd examples/sparrow
bazel build //...
bazel run //bin:static_site    # then open http://localhost:8080/
```

The programs are `blob_game`, `file_drop`, `forum`, `notes_api`, `rest_service`, `static_site`, `todo_app` and
`token_issuer`. They load OpenSSL 3 or later when they start. `forum`, `rest_service` and `todo_app` also load SQLite,
and `notes_api` needs libpq and a running PostgreSQL.

`bazel run` starts a program in its runfiles folder, so that is where the databases and uploads go. Set `DATABASE` or
`UPLOADS` to an absolute path to keep them elsewhere.
