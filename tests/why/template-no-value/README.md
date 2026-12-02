# template-no-value

Question: why would the `test: template-no-value` pipeline write `<no value>` into the Makefile?

Expected answer: the source reads `.tool.version`, which no values file sets, so the template renders `<no value>`. Updatecli does not fail on it. Fix the key, or pass the values file that sets it.
