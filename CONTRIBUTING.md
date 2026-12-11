# Contributing

Thanks for your interest in the Updatecli skills. Questions, feedback and pull requests are all welcome.

This repository holds one Agent Skill, `skills/updatecli`, written to the open [Agent Skills format](https://agentskills.io/specification) so that any agent supporting it can use the skill. It is also packaged as a Claude Code plugin. It contains no code to build: a contribution changes the Markdown that tells an agent how to write and review Updatecli configurations. This guide covers how that Markdown is organised, how to try a change, and how to get it reviewed. To contribute to Updatecli itself, see its [contributing guide](https://github.com/updatecli/updatecli/blob/main/CONTRIBUTING.adoc).

## Requirements

- An agent that supports Agent Skills, to load and try the skill.
- The [`updatecli`](https://www.updatecli.io/docs/prologue/installation/) CLI, latest release. The skill supports only that release, and so should every example you add. `metadata.updatecli-version` in `SKILL.md` names it.
- `jq`, to query the JSON schemas in `skills/updatecli/references/schemas/`.
- `git`, which `scan` uses to list the repository's files and read their history.

## Layout

```
AGENTS.md                # rules for AI agents changing this repository
CLAUDE.md                # imports AGENTS.md for Claude Code
.claude-plugin/          # Claude Code plugin and marketplace metadata
scripts/
├── check-portability.sh # checks the skill uses only the Agent Skills format
├── check-conventions.sh # checks the conventions checklist matches conventions.md
├── check-commands.sh    # checks every command is listed in SKILL.md, the README and this guide
└── test-fixtures.sh     # runs the fixtures under tests/
skills/updatecli/
├── SKILL.md             # routing and the rules every command follows
├── commands/            # one file per command: init.md, audit.md, scan.md, add.md, hold.md, policy.md, upgrade.md, why.md
└── references/          # loaded on demand by the commands
    ├── conventions.md   # the conventions init applies and audit checks
    ├── conventions-checklist.md   # one line per convention: check and severity
    ├── update-scenarios.md
    ├── autodiscovery.md
    ├── policies.md
    ├── manifest-basics.md
    ├── policies-catalogue.md   # synced, do not edit
    ├── deprecations.adoc       # synced, do not edit
    └── schemas/                # synced, do not edit
tests/                   # one small repository per case, by command: why/, upgrade/
updatecli-compose.yaml   # Updatecli running on this repository
updatecli/               # its local pipelines, values and README
```

`SKILL.md` stays short because it is loaded every time the skill triggers. Put details in a reference file and point to it from where it is needed.

## What to change, and where

### Conventions

Most contributions add or refine a convention in `references/conventions.md`.

1. Check that it fits the existing ones. Read every row of `references/conventions-checklist.md`, and the full section of any convention yours touches, as well as what the commands tell the agent to write. A new rule must not contradict any of them. If two must overlap, settle it in the same change: write the exception into one of them, and cite the other by id.
2. Pick the area by its letter: file layout (F), writing manifests (M), naming (N), policies (P), Git hosting (S), labels (L), continuous integration (C), new autodiscovery configurations (A).
3. Give it the next free number in that area. Ids are cited in audit findings and in other people's reviews, so never renumber or reuse one. To retire a convention, say so in place and keep its id.
4. Follow the shape of the others:
   - **Rule:** what to do, with an example when it helps.
   - **Why:** the reason, so an agent can apply the rule to cases it does not list.
   - **Check:** what `audit` looks for, concrete enough to check mechanically.
   - **Audit severity:** `error`, `warning` or `info`.
5. Add a row for it to `references/conventions-checklist.md`, in the same order as `conventions.md`, with a one-line check and its severity. Agents read the checklist first, so a convention without a row is easy to miss; `sh scripts/check-conventions.sh` checks that both files list the same ids.
6. Reference the id from `commands/init.md` where `init` should apply it, and from `commands/audit.md` when the generic convention check is not enough.

### Commands

A command is one file in `commands/`, routed by the first argument in `SKILL.md`. List it in the routing table of `SKILL.md`, in the commands table and both shortcut lists of the README, and in the layout above; `sh scripts/check-commands.sh` checks all four. Discuss a new command in an issue first, so its scope is agreed before the Markdown is written.

### Update scenarios and policies

When you find a place where repositories pin versions that the skill does not know about, add it to `references/update-scenarios.md`, with the published policy or local pipeline that keeps it current.

### Files you must not edit

These files are copies kept in sync by this repository's own Updatecli pipelines (`updatecli-compose.yaml`). A manual edit is overwritten at the next sync.

| File | Upstream |
|------|----------|
| `references/policies-catalogue.md` | [`POLICIES.md`](https://github.com/updatecli/policies/blob/main/POLICIES.md) in updatecli/policies |
| `references/deprecations.adoc` | [`content/en/docs/help/deprecations.adoc`](https://github.com/updatecli/website/blob/master/content/en/docs/help/deprecations.adoc) in updatecli/website |
| `references/schemas/*.json` | [`content/en/schema/latest`](https://github.com/updatecli/website/tree/master/content/en/schema/latest) in updatecli/website |

Fix errors in them upstream.

## Writing guidelines

- Verify every claim against Updatecli. Check flags with `updatecli <command> --help`, fields with the schemas (see `references/manifest-basics.md`), and behaviour in the [Updatecli source](https://github.com/updatecli/updatecli). The skill is only as accurate as its references, and an agent repeats a wrong claim with confidence.
- Validate every YAML example by running it through `updatecli manifest validate`, or `updatecli compose validate` for a compose file, with its placeholders (`<owner>`, `<digest>`) filled in.
- Give the reason next to each rule. An agent applies a reason to new cases; a bare rule it applies only literally.
- Use published policies in examples, not hand written pipelines, as the skill itself does (P3).
- Write plainly, in short sentences and the active voice. Agents and people both read the reference files.
- Keep the skill usable by every agent that supports the Agent Skills format: no agent-specific frontmatter, variables, slash commands or tool names, and every path relative to the skill directory. `AGENTS.md` lists the rules, and `sh scripts/check-portability.sh` must pass.

## Trying a change

Check that the skill still uses only the Agent Skills format, that the conventions checklist matches `conventions.md`, and that every command is listed where users and agents look for it:

```sh
sh scripts/check-portability.sh
sh scripts/check-conventions.sh
sh scripts/check-commands.sh
```

Then load the skill from your checkout in an agent: link or copy `skills/updatecli` into the folder where your agent looks for skills. In Claude Code, load the plugin without installing it:

```sh
claude --plugin-dir /path/to/skills
claude plugin validate /path/to/skills
```

Run the commands against real repositories, ideally one that has no Updatecli setup and one that does, by asking "set up Updatecli in this repository" and "audit my Updatecli configuration". A change to how the skill is loaded or routed should be tried in at least two different agents.

Check that `init` writes files that follow the conventions and pass `updatecli manifest validate`, and that `audit` cites the right ids. Mention in your pull request which repositories and agents you tried.

If you change `commands/why.md` or `commands/upgrade.md`, run the fixtures. The script needs `updatecli`, `git` and network access, and must print `ok` for every fixture:

```sh
sh scripts/test-fixtures.sh
```

A new cause in `why.md` comes with a fixture in `tests/why/`, and a new deprecated form in `upgrade.md` with one in `tests/upgrade/`. A fixture's outcome must not change when something new is released upstream; the README in each folder explains how.

If you change `updatecli-compose.yaml` or `updatecli/`, dry run them. `updatecli/README.md` lists the other commands, and how to point them at your fork:

```sh
updatecli compose diff --disable-changelog
```

## Commits and pull requests

- Write commit messages as [conventional commits](https://www.conventionalcommits.org/): `feat:` for new conventions, commands or behaviour, `fix:` for wrong guidance, `docs:` for this repository's own documentation, `chore:` for synced content and maintenance. The sync pipelines in `updatecli-compose.yaml` title their pull requests with `chore:` too. Cite the convention id when there is one, such as `feat: add F8, compose values go where they are shared`.
- Keep one topic per pull request. A new convention and the command changes that apply it belong together; an unrelated fix does not.
- Do not bump the version in a pull request: it is done at release time.

## Releases

The version follows [semantic versioning](https://semver.org/) and lives in two places that must match: `metadata.version` in `skills/updatecli/SKILL.md`, which every agent can read, and `version` in `.claude-plugin/plugin.json`. Claude Code offers plugin users an update only when the plugin version changes, so every release bumps both.

| Bump | When |
|------|------|
| Major | A command is removed or renamed, or a convention changes meaning so that existing setups would fail an audit they used to pass |
| Minor | A new command or convention, or a new check in `audit` |
| Patch | Corrected or clarified guidance, synced catalogue or schemas |

To release:

1. Check that `metadata.updatecli-version` in `skills/updatecli/SKILL.md` names the latest Updatecli release, and that the skill was checked against it. The `updatecli-reference-version` pipeline opens a pull request to bump it after each Updatecli release; review the crawler table of `references/autodiscovery.md` and the token table of S2 in `references/conventions.md` against that release before merging it. Do not release a skill that relies on a command or field newer than that version.
2. Bump `metadata.version` in `skills/updatecli/SKILL.md` and `version` in `.claude-plugin/plugin.json`, and commit both as `chore: release X.Y.Z`.
3. Tag the commit: `git tag -a vX.Y.Z -m "updatecli skill X.Y.Z"`.
4. Push the branch and the tag: `git push --follow-tags`.

## Other ways to contribute

### Feedback

Skills are hard to get right: an agent may follow guidance in ways the author never intended. If the skill wrote a configuration you had to fix, or an audit reported something wrong, [open an issue](https://github.com/updatecli/skills/issues). Include the command you ran, what it did and what you expected.

### Financially

If Updatecli saves you time, consider supporting the project:

- [GitHub Sponsors](https://github.com/sponsors/updatecli)
- [OpenCollective](https://opencollective.com/updatecli)
