# scan

Read every file of a repository, find every value that will go stale, and rate how much it matters. Use it to see what is left to automate after `init`, or to plan advanced update scenarios that no crawler finds. `audit` checks the Updatecli files themselves; `scan` checks the rest of the repository.

Scan writes one file, `updatecli/scan.yaml`, and changes nothing else. Covering an item is the job of `add`, which reads that file.

## Steps

1. **Check the starting point.** Scan works with or without Updatecli files. If the repository has a compose file, render it with `updatecli compose show` and note what each crawler, policy entry and local pipeline updates: each crawler's `rootdir`, `only` and `ignore`, and the files each target writes, as step 2 of `commands/why.md` does. Without a compose file, nothing is covered yet. If `updatecli/scan.yaml` already exists, read it: step 7 keeps the user's decisions from it.

2. **List the files.** Run `git ls-files` from the repository root, so that every path is relative to it and ignored files are left out. Skip binaries, vendored and generated code, lock files (their crawler or tool rewrites them), and test data that the repository documents as fixtures and that no compose file or CI job runs. On a large repository, say how many files are left and offer to narrow the scan to some folders before you read them.

3. **Find the items.** Read each file and record every value that can go stale:
   - **Versions:** languages and toolchains, tools, container images, CI actions, packages, Helm charts, Terraform providers and modules, API and schema versions, deployed versions of the user's own applications.
   - **Values that move with a version:** checksums, download URLs that embed a version, image digests, compatibility or support matrices, minimum versions quoted in documentation.
   - **Other time-sensitive values:** copyright years, end-of-life or support dates, deprecated API versions such as a Kubernetes `apiVersion`, links and endpoints that may move.

   Pins that must change together form one item (N3): the same tool pinned in a workflow, a Dockerfile `ARG`, a Makefile and the README is one item with four pins, and a version with its checksum is one item too. A pin of the same tool in a component that moves on its own is a separate item. For each pin, note how a target would find the value and how its format differs from the source's, such as a `v` prefix; step 7 says where to record them.

4. **Mark what is covered.** An item whose every pin a crawler, policy entry or local pipeline already updates is `covered`; give the pipeline or entry id. A pin left out on purpose, by an `ignore` rule or a comment saying so, is `excluded`. Collapse each crawler's files into one covered item, such as "go.mod: 42 modules, autodiscovery/golang", since the crawler already updates each dependency on its own. A pin that Dependabot or Renovate updates is `covered` too, with `covered_by` set to `"dependabot"` or `"renovate"` (see "Other dependency bots" in `references/autodiscovery.md`); when Updatecli also updates it, say so in the report, as `audit` does.

5. **Name the source.** For each item that is not covered, say where a newer value comes from:
   - a published policy, when `references/update-scenarios.md` or `references/policies-catalogue.md` lists one (P3);
   - otherwise an Updatecli source kind with what it needs, such as `githubrelease` with the owner and repository, `dockerimage`, `helmchart`, `golang`, `json` reading a release feed, or `shell` running a command. `references/update-scenarios.md` lists the usual source for each kind of pin. Check that the kind exists in `references/schemas/manifest.json` (see `references/manifest-basics.md`).

   Also note which versions the pins accept, when they suggest a limit such as a major version the project stays on.

   When you cannot tell the source, such as an internal service, a private registry or a vendor that publishes no feed, set the kind to `unknown` and write the question you need answered. When no source can give the value, such as a link to check or a date someone decides, the item is `report-only`. Once you have them all, ask the questions in a single message and record the answers.

6. **Rate each item from 1 to 5**, by what happens when the value goes stale:

   | Rating | Meaning | Examples |
   |--------|---------|----------|
   | 5 | Critical: security exposure or production breakage | End-of-life runtimes and base images, deployed versions of the user's own applications, checksums that guard a download, authentication or TLS endpoints |
   | 4 | High: the build or CI breaks, or versions drift apart | Toolchains pinned in several files, CI tools and actions, deprecated API versions |
   | 3 | Medium: developer tooling falls behind | Linters, formatters, dev-only images |
   | 2 | Low: documentation readers copy from | Install commands, versions quoted in the README, example configurations |
   | 1 | Minor: cosmetic | Copyright years, badges, links in a changelog |

   Raise or lower a rating when the repository says so, such as a tool that only runs in a release job, and give the reason in one line. Covered items keep a rating, but the report ranks only what is left to do.

7. **Save the list** to `updatecli/scan.yaml`, always that path, so that `add` and later scans find it. It sits outside `updatecli.d`, so Updatecli never loads it as a manifest (F1, F2). Create the `updatecli/` folder if it is missing. Replace the previous scan, but carry over from it, by `id`: the `excluded` status and `note` of items the user excluded, their answers to source questions, and each item's `first_seen` date.

   Give each item an `id` in kebab-case, unique in the file and stable from one scan to the next: `add` uses it as the `pipelineid` of the cover. Quote every string, since nothing in the skill's requirements can parse YAML to check the file, and read the file back once after writing it.

   ```yaml
   scanned_at: "2026-12-02"
   commit: "320108d"
   items:
     - id: "go-toolchain"
       what: "Go toolchain"
       pins:
         - path: ".github/workflows/ci.yaml"
           line: 42
           value: "v1.22.3"
           target:
             kind: "yaml"
             key: "$.jobs.build.steps[1].with.go-version"
           transformers:
             - addprefix: "v"
         - path: "Dockerfile"
           line: 1
           value: "1.22.3"
           target:
             kind: "dockerfile"
             keyword: "ARG"
             matcher: "GO_VERSION"
       source:
         kind: "golang"
         hint: "latest Go release"
         versionfilter:
           kind: "semver"
           pattern: "~1.22"
       cover: "local"
       question: ""
       status: "uncovered"
       covered_by: ""
       note: ""
       first_seen: "2026-12-02"
       rating: 4
       reason: "CI and the image build with different Go versions"
   ```

   - `commit` is `git rev-parse --short HEAD` at scan time; `add` compares it with the current one.
   - `pins` paths are relative to the repository root. `line` is where the value was at scan time and moves with every edit. `target` says how a pipeline finds the value whatever its line: the target kind, then the fields that locate the value, named as in that target's spec, such as `key` for `yaml`, `json` and `toml`, `keyword` and `matcher` from the `instruction` of `dockerfile`, or `matchpattern` for `file`. Check the fields in the schema (`references/manifest-basics.md`).
   - `transformers` turn the source's value into the pin's, in Updatecli's transformer syntax, such as `trimprefix` or `addprefix`. Leave it out when the pin holds the value as the source returns it.
   - `source.versionfilter` is the limit the pins imply, such as a major or minor version the project stays on. Leave it out when any newer version fits.
   - `cover` is the published policy that covers every pin, such as `golangci-lint/githubaction`, or `local` for a local pipeline, including when a policy reaches only some of the pins (N3).
   - `status` is `uncovered`, `covered`, `excluded` or `report-only`. `covered_by` holds the pipeline or entry id of a covered item.
   - `note` holds the user's reason for an `excluded` item, so the next scan neither asks again nor loses it, and is empty otherwise.
   - `first_seen` is the date of the first scan that found the item, so reviewers can see how long a gap has stayed open.
   - `question` holds what you asked when the source kind is `unknown`, and is empty otherwise. Write the answer into `source` once the user gives it.

   Tell the user the file is a working list: committing it is their choice, and a committed scan shows reviewers what is left to cover.

## Report

Sort by rating, highest first, then by path:

```
# Updatecli scan: <repository>

## Summary
<files read and skipped, items by rating and status, path of the saved list>

## To cover
| Id | Rating | Pinned in | What | Source | Why it matters |
|----|--------|-----------|------|--------|----------------|

## Report only
<items no Updatecli source can update, with what to check by hand>

## Already covered
<one line per crawler, policy entry or local pipeline>

## Questions
<unknown sources still waiting for an answer>
```

Then offer to cover the `uncovered` items at the highest rating that has some, starting at 5, by id, such as "add go-toolchain". Once that rating has none left, offer the next one down, until every rating is done. Follow `commands/add.md` for each item the user picks, or `commands/init.md` first when the repository has no compose file.
