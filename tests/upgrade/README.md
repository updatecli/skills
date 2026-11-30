# upgrade fixtures

Small repositories, one per deprecated form the `upgrade` command handles (`skills/updatecli/commands/upgrade.md`). They are test data: nothing in `updatecli-compose.yaml` runs them.

Each folder holds the deprecated files, a `README.md` with the request and the result to expect, and, when an Updatecli command reports the form, an `expect` file. Its `run` line names that command, and its `match` lines the warning it must print. `sh scripts/test-fixtures.sh` checks them, so a change in what Updatecli reports shows up as a failure.

Fixtures without `expect` cover forms no Updatecli command reports, such as `commitmessage.title` or deprecated commands in CI: test them by asking an agent.
