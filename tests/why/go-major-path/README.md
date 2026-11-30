# go-major-path

Question: why is `github.com/urfave/cli/v2` not updated to v3, even with a `majoronly` filter?

Expected answer: v3 is a new module path, `github.com/urfave/cli/v3`. The crawler updates within the path it finds, so the move to v3 is a manual migration.
