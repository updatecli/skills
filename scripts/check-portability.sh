#!/bin/sh
# Checks that the skill only uses what the open Agent Skills format defines,
# so that every agent supporting the format can load it.
# See AGENTS.md. Run from the repository root; exits 1 on any finding.

# Patterns are single quoted on purpose, and $files is split on purpose.
# shellcheck disable=SC2016,SC2086

set -u

skill_dir="skills/updatecli"
skill="$skill_dir/SKILL.md"
status=0

fail() {
  echo "portability: $*" >&2
  status=1
}

# Frontmatter: only the fields of https://agentskills.io/specification.
frontmatter=$(awk 'NR == 1 && $0 == "---" { inside = 1; next } inside && $0 == "---" { exit } inside { print }' "$skill")
[ -n "$frontmatter" ] || fail "$skill has no YAML frontmatter"

echo "$frontmatter" | grep -E '^[A-Za-z_-]+:' | cut -d: -f1 | while read -r key; do
  case "$key" in
    name | description | license | compatibility | metadata) ;;
    allowed-tools) echo "portability: $skill: allowed-tools is experimental and not supported everywhere" >&2; exit 1 ;;
    *) echo "portability: $skill: frontmatter field '$key' is not in the Agent Skills spec" >&2; exit 1 ;;
  esac
done || status=1

name=$(echo "$frontmatter" | sed -n 's/^name: *//p')
[ "$name" = "$(basename "$skill_dir")" ] || fail "$skill: name '$name' must match its folder name"
echo "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' && [ ${#name} -le 64 ] ||
  fail "$skill: name must be at most 64 lowercase letters, digits and single hyphens"

description=$(echo "$frontmatter" | sed -n 's/^description: *//p')
[ -n "$description" ] && [ ${#description} -le 1024 ] ||
  fail "$skill: description must be 1 to 1024 characters"

compatibility=$(echo "$frontmatter" | sed -n 's/^compatibility: *//p')
[ ${#compatibility} -le 500 ] || fail "$skill: compatibility must be at most 500 characters"

updatecli_version=$(echo "$frontmatter" | sed -n 's/^  updatecli-version: *"\{0,1\}\([^"]*\)"\{0,1\}$/\1/p')
echo "$updatecli_version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' ||
  fail "$skill: metadata.updatecli-version must name an Updatecli release, such as \"0.126.0\" (see AGENTS.md)"

# Body: no syntax that only some agents understand. The synced catalogue and
# schemas are generated upstream and skipped.
files=$(find "$skill_dir" -name '*.md' ! -path '*/references/policies-catalogue.md')

check() {
  pattern=$1
  message=$2
  if matches=$(grep -nE "$pattern" $files); then
    fail "$message"
    echo "$matches" >&2
  fi
}

check '\$\{?CLAUDE_[A-Z_]*' "client-specific variables; use paths relative to the skill directory"
check '\$\{[A-Z_]+\}' "variable substitution is not part of the spec"
check '^!`|\s!`' "shell preprocessing is client specific"
check '(^|\s)@[a-z./-]+\.md' "@file imports are client specific; name the file to read instead"
check '(^|[^/`a-z])/updatecli[ :]' "slash commands are client specific; describe the request in words"
check '\b(Claude|Anthropic|Codex|Copilot|Cursor|Gemini|Windsurf)\b' "the skill must not name a specific agent or vendor"
check '\b(AskUserQuestion|TodoWrite|WebFetch|WebSearch|NotebookEdit)\b' "client tool names; describe the action instead"
check '`(/home/|/Users/|~/|[A-Z]:\\)' "paths must be relative to the skill directory, never absolute"

arguments=$(grep -c '\$ARGUMENTS' $files | awk -F: '{ n += $2 } END { print n }')
[ "$arguments" -le 1 ] || fail "\$ARGUMENTS may appear only once, in SKILL.md routing, with its fallback"

[ "$status" -eq 0 ] && echo "portability: ok"
exit "$status"
