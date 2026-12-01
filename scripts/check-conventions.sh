#!/bin/sh
# Checks that references/conventions-checklist.md lists exactly the conventions
# of references/conventions.md, in the same order, so agents that read only
# the checklist see every convention. Run from the repository root; prints
# "conventions: ok" or each difference, and exits 1 on any difference.

set -u

refs="skills/updatecli/references"
conventions="$refs/conventions.md"
checklist="$refs/conventions-checklist.md"

for f in "$conventions" "$checklist"; do
  if [ ! -f "$f" ]; then
    echo "conventions: $f not found (run from the repository root)" >&2
    exit 1
  fi
done

# Ids from headings such as "### F2. Values files live outside updatecli.d".
headings=$(sed -n 's/^### \([A-Z][0-9][0-9]*\)\. .*/\1/p' "$conventions")
# Ids from table rows such as "| F2 | Values files ... |".
rows=$(sed -n 's/^| \([A-Z][0-9][0-9]*\) |.*/\1/p' "$checklist")

if [ "$headings" = "$rows" ]; then
  echo "conventions: ok"
  exit 0
fi

status=0
for id in $(echo "$headings" | sort | uniq -d); do
  echo "conventions: $id appears more than once in $conventions" >&2; status=1
done
for id in $(echo "$rows" | sort | uniq -d); do
  echo "conventions: $id appears more than once in $checklist" >&2; status=1
done
for id in $headings; do
  echo "$rows" | grep -qx "$id" || { echo "conventions: $id has no row in $checklist" >&2; status=1; }
done
for id in $rows; do
  echo "$headings" | grep -qx "$id" || { echo "conventions: $id is in $checklist but not in $conventions" >&2; status=1; }
done
[ "$status" -eq 1 ] || echo "conventions: $checklist lists the ids in a different order than $conventions" >&2
exit 1
