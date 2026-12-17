# Conventions

`init` follows these when writing files and `audit` checks them when reviewing, except where a convention says otherwise. `references/conventions-checklist.md` lists every convention in one line, with its check and audit severity; keep it in step with this file. Cite a convention by its id in findings, for example "F2: `updatecli.d/values.yaml` is a values file".

A file is a **pipeline manifest** when it has at least one of the top level keys `sources`, `conditions`, `targets` or `autodiscovery`. A `.tpl` file (see M1) is always treated as a pipeline manifest, since it may not parse before rendering. A file whose name starts with `_` is a **partial**: Updatecli merges it into every manifest of the same directory, so it holds only top level keys that every one of them shares, such as `scms`, `actions` or `labels`, never `sources`, `conditions` or `targets`.

Conventions are grouped by area. An id is the area letter followed by a number counted within that area, such as F2 or S1. Ids are stable: cite them in findings and reviews, never renumber them, and give a new convention the next number of its area.

## Who the conventions serve

The conventions weigh the needs of two people:

- The **reviewer** merges the pull requests Updatecli opens. They want few, coherent pull requests, and a repository that never sits half updated between two merges.
- The **maintainer** keeps the Updatecli setup itself working. They want as few manifests as possible to write, read and keep current.

When their needs conflict, the reviewer wins, at the cost of a few small manifests at most: one local pipeline that keeps versions that must match in one pull request is worth writing (N3). Never trade many manifests for fewer pull requests, and never add a manifest that saves the reviewer nothing.

## File layout (F)

### F1. Pipeline manifests live under a directory named `updatecli.d`

- **Rule:** write hand written pipelines to `updatecli/updatecli.d/<name>.yaml`. In a monorepo, a per component `updatecli.d` (such as `services/api/updatecli.d/`) is fine. A repository with a single pipeline may use `updatecli.yaml` at the root instead.
- **Why:** SchemaStore maps `**/updatecli.d/**/*.yaml` (also `.yml` and `.json`), `updatecli.yaml` and `updatecli.yml` to the Updatecli manifest schema. VS Code, JetBrains and any YAML language server then give completion and validation with no setup. A manifest anywhere else gets none.
- **Check:** every pipeline manifest has a directory named `updatecli.d` in its path, or is named `updatecli.yaml` or `updatecli.yml`.
- **Audit severity:** warning.

### F2. Values files live outside `updatecli.d`

- **Rule:** write shared values to `updatecli/values.d/<name>.yaml`.
- **Why:** a values file inside `updatecli.d` is checked against the manifest schema, so the IDE shows false errors, and `updatecli pipeline diff -c updatecli.d/` loads it as a pipeline.
- **Check:** every file under an `updatecli.d` directory is a pipeline manifest, a partial, or a file Updatecli skips because of its extension (such as `.gitkeep` or `README.md`; Updatecli loads `.yaml`, `.yml`, `.json`, `.cue`, `.tpl` and `.tmpl`).
- **Audit severity:** error.

### F3. The compose file is `updatecli-compose.yaml` at the repository root

- **Rule:** name the entry point `updatecli-compose.yaml` and put it at the repository root. Put compose files it `include`s under `updatecli-compose.d/`.
- **Why:** these are the names SchemaStore maps to the compose schema, and `updatecli-compose.yaml` is the file `updatecli compose` reads when no `-f` flag is given.
- **Check:** `updatecli compose validate --compose-only` finds the compose file from the repository root with no `-f` flag, and every included compose file is under `updatecli-compose.d/`.
- **Audit severity:** info.

### F4. The compose file always offers a local policy

- **Rule:** every `updatecli-compose.yaml` starts with the shared values and a policy entry for local pipelines, even when it has no local pipelines yet:

  ```yaml
  values:
    - updatecli/values.d/scm.yaml

  policies:
    - name: Local pipelines
      id: local
      config:
        - updatecli/updatecli.d/
  ```

  Published policies follow it. Pipelines under the `local` entry read the owner, repository and branch from the compose `values` (S1, which Updatecli passes to them), name their git provider directly (S3), take tokens from the environment (S2), and stay valid YAML before templating (M1). Never give the `local` entry its own `values` or `valuesinline`: one `scm.yaml` configures every pipeline.

  Create `updatecli/updatecli.d/.gitkeep` so the directory exists in every clone, and `updatecli/values.d/scm.yaml` (S1), with `enabled: false` if the project does not use an SCM yet.
- **Why:** it shows whoever writes the next pipeline where it goes, and that it is picked up with no further change to the compose file. It also gives local pipelines a stable policy id, so `--only-policy-ids local` and `--ignored-policy-ids local` work. Without `.gitkeep`, Git drops the empty directory and every run logs `ERROR: Loading Updatecli manifest "updatecli/updatecli.d": stat updatecli/updatecli.d: no such file or directory`, even though the run succeeds. Updatecli skips `.gitkeep` because of its extension.
- **Check:** the compose file lists `updatecli/values.d/scm.yaml` in `values` and has a policy with `id: local` whose `config` is `updatecli/updatecli.d/`; that directory exists in Git. The `local` entry has no `values` or `valuesinline` of its own, and every pipeline under it passes the M1, S1, S2 and S3 checks.
- **Audit severity:** info.

### F5. Updatecli files use the `.yaml` extension

- **Rule:** name manifests, values files and compose files `*.yaml`, never `*.yml`. A full Go template uses `.tpl` (M1).
- **Why:** Updatecli and SchemaStore accept both, but one spelling keeps globs, `only` rules, reviews and searches simple. `.yaml` is the extension the published policies and the default file names (`updatecli.yaml`, `updatecli-compose.yaml`) use.
- **Check:** no Updatecli file ends in `.yml`.
- **Audit severity:** info.

### F6. One pipeline per file, named after its `pipelineid`

- **Rule:** each file in `updatecli.d` holds a single pipeline, and its name is the pipeline's `pipelineid` plus the extension: `pipelineid: golangci-lint` lives in `updatecli/updatecli.d/golangci-lint.yaml`. When several pipelines share one `pipelineid` (N3), they live in a folder named after it instead, one file per pipeline: `updatecli/updatecli.d/go-toolchain/setup-go.yaml`. Partials (`_*.yaml`) are exempt.
- **Why:** finding the file behind a pull request branch, a Udash entry or a `--pipeline-ids` filter becomes a file name lookup, and renaming a pipeline shows up as a file rename in review.
- **Check:** every pipeline manifest under `updatecli.d` contains one pipeline, and its `pipelineid` equals its file name without extension or, for a shared `pipelineid`, the name of its folder.
- **Audit severity:** info.

### F7. Large compose files are split by ecosystem under `updatecli-compose.d`

- **Rule:** keep a single `updatecli-compose.yaml` while it stays short. Once it holds more than about ten policy entries, move each ecosystem's entries (routine, tracks, security) into `updatecli-compose.d/<ecosystem>.yaml` and list them under `include` in the root file. The root keeps the shared `values`, the `local` entry (F4), the `autodiscovery/updatecli` entries (P2) and the CI scaffold (C1).
- **Why:** one file per ecosystem keeps reviews and ownership small, and keeps the root readable as the table of contents. `updatecli-compose.d` is the folder SchemaStore maps to the compose schema.
- **Watch for:**
  - An included file does not inherit the root's `values`: it must list the shared SCM file itself (S1), as a path relative to the included file, such as `../updatecli/values.d/scm.yaml`. Without it, `.scm.*` renders as `<no value>`.
  - Every path in an included file (`values`, `config`) is resolved from that file's directory, not from the repository root.
  - Policy `id` values stay unique across the root and every included file (N1), since `--only-policy-ids` sees them all.
  - `autodiscovery/updatecli` only looks for `updatecli-compose.yaml` by default, so it misses pins in included files: add a second entry for them (P2).
- **Check:** a root compose file with more than about ten entries uses `include`; every included file lives under `updatecli-compose.d/`, lists the shared SCM values, and is covered by an `autodiscovery/updatecli` entry.
- **Audit severity:** info for a long root file; warning for an included file without the shared values or without P2 coverage.

### F8. Compose values go where they are shared: global, inline or a values file

- **Rule:** put each value at the level that matches how widely it is used:

  ```yaml
  values:
    # Settings every policy needs, such as the SCM (S1), are listed once
    - updatecli/values.d/scm.yaml

  policies:
    - name: Local policy
      valuesinline:
        # A few settings specific to this entry stay inline
        pipelineid: example
      values:
        # A values file when the settings are reused by several compose
        # files, or when they form a long list
        - updatecli/values.d/versionfilter.yaml
  ```

  - **Global `values`:** settings that apply to every policy of the compose file, such as `scm.yaml`. List them once at the top level, never repeated on each entry.
  - **Policy `valuesinline`:** a policy's own settings, while they are few (a handful of keys such as `pipelineid`, `title` or a short `spec`).
  - **Policy `values`:** a file under `updatecli/values.d/` (F2) when the same settings are reused by several compose files, including those under `updatecli-compose.d` (F7), or when the list is long enough to clutter the compose file.

  The same applies to `secrets`, with one difference: secrets go only at the top level or in a policy's `secrets`, never in `valuesinline`, where they would be committed in plain text. Compose files have no inline form for secrets.
- **Why:** a global file is written and read once, and Updatecli passes it to every policy; a policy's own `values` and `secrets` are appended after the global ones, so nothing is lost, and later files override earlier keys. Inline values keep a short entry readable in one place, without a file to open. A shared or long list in its own file is edited in one place and keeps the compose file a short table of contents.
- **Check:**
  - No file listed in every policy's `values` or `secrets` is missing from the top level lists.
  - No two compose files repeat the same block of more than a few inline keys, which belongs in a values file.
  - No `valuesinline` holds a long list (more than about ten lines) that would read better as a file.
  - No `valuesinline` holds a token, password or other secret. The `local` entry keeps no values of its own (F4).
- **Audit severity:** info; error for a secret in `valuesinline`.

The SchemaStore patterns in this section were checked on 2026-11-30 against https://www.schemastore.org/api/json/catalog.json. If they change, update the **Why** lines and the checks.

### F9. `updatecli/README.md` explains how to run Updatecli on the repository

- **Rule:** a repository with an `updatecli-compose.yaml` has a short `updatecli/README.md` for anyone new to Updatecli, or who only needs to run it to debug a pipeline. Offer it whenever you set up or audit a repository, and write it only if the user agrees. Keep it generic: it says how to interact with the setup, not what each entry does, which the compose file's comments already say. It holds six short sections:

  ````markdown
  # Updatecli

  Updatecli keeps this repository's dependencies up to date. `updatecli-compose.yaml` at the root lists what it runs, published policies and the pipelines in `updatecli/updatecli.d/`, and `updatecli/values.d/scm.yaml` says where changes land. Each update arrives as a pull request. To learn more, see the [introduction](https://www.updatecli.io/docs/prologue/introduction/).

  ## Install

  Follow the [installation guide](https://www.updatecli.io/docs/prologue/installation/), then check it with `updatecli version`.

  ## Requirements

  Export `<token variable>` with a token that can read the repository; `apply` also needs write access. Never write the token in a file.

  ## Where it runs

  `<workflow files or CI jobs>` run Updatecli <when>, with the token stored in `<secret or variable>`. Change the schedule or the token there; adding a pipeline needs no change to CI.

  ## Run it

  ```sh
  updatecli compose validate --strict   # check the files
  updatecli compose show                # print the manifests as Updatecli renders them
  updatecli compose diff                # dry run: changes nothing
  updatecli compose diff --only-policy-ids local   # only the pipelines in updatecli/updatecli.d/
  updatecli compose diff --pipeline-ids <id>       # one pipeline
  updatecli compose diff --local-checkout --debug  # use the working tree, with detailed logs
  updatecli compose apply               # push branches and open pull requests
  ```

  ## Target your fork

  Before running `apply`, point the setup at your fork: in `updatecli/values.d/scm.yaml`, set `owner`, `repository` and `branch` to your fork, and do not commit the change.
  ````

  Fill `<token variable>` from the table of S2 for the provider in `scm.yaml`, and list only the filters the setup uses: `--labels monitor:active` when pipelines carry L1 labels. In "Where it runs", name the files or jobs that run Updatecli (C1, C2), when they run, and the secret or variable their token comes from, read from the files themselves; point to them, do not describe each job. When Updatecli runs from somewhere else, such as a central bot repository, name that place instead; when nothing runs it yet, say that pull requests open only when someone runs `apply` by hand. Update the file when the provider, the token, the filters or the CI that runs Updatecli change.
- **Why:** a newcomer, or someone debugging one pipeline, gets one place to start instead of reading the compose file and the Updatecli documentation. Knowing where CI runs Updatecli tells them where to look when no pull request arrives, and where the token they must renew is stored. The fork section makes S1 usable: `apply` on the upstream repository would open real pull requests, and editing `scm.yaml` is the only way to retarget, since `updatecli compose` takes no values on the command line.
- **Check:** a repository with an `updatecli-compose.yaml` has `updatecli/README.md` with install, token, where it runs, run instructions and a fork section; the token variable it names matches S2 for the provider in `scm.yaml`; the keys it tells the reader to change exist in `scm.yaml`; the CI files it names exist and run Updatecli, and no file in the repository that runs Updatecli is missing from it.
- **Audit severity:** info.

## Writing manifests (M)

### M1. `.yaml` manifests stay valid YAML before templating

- **Rule:** a `.yaml` manifest must be valid YAML, and pass the schema, *before* Updatecli fills in its templates. Pick the first option that works:
  1. No templating at all.
  2. Template expressions inside quoted string values: `token: '{{ requiredEnv "GITHUB_TOKEN" }}'`, `branch: '{{ .scm.branch }}'`.
  3. Control statements hidden behind YAML comments, so the unrendered file is still YAML:

     ```yaml
     # {{ if .scm.enabled }}
     scms:
       default:
         kind: github
         spec:
           branch: '{{ .scm.branch }}'
     # {{ end }}
     labels:
       #{{- range $key, $value := .pipeline.labels }}
       '{{ $key }}': '{{ $value }}'
       #{{- end }}
     ```

  4. Only when none of the above can express it: a full Go template file with the `.tpl` extension, for example `updatecli/updatecli.d/<name>.tpl`. Say in a comment at the top of the file why it needs to be a template.
- **Why:** IDEs apply the JSON schema to the file as written, not as rendered. A `.yaml` file with bare `{{ }}` blocks is invalid YAML, so the editor shows errors and loses completion everywhere in it. SchemaStore does not match `.tpl`, so a true template gets no false errors, and the extension tells readers what to expect. Updatecli loads `.tpl` files from an `updatecli.d` directory like any other manifest.
- **Watch for:** with option 3, both branches of an `if` / `else` are present in the unrendered file. Repeating the same key in both branches gives duplicate keys, which YAML tools reject. Put the condition inside the key's value, or use separate keys.
- **Watch for:** in option 2, a quoted template gives a string. For a field the schema types as a boolean or number, use option 3 around literal values instead.
- **Check:** `updatecli manifest validate --disable-templating -c <file>` passes for every `.yaml` and `.yml` manifest. A `.tpl` manifest is exempt, but `audit` asks whether options 1 to 3 would do.
- **Audit severity:** warning for a `.yaml` manifest that fails the check; info for a `.tpl` that could be plain YAML.

### M2. Hand written pipelines declare the Updatecli version they need

- **Rule:** when a hand written pipeline uses a setting that only recent Updatecli releases support, set the top level `version` to the oldest release supporting all of them, for example `version: "0.125.0"` for `tracks`. When you are unsure, use the version you validated the pipeline with (`updatecli version`).

  | Setting | Needs Updatecli |
  |---------|-----------------|
  | `tracks` (A1, A2) | 0.125.0 |
  | `groups` on a crawler (N3, N4) | 0.125.0 |
  | `vulnerability` on `golang/gomod` or `npm` (A3) | 0.122.0 |
  | `vulnerability` on `maven` (A3) | 0.124.0 |
  | `vulnerability` on `pyproject` (A3) | 0.125.0 |

- **Why:** an older Updatecli then reports `pipeline "…" requires Updatecli version greater than or equal to "0.125.0", skipping` and `updatecli manifest validate` fails with a version compatibility error, instead of a confusing error about a setting it does not know. That points whoever runs it, often a CI job pinned to an old version, straight at the fix.
- **Check:** a pipeline using a setting from the table sets `version` to at least the version listed. Both `0.125.0` and `v0.125.0` are accepted.
- **Audit severity:** warning.

## Naming (N)

### N1. A policy entry's `id` and `pipelineid` are the same kebab-case name

- **Rule:** give every policy entry in a compose file an `id`, and set its `valuesinline.pipelineid` to the same value. Use `<ecosystem>[-<purpose>]` in kebab-case: lowercase letters, digits and `-`, with no `/` and no `_`. For example `golang` for routine Go updates and `golang-vulnerability` for its security entry (A3). The `local` entry (F4) is the exception: its pipelines carry their own `pipelineid` (F6).
- **Why:** the `id` is what `--only-policy-ids` and `--ignored-policy-ids` select, and the `pipelineid` drives branch names (`updatecli_<branch>_<pipelineid>`), pull request reuse and Udash identity; one name for both keeps them easy to match. `/` can break branches: git cannot hold `updatecli_main_golang` and `updatecli_main_golang/vulnerability` together. `_` is the separator Updatecli itself uses in generated ids (`<pipelineid>_<crawler>_<track>`), so it would make those ambiguous. Two entries of the same policy without distinct `pipelineid` values generate the same ids and fight over the same pull requests.
- **Check:** every policy entry other than `local` has an `id` matching `^[a-z0-9]+(-[a-z0-9]+)*$` and a `valuesinline.pipelineid` equal to it; ids are unique in the compose file and its includes, which `updatecli compose validate` reports as a warning.
- **Audit severity:** warning for a missing or duplicated `pipelineid`, or one containing `/`; info otherwise.

### N2. Pipeline names follow conventional commits

- **Rule:** a hand written pipeline's `name` reads `<type>(<scope>): <what it does>`, for example `deps(golangci-lint): bump golangci-lint version`. Use `deps` for dependency updates; other conventional types such as `ci`, `docs` or `chore` for anything else. The scope is the ecosystem or the tool being updated, in lowercase. Leave the action `title` unset so the pull request takes the pipeline name.
- **Why:** published policies already title their pull requests this way (`deps(go): bump module …`), so local and upstream pull requests read alike, sort together, and work with tools that parse conventional commits, such as changelog generators.
- **Check:** every hand written pipeline `name` matches `^[a-z]+(\([a-z0-9.-]+\))?: .+`.
- **Audit severity:** info.

### N3. Versions that must change together land in one pull request

- **Rule:** when several pins must change together, make them land in one pull request, with as few manifests as possible. Pick the first case that fits:
  - **Pins one crawler finds:** group them with the crawler's `groups` setting, which gives the pipelines of a group one shared pipeline id, so one pull request per group (Updatecli 0.125.0, M2), or with `groupby: all` when every dependency of the crawler should move together. For a published policy, pass `groups` in `valuesinline.spec`.

    ```yaml
    groups:
      - name: aws
        only:
          - modules:
              "github.com/aws/*": ""
    ```

  - **Pins split across crawlers, or between a crawler and files no crawler reads:** write one local pipeline with one source and a target per pin, and take those pins away from the crawlers so nothing updates them twice. For the Go version, set `onlygomodule: true` on the `golang` crawler; for a Docker image, list it in the `dockerfile` crawler's `ignore` under `images`.
  - **Hand written pipelines that read the same source:** merge them into one pipeline with several targets.
  - **Otherwise:** give the pipelines the same `pipelineid`, with identical `scms` and `actions` settings, and put them in a folder named after it (F6).

  The shared `pipelineid` follows N1's character rules (kebab-case, no `/` or `_`). Typical case: the Go version in `go.mod`, in `actions/setup-go` steps and in a `golang` base image, where updating one without the others breaks the build. Two crawlers and a policy would open three pull requests that must be merged together; one local pipeline with three targets opens one.
- **Why:** one small manifest costs the maintainer little, while pull requests that must be merged together leave the repository broken between two merges, and none of them can be merged or reverted alone (see "Who the conventions serve"). Pipelines with the same `pipelineid` and SCM settings use the same working branch, so they update one pull request, and Updatecli merges each pipeline's report into its description.
- **Watch for:**
  - On the `golang` crawler, an `ignore` rule that lists only `goversion` also drops every module (seen with Updatecli v0.125.0). Use `onlygomodule: true` to leave only the Go version out.
  - A dependency belongs to the first group it matches; dependencies matching no group follow `groupby`. WASM crawler plugins do not support `groups`.
  - Next to each exclusion, add a comment naming the local pipeline that now updates the pin.
- **Do not group:**
  - pins just to have fewer pull requests when their changes are independent: one blocked update would hold back the others, and none can be merged or reverted alone. Dependencies of one family are the exception (N4);
  - pipelines across tracks (A1, A2), or a security update with routine ones (A3);
  - policy entries, which keep distinct `pipelineid` values (N1).
- **Check:** no pin is updated by two pipelines; pipelines sharing a `pipelineid` have identical `scms` and `actions` settings and live in one folder named after it.
- **Audit severity:** warning for a pin updated by two pipelines; info otherwise. Suggest grouping when pins that must match (the same tool or toolchain in different files) are updated in separate pull requests, and say what the user gives up. Never suggest it only to reduce the number of pull requests, except for dependencies of one family (N4).

### N4. Related dependencies may share a group

- **Rule:** on a crawler, you may group dependencies that come from one project or vendor and are usually released together, such as `github.com/aws/aws-sdk-go-v2/*`, `k8s.io/*` or `@angular/*`, or that depend on each other, such as Masterminds `sprig` and `semver`. Use the crawler's `groups` setting (Updatecli 0.125.0, M2) and keep `groupby: individual` for the other dependencies. Name each group after its family, and add a comment saying why its members belong together. For a published policy, pass `groups` in `valuesinline.spec`:

  ```yaml
  - name: Go modules
    id: golang
    policy: ghcr.io/updatecli/policies/autodiscovery/golang:<version>@sha256:<digest>
    valuesinline:
      pipelineid: golang
      groupby: individual
      spec:
        # The Go version is updated by a local pipeline (N3)
        onlygomodule: true
        groups:
          # sprig depends on semver
          - name: masterminds
            only:
              - modules:
                  "github.com/Masterminds/*": ""
          # GitHub API client
          - name: github-api
            only:
              - modules:
                  "github.com/shurcooL/githubv4": ""
                  "golang.org/x/oauth2": ""
  ```

- **Why:** one pull request per family is still easy to review and to revert, and replaces several that touch the same lines of `go.sum` or the lock file, so each merge stops forcing the others to rebase. Unrelated dependencies keep their own pull requests, so one blocked update does not hold back the rest (N3).
- **Watch for:**
  - With `tracks` (A1), Updatecli opens one pull request per group and per track, so a family's patch and minor updates still arrive apart.
  - A group's `only` rules are combined with the crawler's own `only`, so a group cannot reach files the crawler leaves out. The rules N3 lists also apply: a dependency belongs to the first group it matches, and WASM crawler plugins do not support `groups`.
  - Any one member can block a group: an update that breaks the build holds back the whole family. Keep groups small, and split a group whose updates keep failing.
  - Never group security updates with routine ones (A3).
- **Check:** each group's rules match one project, vendor or chain of dependencies; no group mixes unrelated dependencies.
- **Audit severity:** info. Suggest a group when several pull requests come from one family under one crawler; never suggest one for unrelated dependencies.

## Policies (P)

### P1. Policies are pinned by tag and digest

- **Rule:** reference a published policy as `<name>:<version>@sha256:<digest>`. See `references/policies.md` for how to resolve the digest.
- **Why:** the tag tells humans which version runs; the digest guarantees it, since a tag can be republished.
- **Check:** every `policy:` value has both a tag and an `@sha256:` digest.
- **Audit severity:** warning.

### P2. The compose file keeps its own policies up to date

- **Rule:** include the `autodiscovery/updatecli` policy, pointed at the repository's own `updatecli-compose.yaml` (and the compose files it includes), so Updatecli proposes new policy versions and digests itself.
- **Why:** pinned policies (P1) otherwise go stale silently. With this entry, keeping policies current is a pull request to review, like any other dependency.
  When the compose file includes others (F7), add a second entry for them, with its own `id` and `pipelineid` (N1), since the crawler only looks for `updatecli-compose.yaml` by default:

  ```yaml
  - name: Updatecli policies in included compose files
    id: updatecli-included
    policy: ghcr.io/updatecli/policies/autodiscovery/updatecli:<version>@sha256:<digest>
    valuesinline:
      pipelineid: updatecli-included
      spec:
        rootdir: updatecli-compose.d
        files:
          - "*.yaml"
  ```

- **Check:** a compose file that uses published policies also has an `autodiscovery/updatecli` entry covering it, and its included files, if any, are covered by one too.
- **Audit severity:** warning.

### P3. Prefer published policies, then crawlers, then hand written pipelines

- **Rule:** cover a dependency with the first option that works, in this order:
  1. a published policy from `references/policies-catalogue.md`, preferring `autodiscovery/<name>` over the older `<name>/autodiscovery` where both exist;
  2. an autodiscovery crawler in a local manifest, when no policy exposes the settings the repository needs;
  3. a hand written declarative pipeline, with its own sources and targets.

  Move down the list only when the option above would split versions that must match across pull requests (N3), or when the user prefers to maintain their own pipelines.
- **Why:** each step down costs the maintainer more (see "Who the conventions serve"). A published policy is maintained upstream and leaves only a pinned reference to keep current (P2). A crawler keeps finding new dependencies, but its settings are the repository's to maintain. A declarative pipeline must be edited for every new pin. The `autodiscovery/*` family is the maintained one. Moving down for N3 costs one small manifest and spares the reviewer pull requests that must be merged together.
- **Check:** each ecosystem detected in the repository is covered by a published policy, or by local manifests for N3 or on purpose; no older `<name>/autodiscovery` policy is used where an `autodiscovery/<name>` one exists.
- **Audit severity:** info. Local manifests kept on purpose or for N3 are never a defect.

### P4. An ecosystem's routine updates use one autodiscovery entry, split with `tracks` and `groups`

- **Applies to:** ecosystems updated through an autodiscovery policy or crawler. Whether an ecosystem uses autodiscovery at all is P3's choice; P4 never asks for an entry where local pipelines cover it.
- **Rule:** the routine updates of an ecosystem use one autodiscovery entry, and other entries are added only for jobs that entry cannot do (see **Watch for**), such as the security updates entry (A3): `vulnerability` cannot share a crawler with `tracks`, `versionfilter` or `age`. Within the routine entry, express how the crawler splits its updates with the crawler's own settings, not with copies of the entry. Several entries of the same autodiscovery policy or crawler, on the same files, that differ only in:
  - their `versionfilter` or `age` (one entry for minor updates, another for major ones) become `tracks` (A1) on one entry, each track with the filter and age the old entry had;
  - their `only` and `ignore` rules, with `groupby: all` on the narrow ones (one entry per family of modules, plus a default entry that ignores them all) become `groups` (N4) on one entry, with the `groupby` the default entry had for the rest. Dependencies matching no group follow `groupby`, so the `ignore` rules that kept the families out of the default entry go away. Remove only those: an `ignore` rule from `commands/hold.md`, which stops a dependency or keeps a held one out of the routine entry (N3), stays.

  Both can apply at once. For example, a Go setup with a minor and a major entry for each of five module families (twelve entries over two compose files) becomes one entry:

  ```yaml
  - name: Go modules
    id: golang
    policy: ghcr.io/updatecli/policies/autodiscovery/golang:<version>@sha256:<digest>
    valuesinline:
      pipelineid: golang
      spec:
        # The Go version is updated by a local pipeline (N3)
        onlygomodule: true
        only:
          - path: go.mod
        # Each track keeps the filter and age of the entry it replaces
        tracks:
          - name: minor
            versionfilter:
              kind: semver
              pattern: minor
            age:
              minimum: 7d
          - name: major
            versionfilter:
              kind: semver
              pattern: majoronly
            age:
              minimum: 7d
        groups:
          # Released together by the AWS SDK
          - name: aws
            only:
              - modules:
                  "github.com/aws/*": ""
          # sprig depends on semver
          - name: masterminds
            only:
              - modules:
                  "github.com/Masterminds/*": ""
  ```

- **Why:** copies of an entry repeat the same policy reference, scope and values, so every change has to be made in each copy, and the `ignore` list of the default entry has to mirror every family by hand: a family added to one list and not the other is updated twice, or not at all. One entry states the split once. Updatecli also knows the tracks and groups belong together: it labels their pipelines (`updatecli.io/track`, `updatecli.io/group`), adds their names to pull request titles, and holds a major update back while a minor one is pending, which separate entries cannot do.
- **Watch for:**
  - `tracks` and `groups` need Updatecli v0.125.0 or later everywhere the compose file runs, CI included (M2).
  - Remove every `versionfilter` and `age` from the crawler level once tracks set them, including those an included compose file passes in its top level `valuesinline`: Updatecli rejects a setting set both on the crawler and in a track.
  - Behaviour changes, so say so: a later track waits while an earlier one has a pending update for the same dependency (or the same group), where separate entries open both at once. Set `wait: false` on a track to keep the old behaviour.
  - A group's `only` narrows the crawler's `only`. A group rule that sets the same field as a crawler rule to another value matches nothing: give a group `modules` only, not another `path`.
  - Pipeline ids change, since they now derive from the one `pipelineid` plus the track and group names. Updatecli opens new pull requests and leaves the old ones; tell the user to close them.
  - Keep separate entries where they do different jobs: the security updates entry (A3), which cannot take `tracks` and whose scope P4 leaves unchanged; an entry that holds back one dependency on purpose (`commands/hold.md`); entries on different files or `rootdir` values; entries whose `scms`, `actions` or labels differ on purpose.
  - A track takes any `versionfilter` the old entry used, `regex` or `time` included. Only the relative patterns of A1 (`patch`, `minoronly`, `majoronly`) need semver. Groups suit families of dependencies (N4), never unrelated ones.
- **Check:** no two entries of the same autodiscovery policy or crawler cover the same files and differ only in `versionfilter`, `age`, `only`, `ignore` or `groupby`, except those listed above.
- **Audit severity:** info. Report it once per ecosystem, with the entries it would replace and the resulting entry.

## Git hosting (S)

### S1. Shared SCM settings live in `updatecli/values.d/scm.yaml`

- **Rule:** put the settings for the git hosting provider in `updatecli/values.d/scm.yaml`, under a single top level `scm` key, and list that file in the compose file's `values`. Use these keys:

  ```yaml
  scm:
    # Enable or disable the SCM integration. Optional if the project always works with the same SCM.
    enabled: false
    # SCM kind. Accepted values: github, gitea, bitbucket, gitlab, stash.
    # Optional if the project only ever uses one provider.
    kind: github
    # Environment variable holding the token. Only for providers that cannot
    # read a token from the environment on their own (S2).
    # env_token: GITLAB_TOKEN
    # owner, repository and branch work with every provider except plain git.
    owner: <owner>
    repository: <repository>
    branch: main
  ```

  Any other setting also goes under `scm`, named exactly as the field of that provider's `scms.<id>.spec` (for example `user`, `email`, `username`, `commitusingapi`, `url`), so it can be passed straight through. Never put `token` itself in the file; that is what `env_token` is for.

  Manifests that run against several providers, such as the policies of github.com/updatecli/policies, a policy whose author chose to support several providers, or an organisation's shared pipelines, read these values in the shape below. A pipeline for one repository, or a policy written for one provider, names its provider directly instead and reads only the other keys (S3). Either way, keep manifests valid YAML before templating (M1):

  ```yaml
  # {{ if .scm.enabled }}
  scms:
    default:
      kind: '{{ default "github" .scm.kind }}'
      spec:
        owner: '{{ .scm.owner }}'
        repository: '{{ .scm.repository }}'
        branch: '{{ default "main" .scm.branch }}'
        # {{ if .scm.env_token }}
        token: '{{ requiredEnv .scm.env_token }}'
        # {{ end }}

  actions:
    default:
      kind: '{{ if eq (default "github" .scm.kind) "gitlab" }}gitlab/mergerequest{{ else }}{{ default "github" .scm.kind }}/pullrequest{{ end }}'
      scmid: default
  # {{ end }}

  targets:
    example:
      # {{ if .scm.enabled }}
      scmid: default
      # {{ end }}
  ```

  When several pipelines in one `updatecli.d` share this block, move `scms` and `actions` to a partial such as `_scm.yaml` in that directory.

  The aim is that changing `owner`, `repository` or `branch` in this file points every pipeline at a fork, with no manifest edit. This applies to the repository that pipelines write to, through `scms` and the targets and actions that use them. Sources and conditions that read another project, or the upstream repository's own releases (L2), keep their literal `owner` and `repository`: a run on a fork should still see upstream's versions. Action settings such as `labels`, `reviewers` and `assignees` can stay literal too: on GitHub, Updatecli leaves out the labels a fork does not have and only logs a reviewer or assignee it cannot add, so the pull request still opens.
- **Why:** the published policies read exactly these keys. With one file, local pipelines and upstream policies are configured the same way, and moving to a fork, another branch or another provider means editing one file. That makes a pipeline change easy to try for real, cloning, pushing and opening a pull request on a fork, before it reaches the upstream repository. With `enabled: false` (or no values file at all) the same pipelines run locally without any SCM, which makes them easy to try.
- **Check:** if any policy or pipeline uses an SCM, `updatecli/values.d/scm.yaml` exists, is listed in the compose `values`, and has `scm` as its only top level key. Every key under `scm` is one of the keys above or a field of the `spec` for `scm.kind` (see `references/schemas/manifest.json`, queried as in `references/manifest-basics.md`). No local manifest hard codes an owner, repository or branch that belongs in this file. To check that local pipelines follow a fork, write a file outside the repository that sets only `scm.owner` to another value, and render with both files, the later one overriding the earlier: `updatecli manifest show --disable-prepare -c <dir> -v updatecli/values.d/scm.yaml -v <absolute path>/fork.yaml`. No `scms` entry that a target or action uses may still name the upstream owner; an entry that only a source or condition uses to read upstream keeps it. For a manifest that reads `.scm.enabled`, render with `enabled: false` and with the real file to check both paths.
- **Audit severity:** warning; error for a literal `token`.

### S2. Tokens come from the provider's own environment variables when it has them

- **Rule:** when the provider reads its token from the environment by itself, leave `token` out of manifests and values entirely, and do not set `scm.env_token`. Instead, document the variable to export, from the table below, in a comment at the top of `updatecli/values.d/scm.yaml` (S1), and tell the user. Do not probe the environment to find which variable is set, and do not override the `env_token` default of a published policy: Updatecli picks the variable at run time, and the environment differs between a laptop and CI. This is about what goes into files: checking whether any GitHub variable is set before the agent's own dry run, without reading its value, is allowed and changes no file (`SKILL.md`, "Check for a GitHub token before a dry run"). Only for providers without such support, set `scm.env_token` and read it with `token: '{{ requiredEnv .scm.env_token }}'` (S1).

  | Kind | Environment variables Updatecli reads by itself | Order |
  |------|--------------------------------------------------|-------|
  | `github`, `githubsearch` (also `githubrelease` and other GitHub resources) | `UPDATECLI_GITHUB_TOKEN` (with optional `UPDATECLI_GITHUB_USERNAME`); or a GitHub App: `UPDATECLI_GITHUB_APP_CLIENT_ID`, `UPDATECLI_GITHUB_APP_PRIVATE_KEY` or `UPDATECLI_GITHUB_APP_PRIVATE_KEY_PATH`, `UPDATECLI_GITHUB_APP_INSTALLATION_ID`, optional `UPDATECLI_GITHUB_APP_EXPIRATION_TIME`; then `GITHUB_TOKEN` | `UPDATECLI_GITHUB_TOKEN`, then the App, then a `token` in the manifest, then `GITHUB_TOKEN` |
  | `gitea` | `UPDATECLI_GITEA_TOKEN`, `UPDATECLI_GITEA_USERNAME` | used when the manifest sets no `token` |
  | `azuredevops` | `UPDATECLI_AZURE_DEVOPS_TOKEN`, `UPDATECLI_AZURE_DEVOPS_USERNAME` | used when the manifest sets no `token` or `username` |
  | `azuredevopssearch` | `UPDATECLI_AZURE_DEVOPS_TOKEN`, `UPDATECLI_AZURE_DEVOPS_USERNAME` | override the manifest |
  | `gitlab`, `gitlabsearch`, `bitbucket`, `stash`, `git` | none | set `scm.env_token`, using the names the Updatecli docs use: `GITLAB_TOKEN` for GitLab, `BITBUCKET_TOKEN` (or `BITBUCKET_PASSWORD` for an app password) for Bitbucket and Stash, `GIT_PASSWORD` for plain git |

  One more source exists but is rarely needed: the SCM Updatecli guesses from the local checkout (id `local`) also reads `UPDATECLI_SCM_LOCAL_<FIELD>` overrides, such as `UPDATECLI_SCM_LOCAL_BRANCH`.

  Prefer the `UPDATECLI_*` names: they are specific to Updatecli, so a token scoped for Updatecli is not picked up by other tools by accident. `GITHUB_TOKEN` is the fallback that makes GitHub Actions work with no setup.
- **Why:** a manifest that names no token works unchanged on a laptop, in GitHub Actions and with a GitHub App, and switching between them is an environment change, not a manifest change. For GitHub, a `token` line also takes precedence over `GITHUB_TOKEN`, so it silently replaces the token GitHub Actions provides.
- **Check:** no manifest or values file sets `token` for a `github`, `githubsearch`, `gitea` or `azuredevops` SCM, or for a GitHub resource such as `githubrelease`; `scm.env_token` is set only when `scm.kind` is a provider without environment support. This table reflects the code (`pkg/plugins/scms`) of the Updatecli release named in `metadata.updatecli-version` of `SKILL.md`; check it again when that version changes.
- **Audit severity:** warning.

### S3. Pipelines for one repository, and policies for one provider, name their git provider directly

- **Rule:** a hand written pipeline that only updates its own repository, such as one under the `local` entry (F4), writes its provider as a literal: `kind: github` on the SCM and `kind: github/pullrequest` on the action (`gitlab/mergerequest` for GitLab). It does not read `.scm.kind`, and does not wrap `scms`, `actions` or `scmid` in `{{ if .scm.enabled }}`. It still reads `owner`, `repository`, `branch` and the other provider fields from `updatecli/values.d/scm.yaml` (S1), which keeps `enabled` and `kind` for the published policies.

  ```yaml
  scms:
    default:
      kind: github
      spec:
        owner: '{{ .scm.owner }}'
        repository: '{{ .scm.repository }}'
        branch: '{{ .scm.branch }}'

  actions:
    default:
      kind: github/pullrequest
      scmid: default

  targets:
    example:
      scmid: default
  ```

  Keep `.scm.kind` and `.scm.enabled` for manifests that run against several providers: the policies of github.com/updatecli/policies, which follow that repository's rules, the user's own policies when their author chose to support several providers (see `commands/policy.md`), and an organisation's shared pipelines.
- **Why:** a repository has one git provider, so a pipeline that only touches it never switches provider. Templating the kind and toggling the SCM add conditionals that hide what the pipeline does: a reviewer has to render it to read it. Moving to another provider is rare, and then means changing two literal lines. What is given up: `scm.enabled: false` no longer turns the SCM off for these pipelines, so they always clone the repository; `diff` still never pushes or opens a pull request.
- **Check:** a pipeline under the `local` entry, or any pipeline whose `scms` point at the repository itself, uses neither `.scm.kind` nor `.scm.enabled`. A policy that reads `.scm.kind` is exempt when it supports several providers, and so are pipelines whose SCM targets other repositories.
- **Audit severity:** info.

### S4. Commits are signed off when the repository requires it

- **Rule:** when the repository requires a `Signed-off-by` trailer on every commit, such as a Developer Certificate of Origin (DCO) check, set `user` and `email` under `scm` in `updatecli/values.d/scm.yaml` (S1) to the identity that signs off, and build the trailer from them in every hand written pipeline that commits to the repository:

  ```yaml
  scms:
    default:
      kind: github
      spec:
        owner: '{{ .scm.owner }}'
        repository: '{{ .scm.repository }}'
        branch: '{{ .scm.branch }}'
        user: '{{ .scm.user }}'
        email: '{{ .scm.email }}'
        commitmessage:
          footers: 'Signed-off-by: {{ .scm.user }} <{{ .scm.email }}>'
  ```

  `commitmessage.footers` is the same field on every SCM kind, so only `kind` changes with the provider (S3).

  A policy cannot build the trailer itself, but it can read a ready-made one from `.scm.commitmessage.footers`. When a policy the repository uses supports it, set it in `scm.yaml` with the same name and email as `user` and `email`:

  ```yaml
  scm:
    user: example-bot
    email: example-bot@users.noreply.example.com
    commitmessage:
      footers: "Signed-off-by: example-bot <example-bot@users.noreply.example.com>"
  ```

  A policy supports it when its `updatecli.d/_scm*.yaml` partials read `.scm.commitmessage.footers`. Most published policies, the autodiscovery ones included, do not yet: leave their entries as they are, and tell the user that their pull requests carry no sign-off until the policy supports one. Policies the user writes should support it (`commands/policy.md`).

  Ask the user before assuming a sign-off is required. Signs that it is: a `.github/dco.yml`, a CI job or app that checks sign-offs, contribution guidelines that ask for `git commit -s`, or recent commits on the default branch that all carry a `Signed-off-by` trailer.
- **Why:** a sign-off check rejects any commit whose trailer is missing or names someone other than the author, so every pull request Updatecli opens would be blocked. Without `commitusingapi`, Updatecli commits with git itself, using `user` and `email` as the author, so a trailer built from the same two values always matches the author. Keeping them in `scm.yaml` lets a fork or another bot change the identity in one place.
- **Watch for:** with `commitusingapi: true` on GitHub, GitHub sets the commit author to the identity behind the token and ignores `user` and `email`. Set them to that identity, such as the GitHub App's bot account, or the trailer will not match the author.
- **Check:** when the repository requires a sign-off, `scm.yaml` sets `scm.user` and `scm.email`, naming the token's identity when an SCM uses `commitusingapi: true`; every hand written pipeline whose `scms` commit to the repository sets `spec.user`, `spec.email` and `commitmessage.footers` from them; when a policy entry that commits to the repository reads `.scm.commitmessage.footers`, `scm.yaml` sets it, nested under `scm`, with the same name and email. A policy that does not read it is not a finding.
- **Audit severity:** info.

## Labels (L)

Labels are set with the top level `labels` key of a pipeline, or with `valuesinline.pipeline.labels` for a published policy. Autodiscovery copies its labels onto every pipeline it generates. `--labels key:value` on `updatecli compose` or `updatecli pipeline` commands selects pipelines by label, and Udash shows them.

Not every published policy accepts `pipeline.labels` (as of this writing, `autodiscovery/all`, `pulumi`, `releasepost/releasepost`, `golangci-lint/githubaction`, and the `hugo`, `nodejs` and `npm` Netlify or GitHub Action policies do not); check its `values.yaml` before relying on a label.

### L1. `monitor: "active"` marks pipelines to watch closely

- **Rule:** add `monitor: "active"` to pipelines whose updates should be checked and handled as soon as possible. Do not write `monitor: "passive"`: passive is what no label means.
- **Why:** it separates the few pipelines someone must act on quickly from the many that can wait, so dashboards and alerts can focus on them. Leaving the default implicit keeps the label meaningful: if it is present, it matters.
- **When to use it:** ask the user which updates they need to react to quickly. A good default to suggest is the security updates entries (A3).
- **Check:** `monitor`, when present, is `active`.
- **Audit severity:** info for `monitor: "passive"` (remove it, it is the default); warning for any other value.

### L2. `release: "<name>"` marks pipelines tied to an internal release

- **Rule:** when a pipeline updates something that comes from one of the user's own releases, such as the deployed version of an internal application, its Helm chart or image tag, or documentation quoting that version, label it `release: "<name>"` with the release's name, for example `release: "myApp"`. Use the same value everywhere for one release; keep the casing the project uses.
- **Why:** the release process can then run exactly the pipelines it affects, at release time, rather than waiting for the next scheduled run: `updatecli compose apply --labels release:myApp`. The published policies repository does this with `release: "updatecli-policies"`.
- **When to use it:** when writing such a pipeline, or when `init` or `audit` detects one: a source reading a release, tag, image or chart published by the user's own organisation. Ask the user for the release name if it is not obvious.
- **Check:** every pipeline whose source tracks an internal release carries a `release` label; all pipelines for one release use the same value.
- **Audit severity:** info.

## Continuous integration (C)

### C1. GitHub workflows come from the scaffold policy, when that loses nothing

- **Rule:** on GitHub, install and maintain the Updatecli workflows with the `updatecli/githubaction/scaffold` policy (see `references/policies-catalogue.md`), but only when doing so is not a regression. It writes `updatecli.yaml` (`compose apply` on release, schedule and manual runs), `updatecli_test.yaml` (`compose diff` on pull requests) and `updatecli_update.yaml` (refreshes existing pull requests) in `gha.workflow_dir`, and keeps their action digests and Updatecli version current.
  - **No Updatecli workflow yet:** the repository is on GitHub when `scm.kind` is `github` in `updatecli/values.d/scm.yaml`, or its git remote is on `github.com`; a `.github/` folder alone does not prove it. Updatecli may already run from somewhere else, such as a central bot repository or another scheduler, so ask before treating the missing workflow as a gap. If nothing runs it, offer the scaffold. Set `gha.auth: token` unless the repository already has the `UPDATECLIBOT_APP_*` secrets (`UPDATECLIBOT_APP_ID`, `UPDATECLIBOT_APP_PRIVKEY`, `UPDATECLIBOT_APP_INSTALLATION_ID`): the default, `app`, fails until they exist. Say plainly what `token` costs: it runs with the `GITHUB_TOKEN` of GitHub Actions, which can never get the `workflow` permission, so every pipeline that changes a file under `.github/workflows` fails, starting with the scaffold entry that should keep its own workflows current, and including workflow pins from `autodiscovery/githubaction` or `updatecli/githubaction`. To keep them working, the user creates a GitHub App with `Contents`, `Pull requests` and `Workflows` write access, stores it in the three secrets above, and switches to `gha.auth: app`. Enable `gha.golang` or `gha.npm` when the crawlers need those toolchains, and add the `--labels=monitor:active` matrix leg to `gha.update.matrix` when pipelines use L1. If the repository needs something the scaffold cannot set up, such as `uv` for a Python uv project (A2), a registry login, a self-hosted runner or extra environment variables, write the workflow by hand instead, or point `template_path` at a customised copy of the template.
  - **Bootstrap the first workflows locally.** The compose entry only acts when something runs `updatecli compose apply`, and with no workflow yet nothing does. So, once the user agrees, also write the workflows straight away: run the policy by its reference, with the same pinned tag and digest and the same values as the compose entry, but without the repository's values files. The policy then keeps its default `scm.enabled: false`, so `apply` writes the files to the working tree and never clones, pushes or opens a pull request:

    ```sh
    updatecli pipeline diff --disable-changelog --disable-udash-report ghcr.io/updatecli/policies/updatecli/githubaction/scaffold:<version>@sha256:<digest> -i '{"gha":{"auth":"token"}}'
    updatecli pipeline apply --disable-changelog --disable-udash-report ghcr.io/updatecli/policies/updatecli/githubaction/scaffold:<version>@sha256:<digest> -i '{"gha":{"auth":"token"}}'
    ```

    Show the `diff` first, then run `apply` only when the user agrees. Passing `-v updatecli/values.d/scm.yaml` would enable the SCM and open a pull request instead. The user reviews and commits the files; the compose entry keeps them current from then on.
  - **Updatecli workflows already exist** (any workflow running `updatecli` or using `updatecli/updatecli-action`): offer the scaffold only if every trigger, schedule, credential, setup step, environment variable, runner and `updatecli` argument they use can be expressed with the scaffold's values. Otherwise keep them, and keep their versions current with the `updatecli/githubaction` policy instead. Never replace them without asking: the user decides whether to align with the scaffold. When they agree, remove or rename the existing workflows in the same change, since the scaffold writes fixed file names and two copies would both run, and tell the user what changes, such as the schedule.
- **Why:** the scaffold rewrites its files in full on every run, so anything its values cannot express is lost on the first run and again on every run after. That is fine for a repository starting from nothing, and a silent regression for one whose workflows were tuned on purpose. The templates install only Go and Node, run on `ubuntu-latest`, and use fixed triggers.
- **Watch for:**
  - Never combine it with the `updatecli/githubaction` policy: both rewrite the same workflow files and revert each other on every run, opening a pull request each time.
  - Hand edits to scaffolded files are reverted on the next run; customise through its values or `template_path`.
  - The token running it needs the `workflow` scope (a personal access token), or `Workflows: write` for a GitHub App. `GITHUB_TOKEN` has neither, so with `gha.auth: token` the scaffold cannot update its own workflows (see the rule).
  - With `gha.auth: token`, `apply` pushes branches but cannot open pull requests until "Allow GitHub Actions to create and approve pull requests" is turned on in the repository's Actions settings. Read it from `can_approve_pull_request_reviews` in `GET /repos/{owner}/{repo}/actions/permissions/workflow`, which needs admin access to the repository; when that call fails, ask the user to check the setting.
  - Pull requests opened with `GITHUB_TOKEN` do not trigger other workflows, so Updatecli pull requests get no CI run. A GitHub App token does not have this limit.
  - The workflows run `updatecli compose`, so the repository needs an `updatecli-compose.yaml` (F3).
- **Check:** a repository on GitHub has a workflow running `updatecli`, unless Updatecli runs it from elsewhere; the compose file never has both a `updatecli/githubaction/scaffold` and a `updatecli/githubaction` entry; scaffolded workflows have no hand written twin; repositories with hand written Updatecli workflows keep them current with `updatecli/githubaction`.
- **Audit severity:** error when both policies are present or two workflows run the same `compose apply`; info to suggest the scaffold when the repository is on GitHub and no workflow runs Updatecli, or when it can reproduce the existing workflows exactly; nothing otherwise.

### C2. CI runs `updatecli compose`, in a few jobs with distinct roles

- **Applies to:** repositories with an `updatecli-compose.yaml`. A repository without one keeps running `updatecli pipeline` until it adds a compose file (F3, F4); suggest adding one, as info.
- **Rule:** CI calls `updatecli compose`, never `updatecli pipeline`, and splits the work into jobs that each have one role:
  1. **Test**, on every change to the Updatecli files, such as a pull request: validate the compose files and the local manifests first, then dry run everything. While `updatecli/updatecli.d/` holds no manifest, only `.gitkeep`, as in a setup made only of policies, validate with `--compose-only` instead of `--only-policy-ids local`, which then fails with `no Updatecli manifest detected`.

     ```sh
     updatecli compose validate --strict --only-policy-ids local
     updatecli compose diff --disable-changelog
     ```

  2. **Scheduled apply**, every few days, weeks or months, as the project prefers: `updatecli compose apply`. It finds every update and opens the pull requests.
  3. **Refresh**, on every change to the default branch: `updatecli compose apply --existing-only`. It updates and rebases the pull requests Updatecli already opened, and opens no new ones.
  4. **Label jobs**, only where the project uses labels (L1, L2), on the trigger that fits them: `updatecli compose apply --labels monitor:active` more often than the scheduled apply, `updatecli compose apply --labels release:<name>` when that release is published.
- **Why:** whoever maintains the Updatecli setup may not have the confidence, knowledge or permission to change the CI configuration. With `updatecli compose`, adding a pipeline is a change to `updatecli-compose.yaml` or `updatecli/updatecli.d/`, never to CI. `compose validate` takes seconds and catches a broken compose file or manifest before the slower `compose diff`, which renders and runs every pipeline. The first scheduled run can open many pull requests, since it finds every pending update at once. The refresh job keeps those pull requests ready to merge as the branch moves, without waiting for the next scheduled run.
- **Watch for:**
  - `--only-policy-ids local` still checks every compose file, but leaves the manifests of published policies out. `compose diff` runs those anyway, and a defect in one, which only its maintainers can fix, would otherwise fail every pull request.
  - `compose validate` needs Updatecli v0.126.0 or later where the job runs. An older test job that runs `updatecli manifest validate --strict -c updatecli/updatecli.d -v updatecli/values.d/scm.yaml` checks the local manifests only; suggest `compose validate` when the job's Updatecli is upgraded.
  - `--strict` fails on every warning of the compose files, such as a missing top level `name`, even with `--only-policy-ids local`. Before switching a test job to `compose validate --strict`, run it locally and fix those warnings in the same change, or the job fails on its first run.
  - Leave `--local-checkout` out of the test job, although it would let the job read the files of the change. The job rehearses the scheduled apply: it clones with the job's credentials and runs shell targets, such as the `cargo` and `npm` lock file updates, so a toolchain missing in CI shows up there. The flag skips both. The cost is that a pin the change adds is checked against the branch, where it is not yet: the target fails or the crawler finds nothing until the change is merged. The agent's own dry run (`SKILL.md`) checks it before the pull request.
  - On GitHub, each job needs these `permissions`: the test job `contents: read` and `pull-requests: read`, without which Updatecli warns that it cannot look up existing pull requests; the scheduled apply, refresh and label jobs `contents: write` and `pull-requests: write`. Changing workflow files needs more than any `permissions` block grants (C1). The scaffold's test job sets only `contents: read`; report that as a defect of the scaffold policy, not of the repository, and do not edit the scaffolded file, which its next run reverts.
  - CI keeps changelogs on the jobs that open pull requests, and keeps Udash reports. `--disable-changelog` suits the test job, which only runs `diff` and reads no changelog; `--disable-udash-report` is for the agent's own runs only.
  - The scaffold policy (C1) provides the scheduled apply (`updatecli.yaml`), the refresh and `monitor:active` jobs (the matrix of `updatecli_update.yaml`), and a test job (`updatecli_test.yaml`) that runs `compose diff` without validating first. A scaffolded test job is exempt from the validate step until the scaffold adds it: a hand edit would be reverted on its next run.
- **Check:** in a repository with a compose file, every CI job that runs Updatecli uses `updatecli compose`; a test job, a scheduled `compose apply` and a `compose apply --existing-only` job exist; a hand written test job runs `compose validate --strict` (or the older `manifest validate --strict`) before `compose diff`.
- **Audit severity:** info.

## New autodiscovery configurations (A)

### A1. New autodiscovery configurations use `tracks` when versions follow semver

- **Applies to:** configuring a new policy or crawler only (`init`, or a user asking to add one). `audit` does not check it; discuss it only if the user asks about tracks or how versions are chosen. The exception is P4, which `audit` checks: merging entries that already split versions by hand into one entry with `tracks` keeps the user's split and adds no track.
- **Rule:** when the ecosystem's versions follow semantic versioning, split the crawler into patch, minor and major tracks:

  ```yaml
  tracks:
    - name: patch
      versionfilter:
        kind: semver
        pattern: patch
    - name: minor
      versionfilter:
        kind: semver
        pattern: minoronly
    - name: major
      versionfilter:
        kind: semver
        pattern: majoronly
  ```

  For a published policy, pass it as `valuesinline.spec.tracks`; every `autodiscovery/*` policy inserts `spec` into its crawler as is. For a local pipeline, put it under the crawler, next to its other settings.
- **Why:** patch, minor and major updates carry different risk, so they deserve separate pull requests that can be reviewed and merged at different speeds. The three filters do not overlap, and each later track waits while an earlier one still has a pending update, so a major update is proposed once no minor update is pending. Each track's pull request title ends with the track name, and its pipelines carry the label `updatecli.io/track:<name>`, so `--labels updatecli.io/track:major` selects them.
- **Watch for:**
  - `tracks` needs Updatecli v0.125.0 or later, everywhere the manifest runs, CI included.
  - Do not also set `versionfilter` on the crawler: Updatecli rejects a setting set both on the crawler and in a track.
  - With `groupby: all`, the dependencies of a crawler share one pull request per track, so one pending minor update holds back every major update of that crawler. Prefer `groupby: individual` with tracks unless the user wants few pull requests.
  - Skip `tracks` where versions are not semver: date based tags, or Docker images with tags such as `latest` or distribution names only. When unsure, run `diff` and check that each track proposes the versions you expect.
  - A pin that gives only part of a version, such as `actions/checkout@v4` or `node:20`, floats to the newest matching release, so tracks start from a version the project may not really run. The `githubaction` crawler reads `v4` as `v4.0.0`: the first `patch` pull request pins `v4.0.0`, older than what `@v4` runs today, and the `minor` track then brings it back to the newest `v4.x`. The `dockerfile` crawler keeps the floating tag and only adds a digest. Keep tracks, since each step stays small, but tell the user what to expect, or pin those references to their full version first so the tracks start from the version that runs. For other crawlers, check what the first track proposes in the `diff`.
  - Python projects (`pyproject` crawler) follow A2 instead.
  - A track may also set `age` to wait before proposing a release, for crawlers that support it (`githubaction`, `golang`, `maven`, `npm`, `pyproject`); for example a longer minimum age on `major`.
  - WASM crawler plugins do not support `tracks`.
  - `tracks` cannot share a crawler with `vulnerability`; security updates get their own entry (A3).

### A2. New Python (pyproject) configurations use `tracks` for uv projects

- **Applies to:** configuring a new `autodiscovery/pyproject` policy or `pyproject` crawler only. `audit` does not check it; discuss it only if the user asks about tracks or how versions are chosen.
- **Rule:** when the project is managed with uv (a `uv.lock` next to `pyproject.toml`, or at the uv workspace root), use the same three tracks as A1, with `kind: semver`:

  ```yaml
  tracks:
    - name: patch
      versionfilter:
        kind: semver
        pattern: patch
    - name: minor
      versionfilter:
        kind: semver
        pattern: minoronly
    - name: major
      versionfilter:
        kind: semver
        pattern: majoronly
  ```

  Without a `uv.lock`, do not add tracks: the crawler only reports the latest versions and changes nothing, so tracks would only multiply reports.
- **Why `semver` and not `pep440`:** the crawler's default filter is `pep440` with each dependency's own constraint as pattern, and `pep440` patterns are fixed specifiers such as `>=2.28`. Only the `semver` kind has the relative `patch`, `minoronly` and `majoronly` patterns. The pyproject crawler resolves them from the version `uv.lock` resolves (or, without one, from where the constraint starts or an `==` pin), so `requests` locked at 2.28.0 gets 2.28.x on `patch`.
- **Watch for:**
  - Updates run `uv lock --upgrade-package`, which rewrites `uv.lock` only. The constraints in `pyproject.toml` are left untouched and still apply: with `django>=4.2,<6`, the `major` track can never propose 6.x. Tell the user which dependencies have an upper bound that caps a track.
  - The `uv` command must be installed wherever Updatecli runs, CI included. With a `uv.lock` but no `uv`, the crawler skips the whole `pyproject.toml`.
  - A dependency with no lower bound (such as `click<9`), no `==` pin and no `uv.lock` entry is skipped with a warning, on every track.
  - Calendar versioned packages are read as semver: `packaging` 23.1 to 23.2 lands on the `minor` track. That is harmless, just less meaningful.
  - The crawler's default minimum age of seven days still applies to each track unless the track sets its own `age`.
  - `tracks` needs Updatecli v0.125.0 or later, as in A1. Security updates are a separate entry (A3).

### A3. New autodiscovery configurations add a security updates entry

- **Applies to:** configuring a new policy or crawler only, and only for crawlers that support it. `audit` does not check it; discuss it only if the user asks about security or vulnerability updates.
- **Rule:** for each ecosystem whose crawler supports `vulnerability`, add a second entry next to the routine one, using the same policy, that only proposes security fixes for vulnerabilities rated high or above:

  ```yaml
  - name: Go modules security updates
    id: golang-vulnerability
    policy: ghcr.io/updatecli/policies/autodiscovery/golang:<version>@sha256:<digest>
    valuesinline:
      pipelineid: golang-vulnerability
      groupby: individual
      spec:
        vulnerability:
          minseverity: "high"
  ```

  Copy the routine entry's scoping (`only`, `ignore`, `onlygomodule` and similar) into this entry's `spec`, but not `tracks`, `versionfilter` or `age`. For a local pipeline, write a second manifest with `vulnerability` under the crawler.

  | Crawler | Policy | Since Updatecli |
  |---------|--------|-----------------|
  | `golang/gomod` | `autodiscovery/golang` | v0.122.0 |
  | `npm` | `autodiscovery/npm` | v0.122.0 |
  | `maven` | `autodiscovery/maven` | v0.124.0 |
  | `pyproject` | `autodiscovery/pyproject` | v0.125.0 |

- **Why:** routine updates can wait for review, tracks and age filters; a known vulnerability should not. In this mode the crawler leaves dependencies without known vulnerabilities alone and moves vulnerable ones to the lowest version that fixes them (from the OSV database), which is the smallest change that removes the risk. `high` keeps the noise down; vulnerabilities without a severity are always included.
- **Watch for:**
  - `vulnerability` cannot be combined with `versionfilter`, `age` or `tracks` on the same crawler (Updatecli fails with `versionfilter can't be combined with vulnerability`), hence the separate entry.
  - Give it its own `id` and `pipelineid` (N1), such as `golang-vulnerability`. Both entries generate pipelines with the same names, so without distinct `pipelineid` values they end up with the same ids and share pull requests.
  - `groupby: individual` gives one pull request per vulnerable dependency, which is easier to merge fast.
  - Some crawlers refuse other settings with it: `onlygoversion` (golang), `ignoreversionconstraints` (npm), `indexurl` (pyproject, since OSV only covers pypi.org). The Go version itself and indirect Go modules are not covered.
  - Known false positives go in `vulnerability.ignore` (OSV, GHSA or CVE ids), with a comment saying why.
