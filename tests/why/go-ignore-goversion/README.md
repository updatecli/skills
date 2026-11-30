# go-ignore-goversion

Question: why is the `go 1.17` line of `go.mod` not updated?

Expected answer: the `ignore` rule lists only `modules`, and in Updatecli v0.125.0 such a rule also matches the Go version. Adding `path` or `goversion` to the rule, or a separate `onlygoversion` entry, fixes it.

This case documents an Updatecli bug. When it fails, check whether Updatecli fixed the bug, and if so remove the matching row from `commands/why.md`.
