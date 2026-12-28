# Publish with ftch

Publishes your Android, Gradle and Swift packages to [ftch.dev](https://ftch.dev)
when you push a version tag. It needs no token: GitHub proves to ftch.dev which
workflow is running.

Commit this as `.github/workflows/ftch.yml`, then run `ftch ci` in your project
once. That allows this workflow to publish:

```yaml
name: Publish

on:
  push:
    tags:
      - "v*"
  workflow_dispatch:

permissions:
  contents: read
  id-token: write

jobs:
  publish:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7

      - uses: ftch-dev/publish@v1
        with:
          org: acme
```

A pushed tag publishes. Every other run, such as the button "Run workflow", only
shows what a tag would publish.

| Input | What it does |
|---|---|
| `org` | The organization on ftch.dev. Required. |
| `directory` | The folder of the project, if it isn't the root of the repository. |
| `args` | More flags for `ftch publish`, one per line. |

Without flags, it publishes what this repository published before. To choose the
modules yourself:

```yaml
      - uses: ftch-dev/publish@v1
        with:
          org: acme
          args: |
            --module=:core
            --module=:networking
```

Only Xcode can build an XCFramework from a Swift package. For one of those, write
`runs-on: macos-latest`.

If your build needs a certain version of Java, add `actions/setup-java` before
this step.
