# Developer Docs

## Local Environment

Use the flake-based dev shell when possible:

```bash
nix develop
```

`nix-shell` still works via `shell.nix`, but `nix develop` is the primary path now that the repo ships a locked flake.

## Go Module and Dependency Updates

```bash
cd ./src/

# See available module updates without fighting the vendor directory
go list -mod=mod -m -u all

# Apply updates when needed
go get -u ./...
go mod tidy
```

## Build and Test

```bash
cd ./src/
go test ./...
go build -ldflags="-X main.version=0.22.0" -o ../build/test/helmizer .
```

Build the flake package exactly the way Nix users will consume it:

```bash
mkdir -p ./build/nix
nix build .#default --out-link ./build/nix/helmizer
./build/nix/helmizer/bin/helmizer --version
```

If built on **NixOS**, you can override the interpreter so it'll work on a conventional Linux Distribution:

```bash
patchelf --set-interpreter /lib64/ld-linux-x86-64.so.2 ../build/test/helmizer
```

## Delete All Kustomization Files

Use this when testing regeneration across the examples:

```bash
find . -type f -name kustomization.yaml -exec rm -f '{}' \;
./build/test/helmizer --config-glob "**/helmizer.yaml"
```

## Release Flow

The Release workflow builds, scans, tags and publishes everything. It runs monthly, or on demand:

1. Open a PR that updates `CHANGELOG.md` and, for a minor or major release, raises `src/VERSION`.
2. Merge it once the checks pass.
3. Dispatch the workflow from `main`:

   ```bash
   gh workflow run release.yaml --ref main -f bump=patch
   ```

   The version is the higher of the bumped last tag and `src/VERSION`, so `patch` also works when the PR raised `src/VERSION`.

4. Add the changelog section to the top of the generated GitHub release notes.

If a run fails after the tag exists, dispatch it again with `--ref vX.Y.Z`. Do not move the tag. See [automation.md](automation.md) for how planning, scanning and publishing work, and `.claude/skills/publish-release/SKILL.md` for the full checklist.

`scripts/release.sh` is the legacy path. It commits and pushes, and the tag it pushes triggers the same workflow.
