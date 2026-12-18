# kagent's Claude harness plus gh, kubectl, Go, Node.js, npm, Bun and Python. Entrypoint
# and workdir come from the harness image, whose version must match the running
# kagent release.
#
# Toolchains come from the official images instead of apk, because Alpine's
# packages lag behind. Renovate updates every version in this file.
FROM golang:1.27.5-alpine@sha256:5f45016684b61f62471a0fb44e9f5db16a4583df2cd2897c8e601123415c124d AS go
FROM node:26.15.0-alpine@sha256:df75aada7d777a1df91caffb68473c444bd6c9704280d878e6d66b4f638a58d3 AS node
FROM python:3.15.3-alpine@sha256:93eab76ffab2e66f6de1d23462282416ab6f0d99938f18d5f2d2ba4fc3845b23 AS python
FROM oven/bun:1.4.5-alpine@sha256:da816670775f4c2b4e990b6b1847cf5540dcdc721a42033dd331ce7a88ba6a3b AS bun

FROM ghcr.io/kagent-dev/kagent/claude-harness:1.1.0@sha256:555f9e9b36bb7d3640bbb8b87eb4e2bc40ee3dd2b51552fdbd4cc5de03e6a435
LABEL org.opencontainers.image.source="https://github.com/kaiehrhardt/coding-harness" \
      org.opencontainers.image.description="kagent Claude harness with gh, kubectl and toolchains"

USER root

# Move the harness image to the Alpine release the toolchain images are built
# on: Node.js and Python are linked against its libraries.
COPY --from=python /etc/apk/repositories /etc/apk/repositories
COPY --from=python /etc/apk/keys/ /etc/apk/keys/
# The second line are the runtime libraries of Node.js and Python.
RUN apk upgrade --no-cache --available \
 && apk add --no-cache curl jq make \
      gdbm libatomic libbz2 libffi libncursesw libpanelw libstdc++ libuuid mpdecimal readline sqlite-libs tzdata xz-libs zstd-libs

COPY --from=python /usr/local/ /usr/local/
COPY --from=go /usr/local/go/ /usr/local/go/
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules/ /usr/local/lib/node_modules/
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun

# renovate: datasource=npm depName=npm
ARG NPM_VERSION=12.2.3
RUN ln -s bun /usr/local/bin/bunx \
 && ln -s ../go/bin/go ../go/bin/gofmt /usr/local/bin/ \
 && node /usr/local/lib/node_modules/npm/bin/npm-cli.js install --global --no-audit --no-fund "npm@$NPM_VERSION" \
 && rm -rf /root/.npm /tmp/node-compile-cache

# renovate: datasource=github-releases depName=cli/cli
ARG GH_VERSION=v2.107.0
ARG TARGETARCH
RUN cd /tmp \
 && name="gh_${GH_VERSION#v}_linux_$TARGETARCH" \
 && url="https://github.com/cli/cli/releases/download/$GH_VERSION" \
 && curl -fsSLO "$url/$name.tar.gz" \
 && curl -fsSL "$url/gh_${GH_VERSION#v}_checksums.txt" | grep " $name.tar.gz\$" | sha256sum -c - \
 && tar -xzf "$name.tar.gz" \
 && install -m 0755 "$name/bin/gh" /usr/local/bin/gh \
 && rm -rf "$name" "$name.tar.gz"

# renovate: datasource=github-releases depName=kubernetes/kubernetes
ARG KUBECTL_VERSION=v1.37.4
RUN cd /tmp \
 && url="https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$TARGETARCH/kubectl" \
 && curl -fsSLO "$url" \
 && echo "$(curl -fsSL "$url.sha256")  kubectl" | sha256sum -c - \
 && install -m 0755 kubectl /usr/local/bin/kubectl \
 && rm kubectl

USER 65532:65532

# Fail the build if an update breaks a tool, e.g. through a missing library.
RUN export HOME="$(mktemp -d)" && export TMPDIR="$HOME" \
 && claude --version && git --version && rg --version && gh --version \
 && kubectl version --client \
 && curl --version && jq --version && make --version \
 && go version && node --version && npm --version && bun --version \
 && python3 -c "import bz2, ctypes, curses, dbm.gnu, decimal, lzma, readline, sqlite3, ssl, uuid, zlib" \
 && pip --version \
 && rm -rf "$HOME"
