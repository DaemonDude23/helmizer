**Changelog**

- [2026](#2026)
  - [v0.22.0](#v0220)
  - [v0.21.2](#v0212)
  - [v0.21.1](#v0211)
  - [v0.21.0](#v0210)
  - [v0.20.0](#v0200)
  - [v0.19.2](#v0192)
  - [v0.19.1](#v0191)
  - [v0.19.0](#v0190)
  - [v0.18.0](#v0180)
- [2025](#2025)
  - [v0.17.0](#v0170)
  - [v0.16.0](#v0160)
- [2024](#2024)
  - [v0.15.0](#v0150)

---

# 2026

## v0.22.0

December 18 2026

**Behavior changes**

- `stopOnError` now defaults to `true` when a config omits it, as documented. Previously an omitted value was treated as `false`, so after a failed pre or post command Helmizer skipped the rest of that sequence, still generated the kustomization and exited 0. It now exits with an error. Set `stopOnError: false` or pass `--stop-on-error=false` to keep the old behavior.
- `--stop-on-error` and `--stop-on-error=false` now override the value in the config.

**Fixes**

- `--quiet-helmizer` now suppresses Helmizer's logs, including error messages. Check the exit code to detect failures.

**Security**

- Moved Go from 1.27.3 to 1.27.5 for the module, release binaries, container images and Nix package. This fixes five standard library vulnerabilities that govulncheck reports as reachable from Helmizer: [GO-2026-6859](https://pkg.go.dev/vuln/GO-2026-6859), [GO-2026-7038](https://pkg.go.dev/vuln/GO-2026-7038), [GO-2026-7049](https://pkg.go.dev/vuln/GO-2026-7049), [GO-2026-7051](https://pkg.go.dev/vuln/GO-2026-7051) and [GO-2026-7052](https://pkg.go.dev/vuln/GO-2026-7052).
- Updated the `helmizer-helm` image and GitHub Action to Helm 4.3.3 and Alpine 3.25.1, and built Helm with `golang.org/x/net` v0.65.0.

**Known issue**

- The arm64 `helmizer-helm` image includes busybox 1.38.0-r9, which has [CVE-2026-124747](https://avd.aquasec.com/nvd/cve-2026-124747), a high-severity heap overflow in `wget` when it resumes an FTP download. Alpine has not published the fix for arm64 yet. Helmizer does not use busybox `wget`; until a later release, avoid using it to resume FTP downloads in pre and post commands. The amd64 image has the fix, and the minimal `helmizer` image does not contain busybox.

**Dependencies**

- Bumped `golang.org/x/sys` to v0.51.0 and refreshed all flake inputs. The flake builds Go 1.27.5 from source until nixpkgs ships it, so the first Nix build takes longer.
- Updated govulncheck, GoReleaser, Trivy, the pinned GitHub Actions and the pre-commit hooks.

**Docs**

- Replaced the empty files in the `crds` example with working schemas and documented how to run it.

## v0.21.2

December 1 2026

- Updated the Helm image to Helm 4.3.1 and Alpine 3.24.3, and bumped its `golang.org/x/net` dependency to v0.62.0.
- Refreshed the pinned Go builder image digest, upgraded Dependency Review to v5, and updated CI and pre-commit tooling.

## v0.21.1

October 21 2026

**Security**

- Fixed [CVE-2026-111943](https://pkg.go.dev/vuln/GO-2026-6809) (GO-2026-6809, `crypto/x509`): Go's certificate verification now rejects known compromised intermediate certificates that system trust stores may still accept. The fix ships in Go 1.27.3 (and 1.26.10); `go 1.27.0`-`1.27.2` are affected. govulncheck reported it as reachable from helmizer on Go 1.26.9. The module `go` directive, CI, release and Docker builds (`golang` image pinned by digest) and the Nix build now use Go 1.27.3.

**CI**

- Bumped govulncheck from v1.1.4 to v1.9.0 in the CI, Security and Release workflows; v1.1.4 panics (`unexpected expr: *ast.KeyValueExpr`) when analysing code under Go 1.27.

**Dependencies**

- Bumped `github.com/sirupsen/logrus` to v1.10.2 and `golang.org/x/sys` to v0.49.0.
- Moved the module `go` directive to `1.27.3`, the Go release that fixes GO-2026-6809; the flake now builds with `buildGo127Module` and the dev shells use `go_1_27`. Updated the `nixpkgs` flake input to a revision that ships Go 1.27.3 and refreshed the flake `vendorHash`.
- Bumped pre-commit hooks: `reorder_python_imports` v3.18.0, `black` 26.10.0, and `mirrors-mypy` v2.4.0.

## v0.21.0

October 9 2026

**Breaking**

- The minimal `helmizer` image (`Dockerfile`) now runs as non-root UID/GID `65532`. Mounted output directories must be writable by that UID, or pass `--user` to run as the owner. The `helmizer-helm` image and the GitHub Action are unchanged.

**Security**

- Helm repository index downloads are capped at 32 MiB, so a hostile or broken repository can't exhaust memory during `charts check`.
- Docker base images are pinned by digest and bumped to `golang` 1.26.9 and `alpine` 3.24.2 to pick up fixed high-severity advisories. The Helm image now builds Helm 4.3.0 from a pinned source commit with Go 1.26.9 and `golang.org/x/net` v0.60.0, because the upstream `alpine/helm` binary carried fixable HIGH CVEs, and applies available Alpine package upgrades at build time.
- Docker builds cross-compile natively on the build platform, and a `.dockerignore` limits the build context to the Dockerfiles and `src/`.

**Release Tooling**

- `src/VERSION` is now the single version source: Go embeds it as the fallback version and `flake.nix` reads it. `scripts/release.sh` writes it instead of editing `src/utilities.go` and `flake.nix`.
- The Release workflow plans versions automatically (`scripts/release-plan.py`). It runs monthly, on manual dispatch (patch/minor/major), or on a pushed `v*` tag, and skips when no source, dependency, or image inputs changed. Releases now publish automatically after validation instead of staying as drafts.
- Before publishing, releases run `go vet`, race tests, govulncheck, and a Nix build. Every image architecture is built and Trivy-scanned once, then the exact scanned archives are pushed (`scripts/release-images.sh`), and `latest` is promoted only after the versioned images publish.
- GoReleaser config moved to v2 and now uses GitHub-native release notes, reuses existing drafts on retry, and skips the unsupported `darwin/386` target.

**CI**

- Added a `CI` workflow for pull requests and `main`: gofmt, `go mod tidy` drift, vet, race tests with coverage, cross-builds, govulncheck, actionlint/shellcheck, and a Nix `vendorHash` consistency check. Steps are scoped to the files a PR changes, and the required check still reports on docs-only PRs.
- Added a `Security` workflow: weekly govulncheck, gosec (checksum-verified release binary), and Trivy filesystem scans, plus dependency review on PRs.
- All GitHub Actions are pinned to full commit SHAs.
- Renovate config migrated to current option names, pins digests, groups and auto-merges routine minor/patch/digest updates, keeps major, Go module, and Nix input updates manual, raises vulnerability alerts immediately, and manages the pinned scanner versions in workflows.

**Docs/Tests**

- Added `docs/automation.md` covering CI, maintenance cadence, release behavior, and configuration trust.
- Added Go tests for the index size cap, idempotent generation, dry runs, and stopping at the first failed command, plus Python tests for release planning and image publication.
- Replaced the MD5 comparison in `kustomization.yaml` writes with a direct byte comparison.

## v0.20.0

August 1 2026

**Features**

- Added the `helmizer charts check` subcommand: reads Helmfile state via `helmfile build`, resolves HTTP(S) chart repositories, and reports available chart updates per release with a version policy (`same-major`, `same-minor`, `all`, or `constraint`), a simple risk score, and `table`/`markdown`/`json`/`yaml` output. `--fail-on-update` exits with status 10 for CI gating.
- The earlier experimental `charts diff` and `charts review` subcommands were dropped before release; Helm and Helmfile already cover value/manifest comparison (`helm show values`, `helmfile diff`), so Helmizer stops at surfacing which updates exist.

**Dependencies**

- Updated Go module dependencies, the Nix flake inputs and `vendorHash`, pre-commit hook revisions, Docker base images (`golang` 1.26.5, `alpine` 3.24.1, `alpine/helm` 4.2.3), and GitHub Actions (`actions/checkout@v7`, `actions/setup-go@v7`).

**Docs/Tests**

- Documented `charts check` in the README, refreshed VSCode launch/tasks entries, and added tests for chart version selection, policy constraints, Helmfile chart resolution, and the `charts check` launch configuration.

**Release Tooling**

- Reworked `scripts/release.sh` into two explicit modes: `prepare <version>` on a release branch and `tag <version>` from `main`.
- Fixed the build verification step, which ran `go test ./src/...` from the repo root and always failed because the Go module lives in `src/` with no root `go.mod`. It now runs `(cd src && go test ./...)`; the same correction was applied to the manual steps in `docs/dev.md`.
- Gated the `goreleaser` and `docker` release jobs on a `v*` tag ref. A manual `workflow_dispatch` previously failed GoReleaser (which needs a tag to derive the version) while still pushing Docker images tagged from the branch name and overwriting `latest`. Manual dispatch now runs the test job only.

## v0.19.2

April 17 2026

**Fixes**

- Made release versioning consistent across `helmizer --version`, GoReleaser archives, Docker images, and the Nix flake by stamping builds with `main.version`.
- Committed `flake.lock`, updated the flake to build from the repo root with `modRoot = "src"`, and ignored the local Nix `result` symlink.

**Dependencies**

- Kept the module `go` directive aligned with the Go toolchain currently available in `nixpkgs` (`1.26.1`) while CI and Docker release builds stay on `1.26.2`.
- Verified the direct Go dependencies are already current for this release.

**Docs/Tests**

- Updated README install snippets, container tags, GitHub Action refs, GitLab CI examples, and developer docs for `v0.19.2`.
- Added tests covering version output and `--config-glob` path resolution behavior.

## v0.19.1

April 9 2026

**Fixes**

- Relaxed go.mod so the Nix Flake would function.

## v0.19.0

April 9 2026

**Dependencies**

- Go 1.26.2, `golang.org/x/sys` v0.43.0, `alpine/helm` 4.1.4.

**Fixes**

- Fixed duplicate `SkipPostCommands` reconcile block, nil pointer dereference in `RenameHelmizerKeys`, wrong error variable in `ReadYamlFile`, and `TextFormatter` not applied at TRACE/DEBUG log levels.

**Docs/Misc**

- Added Nix flake for installing via `nix profile install` or NixOS configuration.
- Fixed `Dockerfile.helm` source image reference in README.

---

## [v0.18.0](https://github.com/DaemonDude23/helmizer/releases/tag/v0.18.0)

January 20 2025

**Enhancements**

- Added `buildMetadata`, `helmCharts`, and `labels` support in generated kustomization output, plus examples for each.
- Added `--config-glob` flag so that you don't need to use other recursive tools like `find`.

**Fixes**

- Fixed `labels` typing and the `kustomizationPath` config key so configs load and render correctly.
- Added CA certificates to scratch images for TLS support.

**Docs**

- Updated README configuration examples, `docker` usage, and example lists (including `patchesStrategicMerge` paths).

**Housekeeping**

- Updated CI tooling (checkout `v6`), Go versions (Docker builder + CI to `1.26.1`, module `go` to `1.25`), and release CI now publishes the `helmizer-helm` image.
- Updated pre-commit `mypy` to `v1.19.1` and `diagrams` to `0.25.1`.
- Added VS Code launch entries for `buildMetadata`, `helmCharts`, and `labels` examples.
- Updated examples with latest `cert-manager` chart version.

# 2025

## [v0.17.0](https://github.com/DaemonDude23/helmizer/releases/tag/v0.17.0)

November 4 2025

Just a maintenance release with various dependency updates. No code changes.

**Housekeeping**

- Updated Go to `1.25.3`.
  - Updated Go dependencies.
- Updated Python from `3.12` to `3.13` version and dependencies (just for the diagrams).
- Updated pre-commit hook versions.

## [v0.16.0](https://github.com/DaemonDude23/helmizer/releases/tag/v0.16.0)

February 10 2025

Just a maintenance release with various dependency updates. No code changes.

**Housekeeping**

- Updated Go to `1.23.4`.
  - Updated Go dependencies.
- Added a Dockerfile, testing with docker, and docs for copying helmizer out of a container.
- Removed old Python changelog.
- Removed `asdf` environment variables from `launch.json`.

# 2024

## [v0.15.0](https://github.com/DaemonDude23/helmizer/releases/tag/v0.15.0)

April 27 2024

_Re-written in Golang!_

**Breaking Changes**

- The syntax of the config file is different; now using `camelCase`.

**Enhancements**

- Added the ability to run arbitrary commands (`postCommands`) _after_ rendering the `kustomization.yaml` file.
- Increased speed.
- Easier to install than with **Python**. A smaller file as well.
- Removed some unneeded configuration keys.

**Housekeeping**

- Changed license to **Apache 2.0** since this is a _complete_ rewrite.
- Moved the Python Changelog to its own file.
- Added the use of `helmfile.yaml` in some examples.
- Added a diagram to show an example flow, at least for how I use **helmizer**.
