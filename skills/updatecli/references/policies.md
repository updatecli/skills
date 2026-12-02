# Published policies

Policies are Updatecli manifests packaged as OCI artifacts. The official ones live at `ghcr.io/updatecli/policies/...`, with source at https://github.com/updatecli/policies.

## Choosing one

- **Published policies are the default (P3).** They are maintained upstream, so the repository only has to keep a pinned reference up to date, and Updatecli does that itself. Write pipelines by hand only if the user prefers to maintain everything themselves, or for what no policy covers.
- **`references/policies-catalogue.md` lists every published policy** with a recent version. It is a copy of https://github.com/updatecli/policies/blob/main/POLICIES.md, which an Updatecli pipeline in the [updatecli/skills](https://github.com/updatecli/skills) repository keeps in sync. Use it to find which policy fits; always resolve the version and digest to pin from the registry, since the catalogue may lag behind.
- **Prefer the `autodiscovery/<name>` policies** over the older `<name>/autodiscovery` ones that cover the same ground: `autodiscovery/golang` over `golang/autodiscovery`, `autodiscovery/npm` over `npm/autodiscovery`, `autodiscovery/rancher/fleet` over `rancher/fleet/autodiscovery`, `autodiscovery/updatecli` over `updatecli/autodiscovery`. The `autodiscovery/*` family is the maintained one.

## Using one

```yaml
values:
  - updatecli/values.d/scm.yaml

policies:
  - name: Local pipelines
    id: local
    config:
      - updatecli/updatecli.d/

  - name: Go modules
    id: golang
    policy: ghcr.io/updatecli/policies/autodiscovery/golang:0.14.0@sha256:<digest>
    valuesinline:
      pipelineid: golang
```

- The compose file starts with the shared values and the `local` entry (F4).
- Shared SCM values are listed once, in the top level `values`, and Updatecli passes them to every policy in that compose file (F8). A compose file under `updatecli-compose.d` does not inherit them: it lists them itself (F7).
- A policy's own settings go in `valuesinline` while they are few, or in a file under `updatecli/values.d/` listed in the entry's `values` when they are long or reused by several compose files (F8).
- How a crawler groups its updates into pull requests depends on the repository: decide it with N3 and N4 rather than copying a `groupby` value.
- `id` must be stable: it is how `--only-policy-ids` and `--ignored-policy-ids` select policies. Set `valuesinline.pipelineid` to the same kebab-case value (N1).
- Each policy has a `values.yaml` documenting what it accepts. Read it before writing `valuesinline`; read it with `updatecli manifest show <policy-ref>` or from the policy's source folder.

## Pinning (P1)

Pin the tag *and* the digest: the tag for humans, the digest so a republished tag cannot change what runs. Ways to find the digest of a tag:

- With Updatecli alone: `updatecli manifest pull <policy>:<version> --debug 2>&1 | grep -o -m1 'store/[0-9a-f]\{64\}' | sed 's|store/|sha256:|'`. Updatecli stores each pulled policy in a folder named after its digest, and only the debug output prints that folder.
- `crane digest ghcr.io/updatecli/policies/autodiscovery/golang:0.14.0`
- `oras resolve ghcr.io/updatecli/policies/autodiscovery/golang:0.14.0`
- `docker buildx imagetools inspect …` and read the `Digest` line

The catalogue gives a recent version; the registry has the latest. `crane ls ghcr.io/updatecli/policies/autodiscovery/golang` lists the published tags.

Keep pins fresh by adding the `autodiscovery/updatecli` policy pointed at the repository's own `updatecli-compose.yaml`: Updatecli then bumps its own policies (P2).

## SCM values

Policies expect an `scm` block. Keep it in `updatecli/values.d/scm.yaml` as convention S1 in `references/conventions.md` describes, and list that file in the top level `values` of each compose file, included ones too (F7, F8); local pipelines read the same file. Short form:

```yaml
scm:
  enabled: true
  kind: github        # github, gitlab, gitea, bitbucket, stash
  owner: <owner>
  repository: <repository>
  branch: main
  user: <commit author name>
  email: <commit author email>
```

No token here: GitHub, Gitea and Azure DevOps read it from the environment (S2). Add `env_token` only for GitLab, Bitbucket or Stash. Published policies default `env_token` to `GITHUB_TOKEN`, which matches the GitHub fallback, so leaving it unset is safe.
