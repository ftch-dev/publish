#!/usr/bin/env bash
# Publishes a pushed version tag, or a preview of a pull request. For anything else it only shows what a tag would publish.
set -eo pipefail

flags=(--org="$ORG")
while read -r flag; do
  [ -z "$flag" ] || flags+=("$flag")
done <<< "$ARGS"
if [ "$IS_VERSION" = true ]; then
  ftch publish "${flags[@]}" --yes
elif [ "$IS_FORK" = true ]; then
  echo "::notice::There is no preview, because this pull request comes from a fork. GitHub doesn't let those publish."
elif [ "$IS_PULL_REQUEST" = true ]; then
  ftch publish "${flags[@]}" --yes --json > "$RUNNER_TEMP/ftch-preview.json"
else
  echo "This isn't a pushed tag, so ftch only shows what it would publish."
  ftch publish "${flags[@]}" --dry-run
fi
