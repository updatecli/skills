# Updatecli skills

Agent skills to create, review and maintain [Updatecli](https://www.updatecli.io) manifests.

This is an early release, and the commands and conventions will still change.

## Commands

| Command | What it does |
|---------|--------------|
| `init` | Detects the ecosystems in a repository and writes an `updatecli-compose.yaml` built from published autodiscovery policies |
| `audit` | Validates and dry runs existing manifests, then reports errors, stale pins, missing coverage and other findings |

## Install

### As a Claude Code plugin

```
/plugin marketplace add updatecli/skills
/plugin install updatecli@updatecli
```

Plugin skills are namespaced, so the command is `/updatecli:updatecli init` or `/updatecli:updatecli audit`. Claude also picks the skill up on its own when you ask about Updatecli.

### As a standalone skill

Copy `skills/updatecli` into `~/.claude/skills/updatecli` (for you) or `.claude/skills/updatecli` (for one repository). The command is then `/updatecli init` or `/updatecli audit`.

The skill follows the open Agent Skills format, so other agents that read `SKILL.md` can use the same folder.

## Requirements

You need the `updatecli` CLI on your `PATH`. The skill uses it to validate and dry run everything it writes, and runs `apply` only when you ask.

## Layout

```
skills/updatecli/
├── SKILL.md            # routing and shared rules
├── commands/           # one file per command
└── references/         # loaded on demand
```

## Developing

Test locally without installing:

```
claude --plugin-dir /path/to/skills
claude plugin validate /path/to/skills
```

## Licence

Apache 2.0
