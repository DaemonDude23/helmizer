---
name: publish-release
description: Prepare, merge and publish a helmizer release through GitHub. Use when Codex is asked to cut, ship, publish or release a new helmizer version, open the release PR, or write the GitHub release notes. This workflow pushes branches and publishes artifacts; for local-only edits use prepare-local-release or update-dependencies.
---

# Publish Release

Take a helmizer release from dependency refresh to verified, published artifacts.

## Guardrails

- A request to prepare a PR covers pushing the branch and opening the PR. Merge or dispatch the Release workflow only when the user asked to merge or release.
- Work in a separate git worktree created from `origin/main`. If the main checkout has uncommitted changes, ask whether they belong in the release, and never edit or discard them there.
- Never move or recreate a tag, and do not run `scripts/release.sh`; the Release workflow creates the tag.

## 1. Prepare the PR

1. Choose the version with the user. Use a minor bump when behavior changes.
2. Refresh pins as described in `update-dependencies`. Check upstream versions directly, because open Renovate PRs can be behind.
3. Run `govulncheck` on `origin/main` with the Go version it currently pins, then on the branch. Use the difference for the Security notes.
4. Align version files as described in `prepare-local-release`. Raise `src/VERSION` for a minor or major release.
5. Write the `CHANGELOG.md` section. Lead with behavior changes, and check each claim by running the old and new binaries.
6. Run `pre-commit run --all-files`, the race tests, `nix build .#default`, and both Docker builds for amd64 and arm64. Scan the images with the Trivy version pinned in `release.yaml`.
7. Open the PR. List the Renovate PRs it supersedes.

## 2. Merge and dispatch

1. Wait for `gh pr checks <pr>` to pass and read any review findings.
2. Merge with `gh pr merge <pr> --squash --match-head-commit <sha>`.
3. Run `gh workflow run release.yaml --ref main -f bump=patch`. The planner picks the higher of the bumped last tag and `src/VERSION`, so `patch` is right when the PR raised the baseline. Use `minor` or `major` only when it did not.
4. If the run fails before creating the tag, nothing was published. Fix the cause and dispatch from `main` again.
   - Every image architecture is scanned, so a failure can affect arm64 only. Alpine can publish a package fix for x86_64 days before arm64. Compare the package version in `https://dl-cdn.alpinelinux.org/alpine/v<X.Y>/main/{x86_64,aarch64}/APKINDEX.tar.gz`.
   - If the fix is not out for that architecture yet, wait and retry. Do not suppress the finding unless the user accepts the risk.
5. If the run fails after creating the tag, retry with `gh workflow run release.yaml --ref vX.Y.Z`.

## 3. Write the release notes

The workflow publishes GitHub-generated notes, which only list PR titles. They can also start from the wrong version, because automated patch tags are not on `main`. Once the run succeeds, regenerate them from the previous release and put the changelog section on top:

```bash
tag=vX.Y.Z
previous=vX.Y.Z  # the release before this one
notes=$(mktemp)
git show "$tag:CHANGELOG.md" \
  | awk -v h="## $tag" '$0 == h {on=1; next} on && /^#+ / && !/^###/ {exit} on' > "$notes"
gh api repos/DaemonDude23/helmizer/releases/generate-notes \
  -f tag_name="$tag" -f previous_tag_name="$previous" -q .body >> "$notes"
gh release edit "$tag" --notes-file "$notes"
```

Read the file before the last command and confirm that both parts are present.

## 4. Verify what users get

- `gh release view "$tag"` is not a draft, is marked latest, and has every archive plus `checksums.txt`.
- A downloaded archive matches `checksums.txt`, and its binary prints the new version.
- `ghcr.io/daemondude23/helmizer/helmizer` and `helmizer-helm` serve the same digest for `latest` and `$tag`, and report the new version.
- `nix run "github:DaemonDude23/helmizer/$tag" -- --version` prints the new version.

## 5. Clean up

Close the superseded Renovate PRs with a link to the release PR, if Renovate has not closed them already. Remove the worktree.
