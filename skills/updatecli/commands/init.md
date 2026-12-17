# init

Set up Updatecli for a repository that has none yet, so its dependencies stay up to date.

## Goal

A minimal `updatecli-compose.yaml` at the repository root, built from published policies, that passes validation and shows a sensible `diff`. Write pipelines by hand only for what no policy covers.

## Steps

1. **Check the starting point.**
   - If `updatecli-compose.yaml`, `updatecli.yaml` or `updatecli/updatecli.d/` already exists, stop and suggest the `audit` command instead. Init never overwrites.
   - Run `updatecli version`. If the CLI is missing, tell the user how to install it (https://www.updatecli.io/docs/prologue/installation/) and continue writing files; skip the validation steps and say so.

2. **Detect ecosystems.** Look for the files each autodiscovery crawler reads. See `references/autodiscovery.md` for the full map, and `references/update-scenarios.md` for versions pinned elsewhere, such as toolchain files and CI workflow inputs, which other published policies or local pipelines cover. Typical signals: `go.mod`, `Dockerfile*`, `docker-compose*.yaml`, `Chart.yaml`, `package.json`, `pyproject.toml`, `Cargo.toml`, `pom.xml`, `*.tf`, `.github/workflows/*.yml`, `.pre-commit-config.yaml`.

   Also look for a Dependabot or Renovate configuration, and list the ecosystems and folders it updates (see "Other dependency bots" in `references/autodiscovery.md`).

3. **Ask only what you cannot infer.** Usually two things:
   - Where updates should land: pull requests on GitHub, GitLab, Gitea, Bitbucket or Stash, or local changes only. Infer the kind and the owner/repository from `git remote get-url origin` and confirm.
   - Which ecosystems to include, if detection found many. Default to all detected, except those another bot already updates: leave those out unless the user wants Updatecli to take them over. In that case, tell them to remove the ecosystem from the bot's configuration too, so the two do not open the same pull requests.

   Tell the user you plan to use published policies, because they are maintained upstream and keep the repository's maintenance down to a pinned reference. If they would rather maintain every pipeline themselves, write equivalent pipelines in `updatecli/updatecli.d/` instead of policy entries, and skip step 4.

4. **Pick policies.** For each ecosystem, find the matching policy in `references/policies-catalogue.md`, preferring the `autodiscovery/<name>` family over the older `<name>/autodiscovery` names (see `references/policies.md`). Also look there for non autodiscovery policies that fit the repository, such as `updatecli/githubaction` when it has a workflow running Updatecli. Resolve the latest version and its digest (see `references/policies.md`) and pin both: `ghcr.io/updatecli/policies/autodiscovery/golang:0.14.0@sha256:…`. If you cannot resolve a digest, pin the tag and tell the user the digest is missing. When a policy covers only some pins of a tool or toolchain that must move together, such as `golangci-lint/githubaction`, which updates the workflow input but not a Dockerfile `ARG`, write one local pipeline for all of them instead of the policy (P3, N3).

5. **Write the files.** Lay them out as `references/conventions.md` requires, so IDEs pick up the Updatecli JSON schemas without setup. Read the sections of the conventions this step cites, not the whole file.
   - `updatecli-compose.yaml` at the repository root (F3), starting with the shared values and the `local` policy entry (F4), then one policy entry per ecosystem, pinned by tag and digest (P1), each with an `id` and an identical `valuesinline.pipelineid` (N1). Add the `autodiscovery/updatecli` policy so the compose file keeps its own pins current (P2).
   - `updatecli/updatecli.d/.gitkeep`, so the local pipeline directory exists in every clone (F4).
   - `updatecli/values.d/scm.yaml` (F2, S1) with the shared `scm` block, referenced from the compose `values` list. Fill `kind`, `owner`, `repository` and `branch` from the git remote. Leave tokens out where the provider reads them from the environment (S2), and document in a comment at the top of the file which variable to export, then tell the user (for GitHub, `UPDATECLI_GITHUB_TOKEN`, or nothing in GitHub Actions); set `env_token` only for GitLab, Bitbucket or Stash. When the user confirms the repository requires a `Signed-off-by` trailer (S4 lists the signs; ask, do not assume), also set `user` and `email` to the identity that signs off, which with `commitusingapi: true` on GitHub is the token's, and `commitmessage.footers` when a picked policy reads it; tell the user which picked policies cannot sign off yet. Hand written pipelines read the same values (S1), never hard coded ones.
   - Scope each policy with `valuesinline.spec` only when the repository needs it (monorepo subfolders, ignored paths).
   - Place values and secrets by how widely they are shared (F8). Settings every policy needs go in the top level `values`. A few per-entry keys go in `valuesinline`. A long or reused list goes in a file under `updatecli/values.d/`, listed in the entry's `values`. Secrets never go inline.
   - For ecosystems whose versions follow semver, add patch, minor and major `tracks` under `valuesinline.spec` (A1), and tell the user in one line what they get. For Python, do so only for uv projects (A2).
   - For Go, npm, Maven and Python, add a second entry for security updates with `vulnerability.minseverity: "high"` (A3). Suggest `monitor: "active"` on it (L1).
   - Label pipelines that follow one of the user's own releases with `release: "<name>"` (L2), asking for the name if it is not obvious.
   - `updatecli/README.md` (F9), offered to the user: how to install Updatecli, the token to export, where it runs, the commands to run and how to target a fork. Write it only if the user agrees; step 7 fills in where it runs.
   - Hand written pipelines, if any, go to `updatecli/updatecli.d/<pipelineid>.yaml` (F1, F5, F6), one per file, named in conventional commit form (N2), with a `version` when they use recent settings (M2), where the `local` policy entry picks them up. They name the git provider directly and read the rest of the SCM settings from `scm.yaml` (S3). When a sign-off is required, they set `user` and `email` on the SCM `spec` from `scm.user` and `scm.email`, and build `commitmessage.footers` from the same two values (S4). Pipelines that must change together land in one pull request (N3).
   - If the root compose file would hold more than about ten entries, split it by ecosystem under `updatecli-compose.d/` (F7), and add the second `autodiscovery/updatecli` entry for the included files (P2).
   - Keep every `.yaml` file valid YAML before templating (M1): quoted `{{ }}` values and comment-hidden control statements, a `.tpl` file only as a last resort.

   Example shape:

   ```yaml
   name: Dependency updates
   values:
     - updatecli/values.d/scm.yaml
   policies:
     - name: Local pipelines
       id: local
       config:
         - updatecli/updatecli.d/
     - name: Go modules
       id: golang
       policy: ghcr.io/updatecli/policies/autodiscovery/golang:<version>@sha256:<digest>
       valuesinline:
         pipelineid: golang
     - name: Dockerfiles
       id: dockerfile
       policy: ghcr.io/updatecli/policies/autodiscovery/dockerfile:<version>@sha256:<digest>
       valuesinline:
         pipelineid: dockerfile
     - name: Updatecli policies
       id: updatecli
       policy: ghcr.io/updatecli/policies/autodiscovery/updatecli:<version>@sha256:<digest>
       valuesinline:
         pipelineid: updatecli
   ```

6. **Verify.** Run, in order, and fix what fails:
   - `updatecli manifest validate --disable-templating -c <file>` on each `.yaml` manifest you wrote (M1)
   - `updatecli compose validate --strict`, which checks the compose files you wrote and the manifests of every policy entry. An error in a file under Updatecli's policy store, rather than in the repository, comes from a published policy: find which with `--only-policy-ids`, report it to the user as that policy's defect, and do not work around it
   - `updatecli compose show` to see the pipelines the policies expand to
   - `updatecli compose diff --disable-changelog --disable-udash-report --local-checkout` to see what would change, files not committed yet included

   `diff` needs network access and, for SCM backed runs, a token. Updatecli reads the token from the environment by itself, and the manifests name none (S2). On GitHub, check that a token is set before the first `diff`, and stop the run if it goes on hold for the rate limit (`SKILL.md`, "Check for a GitHub token before a dry run"): without one, the run does not fail, it waits. If the run fails on authentication, tell the user which variable to export (S2) and do not retry.

   If the diff shows several updates from one family under one crawler, such as `k8s.io/*` modules, offer to group them (N4), and add the group only if the user agrees.

7. **Offer automation.** Nothing runs the compose file until a workflow or scheduler calls `updatecli compose apply`. Take these in order:
   1. **When a CI job or workflow already runs Updatecli,** keep it. On GitHub, never replace them automatically. If the scaffold could reproduce them exactly, ask the user whether they want to align with it, and say what would change; only if they agree, adopt it and remove or rename the existing workflows in the same change. When it cannot, or the user declines, offer the `updatecli/githubaction` policy to keep their versions current; never both (C1). Add only what the user agrees to. Off GitHub, check the jobs against C2 instead. Skip the next three steps: they are for a repository where nothing runs Updatecli.
   2. **Ask first.** Ask whether Updatecli already runs from somewhere else, such as a central bot repository or another scheduler. Offer nothing until the user answers, and stop here if it does: a second runner would open the same pull requests twice.
   3. **On GitHub** (C1 says how to tell), **when the scaffold covers what the repository needs** (C1 lists what it cannot set up, such as installing `uv` for a Python uv project), offer the `updatecli/githubaction/scaffold` policy, configured for the repository (`gha.auth: token` unless the app secrets exist, toolchains the crawlers need). Read its watch points to the user before they decide. With `gha.auth: token`, say plainly that the scaffold cannot update its own workflow files, nor any other workflow pin, and that Updatecli pull requests will get no CI run; offer `gha.auth: app` as the way out (C1). Then fetch the "Allow GitHub Actions to create and approve pull requests" setting as C1 describes, and tell the user to turn it on if it is off, or to check it if you cannot read it: without it, the apply job pushes branches but opens no pull request. Do not describe hand written jobs in its place: the scaffold rewrites its workflows by itself, while a hand written one is maintained by hand.
   4. **Off GitHub, or when the scaffold cannot do it,** say so. On GitHub, offer the scaffold with `template_path` pointing at a customised copy of its template when that covers the gap (C1); otherwise offer a hand written workflow with the jobs C2 lists: a test job, a scheduled `updatecli compose apply` and a refresh job with `--existing-only`, each with the `permissions` C2 lists. On GitHub it pins `with.version` on the `updatecli/updatecli-action` step, and the compose file gets an `updatecli/githubaction` entry that keeps that version and the action's digest current (C1); a `version-file` needs a local pipeline instead (`references/update-scenarios.md`).
   5. **Only if the user agrees,** add what they accepted. For the scaffold, also write its workflows locally as C1 describes. While `updatecli/updatecli.d/` holds only `.gitkeep`, a hand written test job validates with `--compose-only` (C2); tell the user to switch to `--only-policy-ids local` with the first local pipeline. When the change adds a test job together with pins or local pipelines that are not on the default branch yet, warn the user that the test job of this pull request checks them against the base branch and fails until it is merged (C2), and suggest a line for the pull request description, such as "The Updatecli test job fails on this pull request because it checks the new pins against the default branch; it passes once merged."
   6. **Update the README.** When `updatecli/README.md` exists, set its "Where it runs" section from the outcome (F9): the workflows or jobs now running Updatecli, the place the user named, or that nothing runs it yet.

## Report

End with: files written (say so if the user declined the README, F9), policies and versions pinned, what `diff` would change, and anything you could not verify: a dry run skipped for lack of a token, the pull request setting of C1 when you could not read it. When a test job was added, repeat that its first run may fail (step 7.5). If the question of step 7 is still open, end with it: does Updatecli already run from somewhere else? Do not offer workflows in its place.
