# Publish with ftch

Publishes your Android, Gradle and Swift packages to [ftch.dev](https://ftch.dev)
when you push a version tag, and previews of your pull requests if you want
them. It needs no token: GitHub proves to ftch.dev which workflow is running.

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

A pushed tag publishes. The button "Run workflow" only shows what a tag would
publish.

## Previews of pull requests

Add these lines, and every push to a pull request publishes a preview. A comment
in the pull request says how to use it:

```yaml
on:
  push:
    tags:
      - "v*"
  pull_request:

permissions:
  contents: read
  id-token: write
  pull-requests: write # For the comment.

concurrency: # A newer push to a pull request stops the run for the older one.
  group: ${{ github.workflow_ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
```

It runs when a pull request is opened, reopened or gets a push, and not when it
is merged or closed. A pull request can publish only its own previews, never a
release. One from a fork gets none, because GitHub gives it no right to publish.

## Inputs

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
`runs-on: macos-latest`. If your package uses others, a pull request keeps what Xcode
has compiled, so the next push builds faster. A release always compiles everything.

If your build needs a certain version of Java, add `actions/setup-java` before
this step.
