# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [v2.11.3-v0.2.0] - 2026-12-04

### Changed

- aube from v2.11.2 to v2.11.3, see its [release notes](https://github.com/aubepkg/aube/releases/tag/v2.11.3)
- alpine image from 3.24.4 to 3.25.0, see its [tags](https://hub.docker.com/_/alpine/tags?name=3.25.0)
- Alpine branch of the packages from v3.24 to v3.25, the branch of the base image
- libstdc++ from 15.2.0-r5 to 15.2.0-r9, see its [package](https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/libstdc++)
- libatomic from 15.2.0-r5 to 15.2.0-r9, see its [package](https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/libatomic)

## [v2.11.2-v0.1.1] - 2026-12-03

### Changed

- node image from 24.22.3-alpine3.24 to 24.23.0-alpine3.24, see its [tags](https://hub.docker.com/_/node/tags?name=24-alpine3.24)
- node image from 26.13.1-alpine3.24 to 26.14.0-alpine3.24, see its [tags](https://hub.docker.com/_/node/tags?name=26-alpine3.24)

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

