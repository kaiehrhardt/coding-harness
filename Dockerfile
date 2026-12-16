# kagent's Claude harness plus gh, Go, Node.js, npm, Bun and Python. Entrypoint
# and workdir come from the harness image, whose version must match the running
# kagent release.
#
# Toolchains come from the official images instead of apk, because Alpine's
# packages lag behind. Renovate updates every version in this file.
FROM golang:1.27.5-alpine@sha256:5f45016684b61f62471a0fb44e9f5db16a4583df2cd2897c8e601123415c124d AS go
FROM node:26.15.0-alpine@sha256:86e5f875d14818ce8131f24a3e8936c20694140045b8f03b645e60534852424e AS node
FROM python:3.15.3-alpine@sha256:ea999940db7b53a00bca06859e4f9e029f432f6c9a30a5138ef3a6e74925d568 AS python
FROM oven/bun:1.4.5-alpine@sha256:da816670775f4c2b4e990b6b1847cf5540dcdc721a42033dd331ce7a88ba6a3b AS bun

FROM ghcr.io/kagent-dev/kagent/claude-harness:1.0.1@sha256:111d28bc8552469b028d91ecd2352c9d44811aba07be12b1e6868db7948f904e
LABEL org.opencontainers.image.source="https://github.com/kaiehrhardt/coding-harness" \
      org.opencontainers.image.description="kagent Claude harness with gh and toolchains"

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

USER 65532:65532

# Fail the build if an update breaks a tool, e.g. through a missing library.
RUN export HOME="$(mktemp -d)" && export TMPDIR="$HOME" \
 && claude --version && git --version && rg --version && gh --version \
 && curl --version && jq --version && make --version \
 && go version && node --version && npm --version && bun --version \
 && python3 -c "import bz2, ctypes, curses, dbm.gnu, decimal, lzma, readline, sqlite3, ssl, uuid, zlib" \
 && pip --version \
 && rm -rf "$HOME"
