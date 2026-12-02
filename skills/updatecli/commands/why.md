# why

Explain why a dependency is not being updated. Why is read only: it runs `diff`, never `apply`, and changes no file. Some crawlers run the ecosystem's own tool even in a dry run, and that tool can rewrite files: `cargo`, for one, regenerates a stale `Cargo.lock`. Check `git status` after each run, tell the user what changed, and restore it only if they agree. After the answer, offer the fix; make it only if the user asks.

The argument is the dependency, as the user names it: a Go module, an npm package, a Docker image, a GitHub action, a Helm chart, a tool version. If none is given, ask which one.

## Steps

1. **Find where it is pinned.** Search the repository for the dependency and list each file and line that pins its version. If nothing pins it, say so and stop: there is nothing to update.

2. **Find what covers it.** Do the coverage check of `commands/audit.md` for these files only: render the setup (`updatecli compose show`) and find the policy entry or local pipeline whose crawler or target reaches each file. Check the crawler's `rootdir`, `only` and `ignore`. If nothing covers a pin, that is the answer: propose the cover as the audit does for a coverage gap, and offer `add` to write it.

3. **Dry run only that pipeline.** Narrow the run, and skip changelogs:

   ```sh
   updatecli compose diff --disable-changelog --disable-udash-report --only-policy-ids <policy id>
   updatecli pipeline diff --disable-changelog --disable-udash-report -c <manifest> --pipeline-ids <pipelineid>
   ```

   A policy entry without an `id` cannot be selected, and `--labels` does not narrow a compose run to one entry. Run that policy on its own instead, with the entry's values files and without the SCM values, so it reads the working tree and never clones:

   ```sh
   updatecli pipeline diff --disable-changelog --disable-udash-report <policy>:<version>@sha256:<digest> -v <values file>
   ```

   Look for the dependency in the output, and read the pipeline's result: changed, skipped, failed, or nothing to change. Some causes only show at debug level, such as the GitHub actions the crawler does not support: rerun with `--debug` only then, filter the output for the dependency, and quote only the lines that matter, with secrets masked.

4. **Match the outcome to a cause.** Use the table below. Several causes can apply at once; report each one that holds. When none fits, say what you saw and what you ruled out, rather than guessing.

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
| The pipeline fails | An error, not a hold: authentication, network, or a broken manifest | Fix the error the output names, then run again |

A skip is not a failure: report a cooldown or a waiting track as expected behaviour.

## Answer

Keep it short and plain:

```
## Why <dependency> is not updated

Pinned in: <file:line>, …
Covered by: <policy entry or local pipeline, or "nothing">
Dry run: <changed | skipped | failed | nothing to change>

<one paragraph per cause: what holds it back, the output line that shows it, and what the user can do>
```

Cite the convention id when one applies. End by offering the fix, and make it only if the user picks it.
