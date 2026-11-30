#!/bin/sh
# Runs every fixture under tests/<command>/<case> and checks that Updatecli still
# prints the evidence the skill's commands rely on. A fixture's "expect" file
# holds one check per line: "run <command>" (default: a debug pipeline diff of
# pipeline.yaml), "match <regex>", "nomatch <regex>" and "requires <command>".
# Fixtures without "expect" are skipped. Needs updatecli, git and network access.
# Prints one line per fixture and exits 1 if any fails.
#
# The debug output can hold sensitive data, so it is never printed: a failing
# fixture's log stays in the work directory named at the end.
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
failed=0

for dir in "$root"/tests/*/*/; do
  name=$(basename "$(dirname "$dir")")/$(basename "$dir")
  expect="$dir/expect"
  [ -f "$expect" ] || continue

  missing=""
  for cmd in $(sed -n 's/^requires //p' "$expect"); do
    command -v "$cmd" >/dev/null 2>&1 || missing="$missing $cmd"
  done
  if [ -n "$missing" ]; then
    echo "skip  $name (missing:$missing)"
    continue
  fi

  run=$(sed -n 's/^run //p' "$expect")
  [ -n "$run" ] || run="updatecli pipeline diff --debug --disable-changelog --disable-udash-report -c pipeline.yaml"

  copy="$work/$name"
  log="$work/$name.log"
  mkdir -p "$(dirname "$copy")"
  cp -R "$dir" "$copy"
  (
    cd "$copy" &&
      git init -q &&
      git add -A &&
      git -c user.name=test -c user.email=test@example.com commit -qm fixture &&
      sh -c "$run"
  ) >"$log" 2>&1

  problems=""
  while IFS= read -r line; do
    kind=${line%% *}
    pattern=${line#* }
    case $kind in
      match) grep -Eq -- "$pattern" "$log" || problems="$problems
      missing: $pattern" ;;
      nomatch) grep -Eq -- "$pattern" "$log" && problems="$problems
      unexpected: $pattern" ;;
    esac
  done <"$expect"

  changed=$(cd "$copy" && git status --porcelain)
  [ -z "$changed" ] || problems="$problems
      the dry run changed files: $(echo "$changed" | tr '\n' ' ')"

  if [ -z "$problems" ]; then
    echo "ok    $name"
  else
    echo "FAIL  $name$problems"
    failed=1
  fi
done

if [ "$failed" -eq 0 ]; then
  rm -rf "$work"
else
  echo "logs: $work"
fi
exit "$failed"
