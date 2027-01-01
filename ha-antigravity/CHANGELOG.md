# Changelog

## [0.3.3](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.3.2...v0.3.3) (2027-01-01)


### Bug Fixes

* ask for the MQTT broker again when a publish fails ([#26](https://github.com/thomas3650/ha-antigravity-addon/issues/26)) ([5f1f619](https://github.com/thomas3650/ha-antigravity-addon/commit/5f1f619a7635f7213c316266beab8ca544a9c8de))

## [0.3.2](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.3.1...v0.3.2) (2026-12-20)


### Bug Fixes

* send opening prompt before confirming /clear via SessionStart ([#22](https://github.com/thomas3650/ha-antigravity-addon/issues/22)) ([a0c4f79](https://github.com/thomas3650/ha-antigravity-addon/commit/a0c4f796a19c75416ca1eb99bfe4ca6fd7e95c34))

## [0.3.1](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.3.0...v0.3.1) (2026-12-20)


### Bug Fixes

* Antigravity CLI 1.6.1 and this week's base images ([#20](https://github.com/thomas3650/ha-antigravity-addon/issues/20)) ([11c72ad](https://github.com/thomas3650/ha-antigravity-addon/commit/11c72ad650822253b3d0b771a7d3b16345787f22))

## [0.3.0](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.6...v0.3.0) (2026-12-08)


### Features

* allow standard job-* agents in repo jobs ([#16](https://github.com/thomas3650/ha-antigravity-addon/issues/16)) ([d7b66db](https://github.com/thomas3650/ha-antigravity-addon/commit/d7b66db56bb037e24b83bf63d4430e18cd5037c5))

## [0.2.6](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.5...v0.2.6) (2026-12-06)


### Bug Fixes

* open every new conversation with a message so MCP tools work from the owner's first one ([#14](https://github.com/thomas3650/ha-antigravity-addon/issues/14)) ([a437067](https://github.com/thomas3650/ha-antigravity-addon/commit/a437067e9c5fa978f836a2df69df8cddaf9555dd))

## [0.2.5](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.4...v0.2.5) (2026-12-06)


### Bug Fixes

* Antigravity CLI 1.5.25 and this week's base images ([#11](https://github.com/thomas3650/ha-antigravity-addon/issues/11)) ([fd52dc0](https://github.com/thomas3650/ha-antigravity-addon/commit/fd52dc0f0aec4da455720b58cd7b56da7278fe6d))

## [0.2.4](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.3...v0.2.4) (2026-12-01)


### Bug Fixes

* log sanitized stderr on failed runs and seed full managed permissions ([#9](https://github.com/thomas3650/ha-antigravity-addon/issues/9)) ([5c1051d](https://github.com/thomas3650/ha-antigravity-addon/commit/5c1051d95cc56751f09075733d7aea55d1555159))

## [0.2.3](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.2...v0.2.3) (2026-11-24)


### Bug Fixes

* Antigravity CLI 1.5.15 and this week's base images ([#2](https://github.com/thomas3650/ha-antigravity-addon/issues/2)) ([1a3c0aa](https://github.com/thomas3650/ha-antigravity-addon/commit/1a3c0aa12825d417047062ba4ef0cb2e19fd7157))

## [0.2.2](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.1...v0.2.2) (2026-11-23)


### Bug Fixes

* detect headless Linux antigravity-oauth-token file ([#5](https://github.com/thomas3650/ha-antigravity-addon/issues/5)) ([a604890](https://github.com/thomas3650/ha-antigravity-addon/commit/a604890bc48f963415270d20d386550725d7ef12))

## [0.2.1](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.2.0...v0.2.1) (2026-11-23)


### Bug Fixes

* detect headless agy authstore.enc and auth.json in logged_in ([#3](https://github.com/thomas3650/ha-antigravity-addon/issues/3)) ([f06db7e](https://github.com/thomas3650/ha-antigravity-addon/commit/f06db7efe28c07e282521c6881ce86239ef4f4c9))

## [0.2.0](https://github.com/thomas3650/ha-antigravity-addon/compare/v0.1.0...v0.2.0) (2026-11-22)


### Features

* initial HA Antigravity add-on ([44bf6ab](https://github.com/thomas3650/ha-antigravity-addon/commit/44bf6ab8a3ce60af282186e3577bb2adb19d3a8a))


### Bug Fixes

* satisfy shellcheck SC2015 in layout.sh ([e97d0c3](https://github.com/thomas3650/ha-antigravity-addon/commit/e97d0c327745b6ad9bca264431e78dd0a358076c))

## 0.1.0

- Initial release of HA Antigravity add-on, running the Google Antigravity CLI (`agy`) with Remote Control, unattended jobs, root-owned `~/.gemini/config` lock-down, `--settings` managed settings, loopback MCP auth proxy, Playwright browser MCP, documents MCP, jobs MCP, and `sync-includes.json`.
