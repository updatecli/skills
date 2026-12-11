# Instructions for AI agents

This repository holds the `updatecli` Agent Skill in `skills/updatecli/`. Read `CONTRIBUTING.md` before changing anything: it covers the layout, how to add a convention, the writing guidelines, commit types and releases. This file adds the rules an agent must follow on every change.

## The skill must work in every agent

The skill is used by any agent that supports the open [Agent Skills format](https://agentskills.io/specification), not by one product. Every file under `skills/updatecli/` must therefore use only what that specification defines. When a feature would only work in some agents, leave it out, even if the agent you are running in supports it.

- **Frontmatter:** use only `name`, `description`, `license`, `compatibility` and `metadata`. `name` stays `updatecli`, the folder name. `description` stays under 1024 characters and says both what the skill does and when to use it. Do not add `allowed-tools`, which is experimental, or fields that only one agent reads, such as `argument-hint`.
- **Paths:** write every file reference relative to the skill directory, such as `references/conventions.md` or `references/schemas/manifest.json`, never absolute and never through a variable such as `${CLAUDE_SKILL_DIR}`. Keep references one level deep from `SKILL.md`.
- **No substitution or preprocessing:** no environment variables, no `!command` preprocessing and no `@file` imports. `$ARGUMENTS` appears only once, in the routing section of `SKILL.md`, next to the fallback that reads the command from the user's request.
- **No client features:** do not rely on slash commands, subagents, hooks, plugins or a specific tool name (such as a question dialog, a task list or a web fetch tool). Describe the action instead: "ask the user", "fetch the page", "run `updatecli …`".
- **No product names:** the skill talks about "the agent" and "the user", never about a specific assistant or vendor.
- **Requirements:** the skill may rely on a shell, `git`, the latest `updatecli` CLI and `jq`, as its `compatibility` field states. Adding a requirement means updating `compatibility`, the README and `CONTRIBUTING.md` in the same change.

Packaging for a specific agent lives outside `skills/updatecli/`, such as `.claude-plugin/`. It may use that agent's features, but the skill folder must stay usable on its own.

## Check before you finish

Run the three checks from the repository root. They must print `portability: ok`, `conventions: ok` and `commands: ok`:

```sh
sh scripts/check-portability.sh
sh scripts/check-conventions.sh
sh scripts/check-commands.sh
```

The first checks the frontmatter fields and looks for the client-specific syntax listed above. The second checks that `references/conventions-checklist.md` lists every convention of `references/conventions.md`; a new or retired convention changes both files. The third checks that every command file is listed in the routing table of `SKILL.md`, in the README's commands table and shortcuts, and in the layout of `CONTRIBUTING.md`. Passing all three is necessary, not sufficient: also reread your change against the rules above.

## Other rules

- Never edit `skills/updatecli/references/policies-catalogue.md`, `skills/updatecli/references/deprecations.adoc` or `skills/updatecli/references/schemas/`: Updatecli pipelines sync them from upstream.
- Convention ids (F1, M2, …) are stable. Never renumber or reuse one; a new convention takes the next number of its area.
- Before adding or changing a convention, read every row of `skills/updatecli/references/conventions-checklist.md`, and the full section of any convention it touches. A new rule must not contradict an existing one, nor what a command tells the agent to write. If two must overlap, settle it in the same change: write the exception into one of them, and cite the other by id.
- Verify claims about Updatecli against the CLI, the JSON schemas or the Updatecli source before writing them.
- Commits carry no AI attribution: never add a `Co-Authored-By`, `Signed-off-by` or any other trailer naming an AI agent or model. Sign off with the maintainer's own identity (`git commit -s`). AI is a tool, and the maintainer who commits is responsible for the change.
- A release bumps the version in both `.claude-plugin/plugin.json` and the `metadata.version` field of `SKILL.md`, to the same value.
- `metadata.updatecli-version` in `SKILL.md` names the Updatecli release the skill is checked against. Never write guidance that needs a newer release; when the guidance needs one, bump the field in the same change, after checking what it points at (the crawler table of `references/autodiscovery.md`, the token table of S2).
