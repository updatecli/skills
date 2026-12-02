# target-no-match

Question: why does the `test: target-no-match` pipeline fail?

Expected answer: the target's `matchpattern` is `TOOL_VERSION=.*`, but the Makefile writes `TOOL_VERSION ?= 1.0.0`, so no line matches. Fix the pattern against the file as it is now.
