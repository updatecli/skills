# Manifest basics

Only what is needed to read and write manifests correctly. For field level detail, trust the installed CLI: `updatecli jsonschema` and `updatecli manifest validate` reflect the version actually in use.

## Pipeline

```yaml
name: Bump golangci-lint
pipelineid: golangci-lint   # stable id; used by filters and for PR branches

scms:
  default:
    kind: github
    spec: {owner: ..., repository: ..., branch: main, user: ..., email: ...}  # token from the environment (S2)

actions:
  default:
    kind: github/pullrequest
    scmid: default
    spec:
      labels: [dependencies]

sources:
  latest:
    kind: githubrelease
    spec:
      owner: golangci
      repository: golangci-lint
      versionfilter:          # inside spec, for sources that support it
        kind: semver
        pattern: "~2"

conditions: {}   # optional checks that must pass before targets run

targets:
  workflow:
    kind: yaml
    scmid: default
    sourceid: latest
    spec:
      file: .github/workflows/lint.yaml
      key: $.jobs.lint.steps[1].with.version
```

- **sources** fetch a value, **conditions** decide whether the targets may run, and **targets** write the value and report a change.
- Stages refer to each other by id: `sourceid`, `scmid`, `dependson`. Every id referenced must exist.
- `versionfilter` picks one version from many. Kinds: `latest`, `semver`, `regex`, `regex/semver`, `time`, `regex/time`, `lex`, `pep440`. Use a full versionfilter for version selection rather than ad hoc patterns.
- `labels` (top level) tags a pipeline for filtering with `--labels key:value`; see the Labels area of `conventions.md` for the shared vocabulary.
- Templating uses Go templates with Sprig, plus `requiredEnv`. Values come from `--values` files or compose `values`/`valuesinline`.

## Compose

`updatecli-compose.yaml` lists policies (OCI refs or local folders via `config:`) and shared values, and can `include` other compose files. `updatecli compose show|diff|apply` work on it, filtered by `--only-policy-ids`, `--ignored-policy-ids` and `--labels`.

## Commands the skill relies on

| Command | Use |
|---------|-----|
| `updatecli version` | Check the CLI is installed and which version |
| `updatecli manifest validate -c <path> [--strict]` | Schema validation |
| `updatecli manifest show -c <path>` / `updatecli compose show` | Render manifests after templating |
| `updatecli pipeline diff -c <path>` / `updatecli compose diff` | Dry run: what would change |
| `updatecli pipeline apply -c <path>` / `updatecli compose apply` | Make the changes. Only when the user asks |
| `updatecli manifest upgrade` | Migrate manifests to the latest syntax |
| `updatecli jsonschema` | Export the schema of the installed version |

Docs: https://www.updatecli.io/docs/
