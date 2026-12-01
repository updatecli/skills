Fix #XXX

<!-- Describe the changes introduced by this pull request, and cite the convention ids it adds or changes (F1, S3, …) -->

## Test

<!-- Name the repositories and the agents you tried the change with -->

To test this pull request, you can run the following commands:

```shell
sh scripts/check-portability.sh
sh scripts/check-conventions.sh
```

<!-- Then ask an agent with this skill installed to "set up Updatecli in this repository" (init) or "audit my Updatecli configuration" (audit) -->

If you changed `commands/why.md` or `commands/upgrade.md`:

```shell
sh scripts/test-fixtures.sh
```

If you changed `updatecli-compose.yaml` or `updatecli/`:

```shell
updatecli compose diff --disable-changelog
```

## Additional Information

### Checklist

- [ ] `sh scripts/check-portability.sh` prints `portability: ok`, and `sh scripts/check-conventions.sh` prints `conventions: ok`.
- [ ] I checked claims about Updatecli against the CLI, the JSON schemas or the Updatecli source.
- [ ] <!-- If applicable,--> `init` writes files that follow the conventions and pass `updatecli manifest validate`, and `audit` cites the right convention ids.
- [ ] <!-- If applicable,--> New conventions take the next free id of their area; no id is renumbered or reused.
- [ ] I did not edit `references/policies-catalogue.md` or `references/schemas/`, and did not bump the version.

### Tradeoff

<!-- Please describe, if any, the tradeoffs that you found acceptable in this pull request -->

### Potential improvement

<!-- Please describe, if any, potential improvement that you are envisioning -->
