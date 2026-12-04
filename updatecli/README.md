# Updatecli

Updatecli keeps this repository up to date. `updatecli-compose.yaml` at the root lists what it runs, published policies and the pipelines in `updatecli/updatecli.d/`, and `updatecli/values.d/scm.yaml` says where changes land. GitHub workflows run it and open pull requests. To learn more, see the [introduction](https://www.updatecli.io/docs/prologue/introduction/).

## Install

Follow the [installation guide](https://www.updatecli.io/docs/prologue/installation/), then check it with `updatecli version`. Use at least the release named by `metadata.updatecli-version` in `skills/updatecli/SKILL.md`.

## Requirements

Export `UPDATECLI_GITHUB_TOKEN`, or `GITHUB_TOKEN`, with a token that can read the repository; `apply` also needs write access, and the `workflow` scope for the pipelines that edit `.github/workflows`. Never write the token in a file.

## Run it

```sh
updatecli compose validate --strict   # check the files
updatecli compose show                # print the manifests as Updatecli renders them
updatecli compose diff                # dry run: changes nothing
updatecli compose diff --only-policy-ids local   # only the pipelines in updatecli/updatecli.d/
updatecli compose diff --pipeline-ids <id>       # one pipeline, by its pipelineid
updatecli compose diff --labels monitor:active   # the pipelines the update workflow watches closely
updatecli compose diff --local-checkout --debug  # use the working tree, with detailed logs
updatecli compose apply               # push branches and open pull requests
```

## Target your fork

`apply` pushes to the repository named in `updatecli/values.d/scm.yaml`, which is `updatecli/skills`. Before running it, point the setup at your fork, and do not commit the change:

```yaml
scm:
  owner: <your-account>
  repository: <your-fork>
  branch: <your-branch>
```
