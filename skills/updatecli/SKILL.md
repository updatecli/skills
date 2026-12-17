---
name: updatecli
description: Create, review and maintain Updatecli manifests that keep a project's dependencies up to date (Go modules, Dockerfiles, Helm charts, GitHub Actions, npm, Python, Terraform and more), cover one more dependency or tool, hold one back, write and publish new policies, upgrade setups that use deprecated forms, scan a repository for every value that can go stale and rate it, and explain why a dependency is not being updated or a pipeline fails. Use this whenever the user mentions Updatecli, updatecli-compose.yaml, updatecli.d, Updatecli policies or autodiscovery, or asks to automate dependency updates in a repository that uses or could use Updatecli, even if they do not name a subcommand.
license: Apache-2.0
compatibility: Needs a shell, git, the updatecli CLI (latest release, at least the one in metadata.updatecli-version) and jq. Network access for dry runs, policy digests and the newest schemas.
metadata:
  version: "0.9.1"
  updatecli-version: "0.127.0"
---

# Updatecli

Help the user set up and keep healthy the Updatecli configuration of a repository.

Every path in this skill, such as `commands/init.md` or `references/schemas/manifest.json`, is relative to the skill's own directory: the folder that contains this `SKILL.md`. It is not relative to the repository you are working on. Resolve each path against the skill's directory before you read a file or run a command on it.

## Route the request

The command is `init`, `audit`, `scan` or `upgrade`, optionally followed by a path, `add` followed by what to cover or a scan item id, `hold` followed by a dependency, `policy` followed by a policy name, or `why` followed by a dependency. Some agents pass it as arguments (`$ARGUMENTS`); if that placeholder is empty or shows as literal text, take the command and path from the user's request instead.

Load the matching file before doing anything else:

| Command | File | Purpose |
|---------|------|---------|
| `init` | `commands/init.md` | Bootstrap Updatecli in a repository that has none |
| `audit` | `commands/audit.md` | Review existing manifests and report findings |
| `scan` | `commands/scan.md` | Find every value in the repository that can go stale, rate it from 1 to 5 and save the list to `updatecli/scan.yaml` |
| `add` | `commands/add.md` | Cover one more dependency, file or tool with a policy or a local pipeline |
| `hold` | `commands/hold.md` | Stop updating a dependency, or cap, skip or delay its versions, on purpose and visibly |
| `policy` | `commands/policy.md` | Write a new policy, validate it and publish it to the user's own registry |
| `upgrade` | `commands/upgrade.md` | Replace deprecated commands, keys and values, and move old policies forward |
| `why` | `commands/why.md` | Explain why a dependency is not being updated, or why a pipeline fails |

A path after the command is the folder to work on (default: the repository root).

When the request names no command, such as "set up Updatecli" or "what is wrong with my Updatecli files": if the repository has no Updatecli files, follow `init`; if it has some, follow `audit`. A request to find everything in the repository that could go stale, such as "what else should we keep up to date" or "a full audit", follows `scan`. A request to keep one more dependency, file or tool up to date, such as "also update golangci-lint", follows `add`; a request to stop or limit one, such as "stop updating X" or "keep X below 3", follows `hold`. A request to write, package or publish a policy follows `policy`. A question such as "why is X not updated" or "why does this pipeline fail" follows `why`; a request to remove deprecation warnings or modernise the setup follows `upgrade`. For other requests, such as explaining a manifest, use the references below and the shared rules directly. Say which path you took in one line.

## References

Load only what the task needs:

- `references/manifest-basics.md`: pipeline structure, compose files, the JSON schemas and how to query them, and the CLI commands to use.
- `references/schemas/`: JSON schemas of the latest release for compose files, manifests and policy metadata. These are synced copies that work offline; the Updatecli website serves the newest ones (see `references/manifest-basics.md`). Never edit them by hand, and query `manifest.json` with `jq` instead of reading it.
- `references/autodiscovery.md`: which crawler covers which files.
- `references/update-scenarios.md`: other places versions are pinned, and the policy or local pipeline that covers each.
- `references/policies.md`: choosing, configuring and pinning published policies.
- `references/policies-catalogue.md`: every published policy with a recent version. A synced copy of the upstream catalogue; never edit it by hand.
- `references/deprecations.adoc`: every deprecated Updatecli command, key and value, with what to write instead. A synced copy of the Updatecli deprecations page; never edit it by hand.
- `references/conventions-checklist.md`: one line per convention, with its check and audit severity. Start here to find which conventions apply.
- `references/conventions.md`: each convention in full, with its reason and exceptions. Read the section of every convention that applies before writing or moving an Updatecli file, or before reporting a finding against it; each starts with a heading such as `### F2.`.

## Shared rules

These hold for every command. Each comes with its reason so you can apply it sensibly to cases not listed.

- **Target the latest Updatecli release.** It is the only version the skill supports. Updatecli changes quickly and these notes may lag. When unsure of a field, query the JSON schemas instead of guessing: the local copy first, the website endpoint when the copy may be out of date (see `references/manifest-basics.md`). Then validate with `updatecli manifest validate`. `metadata.updatecli-version` in this file's frontmatter names the Updatecli release this version of the skill was checked against: the latest one when the skill was released. Run `updatecli version` before the first other `updatecli` command and compare its `Application` line with it:
  - **Older:** commands and fields the skill uses may be missing. Tell the user to upgrade before going on.
  - **The same or newer:** go on. When the CLI is newer, these notes may lag it: trust the schema endpoint over the local copy and the CLI over these notes.
  - Either way, when the output ends with `A new release is available: "<installed>" -> "<latest>"`, suggest upgrading. That notice needs network access, and `--disable-version-check` or `UPDATECLI_DISABLE_VERSION_CHECK` turns it off, so its absence proves nothing.
- **Write as few manifests as possible, and keep versions that must match in one pull request.** Two people live with the setup: the maintainer, who wants few manifests, and the reviewer, who wants few, coherent pull requests. Prefer a published policy, then an autodiscovery crawler, then a hand written pipeline (P3): each step down is more to maintain. Step down when the user prefers to maintain everything themselves, for what no policy covers, or when versions that must match would otherwise land in separate pull requests (N3), and say why.
- **Dry run before proposing.** Run `diff` (never `apply`) to show what a manifest would change. `apply` commits, pushes and opens pull requests; run it only when the user explicitly asks.
- **Keep your own runs light.** When you run `pipeline diff|apply` or `compose diff|apply` yourself, add `--disable-udash-report`, and `--disable-changelog` unless you need the changelog (or set `UPDATECLI_DISABLE_CHANGELOG=true`). A changelog costs extra HTTP requests per target, which is slow and uses up API rate limits; a Udash report is one more request per run. You need the changelog to read it, which the terminal shows only with `--debug`, and for an `apply` that opens pull requests, which puts it in their description, unless the user says otherwise. Do not suggest these flags for CI, except `--disable-changelog` on a job that only runs `diff`, and do not report their absence there (C2).
- **Dry run the working tree.** When you run `pipeline diff` or `compose diff` on the repository you are working in, run it from its root and add `--local-checkout`. Every SCM whose repository matches one of the git remotes of the working directory then reads the working tree, uncommitted changes included, instead of cloning the remote branch. Without the flag, a pin or file not pushed yet is missing from the run, and a crawler or policy that reads such a file finds nothing and reports success. SCMs of other repositories are still cloned. The flag exists only on `diff`, and fails outside a git repository. A shell target, such as the lock file update of the `cargo` and `npm` crawlers, is skipped with `shell target "…" skipped: its command would run in the local checkout`. That is not a failure: the source and condition lines above it show the pending update, but the command itself is not checked. Leave the flag out of the fork run of `commands/why.md`, which must clone the fork. Do not suggest it for CI: the test job rehearses the real run (C2).
- **Check for a GitHub token before a dry run.** Without a token, GitHub does not refuse API calls: it allows 60 an hour, and once they run out Updatecli prints `GitHub API rate limit reached, on hold for …` and waits until the limit resets, which can take an hour and looks like a hung command. So before you run `diff` or `apply` on manifests that read GitHub (a `github` SCM, `githubrelease` sources, crawlers of GitHub workflows), check whether `UPDATECLI_GITHUB_TOKEN`, the `UPDATECLI_GITHUB_APP_*` variables or `GITHUB_TOKEN` is set, for example with `[ -n "${UPDATECLI_GITHUB_TOKEN:-}" ]`. Check only that a variable is set; never print its value. If none is, ask the user before running: they can export `UPDATECLI_GITHUB_TOKEN` (S2), pass a token for this run only, such as `UPDATECLI_GITHUB_TOKEN=$(gh auth token) updatecli compose diff …` when the `gh` CLI is installed and logged in, or accept an anonymous run that may stop on the limit. Whenever the output shows `rate limit reached, on hold for`, stop the run, report it, and suggest a token instead of waiting.
- **Use `--debug` sparingly.** Turn it on only when the normal output does not explain a result, or to read a changelog. Narrow the run to the pipeline in question (`--pipeline-ids`, `--only-policy-ids`) and filter the output (`grep`, `tail`) instead of reading it all, since debug output is long. It can also contain sensitive data, such as tokens, request headers and private URLs: never paste raw debug output to the user, into a file or into a report. Quote only the lines that matter, with secrets masked.
- **Pin policies by tag and digest (P1).** A tag can be republished; the digest guarantees what runs.
- **No secrets in files.** Tokens come from the environment: the provider's own variables where it has them (GitHub, Gitea, Azure DevOps), `env_token` otherwise. See S2 in `references/conventions.md`. If you find a literal token, flag it as an error.
- **Do not invent ids.** Every `scmid`, `sourceid` and action id must refer to something defined in the same manifest or provided by the policy. Never assume a crawler knows an id you did not define.
- **Skipped is not failed.** A pipeline whose version filter or age cooldown holds back every candidate version skips; report it as expected behaviour.
- **Write short, plain comments.** A comment in the user's files says what an entry does or why, in a line or two. Leave out convention ids such as S2 or P1: they mean nothing to the repository's readers. Cite them in findings and in your replies instead.
- **Keep changes reviewable.** Small files, stable `id` and `pipelineid` values, and clear `name` fields: they become pull request titles and branch names.
