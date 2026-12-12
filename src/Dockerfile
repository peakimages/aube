# syntax=docker/dockerfile:1.29.0@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# https://github.com/moby/buildkit/releases/tag/dockerfile%2F1.29.0

# Set by scripts/check-upstream.sh
ARG AUBE_VERSION=2.11.3

# Dependencies
# https://hub.docker.com/r/peakimages/alpine/tags?name=3.25.0-builder-v0.2.1
ARG BASE_IMAGE=peakimages/alpine:3.25.0-builder-v0.2.1@sha256:9b0576a10e0894a69605a64c018b1b3186e779ae592959b69beae22e730419fc
ARG DISTRO=alpine-3.25
# https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/libstdc++
ARG LIBSTDCXX_VERSION=15.2.0-r9
# https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/libatomic
ARG LIBATOMIC_VERSION=15.2.0-r9
# https://hub.docker.com/_/node/tags?name=22-alpine3.24
# https://github.com/nodejs/node/releases/tag/v22.24.0
ARG NODE_22=22.24.0-alpine3.24@sha256:c61d3350ca158f233d0089b94230c2225bbad04cf25d7c7b9f7dd1a113ff8a75
# https://hub.docker.com/_/node/tags?name=24-alpine3.24
# https://github.com/nodejs/node/releases/tag/v24.24.0
ARG NODE_24=24.24.0-alpine3.24@sha256:0a86784c21bbebb1d901d01fcfb06659da580c0d7e81a712d93e4fa2fb3a89f0
# https://hub.docker.com/_/node/tags?name=26-alpine3.24
# https://github.com/nodejs/node/releases/tag/v26.15.0
ARG NODE_26=26.15.0-alpine3.24@sha256:5ad993aa6dbdfde1ee44f2e9d3cfba127e9985815965d4269b7ade77b54a8392
# https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/binutils
ARG BINUTILS_VERSION=2.45.1-r1
# https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/curl
ARG CURL_VERSION=8.23.0-r0
# https://pkgs.alpinelinux.org/package/v3.25/main/x86_64/jq
ARG JQ_VERSION=1.8.2-r0

# Set by the build workflow
ARG IMAGE_VERSION
ARG SOURCE_DATE_EPOCH
ARG CREATED
ARG REVISION

FROM ${BASE_IMAGE} AS build

ARG AUBE_VERSION
ARG TARGETPLATFORM
ARG BINUTILS_VERSION
ARG CURL_VERSION
ARG JQ_VERSION

RUN apk add --no-cache binutils=${BINUTILS_VERSION} curl=${CURL_VERSION} jq=${JQ_VERSION}

WORKDIR /src
COPY --chmod=0644 upstream.json verify.sh ./
RUN jq --arg version "$AUBE_VERSION" --arg platform "$TARGETPLATFORM" '.aube[] | select(.version == $version) | .platforms[$platform]' upstream.json > aube.json \
    && curl --proto '=https' --proto-redir '=https' --tlsv1.2 -sSfL --retry 3 -o aube.tar.gz "$(jq -r .url aube.json)" \
    && sh verify.sh

COPY --chmod=0644 rootfs.sh /src/
RUN sh /src/rootfs.sh

COPY --chmod=0644 sbom.sh /src/
RUN sh /src/sbom.sh peakimages/aube "PeakImages aube" \
        "generic|aube|${AUBE_VERSION}|MIT|aubepkg:aube|/usr/local/bin/aube"

FROM node:${NODE_22} AS node22-binary
FROM node:${NODE_24} AS node24-binary
FROM node:${NODE_26} AS node26-binary

FROM ${BASE_IMAGE} AS node

ARG DISTRO
ARG AUBE_VERSION
ARG IMAGE_VERSION
ARG BASE_IMAGE
ARG LIBSTDCXX_VERSION
ARG CREATED
ARG REVISION

RUN apk add --no-cache --no-logfile libstdc++=${LIBSTDCXX_VERSION}

COPY --from=build /rootfs/usr/local/bin/ /usr/local/bin/

LABEL org.opencontainers.image.title="aube" \
    org.opencontainers.image.description="Minimal aube Docker image for build stages, with or without Node.js." \
    org.opencontainers.image.revision="${REVISION}" \
    org.opencontainers.image.created="${CREATED}" \
    org.opencontainers.image.licenses="AGPL-3.0-or-later AND MIT" \
    org.opencontainers.image.authors="PeakImages" \
    org.opencontainers.image.vendor="PeakImages" \
    org.opencontainers.image.url="https://hub.docker.com/r/peakimages/aube" \
    org.opencontainers.image.documentation="https://github.com/peakimages/aube#readme" \
    org.opencontainers.image.source="https://github.com/peakimages/aube" \
    org.opencontainers.image.base.name="docker.io/${BASE_IMAGE%%@*}" \
    org.opencontainers.image.base.digest="${BASE_IMAGE##*@}" \
    dev.peakimages.image.version="${IMAGE_VERSION}" \
    dev.peakimages.image.upstream.version="${AUBE_VERSION}" \
    dev.peakimages.image.distro="${DISTRO}" \
    dev.peakimages.image.variant="builder" \
    dev.peakimages.image.shell="busybox" \
    dev.peakimages.image.package-manager="apk"

# https://aube.sh/settings/
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    AUBE_ENABLE_GLOBAL_VIRTUAL_STORE=false \
    AUBE_UPDATE_NOTIFIER=false \
    AUBE_RUNTIME_ON_FAIL=error \
    AUBE_MANAGE_PACKAGE_MANAGER_VERSIONS=false

WORKDIR /app

CMD ["aube", "--help"]

FROM node AS node22
COPY --from=node22-binary /usr/local/bin/node /usr/local/bin/node
LABEL org.opencontainers.image.version="${AUBE_VERSION}-node22-v${IMAGE_VERSION}" \
    dev.peakimages.image.flavor="node22"

FROM node AS node24
COPY --from=node24-binary /usr/local/bin/node /usr/local/bin/node
LABEL org.opencontainers.image.version="${AUBE_VERSION}-node24-v${IMAGE_VERSION}" \
    dev.peakimages.image.flavor="node24"

FROM node AS arm64-node26

# Node.js 26 links against libatomic on amd64
FROM node AS amd64-node26
ARG LIBATOMIC_VERSION
RUN apk add --no-cache --no-logfile libatomic=${LIBATOMIC_VERSION}

FROM ${TARGETARCH}-node26 AS node26
COPY --from=node26-binary /usr/local/bin/node /usr/local/bin/node
LABEL org.opencontainers.image.version="${AUBE_VERSION}-node26-v${IMAGE_VERSION}" \
    dev.peakimages.image.flavor="node26"

FROM scratch AS default

ARG AUBE_VERSION
ARG IMAGE_VERSION
ARG CREATED
ARG REVISION

COPY --from=build /rootfs/ /

LABEL org.opencontainers.image.title="aube" \
    org.opencontainers.image.description="Minimal aube Docker image for build stages, with or without Node.js." \
    org.opencontainers.image.version="${AUBE_VERSION}-v${IMAGE_VERSION}" \
    org.opencontainers.image.revision="${REVISION}" \
    org.opencontainers.image.created="${CREATED}" \
    org.opencontainers.image.licenses="AGPL-3.0-or-later AND MIT" \
    org.opencontainers.image.authors="PeakImages" \
    org.opencontainers.image.vendor="PeakImages" \
    org.opencontainers.image.url="https://hub.docker.com/r/peakimages/aube" \
    org.opencontainers.image.documentation="https://github.com/peakimages/aube#readme" \
    org.opencontainers.image.source="https://github.com/peakimages/aube" \
    org.opencontainers.image.base.name="" \
    org.opencontainers.image.base.digest="" \
    dev.peakimages.image.version="${IMAGE_VERSION}" \
    dev.peakimages.image.upstream.version="${AUBE_VERSION}" \
    dev.peakimages.image.distro="" \
    dev.peakimages.image.variant="builder" \
    dev.peakimages.image.flavor="" \
    dev.peakimages.image.shell="" \
    dev.peakimages.image.package-manager=""

ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

USER 65532:65532

ENTRYPOINT ["/usr/local/bin/aube"]
