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

On macOS, install them with `brew install openssl@4 libpq sqlite`. macOS does not search Homebrew's folders by itself, so
`sparrow.BUILD.bazel` adds the ones under `/opt/homebrew/opt` to each program. For libraries installed elsewhere, such as
`/usr/local/opt` on an Intel Mac, add the folder yourself:

```bash
bazel run //bin:static_site --linkopt=-Wl,-rpath,/path/to/lib
```

`bazel run` starts a program in its runfiles folder, so that is where the databases and uploads go. Set `DATABASE` or
`UPLOADS` to an absolute path to keep them elsewhere.
