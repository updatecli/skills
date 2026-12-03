# policy

Write a new Updatecli policy, validate it and publish it to the user's own OCI registry. A policy packages pipelines and their default values so that other repositories run them by reference, pinned like any published policy (P1).

The argument is the policy's name, as a path such as `myorg/golangci-lint`: it becomes the repository path in the registry. If none is given, ask what the policy should update.

This command is for the user's own policies. To contribute a policy to github.com/updatecli/policies, follow that repository's `CONTRIBUTING.md` and the shape of its existing policies instead: it has its own rules, such as always reading `scm.kind` and `scm.enabled`, and publishes through its own CI. Say so and stop.

## Steps

1. **Scope it.** Settle, asking only what you cannot infer:
   - what the policy updates, and from which source;
   - the values a repository will set (files, keys, version filters) and their defaults;
   - which git providers it targets. This is the author's decision: default to one, the provider the user works with;
   - the registry it is published to, such as `ghcr.io/<owner>/policies`.

   Check `references/policies-catalogue.md` first: if a published policy already covers it, suggest that instead (P3).

2. **Lay out the folder.** One folder per policy:

   | File | Holds |
   |------|-------|
   | `Policy.yaml` | Metadata: `version` (semver, start at `0.1.0`), a short `description`, and where known `authors`, `url`, `documentation`, `source`, `changelog`, `licenses`, `vendor` |
   | `values.yaml` | The default of every value the manifests read, each with a comment saying what it does |
   | `updatecli.d/` | The pipeline manifests, and `_*.yaml` partials merged into each of them |
   | `README.md` | What the policy updates, its values, the providers it supports, the token to export, and a compose example pinned by tag and digest (P1, N1) |
   | `CHANGELOG.md` | One `## <version>` section per release, newest first |
   | `testdata/values.yaml` | Values that point the policy at a real target, for the end to end dry run |

3. **Write the git provider settings.** The choice of providers shapes the partials:
   - **One provider:** name it directly in one partial, `updatecli.d/_scm.yaml`, and do not read `scm.kind` or `scm.enabled`. The policy then always clones the repository it updates; `diff` still never pushes. Read `owner`, `repository` and `branch` from the `scm` values (S1). In GitHub Actions, default `owner` and `repository` to `GITHUB_REPOSITORY`:

     ```yaml
     # {{ $repository := env "GITHUB_REPOSITORY" | split "/" }}
     scms:
       default:
         kind: github
         spec:
           owner: '{{ default $repository._0 .scm.owner }}'
           repository: '{{ default $repository._1 .scm.repository }}'
           branch: '{{ .scm.branch }}'

     actions:
       default:
         kind: github/pullrequest
         scmid: default
         spec:
           merge:
             strategy: '{{ .merge.strategy }}'
     ```

   - **Several providers:** one partial per provider, `updatecli.d/_scm.<kind>.yaml`, each wrapped in `# {{ if and .scm.enabled (eq .scm.kind "<kind>") }}` … `# {{ end }}`, and every `scmid` wrapped in `# {{ if .scm.enabled }}`. Default `scm.enabled` to `false` in `values.yaml`, so the policy changes the working tree only until a repository turns the SCM on.
   - **Tokens (S2):** set no `token` for `github`, `githubsearch`, `gitea` or `azuredevops`, which read theirs from the environment, including a GitHub App. For `gitlab`, `bitbucket` and `stash`, read it as `token: '{{ requiredEnv .scm.env_token }}'` with an `env_token` default in `values.yaml`.
   - **Sign-off (S4):** let a repository that requires a `Signed-off-by` trailer use the policy. Read `user`, `email` and `commitmessage.footers` from the `scm` values, each behind its own guard, and declare them in `values.yaml` with empty defaults, so users can see that the policy reads them.

     ```yaml
     spec:
       # {{ if .scm.user }}
       user: '{{ .scm.user }}'
       # {{ end }}
       # {{ if .scm.email }}
       email: '{{ .scm.email }}'
       # {{ end }}
       commitmessage:
         # {{ if .scm.commitmessage.footers }}
         footers: '{{ .scm.commitmessage.footers }}'
         # {{ end }}
     ```

     ```yaml
     # values.yaml
     scm:
       user: ""
       email: ""
       commitmessage:
         footers: ""
     ```
   - Pull request settings come from values: `merge.strategy` (never the deprecated `automerge`), `labels`. Leave the action `title` unset so the pull request takes the pipeline name (N2).

4. **Write the pipelines.**
   - Every manifest stays valid YAML before templating (M1): templates inside quoted strings, control statements behind `#` comments. The partials above show the pattern.
   - `pipelineid: '{{ .pipelineid }}'`, with a kebab-case default in `values.yaml`, so two entries of the policy in one compose file can be told apart (N1).
   - A `name` in conventional commit form, such as `deps(golangci-lint): bump golangci-lint version` (N2).
   - Labels from values, with a `_labels.yaml` partial:

     ```yaml
     labels:
       #{{- range $key, $value := .pipeline.labels }}
       '{{ $key }}': '{{ $value }}'
       #{{- end }}
     ```

   - A `version` when a manifest uses a recent setting (M2), and only ids defined in the policy.
   - Query the schema for the fields of each kind you use (`references/manifest-basics.md`).

5. **Verify.** Run from the policy folder, and fix what fails:
   - `updatecli manifest validate --disable-templating -c updatecli.d` (M1).
   - `updatecli manifest show --config updatecli.d --values values.yaml --values testdata/values.yaml`, to read the rendered pipelines. For several providers, render each one too, adding `-i '{"scm":{"enabled":true,"kind":"<kind>"}}'`.
   - `updatecli pipeline diff --disable-changelog --disable-udash-report --config updatecli.d --values values.yaml --values testdata/values.yaml`: the end to end dry run. It needs a token for the SCM it clones, which Updatecli reads from the environment by itself. Run it without looking for the token first, and if it fails only on authentication, tell the user which variable to export (S2).
   - The first `## <version>` of `CHANGELOG.md` matches `version` in `Policy.yaml`.

6. **Publish**, only when the user asks: pushing publishes the policy to everyone who can read the registry, like `apply`.
   1. Log in to the registry. `updatecli manifest push` reads credentials from the Docker credential store, which `docker login <registry>` and similar tools write to. If none is installed, ask the user to log in.
   2. Push from the policy folder:

      ```sh
      updatecli manifest push \
        --config updatecli.d \
        --values values.yaml \
        --policy Policy.yaml \
        --tag <registry>/<name> \
        .
      ```

      The published tag is the `version` of `Policy.yaml`, whatever `--tag` says. A version already in the registry is left untouched, and Updatecli logs that it is already published. Bump the version instead of passing `--overwrite`: overwriting changes what every existing pin by tag runs.
   3. Resolve the new digest (`references/policies.md`) and dry run the published policy: `updatecli pipeline diff --disable-changelog --disable-udash-report <registry>/<name>:<version>@sha256:<digest> -v testdata/values.yaml`.
   4. Show how to use it: a compose entry pinned by tag and digest, with an `id` and an equal `pipelineid` (P1, N1), kept current by `autodiscovery/updatecli` (P2).

   To publish from CI instead, run the same push in a job on the default branch, after a registry login, so every merged version bump is published.

7. **Change an existing policy.** Every change gets a new version: bump `version` in `Policy.yaml` (semver: major for a value removed or renamed, minor for a new value or behaviour, patch for a fix), add its `## <version>` section at the top of `CHANGELOG.md`, update `README.md` and `values.yaml`, then verify and publish as above.

## Report

End with: the files written, the providers chosen and why, what the dry run showed, and the push command to run, or what was published, with its tag and digest.
