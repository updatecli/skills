# Criticality

How much a project depends on a value Updatecli keeps current, written as the `criticality` label of its pipeline (L3 in `references/conventions.md`) and as the `rating` of a `scan` item (`commands/scan.md`).

No standard rates a dependency for one project. Scores such as the OpenSSF criticality score rate the upstream project the same way for every user, and the scales that are set per consumer rate systems or vulnerabilities. The scale below reuses the five words of the [CVSS qualitative severity scale](https://www.first.org/cvss/v4.0/specification-document) because readers know them, but it is not a vulnerability score: it says what breaks in this repository when the value goes stale or its update breaks. The same library can be `critical` in one repository and `medium` in another; never copy a level from another repository.

## Levels

Write the level in lowercase, quoted: `criticality: "high"`.

| Level | What happens when the value goes stale or its update breaks | Examples |
|-------|-------------------------------------------------------------|----------|
| `critical` | Security exposure or production outage | Cryptography, authentication or TLS libraries in shipped code; production base images and runtimes, end-of-life ones especially; checksums that guard a download; deployed versions of the user's own applications; authentication or TLS endpoints |
| `high` | The shipped product loses a feature, the build, release or CI breaks, or versions drift apart | Libraries imported across the shipped code, deployed chart dependencies, toolchains pinned in several files, CI tools and actions, deprecated API versions |
| `medium` | Developer tooling or optional code falls behind | Linters, formatters, dev-only images, test-only libraries, a library used by one optional module |
| `low` | Documentation that readers copy from goes wrong | Install commands, versions quoted in the README, example configurations |
| `none` | Nothing breaks | Copyright years, badges, links in a changelog |

## Rating a value

Start from the row the value matches, then read how the repository uses it, and move it one level up or down on what you find. Give the reason in one line, naming the evidence, such as "only imported by `internal/export`, an optional command".

- **Where it runs.** Shipped or deployed code rates higher than build, CI, test or development use. The repository says which: the dependency groups of its package manifest (runtime against dev or test), imports found only in test files, the final stage of a Dockerfile against a builder stage, a tool called only from a release job.
- **What it touches.** Code on the path of untrusted input, authentication, cryptography, network exposure or stored data raises the level.
- **How widely it is used.** Count the packages or files that import it. One import in an optional module lowers the level; imports across the codebase raise it.
- **Whether the product rests on it.** The runtime, base image or framework everything else runs on rates higher than a leaf utility that is easy to replace.

A security updates entry (A3) is at least `high`: it exists to ship fixes.

## Autodiscovery entries

An autodiscovery entry copies its labels onto every pipeline it generates, and its `groups` and `tracks` cannot carry labels of their own. Rate the entry by the most critical dependency it updates, and name it with the spread of the others, such as "critical (golang.org/x/crypto); others medium to high". When the spread is wide, a separate entry with its own label is possible, since P4 allows entries whose labels differ on purpose; mention it as an option, never as a finding.

## Selecting pipelines by level

`--labels criticality:critical` on `updatecli compose` or `updatecli pipeline` runs only the pipelines at that level. `--labels` keeps one value per key: `--labels criticality:critical,criticality:high`, or the flag given twice, selects only the last value. Select several levels with one run, CI job or matrix leg per level. Udash shows the label on each pipeline.

## Older scans

A `scan.yaml` written before this scale has a numeric `rating` from 1 to 5. Convert it one to one: 5 is `critical`, 4 `high`, 3 `medium`, 2 `low`, 1 `none`.
