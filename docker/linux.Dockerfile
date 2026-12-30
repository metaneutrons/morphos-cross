# Build environment for the Linux toolchains. Debian 12 (glibc 2.36) is the
# oldest Linux baseline the release archives run on.
# The base image is pinned by digest (multi-arch index: amd64 and arm64).
FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c

RUN apt-get update \
 && apt-get install --yes --no-install-recommends \
        build-essential ca-certificates curl file libarchive-tools m4 patch perl python3 xz-utils \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /src
