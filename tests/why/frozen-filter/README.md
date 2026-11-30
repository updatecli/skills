# frozen-filter

Question: why is `github.com/pkg/errors` stuck at v0.8.0 when v0.9.1 exists?

Expected answer: the `versionfilter` pattern is pinned to `0.8.0`, so no newer version matches. Loosen the pattern.
