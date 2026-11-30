# version-minimum

Question: why does this pipeline never update anything?

Expected answer: its `version` asks for a newer Updatecli than the one installed (M2), so Updatecli skips it. Upgrade Updatecli, CI included.
