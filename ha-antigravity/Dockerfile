# Both base images are named by digest and the Antigravity CLI archive by
# version, URL and SHA-512 checksum, so the same Dockerfile builds the same
# image on any day. The weekly workflow moves them together.
FROM node:22-bookworm-slim@sha256:c88745c2d38bc82ba20d2bdfdb18423b1d2b8968dbcfc6dbae140044ed14b31e AS node

FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09

ARG BUILD_VERSION=dev
ARG BUILD_ARCH=unknown
ARG AGY_VERSION=1.6.4
ARG AGY_URL_ARM64=https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.4-4620199824064512/linux-arm/cli_linux_arm64.tar.gz
ARG AGY_SHA512_ARM64=4ccca64dd7eb8aafcc0513350f4d7f3b46c71c2a71751eca329a0c492b4c59fe627d9e741786dcba0fb02c70143747392eb1380573ce0629690868afee409265
ARG AGY_URL_AMD64=https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.4-4620199824064512/linux-x64/cli_linux_x64.tar.gz
ARG AGY_SHA512_AMD64=ec5844c3130cd78b9ccdb10ec9bf6f6ec960933b4cc3efe7c23c6a80b4635591d2a4b3cc9d8e25c5afe0b60adddca3452cbea67112bade42f09240ad5e1d3272
ARG PLAYWRIGHT_MCP_VERSION=0.0.84

ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 AGY_CLI_DISABLE_AUTO_UPDATE=true

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git jq mosquitto-clients nginx-light openssh-client poppler-utils procps tmux ttyd tzdata util-linux \
 && rm -rf /var/lib/apt/lists/* /etc/nginx/sites-enabled/default \
 && ttyd --version \
 && command -v pdftoppm

RUN case "$(uname -m)" in \
      aarch64|arm64) url="${AGY_URL_ARM64}"; sha="${AGY_SHA512_ARM64}" ;; \
      x86_64|amd64)  url="${AGY_URL_AMD64}"; sha="${AGY_SHA512_AMD64}" ;; \
      *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;; \
    esac \
 && curl -fsSL -o /tmp/agy.tar.gz "$url" \
 && printf '%s  /tmp/agy.tar.gz\n' "$sha" | sha512sum -c - \
 && tar -xzf /tmp/agy.tar.gz -C /tmp antigravity \
 && install -m 0755 -o root -g root /tmp/antigravity /usr/local/bin/agy \
 && rm -f /tmp/agy.tar.gz /tmp/antigravity \
 && agy --version | grep -F "${AGY_VERSION}"

COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm

# The browser: Playwright MCP, pinned, and the headless Chromium its own
# Playwright names, with the libraries it needs, in a folder root owns and
# every user can read and no one but root can write.
ENV PLAYWRIGHT_BROWSERS_PATH=/usr/share/ha-antigravity/browsers
RUN npm install -g "@playwright/mcp@${PLAYWRIGHT_MCP_VERSION}" \
 && apt-get update \
 && playwright-mcp install-browser --with-deps --only-shell chromium \
 && shell="$(find "$PLAYWRIGHT_BROWSERS_PATH" -path '*chromium_headless_shell-*' -type f -name chrome-headless-shell | head -n 1)" \
 && [ -x "$shell" ] && ln -s "$shell" "$PLAYWRIGHT_BROWSERS_PATH/chrome-headless-shell" \
 && rm -rf /var/lib/apt/lists/* \
 && npm cache clean --force \
 && chown -R root:root "$PLAYWRIGHT_BROWSERS_PATH" /usr/local/lib/node_modules/@playwright \
 && chmod -R a+rX,go-w "$PLAYWRIGHT_BROWSERS_PATH" /usr/local/lib/node_modules/@playwright \
 && playwright-mcp --version | grep -F "${PLAYWRIGHT_MCP_VERSION}"

RUN useradd --no-create-home --home-dir /data/home --shell /bin/bash --uid 1500 antigravity

COPY rootfs/ /
COPY schemas/ /usr/share/ha-antigravity/schemas/

LABEL io.hass.version="${BUILD_VERSION}" io.hass.type="app" io.hass.arch="${BUILD_ARCH}"

CMD ["/usr/local/bin/addon-run"]
