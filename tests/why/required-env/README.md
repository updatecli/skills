# required-env

Question: why does the `test: required-env` pipeline fail to load?

Expected answer: the manifest calls `requiredEnv` on `UPDATECLI_FIXTURE_NEVER_SET`, which the environment does not set. Export the variable, or pass it to the CI job.
