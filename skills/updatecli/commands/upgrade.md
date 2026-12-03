# upgrade

Bring an existing Updatecli setup up to date: replace every deprecated command, key and value with its current form, and move old policy families and pins forward. Upgrade changes the Updatecli files and the CI jobs that run Updatecli, never the project's dependencies. It shows every edit first and makes it only when the user agrees.

Deprecated forms still run and only warn, but each one is removed at the next major release. `references/deprecations.adoc` lists them all, with what to write instead; it is a synced copy of the Updatecli deprecations page, so never edit it by hand. Each entry there carries a marker that says how to migrate it:

| Marker | What Updatecli does | What upgrade does |
|--------|---------------------|-------------------|
| translated | Rewrites the old form at run time | Writes the new form in the file |
| warned | Runs the old form as written | Edits by hand, following the page |
| ignored | Ignores the setting (`commitmessage.title`) | Removes it, and says what the user loses |
| error | Already refuses it in some combinations (`query` under `dasel/v2` or later) | Fixes it first: it may be breaking a pipeline today |

Do not use `updatecli manifest upgrade`. In the latest release it loads no manifest (`no valid pipeline found`), and with `-i` it rewrites the whole file, which drops every comment, including the comment-hidden template statements of M1.

## Steps

1. **Inventory.** Find every Updatecli entry point as `audit` does (step 1 of `commands/audit.md`), and every CI job, script or Makefile that runs `updatecli` or uses `updatecli/updatecli-action`.

2. **Record the starting point.** Run `updatecli compose diff --disable-changelog --disable-udash-report --local-checkout` (or `updatecli pipeline diff --disable-changelog --disable-udash-report --local-checkout -c <path>`) and keep the run summary: the pipelines and their results. The upgrade must not change them.

3. **Find what is deprecated.** No single command reports everything, so use all three:
   - `updatecli compose validate --experimental --strict --only-policy-ids local` with a compose file, which reads each local manifest with its values; otherwise `updatecli manifest validate --experimental --strict -c <manifest>` (with `-v` for its values files). It names deprecated keys and fails on them: `scmID`, `sourceID`, `depends_on`, `conditionids`, a top level `title`, camelCase transformers, `kind: github` or `kind: gitea` on an action. `--strict` also fails on warnings that are not deprecations, such as a compose file with no top level `name`: report those, and fix them only if the user agrees.
   - The `WARNING` lines of the dry run from step 2, or of `updatecli manifest show --disable-prepare -c <manifest>`, which needs no clone: a `yaml` key without the `$.` prefix, a `json`, `toml` or `csv` resource on the `dasel/v1` default, `automerge`, `update-compose.yaml`.
   - Reading the files, for what no command reports: `commitmessage.title`; `updatecli diff`, `updatecli apply`, `updatecli prepare` and `updatecli show` in CI and scripts; `updatecli/updatecli-action` on the `v1` or `v2` branch. Check `references/deprecations.adoc` for anything else the files use.

   Beyond the deprecations page, also look for older `<name>/autodiscovery` policies where an `autodiscovery/<name>` one exists (P3), policies behind their latest release or pinned without a digest (P1, P2), settings that need a `version` (M2), and copies of one autodiscovery entry that split versions or families by hand, which `tracks` and `groups` now express in one entry (P4). Propose that last one separately: it changes pipeline ids and when major updates arrive, so the run summary of step 2 will differ. To verify it, check that every dependency of the old entries in the step 2 summary still appears under a pipeline of the merged entry, with the same pending update unless a waiting track holds it back.

4. **Propose.** List the edits grouped by file, each with its marker and the convention or section of `references/deprecations.adoc` it comes from. Call out the ones that change behaviour or need a decision. Edit only what the user accepts.

5. **Edit the files by hand.**
   - Keep `.yaml` manifests valid before templating (M1): change the key or value inside the existing templates, never replace a template with the value it renders to.
   - `conditionids: [check]` becomes `dependson: [condition#check]` with `disableconditions: true` on the target, which is what Updatecli does when it translates it.
   - `automerge: true` becomes `merge.strategy: auto`, and `automerge: false` becomes `merge.strategy: manual`; do not just delete it.
   - Remove `commitmessage.title`. The commit title now comes from the target `name`: if the user relied on the title, rename the target instead.
   - A `json`, `toml` or `csv` resource without `engine` runs on the deprecated `dasel/v1`. Moving it to `engine: dasel/v3` also means rewriting its keys, since the selector syntax changed (`.version` becomes `version`) and `query` becomes `key`. Propose each rewrite and check with a dry run that the resource still reads the same value; leave it to the user when you cannot.
   - Rename `update-compose.yaml` to `updatecli-compose.yaml`, and update whatever runs it.
   - Replace deprecated commands in CI: `updatecli diff` and `updatecli apply` become `updatecli compose diff` and `updatecli compose apply` when the repository has a compose file (C2), `updatecli pipeline diff` and `updatecli pipeline apply` otherwise, and so on. Pin `updatecli/updatecli-action` to a release, by tag and digest. When the workflows come from the `updatecli/githubaction/scaffold` policy, do not edit them: they are regenerated on its next run (C1).
   - A deprecated form inside a published policy is fixed upstream: bump the pin to a release that no longer uses it.

6. **Verify.** The validate command of step 3 passes on every edited manifest, no deprecation `WARNING` remains in the dry run, and the dry run, with the flags of step 2 so it reads the edited files, gives the same pipelines and results as in step 2. A difference is a regression unless the edit meant it, such as a policy bump that finds new updates: say which.

7. **Report.** What changed, per file. What was left, and why: the user declined it, or it needs a decision, such as a dasel key you could not verify. What still warns, if anything.
