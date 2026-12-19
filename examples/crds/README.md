# CRD paths

Helmizer walks the directories listed under `kustomize.crds` and adds the files
it finds to the generated Kustomize `crds` list. The paths in `helmizer.yaml`
are relative to that file.

Kustomize reads OpenAPI definitions from `crds`. The two files in this example
map the custom resource types `Widget` and `Gadget` to their schemas. To include
a Kubernetes `CustomResourceDefinition` manifest in the output, list it under
`kustomize.resources`.

From the repository root, regenerate `kustomization.yaml` with the Helmizer
CLI:

```sh
helmizer ./examples/crds/helmizer.yaml
```

Then validate the generated Kustomize output:

```sh
kubectl kustomize examples/crds
```

The command exits successfully with empty output because this example contains
schema definitions only.
