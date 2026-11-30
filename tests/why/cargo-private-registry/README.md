# cargo-private-registry

Question: why is `updatecli-fixture-private-crate` not updated?

Expected answer: the crate comes from the `private` registry declared in `.cargo/config.toml`, which the `cargo` crawler does not read. It looks the crate up on crates.io and finds nothing. Set `registries.private` on the crawler.
