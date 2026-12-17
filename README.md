# opencode-docker

Container image for [OpenCode](https://opencode.ai) with a development toolchain.

Image: `ghcr.io/vistalba/opencode`

## Contents

- Base: `node:24-trixie-slim` (Debian, glibc)
- OpenCode (npm package `opencode-ai`)
- git, openssh-client, GitHub CLI, kubectl, ripgrep, jq, make, build-essential
- mise and uv for per-project language toolchains
- shellcheck, yamllint, kubeconform, actionlint, hadolint, yq

## Runtime

- User: `node` (uid 1000), working directory `/workspace`, port `4096`
- Default command: `opencode serve --hostname 0.0.0.0 --port 4096`
- Authentication: set `OPENCODE_PASSWORD` (v2) or `OPENCODE_SERVER_PASSWORD` (v1)

## Build

GitHub Actions builds weekly and on demand. The tag equals the OpenCode version, plus `latest`.
