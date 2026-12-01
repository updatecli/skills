# Autodiscovery crawlers

Autodiscovery scans a repository and generates pipelines on the fly. Prefer it over hand written pipelines: it keeps working when new dependencies appear.

This file maps files in a repository to crawlers. To find the published policy for a crawler, look it up in `references/policies-catalogue.md`: names do not always match (the `fleet` crawler is wrapped by `autodiscovery/rancher/fleet`), and some crawlers have no policy. `autodiscovery/all` enables every crawler at once; prefer one policy per ecosystem so users can tune and filter them separately.

| Crawler | Detect it by |
|---------|--------------|
| argocd | Argo CD `Application` manifests (`*.yaml`) |
| bazel | `MODULE.bazel` |
| cargo | `Cargo.toml` |
| dockercompose | `docker-compose*.yaml` |
| dockerfile | `Dockerfile`, `Dockerfile.*` |
| fleet | `fleet.yaml` (Rancher Fleet) |
| flux | Flux `HelmRelease` and `OCIRepository` manifests |
| githubaction | `.github/workflows/*.yml`, `action.yml` |
| golang | `go.mod` |
| helm | `Chart.yaml` and its `values.yaml` |
| helmfile | `helmfile.yaml` |
| ko | `.ko.yaml` |
| kubernetes | Kubernetes manifests with container images |
| maven | `pom.xml` |
| nomad | `*.nomad`, `*.hcl` job files |
| npm | `package.json` with a lock file |
| precommit | `.pre-commit-config.yaml` |
| pyproject | `pyproject.toml` |
| terraform | `.terraform.lock.hcl` |
| terragrunt | `terragrunt.hcl` |
| updatecli | `updatecli-compose.yaml` |
| woodpecker | `.woodpecker.yaml` |

This table reflects Updatecli v0.125.0. When in doubt, `references/schemas/manifest.json` lists the crawlers the latest release knows (see `references/manifest-basics.md`).

## Rules

- Never assume `scmid` or action ids inside crawler settings. A policy wires its own `scm` and `action` from the values you give it.
- Docker crawlers derive a tag filter from the current tag. Setting a `versionfilter` narrows the choice further; it does not replace that filter.
- When configuring a new crawler for an ecosystem that uses semver, split it with `tracks` (convention A1; for Python, A2). `audit` does not report its absence.
- For a new Go, npm, Maven or Python setup, add a separate security updates entry (convention A3). `audit` does not report its absence either.
- To keep dependencies that must move together in one pull request, use the crawler's `groups` setting (N3). Pins split across crawlers, or between a crawler and other files, need one local pipeline instead.
- Dependencies of one family, from one project or vendor or depending on each other, may also share a group (N4). Never group unrelated dependencies.
- Use `spec.only` and `spec.ignore` to scope a crawler, for example to one folder of a monorepo, instead of writing a pipeline by hand.

Docs: https://www.updatecli.io/docs/core/autodiscovery/
