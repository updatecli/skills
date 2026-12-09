# Conventions checklist

One line per convention of `references/conventions.md`: what it asks, what to check and how severe a failure is. Use it to find which conventions apply, then read only those sections of `references/conventions.md`, each under a heading that starts with its id, such as `### F2.`. Read a section before writing a file it governs, and before reporting a finding against it: it holds the reason and the exceptions this list leaves out.

`audit` checks every line with a severity. The A area applies only when configuring a new policy or crawler (`init`, `add`); `audit` raises it only when the user asks.

| Id | Convention | Check | Audit severity |
|----|------------|-------|----------------|
| F1 | Pipeline manifests live under a directory named `updatecli.d` | Every pipeline manifest has `updatecli.d` in its path, or is `updatecli.yaml` or `updatecli.yml` | warning |
| F2 | Values files live outside `updatecli.d` | Every file under `updatecli.d` is a pipeline manifest, a partial (`_*.yaml`) or a file Updatecli does not count as a manifest, such as `.gitkeep` | error |
| F3 | The compose file is `updatecli-compose.yaml` at the root | `updatecli compose validate --compose-only` finds the compose file with no `-f`; included compose files are under `updatecli-compose.d/` | info |
| F4 | The compose file always offers a `local` policy | `values` lists `updatecli/values.d/scm.yaml`; an entry `id: local` with `config: updatecli/updatecli.d/` and no values of its own; the directory exists in Git | info |
| F5 | Updatecli files use `.yaml` | No Updatecli file ends in `.yml` | info |
| F6 | One pipeline per file, named after its `pipelineid` | Each manifest in `updatecli.d` holds one pipeline, named after its `pipelineid`, or after the folder for a shared one | info |
| F7 | Large compose files are split by ecosystem under `updatecli-compose.d` | More than about ten entries uses `include`; each included file lists the shared SCM values and is covered by `autodiscovery/updatecli` | info; warning for an included file without the shared values or P2 coverage |
| F8 | Compose values go where they are shared | Shared files listed once at the top level; no long or repeated `valuesinline`; no secret in `valuesinline` | info; error for a secret in `valuesinline` |
| F9 | `updatecli/README.md` explains how to run Updatecli on the repository | With a compose file: `updatecli/README.md` exists, with install, token, where it runs, run and fork sections; its token variable matches S2, the keys it names exist in `scm.yaml`, and the CI files it names are the ones that run Updatecli | info |
| M1 | `.yaml` manifests stay valid YAML before templating | `updatecli manifest validate --disable-templating -c <file>` passes; a `.tpl` only when plain YAML cannot express it | warning; info for a `.tpl` that could be YAML |
| M2 | Hand written pipelines declare the Updatecli version they need | A pipeline using a setting from the M2 table sets `version` to at least that release | warning |
| N1 | A policy entry's `id` and `pipelineid` are the same kebab-case name | Every entry but `local` has an `id` matching `^[a-z0-9]+(-[a-z0-9]+)*$` and an equal `valuesinline.pipelineid`, unique across compose files (`compose validate` warns on a reused `id`) | warning for a missing, duplicated or `/` `pipelineid`; info otherwise |
| N2 | Pipeline names follow conventional commits | Every hand written `name` matches `^[a-z]+(\([a-z0-9.-]+\))?: .+` | info |
| N3 | Versions that must change together land in one pull request | No pin is updated by two pipelines; pins that must match are not split across pull requests; a shared `pipelineid` has identical `scms` and `actions`, in one folder | warning for a pin updated twice; info otherwise |
| N4 | Related dependencies may share a group | Each crawler group matches one project, vendor or chain of dependencies; no group mixes unrelated dependencies | info |
| P1 | Policies are pinned by tag and digest | Every `policy:` has a tag and an `@sha256:` digest | warning |
| P2 | The compose file keeps its own policies up to date | An `autodiscovery/updatecli` entry covers the compose file and every included one | warning |
| P3 | Prefer published policies, then crawlers, then hand written pipelines | Each detected ecosystem is covered by a policy, or by local manifests for N3 or on purpose; no `<name>/autodiscovery` where `autodiscovery/<name>` exists | info |
| P4 | An ecosystem's routine updates use one autodiscovery entry, split with `tracks` and `groups` | No two entries of one autodiscovery policy or crawler on the same files differ only in `versionfilter`, `age`, `only`, `ignore` or `groupby`; exempt: the security entry (A3), an entry holding back one dependency (`commands/hold.md`), entries on different files or `rootdir`, and entries whose `scms`, `actions` or labels differ on purpose | info |
| S1 | Shared SCM settings live in `updatecli/values.d/scm.yaml` | The file exists when an SCM is used, is listed in `values`, has only `scm` at the top; no local manifest hard codes owner, repository or branch, so a fork's values retarget every `scms` entry that a target or action uses | warning; error for a literal `token` |
| S2 | Tokens come from the provider's own environment variables | No `token` for GitHub, Gitea or Azure DevOps; `scm.env_token` only for providers without environment support | warning |
| S3 | Pipelines for one repository, and policies for one provider, name their git provider directly | Pipelines under `local`, or whose SCM is the repository itself, use neither `.scm.kind` nor `.scm.enabled`; a policy reads them only when it supports several providers | info |
| S4 | Commits are signed off when the repository requires it | If a sign-off is required: `scm.user` and `scm.email` set; hand written pipelines set `spec.user`, `spec.email` and `commitmessage.footers` from them; `scm.commitmessage.footers` set with the same identity when a policy in use reads it; with `commitusingapi`, the identity is the token's | info |
| L1 | `monitor: "active"` marks pipelines to watch closely | `monitor`, when present, is `active` | info for `passive`; warning for any other value |
| L2 | `release: "<name>"` marks pipelines tied to an internal release | Pipelines tracking the user's own releases carry one consistent `release` label | info |
| C1 | GitHub workflows come from the scaffold policy, when that loses nothing | A GitHub repository has a workflow running Updatecli, unless it runs elsewhere; never both `updatecli/githubaction/scaffold` and `updatecli/githubaction`; no hand written twin of a scaffolded workflow | error for both policies or two workflows running the same `compose apply`; info to suggest the scaffold |
| C2 | CI runs `updatecli compose`, in a few jobs with distinct roles | With a compose file: CI uses `updatecli compose`, not `updatecli pipeline`; a test job (`compose validate --strict`, then `compose diff`), a scheduled `compose apply` and a `compose apply --existing-only` job exist; label jobs where labels are used; a scaffolded test job is exempt from the validate step | info |
| A1 | New autodiscovery configurations use `tracks` when versions follow semver | New configurations only | none |
| A2 | New Python (pyproject) configurations use `tracks` for uv projects | New configurations only | none |
| A3 | New autodiscovery configurations add a security updates entry | New configurations only | none |
