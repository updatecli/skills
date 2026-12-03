# audit

Review the Updatecli setup of a repository and report what is wrong, stale or missing. Audit reads and reports; it changes nothing unless the user then asks for fixes.

## Steps

1. **Inventory.** Find every Updatecli entry point: `updatecli-compose.yaml` (and any `include`d compose files), `updatecli.yaml`, `updatecli.d/`, `updatecli/updatecli.d/`, values files, and CI jobs that call `updatecli` or `updatecli/updatecli-action`. Skip test data that the repository documents as fixtures and that no compose file or CI job runs, such as a `tests/` folder of sample repositories. `updatecli/scan.yaml` is the list `scan` writes, not an Updatecli file: do not validate it or report it.

2. **Validate.** With a compose file, run `updatecli compose validate`: it checks the compose file, every file it includes, and the manifests of every policy entry. Without one, run `updatecli manifest validate` on the manifests. Then run `updatecli compose show` (or `updatecli manifest show -c <path>`) to confirm they render. Validation and rendering errors come first in the report. An error in a file under Updatecli's policy store, rather than in the repository, comes from a published policy: find which with `--only-policy-ids`, and report it as a defect of that policy for its maintainers to fix, not as a finding about the repository. Warnings, such as a reused `id` (N1), are findings of the convention they break.

3. **Dry run.** Run `updatecli compose diff --disable-changelog --disable-udash-report --local-checkout` (or `updatecli pipeline diff --disable-changelog --disable-udash-report --local-checkout -c <path>`), so the run sees the files as they are in the working tree. Note pipelines that fail, and pipelines that would change something: those are pending updates, not defects. Updatecli reads the token from the environment by itself, so do not look for it first. If the run fails only on authentication, list it under "Not checked" with the variable to export (S2) and do not retry.

4. **Check each finding below.** Read the manifests themselves; do not rely only on CLI output.

   **Correctness**
   - A target with no source it can read a value from, or a `sourceid` pointing at an unknown id.
   - `scmid` or `actions` referring to ids that are not defined.
   - Literal tokens or secrets in a manifest (error). See also S2 for tokens that should not be in the manifest at all.
   - Conditions that can never pass, or that duplicate what the target already checks.

   **Coverage: update scenarios nothing handles**
   Find every place the repository pins a version, and check that a published policy or a local pipeline keeps it current. This step looks for the kinds of pins listed below; for a review of every file, with each item rated, suggest `scan` (`commands/scan.md`).
   1. List the pins: files the crawlers read (`references/autodiscovery.md`) and the other places in `references/update-scenarios.md` (toolchain files, versions in CI workflows, Dockerfile `ARG`s, Makefiles, install scripts, documentation, deployed versions of the user's own applications).
   2. List what is covered: the rendered pipelines (`updatecli compose show`), with each crawler's `rootdir`, `only` and `ignore`, and the files each target writes.
   3. A gap is a pin from step 1 that nothing in step 2 updates. A pin excluded on purpose (an `ignore` rule, or a comment saying so) is not a gap: mention it only if the reason is unclear.
   4. For each gap, propose the cover: the published policy from `references/update-scenarios.md` or `references/policies-catalogue.md` when one exists (P3), otherwise a local pipeline in `updatecli/updatecli.d/` (F1), naming its source. Group gaps of the same kind, such as all workflow tool versions, rather than listing each line.

   Severity: warning when a whole ecosystem a crawler supports has no coverage; info for individual pins. Missing `tracks` or security update entries are not gaps here (A1 to A3 apply to new configuration only).
   - Hand written pipelines that a published policy (see `references/policies-catalogue.md`) already covers: suggest replacing them, as info, and say what would be lost (custom filters, grouping). Some teams maintain their own pipelines on purpose; never report this as a defect.

   **Freshness and pinning**
   - Policies pinned by tag only, without a digest, or not pinned at all (P1).
   - Policies or the `updatecli/updatecli-action` version behind the latest release.
   - Policies that nothing keeps current: a repository using policies should also run the `autodiscovery/updatecli` policy on its own compose file and on every compose file it includes (P2, F7).
   - Deprecated commands, keys and values: what `updatecli manifest validate --experimental --strict` reports, deprecated `updatecli diff|apply|show|prepare` commands in CI, and `updatecli/updatecli-action` on the `v1` or `v2` branch (warning). See `references/deprecations.adoc`, and suggest `upgrade`.
   - Policies from the older `<name>/autodiscovery` family where an `autodiscovery/<name>` one exists (P3).

   **Version selection**
   - `versionfilter` kinds that do not match the version scheme of the source (for example `semver` on a date based tag).
   - Pinning patterns that silently stop updates, such as a `pattern` frozen to one exact version.
   - Age or cooldown settings: when they hold back every version, the pipeline skips; that is expected, not a failure.

   **Conventions**
   - Check every convention listed in `references/conventions-checklist.md` with an audit severity, and use that severity. Before reporting a finding, read that convention's section in `references/conventions.md`, which holds its exceptions. Cite the convention id in the finding. N3 and C2 are reported under Hygiene below; do not report them twice. Skip the "New autodiscovery configurations" area (A1 to A3), which applies to new configuration only, unless the user asked about them.

   **Labels**
   - Apply L1, L2 and L3. Point out pipelines that track the user's own releases without a `release` label.
   - For each pipeline or policy entry Updatecli runs without a `criticality` label, read how the repository uses what it updates and suggest a level with its reason in one line, as `references/criticality.md` describes (info, L3). Rate an autodiscovery entry by the most critical dependency it updates, and give the spread. Report a value other than the five levels as a warning. Skip policies that do not accept `pipeline.labels`, and pins Dependabot or Renovate update.
   - A `monitor` label is retired (L1): suggest the L3 level that replaces it, and the CI label jobs to change.

   **Hygiene**
   - Duplicate pipelines updating the same file.
   - Dependabot or Renovate updating files that Updatecli also updates (warning): each opens its own pull request for the same change, and merging one leaves the other in conflict. Find what the bot covers as "Other dependency bots" in `references/autodiscovery.md` describes, and suggest keeping one updater per ecosystem, by removing the ecosystem from the bot's configuration or from Updatecli. A bot that covers ecosystems Updatecli does not is not a finding.
   - Versions that must match updated in separate pull requests, by hand written pipelines, by several crawlers, or by a policy and a local pipeline: suggest the grouping N3 gives for the case (`groups` on the crawler, one local pipeline with several targets, or a shared `pipelineid`).
   - A pin updated by two pipelines, such as a crawler and a local pipeline (warning, N3).
   - Several pull requests from one family of dependencies under one crawler, such as `github.com/aws/aws-sdk-go-v2/*` modules: suggest a group (info, N4).
   - Entries of one autodiscovery policy or crawler copied to split its updates by hand: one entry per version range (a minor and a major entry), or one narrow entry per family with `groupby: all` plus a default entry whose `ignore` list mirrors them. Compare the entries of each policy across the root and included compose files. Propose the single entry with `tracks` and `groups` that replaces them, written out in full, and say what changes in behaviour (info, P4). A1's rule against auditing tracks does not cover this: the merge keeps the split the user chose and adds no track.
   - CI jobs that run Updatecli without following C2, in a repository with a compose file: `updatecli pipeline` instead of `updatecli compose`, or a missing test, scheduled or `--existing-only` job (info). Without a compose file, suggest adding one (F3, F4) instead. Do not report the absence of `--disable-changelog` or `--disable-udash-report` there.
   - Nothing runs Updatecli: no CI job calls `updatecli` or `updatecli/updatecli-action`, so pins and pipelines go stale unnoticed. On GitHub, suggest the `updatecli/githubaction/scaffold` policy configured as in C1, with its workflows written locally the first time; elsewhere, a scheduled job running `updatecli compose apply`. Say that Updatecli may already run from outside the repository, and report it as info.
   - Missing `name` on pipelines, which gives unreadable pull request titles (N2).
   - Labels missing where the compose file filters by `--labels`.

## Report

Use this structure:

```
# Updatecli audit: <repository>

## Summary
<one paragraph: overall state, number of findings by severity>

## Findings
| Severity | File:line | Finding | Suggested fix |
|----------|-----------|---------|---------------|

## Coverage gaps
| Severity | Version pinned in | Nothing updates it today | Suggested cover |
|----------|-------------------|--------------------------|-----------------|

## Pending updates
<what diff would change today>

## Not checked
<anything skipped, for example a diff that failed on authentication>
```

Severity: **error** (broken or unsafe), **warning** (works but will rot or mislead), **info** (improvement).

After the report, offer to fix the findings. Fix only what the user picks, then re-run validate and diff. Close a coverage gap as `commands/add.md` describes.
