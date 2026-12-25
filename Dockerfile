# syntax=docker/dockerfile:1
FROM node:26-trixie-slim

ARG OPENCODE_VERSION
ARG KUBECTL_MINOR=v1.34

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Europe/Zurich \
    HOME=/home/node \
    MISE_YES=1 \
    MISE_TRUSTED_CONFIG_PATHS=/workspace \
    GIT_CONFIG_COUNT=1 \
    GIT_CONFIG_KEY_0=safe.directory \
    GIT_CONFIG_VALUE_0=* \
    PATH="/home/node/.local/share/mise/shims:${PATH}"

# Basis-Tools
RUN apt-get update && apt-get install -y --no-install-recommends \
        bash build-essential ca-certificates curl git gnupg jq less make \
        openssh-client procps ripgrep shellcheck tzdata unzip xz-utils yamllint \
    && rm -rf /var/lib/apt/lists/*

# GitHub CLI + kubectl (kubectl kustomize funktioniert offline)
RUN install -d -m 0755 /etc/apt/keyrings \
 && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
 && curl -fsSL "https://pkgs.k8s.io/core:/stable:/${KUBECTL_MINOR}/deb/Release.key" | gpg --dearmor -o /etc/apt/keyrings/kubernetes.gpg \
 && echo "deb [signed-by=/etc/apt/keyrings/kubernetes.gpg] https://pkgs.k8s.io/core:/stable:/${KUBECTL_MINOR}/deb/ /" > /etc/apt/sources.list.d/kubernetes.list \
 && apt-get update && apt-get install -y --no-install-recommends gh kubectl \
 && rm -rf /var/lib/apt/lists/*

# uv (Python-Versionen und Pakete pro Projekt) und mise (Node, Go, usw. pro Projekt)
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/
RUN curl -fsSL https://mise.run | MISE_INSTALL_PATH=/usr/local/bin/mise sh

# Feste Lint-/Validierungs-Tools (im Image, nicht im persistenten Home)
RUN --mount=type=secret,id=gh_token \
    export MISE_DATA_DIR=/opt/mise MISE_CONFIG_DIR=/opt/mise/config \
 && if [ -r /run/secrets/gh_token ]; then export MISE_GITHUB_TOKEN="$(cat /run/secrets/gh_token)"; fi \
 && mise use -g kubeconform actionlint hadolint yq \
 && for t in kubeconform actionlint hadolint yq; do ln -sf "$(mise which "$t")" "/usr/local/bin/$t"; done \
 && chmod -R a+rX /opt/mise

# OpenCode (Version wird vom Workflow gesetzt)
RUN test -n "${OPENCODE_VERSION}" \
 && npm install -g "opencode-ai@${OPENCODE_VERSION}" \
 && npm cache clean --force \
 && opencode --version

RUN mkdir -p /workspace && chown node:node /workspace
USER node
WORKDIR /workspace
EXPOSE 4096
ENTRYPOINT ["opencode"]
CMD ["serve", "--hostname", "0.0.0.0", "--port", "4096"]
