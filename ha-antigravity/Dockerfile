# Both base images are named by digest and the Antigravity CLI archive by
# version, URL and SHA-512 checksum, so the same Dockerfile builds the same
# image on any day. The weekly workflow moves them together.
FROM node:22-bookworm-slim@sha256:bb1bfa8eeb0ecbb463fc52f1b689d147b73f53cc57ab6cf0d22eb27504e27070 AS node

FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391

ARG BUILD_VERSION=dev
ARG BUILD_ARCH=unknown
ARG AGY_VERSION=1.5.30
ARG AGY_URL_ARM64=https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.30-6546581994995712/linux-arm/cli_linux_arm64.tar.gz
ARG AGY_SHA512_ARM64=9d8cd240217558b6bfd78d1128f61972266e2da8461f1c0a099e211042847863c50bc9873232f3927b123901585faa8513375b614cd4318817452b41562f0e83
ARG AGY_URL_AMD64=https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.30-6546581994995712/linux-x64/cli_linux_x64.tar.gz
ARG AGY_SHA512_AMD64=de52a594377781005cf96e28736e15f9e198abec6c473a366ada3c96072798d37a6327c8af4e6297e9bada5f3a1419c686588d85d09ac59a38335525d99dc868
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
