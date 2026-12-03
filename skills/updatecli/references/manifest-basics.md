# Manifest basics

This file covers what you need to read and write manifests correctly. For field level detail, read the JSON schemas below and check with `updatecli manifest validate`.

## JSON schemas

The schemas of the latest Updatecli release, the only version the skill supports, are published on the Updatecli website. The skill also keeps a local copy, which a pipeline in the [updatecli/skills](https://github.com/updatecli/skills) repository syncs after each release.

| Describes | Local copy | Endpoint |
|-----------|------------|----------|
| Compose files (`updatecli-compose.yaml`) | `references/schemas/compose.json` | https://www.updatecli.io/schema/latest/compose/config.json |
| Pipeline manifests, including those inside policies | `references/schemas/manifest.json` | https://www.updatecli.io/schema/latest/policy/manifest/config.json |
| Policy metadata (`Policy.yaml`) | `references/schemas/policy-metadata.json` | https://www.updatecli.io/schema/latest/policy/metadata/config.json |

Like every path in the skill, local paths are relative to the skill's directory (see `SKILL.md`).

- **Use the local copy by default.** It works offline and costs no network round trip.
- **Query the endpoint when you need the newest schema.** Do this when a field or kind is missing from the local copy, or when `updatecli version` reports a release newer than the local copy may describe. The copy can lag a release by up to one sync. Use the same `jq` filter, reading from `curl -sSL <endpoint> | jq '<filter>'`.

`manifest.json` is about 4 MB: never read it whole, and never fetch the endpoint into the conversation. Query it with `jq`. Each resource kind is one entry of a `oneOf` list, selected by its `kind` enum. Set `SCHEMA` to the absolute path of the local copy first:

```sh
SCHEMA=<skill directory>/references/schemas/manifest.json

# Fields of one source kind (use conditions, targets or scms the same way)
jq '.properties.sources.additionalProperties.oneOf[]
    | select(.properties.kind.enum == ["githubrelease"])
    | .properties.spec' "$SCHEMA"

# Every source kind
jq -r '.properties.sources.additionalProperties.oneOf[].properties.kind.enum[]' "$SCHEMA"

# Autodiscovery crawlers
jq '.properties.autodiscovery.properties.crawlers.properties | keys' "$SCHEMA"
```

If `updatecli version` reports an older release than the schemas describe, tell the user to upgrade before relying on newer fields; `updatecli jsonschema` exports the schema of the installed version when they cannot.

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
- `labels` (top level) tags a pipeline for filtering with `--labels key:value`; see the Labels area of `references/conventions.md` for the shared vocabulary.
- Templating uses Go templates with Sprig, plus `requiredEnv`. Values come from `--values` files or compose `values`/`valuesinline`.

## Compose

`updatecli-compose.yaml` lists policies (OCI refs or local folders via `config:`) and shared values, and can `include` other compose files. `updatecli compose validate|show|diff|apply` work on it, filtered by `--only-policy-ids`, `--ignored-policy-ids` and `--labels`.

## Commands the skill relies on

| Command | Use |
|---------|-----|
| `updatecli version` | Check the CLI is installed, and compare its version with `metadata.updatecli-version` in `SKILL.md`. An outdated CLI also prints `A new release is available` with the latest version, when the check can reach the network |
| `updatecli manifest validate -c <path> [--strict]` | Schema validation of manifests |
| `updatecli compose validate [--strict] [--compose-only]` | Checks the compose file and every file it includes, then the manifests of its policies, local and published, with their values. Unknown keys and missing paths are errors; a missing name, an empty policy or a reused `id` are warnings, which `--strict` turns into errors. `--compose-only` checks the compose files alone, without pulling policies. Narrow it with `--only-policy-ids`: the compose files are still checked whole |
| `updatecli manifest show -c <path>` / `updatecli compose show` | Render manifests after templating |
| `updatecli pipeline diff -c <path>` / `updatecli compose diff` | Dry run: what would change. When the agent runs it, add `--disable-udash-report`, `--disable-changelog` unless the changelog is needed, and `--local-checkout` to read the working tree instead of a clone of the remote branch (see `SKILL.md`) |
| `updatecli pipeline apply -c <path>` / `updatecli compose apply` | Make the changes. Only when the user asks. Keeps the changelog in pull requests unless `--disable-changelog` is set |
| `updatecli jsonschema` | Export the schema of the installed version, when it differs from the latest |

Do not run `updatecli manifest upgrade`: it is broken in the latest release. `commands/upgrade.md` says why and how to migrate by hand.

Docs: https://www.updatecli.io/docs/
