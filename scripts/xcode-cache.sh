#!/usr/bin/env bash
# Names the cache that keeps what Xcode compiles for this pull request, if there is a Swift package that uses others.
set -eo pipefail

# Xcode compiles a changed module again as a whole. So without other packages, a cache saves less than loading it takes.
grep -qs '\.package(' "$DIRECTORY"/Package*.swift || exit 0
xcode=$(xcodebuild -version 2> /dev/null | tr -cd '[:alnum:]') || exit 0

number() { cksum | cut -d' ' -f1; }
# Xcode finds nothing if the package was built in another folder, and ftch builds in the temporary one of this Mac.
build=$(printf '%s\n' "$TMPDIR" "$DIRECTORY" "$ARGS" | number)
packages=$({ cat "$DIRECTORY"/Package*.swift "$DIRECTORY/Package.resolved" 2> /dev/null || true; } | number)

folder=$RUNNER_TEMP/ftch-xcode-$build
mkdir -p "$folder"
{
  echo "folder=$folder"
  echo "similar=ftch-$xcode-$build-"
  echo "key=ftch-$xcode-$build-$packages"
} >> "$GITHUB_OUTPUT"
