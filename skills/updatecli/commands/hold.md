# hold

Stop updating a dependency, or limit which versions it moves to, such as `hold golang.org/x/net`, `hold golangci-lint below 3` or `hold react 19.1.0`. It is the reverse of `add`: the dependency stays covered, but on terms the user chose, written where the next reader sees them.

The argument is the dependency, as the user names it, optionally with the limit. If none is given, ask which one.

Hold edits only Updatecli files, `updatecli/scan.yaml` included, validates them and dry runs them. It never runs `apply`, and never changes the pinned version itself.

## Steps

Read the sections of `references/conventions.md` for the conventions each step cites, not the whole file.

1. **Find the pins and what covers them.** Follow steps 1 and 2 of `commands/why.md`: every file and line that pins the dependency, and the policy entry or local pipeline that updates each one. If nothing covers a pin, there is nothing to hold: say so. If the dependency is held already, by an `ignore` rule, a filter or a cooldown, say which and ask whether to change it.

2. **Settle the kind of hold.** Take it from the request, and ask only what it leaves open:

   | Kind | The user says | The dependency |
   |------|---------------|----------------|
   | Stop | "stop updating X", "freeze X" | Is never updated |
   | Cap | "keep X on major 2", "below 3", "only patch updates" | Moves, but only within a range |
   | Skip | "skip X 1.5.0", "that release is broken" | Moves past one or more given versions |
   | Cooldown | "wait a week before taking new X releases" | Moves to a release once it is old enough |

   Ask for the reason when the request does not give it, and when to revisit the hold, such as a release the user is waiting for. Both go in the comment of step 4.

3. **Pick the lever.** Use the narrowest one that does the job, so the other dependencies of the same crawler keep moving. Query the schema for the crawler's own fields (`references/manifest-basics.md`): they vary by crawler.

   **Crawlers, through an autodiscovery policy or a local manifest.** Pass the settings in `valuesinline.spec` for a policy.
   - Stop: add an `ignore` rule that names the dependency, such as `modules` for `golang` or `packages` for `npm`. A version in the rule is matched against the version pinned today, not the one Updatecli would move to. An empty value stops every update; `"1.4.2"` stops updates only while the pin is at 1.4.2, which suits "stay on this version until we migrate". A rule can never cap.
   - Cap or skip: a crawler-wide `versionfilter` would hold every dependency of the crawler. Instead, add a second entry of the same crawler or policy that covers only this dependency (`only`), with the limit as a `versionfilter`: a range such as `<3.0.0` to cap, `!=1.5.0` to skip. Add an `ignore` rule for it to the first entry, so nothing updates it twice (N3). Give the second entry its own `id` and `pipelineid` (N1). To keep every dependency of the crawler on its current major instead, use `tracks` (A1).
   - Cooldown: set `age.minimum`, such as `7d`, in that second entry, or on the crawler when the user wants it for every dependency. A crawler cannot combine `age` with `vulnerability`.
   - A `golang` rule that lists only `modules` also matches the Go version (see `commands/why.md`): add `path` or `goversion` to it, so the `go` line keeps moving.

   **Local pipelines.** Change the source's `versionfilter`: a range to cap (`<3.0.0`), `!=` to skip, and the source's `age` field when its kind has one. To stop, remove the pipeline, or the targets of this dependency when the pipeline also updates other pins (N3), and say which pins stop moving with it.

   **Other published policies.** Use the values they offer. Read the policy's `values.yaml` first; if none fits, say so, and offer a local pipeline instead (P3).

   **Grouped dependencies (N3, N4).** A dependency in a group moves with the others. Ask whether to hold the whole group, or to take the dependency out of it and hold it alone.

   **Security updates.** A hold also blocks security fixes, unless a separate security entry (A3) still covers the dependency. Leave that entry alone unless the user asks to stop those too, and tell them which way it stands.

4. **Write it.** Put a short comment above the setting with the reason and when to revisit it, such as `# Held below 3: our plugins break on the v3 API. Revisit when they support it.` Keep the file valid YAML before templating (M1), and add a `version` when the setting needs one (M2).

5. **Verify.** Run what step 7 of `commands/add.md` runs, narrowed to the entries you changed: validate, `compose show`, and a dry run. Check two things in the dry run: the held dependency no longer moves past the limit, or skips while the cooldown runs, and the other dependencies of the same crawler still move. Then check `git status`.

6. **Update the scan list.** When `updatecli/scan.yaml` lists the dependency and the hold is a stop, set its `status` to `"excluded"` and its `note` to the reason, so the next scan keeps it. For a cap, skip or cooldown, put the limit in the item's `source.versionfilter`.

## Report

End with: what is held and how (the kind, the lever and the file), what the dry run shows, what the hold costs (security fixes it blocks, other pins that stop with it), and how to lift it: the line to remove or the filter to widen.
