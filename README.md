# Updatecli skills

<img src="https://www.updatecli.io/images/updatecli.png" alt="Updatecli" align="right" width="200" height="200"/>

[![](https://img.shields.io/matrix/updatecli:matrix.org)](https://matrix.to/#/#Updatecli_community:gitter.im)
[![GitHub](https://img.shields.io/github/license/updatecli/updatecli)](https://github.com/updatecli/updatecli/blob/main/LICENSE)

Agent skills to create, review and maintain [Updatecli](https://www.updatecli.io) manifests.

> [!IMPORTANT]
> This is a young skill, feel free to share [feedback](https://github.com/orgs/updatecli/discussions).
## Commands

| Command | What it does |
|---------|--------------|
| `init` | Detects the ecosystems in a repository and writes an `updatecli-compose.yaml` built from published autodiscovery policies |
| `audit` | Validates and dry runs existing manifests, then reports errors, stale pins, missing coverage and other findings |
| `scan` | Reads every file of the repository, lists every value that can go stale (versions, checksums, end-of-life dates, copyright years and more), checks in the Git history whether each one is updated by hand or by a tool, rates each from 1 to 5 and saves the list to `updatecli/scan.yaml` for `add` to work through |
| `add` | Covers one more dependency, file or tool, with a published policy when one exists or a local pipeline otherwise, then validates and dry runs it |
| `hold` | Stops updating a dependency, or caps, skips or delays its versions, with the reason written next to the setting, then validates and dry runs it |
| `policy` | Writes a new policy in the published layout, validates it, and publishes it to your own OCI registry when you ask |
| `upgrade` | Replaces deprecated commands, manifest keys and values with their current form, and moves old policies forward, after showing each edit |
| `why` | Explains why a dependency is not being updated, or why a pipeline fails: the pipeline that covers it, what its dry run shows, and what holds it back or breaks it |

Ask for a command in plain words, such as "set up Updatecli in this repository" or "audit my Updatecli configuration" or "what else in this repository could go stale?" or "also keep golangci-lint up to date" or "keep golangci-lint on v2" or "why is golang.org/x/net not updated". The agent loads the skill when a request is about Updatecli. Agents with slash commands also accept the shortcuts shown below.

## Install

The skill follows the open [Agent Skills](https://agentskills.io/specification) format and uses nothing specific to one agent, so any agent that supports the format can load it. It is the `skills/updatecli` folder of this repository.

### Any agent

With the [`skills`](https://github.com/vercel-labs/skills) CLI, which needs Node.js 22.20 or later. Run it from your project:

```sh
npx skills add updatecli/skills
```

It detects the agents installed on your machine and asks which ones to install the skill into. The skill goes into the current project by default; add `-g` to make it available in all your projects. To skip the questions, name the skill and the agent, for example `npx skills add updatecli/skills --skill updatecli -a claude-code`. Run `npx skills update` later to get new releases.

Without Node.js, copy or link `skills/updatecli` into the folder where your agent looks for skills, keeping the folder name `updatecli`. Check your agent's documentation for that folder.

### Claude Code

As a plugin, which also brings updates:

```
/plugin marketplace add updatecli/skills
/plugin install updatecli@updatecli
```

Plugin skills are namespaced, so the shortcuts are `/updatecli:updatecli init`, `/updatecli:updatecli audit`, `/updatecli:updatecli scan`, `/updatecli:updatecli add <what or id>`, `/updatecli:updatecli hold <dependency>`, `/updatecli:updatecli policy <name>`, `/updatecli:updatecli upgrade` and `/updatecli:updatecli why <dependency>`.

Or as a standalone skill: copy `skills/updatecli` into `~/.claude/skills/updatecli` (for you) or `.claude/skills/updatecli` (for one repository). The shortcuts are then `/updatecli init`, `/updatecli audit`, `/updatecli scan`, `/updatecli add <what or id>`, `/updatecli hold <dependency>`, `/updatecli policy <name>`, `/updatecli upgrade` and `/updatecli why <dependency>`.

## Requirements

You need a shell, `git`, `jq` and the `updatecli` CLI (latest release, at least the one named in `metadata.updatecli-version` of `skills/updatecli/SKILL.md`) on your `PATH`. The skill uses `updatecli` to validate and dry run everything it writes, and runs `apply` only when you ask. `scan` uses `git` to list the repository's files and, when the clone is not shallow, to see whether each value was last changed by hand or by a tool.

## Layout

```
skills/updatecli/
├── SKILL.md            # routing and shared rules
├── commands/           # one file per command
└── references/         # loaded on demand
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) to try changes locally, add conventions and cut releases.

## Licence

Apache 2.0
