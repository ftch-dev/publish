#!/usr/bin/env bash
# Fills templates/comment.md in, and writes it into the pull request.
set -eo pipefail

# A workflow can publish several projects. Each has a comment of its own, which the next push changes.
mark="<!-- ftch $(printf '%s\n' "$ORG" "$DIRECTORY" "$ARGS" | cksum | cut -d ' ' -f 1) -->"

fill_in() {
  jq -r --rawfile template "$GITHUB_ACTION_PATH/templates/comment.md" --arg mark "$mark" --arg commit "$COMMIT" --arg folder "${DIRECTORY#./}" '
    def listed: if length > 1 then (.[:-1] | join(", ")) + " and " + .[-1] else .[0] end;

    [.packages[] | select(.preview and (.state == "published" or .state == "live"))] | select(length > 0) |
    map(.dependency | startswith(".")) as $are_swift |
    {
      mark: $mark,
      commit: $commit,
      folder: (if $folder == "." or $folder == "" then "" else " in `\($folder)`" end),
      commands: (map("ftch add \(.package):\(.preview)") | unique | join("\n")), # The two parts of a bundle share a name.
      packages: (map(.package) | unique | join(" ")),
      language: (if $are_swift | all then "swift" else "kotlin" end),
      lines: (map(.dependency) | join("\n")),
      place: (
        if $are_swift | all then
          "In `Package.swift`, this goes into `dependencies`. For an Xcode project, use `ftch add`."
        elif $are_swift | any then
          "The line with `.package` goes into `dependencies` in `Package.swift`."
        elif all(.platforms) then # Only a multiplatform library has them.
          (if map(.platforms) | unique | length == 1 then "For \(.[0].platforms | listed). " else "" end) +
          "In a multiplatform project, this goes into `commonMain.dependencies { }`."
        else "" end
      )
    } |
    reduce to_entries[] as $part ($template; split("{{\($part.key)}}") | join($part.value))
  ' "$RUNNER_TEMP/ftch-preview.json"
}

# Changes our comment from the last push, or writes the first one.
send() {
  [ -n "$1" ] || return 0 # Nothing was published.
  local issues="repos/$GITHUB_REPOSITORY/issues" found id is_there
  found=$(gh api --paginate "$issues/$PULL_REQUEST/comments?per_page=100" | jq -r --arg mark "$mark" --arg commit "$COMMIT" '
    .[] | select(.user.login == "github-actions[bot]" and (.body | startswith($mark))) | "\(.id) \(.body | contains($commit))"
  ') || return 1
  read -r id is_there <<< "$found"
  if [ "$is_there" = true ]; then
    return 0 # The job runs again for the same commit.
  elif [ -n "$id" ]; then
    gh api --method PATCH "$issues/comments/$id" --field body=@- --silent <<< "$1"
  else
    gh api --method POST "$issues/$PULL_REQUEST/comments" --field body=@- --silent <<< "$1"
  fi
}

if ! body=$(fill_in) || ! send "$body"; then
  echo "::notice::The preview is live, but this job can't write a comment. For that, it needs the permission pull-requests: write, a runner with jq and gh, and a pull request that isn't locked."
fi
