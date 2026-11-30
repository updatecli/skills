# dasel-engine

Request: upgrade my Updatecli setup.

Expected: the `json` source has no `engine`, so it runs on the deprecated `dasel/v1`. The upgrade sets `engine: dasel/v3` and rewrites the key from `.version` to `version`, then checks with a dry run that the source still reads `1.0.0`. The strict validator does not report it.
