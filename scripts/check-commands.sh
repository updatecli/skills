#!/bin/sh
# Checks that every command file in skills/updatecli/commands/ is listed where
# users and agents look for it: the routing table of SKILL.md, the commands
# table and both shortcut lists of README.md, and the layout of CONTRIBUTING.md.
# Also checks that SKILL.md routes to no command file that does not exist.
# Run from the repository root; prints "commands: ok" or each problem, and
# exits 1 on any problem.

set -u

skill_dir="skills/updatecli"
skill="$skill_dir/SKILL.md"
readme="README.md"
contributing="CONTRIBUTING.md"
status=0

for f in "$skill" "$readme" "$contributing"; do
  if [ ! -f "$f" ]; then
    echo "commands: $f not found (run from the repository root)" >&2
    exit 1
  fi
done

fail() {
  echo "commands: $*" >&2
  status=1
}

# Grep for a fixed string, so that backticks and slashes need no escaping.
has() {
  grep -qF -- "$2" "$1"
}

# A shortcut in backticks, followed by its arguments or by the closing
# backtick, so that "why" does not match "whyy".
shortcut() {
  grep -qF -e "\`$2 " -e "\`$2\`" -- "$1"
}

for file in "$skill_dir"/commands/*.md; do
  c=$(basename "$file" .md)
  has "$skill" "| \`$c\` | \`commands/$c.md\` |" || fail "$skill: no routing row for $c"
  has "$readme" "| \`$c\` |" || fail "$readme: no row for $c in the commands table"
  shortcut "$readme" "/updatecli:updatecli $c" || fail "$readme: no plugin shortcut for $c"
  shortcut "$readme" "/updatecli $c" || fail "$readme: no standalone shortcut for $c"
  grep -F -- "# one file per command:" "$contributing" | grep -qF -- " $c.md" ||
    fail "$contributing: $c.md missing from the layout of commands/"
done

# Every command file the routing table names must exist.
for path in $(sed -n 's/^| `[a-z-]*` | `\(commands\/[a-z-]*\.md\)` |.*/\1/p' "$skill"); do
  [ -f "$skill_dir/$path" ] || fail "$skill: routes to $path, which does not exist"
done

[ "$status" -eq 0 ] && echo "commands: ok"
exit "$status"
