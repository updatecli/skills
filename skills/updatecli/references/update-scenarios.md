# Update scenarios

Where repositories pin versions, and what keeps each one current. `audit` uses this to find versions nothing updates; `init` uses it to look beyond the autodiscovery crawlers.

Published policies are listed by name; find their current version in `references/policies-catalogue.md` and prefer them over local pipelines (P3).

## Covered by autodiscovery

Every file in `references/autodiscovery.md` (go.mod, Dockerfiles, Helm charts, package.json, pyproject.toml, workflow `uses:` pins and so on) is covered by its crawler, through its `autodiscovery/<name>` policy. The Go version in the `go` directive of `go.mod` is covered by the golang crawler too.

## Covered by other published policies

| Where the version is pinned | Policy |
|-----------------------------|--------|
| `go-version` of `actions/setup-go` steps in GitHub workflows, together with the `go` directive of `go.mod` | `golang/version` (it only looks at a job named `build`; steps in other jobs need a local pipeline) |
| `node-version` of `actions/setup-node` steps in GitHub workflows | `nodejs/githubaction` |
| `version` of the `golangci/golangci-lint-action` step | `golangci-lint/githubaction` |
| `hugo-version` in GitHub workflows | `hugo/githubaction` |
| Node, npm or Hugo version in `netlify.toml` | `nodejs/netlify`, `npm/netlify`, `hugo/netlify` |
| `version` of the `updatecli/updatecli-action` step | `updatecli/githubaction`, or the scaffold policy when it owns the workflows (C1) |
| Policy references in compose files | `autodiscovery/updatecli` (P2) |

## Needing a local pipeline

No published policy covers these today; they need a hand written pipeline in `updatecli/updatecli.d/` (F1).

| Where the version is pinned | Typical source |
|-----------------------------|----------------|
| Toolchain files: `.nvmrc`, `.node-version`, `.python-version`, `.go-version`, `.terraform-version`, `.tool-versions`, `rust-toolchain.toml` | `githubrelease`, or the language's release feed |
| `.updatecli-version`, read by the `version-file` input of `updatecli/updatecli-action`, or the `updatecli` line of `.tool-versions` | `githubrelease` of `updatecli/updatecli`, with a `file` target that sets `matchpattern` and `replacepattern` on the version alone, not `content`: `content` replaces the whole file, so a trailing newline makes every run report a change. A workflow without a version file pins `with.version` instead, which `updatecli/githubaction` covers |
| Tool versions in Dockerfile `ARG`/`ENV`, Makefile variables, install scripts or `curl` URLs | `githubrelease` of the tool |
| Tool versions in CI workflows not covered above, such as a `version:` input or an environment variable | `githubrelease` of the tool |
| Versions quoted in README or documentation, such as install instructions | the same source as the code they describe |
| Deployed versions of the user's own applications: Helm values, Kubernetes manifests, environment files | the application's own release or image; label it `release` (L2) |
| Checksums next to a pinned version, such as a Dockerfile `ARG` or an install script | a `file` source reading the release's checksums file by URL, with a `matchpattern` for the asset's line and a `trimsuffix` transformer; in the same pipeline as the version (N3) |
| End-of-life or support data: oldest supported runtime, version matrices in CI or documentation | a `json` source reading the product from `https://endoflife.date/api/v1/products/<product>`, with a `key` such as `.result.releases.[0].name` |
| Copyright years in licence headers or documentation | a `shell` source running `date +%Y` |

Some values that go stale have no source to read them from, such as links that may move or a deprecated API version that needs a code change. `scan` reports them for the user to check by hand.

When a policy for one of these appears in the catalogue later, it replaces the local pipeline (P3).
