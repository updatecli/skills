# why

Explain why a dependency is not being updated, or why a pipeline fails. Why is read only: it runs `diff`, never `apply`, and changes no file. The one exception is the fork run at the end, which the user must agree to; it writes to the fork, not the working tree. Some crawlers run the ecosystem's own tool even in a dry run, and that tool can rewrite files: `cargo`, for one, regenerates a stale `Cargo.lock`. Check `git status` after each run, tell the user what changed, and restore it only if they agree. After the answer, offer the fix; make it only if the user asks.

The argument is the dependency, as the user names it: a Go module, an npm package, a Docker image, a GitHub action, a Helm chart, a tool version. It can also be a failing pipeline, by its name or `pipelineid`, or a CI job that runs Updatecli: then skip step 1, find the pipeline in step 2, and match the error in step 4 against the failures table. If none is given, ask which one.

## Steps

1. **Find where it is pinned.** Search the repository for the dependency and list each file and line that pins its version. If nothing pins it, say so and stop: there is nothing to update.

2. **Find what covers it.** Do the coverage check of `commands/audit.md` for these files only: render the setup (`updatecli compose show`) and find the policy entry or local pipeline whose crawler or target reaches each file. Check the crawler's `rootdir`, `only` and `ignore`. If nothing covers a pin, that is the answer: propose the cover as the audit does for a coverage gap, and offer `add` to write it.

3. **Dry run only that pipeline.** Narrow the run, and skip changelogs:

   ```sh
   updatecli compose diff --disable-changelog --disable-udash-report --local-checkout --only-policy-ids <policy id>
   updatecli pipeline diff --disable-changelog --disable-udash-report --local-checkout -c <manifest> --pipeline-ids <pipelineid>
   ```

   `--local-checkout` reads the working tree, whatever branch is checked out, while the scheduled run reads the branch in `updatecli/values.d/scm.yaml`. Check `git status` and the current branch first. If either differs from that branch in the files the pipeline reads, say which result you are reporting, or run without the flag to see what the scheduled run sees.

   A policy entry without an `id` cannot be selected, and `--labels` does not narrow a compose run to one entry. Run that policy on its own instead, with the entry's values files and without the SCM values, so it reads the working tree and never clones:

   ```sh
   updatecli pipeline diff --disable-changelog --disable-udash-report <policy>:<version>@sha256:<digest> -v <values file>
   ```

   Look for the dependency in the output, and read the pipeline's result: changed, skipped, failed, or nothing to change. Some causes only show at debug level, such as the GitHub actions the crawler does not support: rerun with `--debug` only then, filter the output for the dependency, and quote only the lines that matter, with secrets masked.

4. **Match the outcome to a cause.** Use the tables below: causes for a dependency that does not move, failures for a pipeline that fails. Several causes can apply at once; report each one that holds. When none fits, say what you saw and what you ruled out, rather than guessing.

## Causes to recognise

| What you see | Cause | What the user can do |
|--------------|-------|----------------------|
| No crawler or target reaches the file | Not covered | Add a published policy, or a local pipeline (P3, F1) |
| The file is outside `rootdir` or `only`, or matched by `ignore` | Excluded by the crawler's scope | Widen the scope, unless the exclusion is on purpose |
| `Skipping pipeline "…": waiting for the pending update of track "…"` | A later track waits while an earlier track has a pending update (A1) | Merge or close the earlier track's pull request; or set `wait: false` on the track |
| The pipeline skips, and every newer release is younger than the `age` minimum | An age cooldown holds the release back. `npm` waits 3 days and `pyproject` 7 days by default; other crawlers only when `age` is set | Nothing: it is expected, and the update comes once the release is old enough |
| A `pyproject.toml` constraint such as `<6` | The constraint caps the track: `uv lock --upgrade-package` never goes past it (A2) | Raise the bound in `pyproject.toml` by hand |
| The whole `pyproject.toml` is skipped although a `uv.lock` exists | `uv` is missing where Updatecli runs, often in CI (A2) | Install `uv` in that environment |
| A Go module marked `// indirect` in `go.mod` | The `golang` crawler only updates direct requirements. An indirect module moves when the direct dependency that needs it is updated and `go mod tidy` runs | Update the direct dependency; or require the module directly if it must move on its own |
| A Go module on major version 2 or later, such as `…/v2`, while a new major exists | A new Go major version is a new module path (`…/v3`). The crawler updates within the path it finds, so even a `majoronly` track never proposes it | Migrate by hand: change the import paths and the `go.mod` requirement |
| `Ignoring golang version update from file "…", as matching ignore rule(s)` (debug), with an `ignore` rule that lists only `modules` | In Updatecli v0.125.0, a `golang` rule that lists only `modules` also matches the Go version, so the `go` line is never updated | Add `path` or `goversion` to the rule so it no longer matches the Go version, or cover the Go version with its own entry using `onlygoversion: true` |
| `no version found for cargo package name "…"` for a crate with `registry = "…"` in `Cargo.toml` | The `cargo` crawler does not read the registries in `.cargo/config.toml`: it only knows those set in its `registries` setting, and looks every other crate up on crates.io | Set `registries.<name>` on the crawler, with the index URL and, for a private index, the token taken from the environment |
| A target reports a change, but the command output under it shows an error | The dry run passed while the tool failed, so `apply` would likely fail too. Seen with `cargo upgrade` when another crate's registry cannot be reached | Fix the error the tool prints, then run again |
| Two policy entries with the same `pipelineid` | They generate the same pipeline ids and fight over one pull request (N1) | Give each entry its own `pipelineid` |
| `Relative path action "…" found, skipping` or `GitHub action "…" not supported, skipping` (debug) | The `githubaction` crawler skips local actions and references it cannot parse | Pin the action as `owner/repo@ref`, or cover it with a local pipeline |
| `skipping the actions of "…": the workflow is locked in "…"` | The workflow is locked by `gh actions-lock`, and that lock cannot be updated | Fix or remove the lock, then run again |
| An `ignore` rule, a `versionfilter` range or an `age` minimum names the dependency, with a comment giving the reason | Held on purpose (`commands/hold.md`) | Nothing, unless the reason no longer holds: then remove the rule or widen the filter |
| `pipeline "…" requires Updatecli version greater than or equal to "…", skipping` | The manifest needs a newer Updatecli than the one installed (M2) | Upgrade Updatecli, CI included |
| A `versionfilter` pattern pinned to one version, or a kind that does not match the tags | The filter excludes every newer version | Loosen the pattern, or pick the kind that matches the version scheme |
| The pipeline would change the file, and a pull request for it is open | Not stuck: the update is waiting for review | Review and merge the pull request |
| The pipeline fails | An error, not a hold | See the failures table below |

A skip is not a failure: report a cooldown or a waiting track as expected behaviour. So is `shell target "…" skipped: its command would run in the local checkout`: `--local-checkout` does not run shell commands, and the source and condition lines above it show whether an update is pending.

To check a fix before the user commits it, make the change and run the same dry run again: `--local-checkout` reads it from the working tree.

## Failures

A failing pipeline names the stage that failed, such as `something went wrong in "target#makefile"`, and the error under it. Quote that line, with secrets masked, and match it here. Messages are from Updatecli v0.125.0.

| What you see | Cause | What the user can do |
|--------------|-------|----------------------|
| `failed to get access token: no access token found` | No token for the git provider where the run happens: often a local run, or a CI job without the secret | Export the provider's variable (S2), such as `UPDATECLI_GITHUB_TOKEN`; in CI, pass the secret to the job |
| `error calling requiredEnv: no value found for environment variable <name>` | The manifest reads a variable the environment does not set, often `env_token` (S2) | Export it, or pass it to the CI job |
| `API rate limit exceeded, final attempt failed` | GitHub refused more API calls after Updatecli's retries | Run with a token, which has a higher limit than none; run fewer pipelines at once; keep `--disable-changelog` on jobs that only run `diff` (C2) |
| `GitHub API rate limit reached, on hold for …`, then nothing for a long time | The run used up its GitHub API calls, most often because no token is set, which allows 60 an hour; Updatecli waits until the limit resets | Stop the run instead of waiting, then run again with a token (`SKILL.md`, "Check for a GitHub token before a dry run") |
| ``refusing to allow a GitHub App to create or update workflow … without `workflows` permission`` | The pipeline changes a file under `.github/workflows` with a token that lacks the workflow permission, such as the `GITHUB_TOKEN` of GitHub Actions (C1) | Run it with a token that has the `workflow` scope, or a GitHub App with `Workflows: write` |
| `force push needed, use scm parameter "force" to true` | The pipeline's working branch on the remote has commits Updatecli did not make, such as a manual fix on its pull request | Close the pull request and delete the branch, or set `force: true` on the SCM when the branch belongs to Updatecli alone |
| `push to remote origin: …` | The push itself was refused: a protected branch, a token without write access, or a branch rule | Read the rest of the line; give the token write access to the repository, or target a branch the rules allow |
| `no line matched in file "…" for pattern "…"` | A `file` target's `matchpattern` matches nothing, often after the file was edited by hand | Fix the pattern against the file as it is now |
| `the yaml file does not exist` or `filepath validation error: invalid target file path` | The target's file is not where the manifest says: moved, renamed, or missing on the SCM's branch | Fix the path; with an SCM, the file must exist on the remote branch |
| `filtering github release version: no version found` (or the same for another source) | The source's `versionfilter` matches no release, often a typo or a major version that does not exist yet | Loosen the pattern, or check the releases the source can see |
| `pulling policy "…": … not found` | A policy reference that does not exist: a wrong tag or digest, or a private registry without a login | Resolve the tag and digest again (`references/policies.md`), or log in to the registry |
| A value written as `<no value>` in the diff | A template reads a value no values file sets: a typo, or a values file the run does not load. Updatecli does not fail on it | Fix the key, or pass the values file (`--values`, or the compose entry's `values`) |

When none fits, quote the error, say which stage failed, and what you ruled out.

## Answer

Keep it short and plain:

```
## Why <dependency> is not updated   (or: Why <pipeline> fails)

Pinned in: <file:line>, …
Covered by: <policy entry or local pipeline, or "nothing">
Dry run: <changed | skipped | failed | nothing to change>, with the error line when it failed

<one paragraph per cause: what holds it back, the output line that shows it, and what the user can do>
```

For a failing pipeline, replace "Pinned in" with the stage that failed. Cite the convention id when one applies. End by offering the fix, and make it only if the user picks it.

When only a real run can confirm the fix, such as a push or a pull request that fails, offer to try it on the user's fork. This is the one step that goes beyond `diff`, so take it only if the user agrees, and ask again before `apply`. It relies on S1: the pipelines take their owner, repository and branch from `updatecli/values.d/scm.yaml`; if a local manifest hard codes them, report that first.

Write the fork's values to a file outside the repository, such as in a temporary directory, so nothing in the working tree changes. Set `scm.owner` to the fork's owner, `scm.repository` and `scm.branch` if they differ, and `scm.enabled: true`, since manifests that read `.scm.enabled` (S1) would otherwise run without an SCM and write to the working tree. Pass the file last, by its absolute path, so it overrides the shared one, and narrow the run to the one pipeline:

```sh
updatecli pipeline diff --disable-changelog --disable-udash-report -c <manifest> --pipeline-ids <pipelineid> -v updatecli/values.d/scm.yaml -v <absolute path>/fork.yaml
updatecli pipeline apply --disable-changelog --disable-udash-report -c <manifest> --pipeline-ids <pipelineid> -v updatecli/values.d/scm.yaml -v <absolute path>/fork.yaml
```

Leave `--local-checkout` out of these runs: when the fork is one of the clone's git remotes, often `origin`, the flag would read the working tree instead of cloning the fork. Check that the `diff` output clones the fork before running `apply`. `updatecli compose` takes no values file on the command line, so for a policy entry, run the policy on its own as in step 3, with the same flags: pass the entry's values files, its `valuesinline` written to a file in the same temporary directory, then `updatecli/values.d/scm.yaml` and the fork file last. Never edit `updatecli/values.d/scm.yaml` to point at the fork. The run uses the token for the fork (S2). Delete the temporary directory afterwards.
