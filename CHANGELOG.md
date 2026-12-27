# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [v2.14.0-v0.2.4] - 2026-12-27

### Changed

- aube from v2.13.0 to v2.14.0, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.14.0)
- `peakimages/alpine` image of the `build` and `node` stages from 3.25.1-builder-v0.2.3 to 3.25.1-builder-v0.2.4

## [v2.13.0-v0.2.3] - 2026-12-20

### Changed

- aube from v2.12.1 to v2.13.0, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.13.0)

## [v2.12.1-v0.2.3] - 2026-12-17

### Changed

- `node` image of the `node26-binary` stage from 26.15.0-alpine3.24 to 26.15.1-alpine3.24, see its [release notes](https://github.com/nodejs/node/releases/tag/v26.15.1)

## [v2.12.1-v0.2.2] - 2026-12-17

### Changed

- aube from v2.11.3 to v2.12.1, see the release notes of [v2.12.0](https://github.com/aubepkg/aube/releases/tag/v2.12.0) and [v2.12.1](https://github.com/aubepkg/aube/releases/tag/v2.12.1)
- `peakimages/alpine` image of the `build` and `node` stages from 3.25.0-builder-v0.2.0 to 3.25.1-builder-v0.2.3
- curl from 8.23.0-r0 to 8.24.0-r0, see its [package](https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/curl)

## [v2.11.3-v0.2.1] - 2026-12-10

### Changed

- `node` image of the `node22-binary` stage from 22.23.5-alpine3.24 to 22.24.0-alpine3.24, see its [release notes](https://github.com/nodejs/node/releases/tag/v22.24.0)
- `node` image of the `node24-binary` stage from 24.23.0-alpine3.24 to 24.24.0-alpine3.24, see its [release notes](https://github.com/nodejs/node/releases/tag/v24.24.0)
- `node` image of the `node26-binary` stage from 26.14.0-alpine3.24 to 26.15.0-alpine3.24, see its [release notes](https://github.com/nodejs/node/releases/tag/v26.15.0)

## [v2.11.3-v0.2.0] - 2026-12-04

### Changed

- Alpine from the 3.24 line to the 3.25 line with its packages, see its [release notes](https://alpinelinux.org/posts/alpine-3.25.0-released/)
- aube from v2.11.2 to v2.11.3, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.11.3)
- Build stage and the base of the Node.js flavors from the official alpine image to the builder variant of [peakimages/alpine](https://github.com/peakimages/alpine)

### Fixed

- Rebuilds giving another image once Alpine updated binutils, which strips the binary, or another package of the build stage, every package the build stage installs is now pinned
- Rebuilds of an older commit giving a different image digest per platform once BuildKit or the Dockerfile frontend released a new version, every commit now pins the exact versions of buildx, BuildKit, the Dockerfile frontend and the SBOM generator it builds with

### Refactored

- Renamed the build argument `GIT_SHA` to `REVISION`

## [v2.11.2-v0.1.1] - 2026-12-03

### Changed

- `node` image of the `node24-binary` stage from 24.22.3-alpine3.24 to 24.23.0-alpine3.24, see its [release notes](https://github.com/nodejs/node/releases/tag/v24.23.0)
- `node` image of the `node26-binary` stage from 26.13.1-alpine3.24 to 26.14.0-alpine3.24, see its [release notes](https://github.com/nodejs/node/releases/tag/v26.14.0)

## [v2.11.2-v0.1.0] - 2026-12-02

### Changed

- aube from v2.11.1 to v2.11.2, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.11.2)

## [v2.11.1-v0.1.0] - 2026-11-29

### Changed

- aube from v2.11.0 to v2.11.1, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.11.1)

## [v2.11.0-v0.1.0] - 2026-11-24

### Changed

- aube from v2.10.1 to v2.11.0, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.11.0)

## [v2.10.1-v0.1.0] - 2026-11-17

### Changed

- aube from v2.10.0 to v2.10.1, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.10.1)

## [v2.10.0-v0.1.0] - 2026-11-12

### Added

- Minimal aube image on `scratch` with the static `aube` binary and `aubr` and `aubx` shortcuts
  - The flavors `node22`, `node24` and `node26` add Node.js 22, 24 and 26, without npm, yarn and corepack
  - The `nonroot` user `65532` is there for a build without root
  - The platforms are `amd64` and `arm64`

