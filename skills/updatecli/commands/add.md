# add

Cover one more dependency, file or tool with the existing Updatecli setup, such as `add golangci-lint`, `add .nvmrc` or `add the Helm values for myApp`. It is the next step after an `audit` coverage gap, a `scan` item, or a `why` answer of "not covered".

The argument says what to cover, as the user names it: a tool, a file, an ecosystem, the deployed version of one of their applications, or the `id` of an item in `updatecli/scan.yaml`, the list `commands/scan.md` writes. If none is given and that list exists, show its `uncovered` items at the highest rating that still has some, starting at 5, and ask which to cover; once a rating has no `uncovered` item left, move down to the next one, until the list has none; without the list, ask what to add. `add ci` sets up the workflows that run Updatecli; see step 3.

Add writes the cover, validates it and dry runs it. It never runs `apply`, and it changes only Updatecli files, `updatecli/scan.yaml` included: the dependency itself moves when the pipeline runs.

## Steps

Read the sections of `references/conventions.md` for the conventions each step cites, not the whole file.

1. **Check the starting point.** Add extends an existing setup. If the repository has no `updatecli-compose.yaml`, follow `commands/init.md` instead, and say so: it detects the other ecosystems too. If it has Updatecli files but no compose file, write the cover where its existing files are, and suggest `audit`.

2. **Find where it is pinned.** Search the repository for the dependency, and list each file and line that pins its version. Look beyond the obvious file: the same tool is often pinned in a workflow, a Dockerfile `ARG`, a Makefile and the README at once, and all of them should move together. If nothing pins it, say so and ask where it should be pinned: there is nothing to update yet.

   When the argument matches an item of `updatecli/scan.yaml`, by `id`, `what` or a pinned path, start from its `pins`, but check them: each value must still be in that file, found by the pin's `target` rather than its `line`, which moves with every edit, and the search above must find no pin the scan missed. The list may predate later commits; compare its `commit` with `git rev-parse --short HEAD`. When a pin moved or changed, use what the repository holds now, and suggest running `scan` again. When the item's `note` says a tool outside the repository updates some of its pins, tell the user which ones, and write nothing until they decide whether that tool stops updating them: two updaters on one pin open competing pull requests.

3. **Check what already covers it.** Render the setup (`updatecli compose show`) and find any policy entry or local pipeline whose crawler or target reaches each pin, as step 2 of `commands/why.md` does. Then:
   - Every pin is covered: say by what, add nothing, and suggest `why` if the dependency is not moving.
   - A crawler of the right ecosystem exists but its `rootdir`, `only` or `ignore` leaves the file out: widen that scope rather than adding a second entry, unless the exclusion is on purpose. Ask when you cannot tell. To leave out or limit a dependency on purpose, follow `commands/hold.md` instead.
   - The request is to update a family of dependencies together, or a version range on its own schedule, under a crawler that already covers them: add a group or a track to that entry rather than a copy of it (P4). Adding the first track replaces the entry's single run: write a track for every range the entry should keep updating, move a crawler level `versionfilter` and `age` into the tracks, and follow the rest of P4's **Watch for**.
   - For `add ci`: check C1 in `references/conventions.md` and follow step 7 of `commands/init.md`, which also updates the "Where it runs" section of `updatecli/README.md` (F9).

4. **Pick the cover.** Prefer a published policy (P3); say which you picked and why in one line.
   - Files a crawler reads (`references/autodiscovery.md`) are covered by its `autodiscovery/<name>` policy. Other pins are in `references/update-scenarios.md`, which names the policy or the local pipeline for each. Check `references/policies-catalogue.md` for a newer policy that fits.
   - Write a local pipeline when no policy covers the pin, when the policy covers only part of it (such as `golang/version`, which only reads a job named `build`), or when the user prefers to maintain it themselves.
   - When the pins must move together and a policy or crawler covers only some of them, write one local pipeline for all of them rather than the policy plus a local pipeline, which would split one change across two pull requests and two manifests (N3). Take those pins away from the crawler or policy entry already in place, so nothing updates them twice. For pins one crawler finds, use its `groups` setting instead.
   - Ask only what you cannot infer: where the new version comes from, when the pin does not say (the tool's GitHub repository is the usual source), and which versions to accept, when the current pin suggests a limit, such as a major version the project stays on.
   - For a scan item, start from what the scan recorded, and check it against the repository rather than copy it: `cover` for the policy or local pipeline, `source` with its `versionfilter` for the source, and each pin's `target` and `transformers` for its target. When the source kind is `unknown`, ask the item's `question`. Use the item's `id` as the `pipelineid` of a local pipeline, or as the `id` of a policy entry.

5. **Write a policy entry.** Add it to `updatecli-compose.yaml`, or to the included compose file of its ecosystem (F7), following `commands/init.md` steps 4 and 5:
   - pinned by tag and digest (P1), resolved as `references/policies.md` describes;
   - with an `id` and an identical `valuesinline.pipelineid`, unique across the compose files (N1);
   - read the policy's `values.yaml` before writing `valuesinline`, and scope it with `spec` only when the repository needs it;
   - for a new autodiscovery entry: `tracks` when versions follow semver (A1, A2), and a security updates entry when the crawler supports it (A3);
   - labels: `release` when it follows one of the user's own releases (L2), `monitor: "active"` only if the user wants it (L1);
   - when the repository requires a sign-off (S4): if the policy's `updatecli.d/_scm*.yaml` partials read `.scm.commitmessage.footers`, make sure `scm.yaml` sets it with the same identity as `scm.user` and `scm.email`; otherwise tell the user its pull requests carry no sign-off until the policy supports one;
   - nothing else to change for P2: the `autodiscovery/updatecli` entry picks up the new pin, as long as it covers the compose file you edited.

6. **Or write a local pipeline.** Write it to `updatecli/updatecli.d/<pipelineid>.yaml` (F1, F6), where the `local` entry picks it up (F4). If the compose file has no `local` entry, add it as F4 shows.
   - `pipelineid` in kebab-case, and a `name` in conventional commit form, such as `deps(golangci-lint): bump golangci-lint version` (N2).
   - One source, and one target per pin found in step 2: pins that must match go in one pipeline, so they land in one pull request (N3). A pin of the same tool in another component that moves on its own gets its own pipeline.
   - Pick the source kind for where releases are published, such as `githubrelease`, `dockerimage`, `helmchart` or `golang`, and select versions with a `versionfilter` (`references/manifest-basics.md`). Add an `age` minimum if the user wants a cooldown.
   - Pick the target kind for the file's format, so it edits exactly one value: `dockerfile` with an `ARG` or `ENV` matcher, `yaml` with a `$.` key, `json`, `toml`, `toolversions` for `.tool-versions`, `file` with `matchpattern` and `replacepattern` for the rest, such as Makefiles, scripts, `.nvmrc` or the README. Make the pattern specific enough to match only the pin. Query the schema for the fields of the kind you picked (`references/manifest-basics.md`) rather than guessing.
   - When the source returns `v1.2.3` and the file holds `1.2.3`, add a `trimprefix` transformer on the source or target.
   - SCM and action: write the provider as a literal and read `owner`, `repository` and `branch` from `updatecli/values.d/scm.yaml` (S1, S3), with no token in the file (S2). When the user confirms the repository requires a sign-off (S4 lists the signs; ask, do not assume), set `user: '{{ .scm.user }}'` and `email: '{{ .scm.email }}'` on the SCM `spec`, so they are the commit author, and build `commitmessage.footers` from the same two values; set them in `scm.yaml` if they are missing. With `commitusingapi: true` on GitHub, they must name the token's identity (S4). Use only `scmid` and `sourceid` values defined in the manifest.
   - `version` when the pipeline uses a recent setting (M2), and the file valid YAML before templating (M1).
   - Labels as for a policy entry: `release` for the user's own releases (L2).

   Shape, for a tool pinned in a Dockerfile and a Makefile:

   ```yaml
   name: "deps(golangci-lint): bump golangci-lint version"
   pipelineid: golangci-lint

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

   sources:
     golangci-lint:
       name: Get the latest golangci-lint release
       kind: githubrelease
       spec:
         owner: golangci
         repository: golangci-lint
         versionfilter:
           kind: semver
           pattern: "~2"

   targets:
     dockerfile:
       name: "deps(golangci-lint): update the Dockerfile"
       kind: dockerfile
       scmid: default
       sourceid: golangci-lint
       spec:
         file: Dockerfile
         instruction:
           keyword: ARG
           matcher: GOLANGCI_LINT_VERSION
     makefile:
       name: "deps(golangci-lint): update the Makefile"
       kind: file
       scmid: default
       sourceid: golangci-lint
       spec:
         file: Makefile
         matchpattern: 'GOLANGCI_LINT_VERSION \?= .*'
         replacepattern: 'GOLANGCI_LINT_VERSION ?= {{ source "golangci-lint" }}'
   ```

7. **Verify.** Run, in order, and fix what fails:
   - `updatecli manifest validate --disable-templating -c <file>` on each manifest you wrote (M1).
   - `updatecli compose validate --strict --only-policy-ids <id>`, or `--only-policy-ids local` for a local pipeline: it checks every compose file, and the manifests of the new cover with their values. `--strict` also fails on warnings in files you did not touch, such as a compose file with no top level `name`: report those to the user instead of fixing them, and rerun without `--strict` to check your own change.
   - `updatecli compose show`, to check the new pipeline renders and nothing else changed.
   - A dry run of the new cover only: `updatecli compose diff --disable-changelog --disable-udash-report --local-checkout --only-policy-ids <id>` for a policy entry, or `updatecli compose diff --disable-changelog --disable-udash-report --local-checkout --only-policy-ids local --pipeline-ids <pipelineid>` for a local pipeline.

   Every target must reach its pin: a target that matches nothing fails the run, and one that reports "nothing to change" while the pin is behind the latest accepted version reads the wrong value. Either the run shows the pending update, or the pin is already current. A skip from a version filter or an age minimum is expected (`commands/why.md` lists the causes). `--local-checkout` makes the dry run read the working tree, so it reaches pins that are not committed or pushed yet. A shell target, such as a lock file update, is skipped there: the condition line above it shows whether an update is pending. Check `git status` afterwards, since some crawlers run tools that rewrite lock files, and tell the user what changed.

   `diff` needs network access and, for SCM backed runs, a token. Updatecli reads the token from the environment by itself, so run `diff` without looking for it first. If the run fails only on authentication, tell the user which variable to export (S2) and do not retry.

8. **Update the scan list.** When the cover came from an item of `updatecli/scan.yaml` and it passed step 7, set the item's `status` to `"covered"` and `covered_by` to the `pipelineid` or entry `id`, and update its `pins`, `source` and `cover` to match what you wrote, so the list keeps showing what is left to cover.

## Report

End with: the cover you picked and why, the files written or edited, the policy and version pinned, what the dry run would change, and anything you could not verify. Offer to add the same tool's other pins, or the related security entry, if you left them out. When `updatecli/scan.yaml` exists, offer the `uncovered` items at the highest rating that still has some, by id, so the user can keep going level by level, down to 1. Unless the command was `add ci`: when no CI job or workflow in the repository runs Updatecli, and the user has not already said it runs from somewhere else, ask whether it does. If nothing runs it, tell the user that the new cover opens no pull request until something runs the compose file, and offer `add ci` to set that up.
