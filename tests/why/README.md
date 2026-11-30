# why fixtures

Small repositories, one per cause in `skills/updatecli/commands/why.md`. They are test data: nothing in `updatecli-compose.yaml` runs them, and `audit` should not report them.

Each folder holds:

- the files a crawler reads, such as `go.mod` or `Cargo.toml`, pinned to versions that newer releases cannot change;
- `pipeline.yaml`, a local manifest with only the crawler under test, and no SCM;
- `expect`: one check per line, `match <regex>` or `nomatch <regex>` against the `updatecli pipeline diff --debug` output, optionally `requires <command>`;
- `README.md`: the question to ask an agent with the skill, and the answer it should give.

Run them all from the repository root:

```sh
sh scripts/test-fixtures.sh
```

The script checks that Updatecli still prints the evidence `why.md` relies on, and that the dry run left every file untouched. To test the skill itself, copy a fixture into an empty folder, ask an agent the question from its `README.md`, and compare the answer.

A new fixture must give the same result whatever gets released upstream: prefer archived modules, impossible filters (`age.minimum: 5200w`, `version: "99.0.0"`) and names that cannot exist.
