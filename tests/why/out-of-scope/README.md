# out-of-scope

Question: why is `github.com/pkg/errors` in `vendor/tool/go.mod` not updated?

Expected answer: the file is matched by the crawler's `ignore` rule `vendor/*/go.mod`. Widen the scope if the exclusion is not on purpose.
