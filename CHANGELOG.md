# Changelog

All notable changes to this project will be documented in this file.

## [0.1.0] - 2026-05-11

### Added

- Initial zsh / Oh My Zsh plugin release.
- `proxy enable` / `proxy disable` for shell proxy state management.
- Automatic local proxy detection with cache support.
- Explicit proxy URL support for HTTP, HTTPS, SOCKS4, and SOCKS5.
- Uppercase and lowercase proxy environment variable exports.
- `NO_PROXY` / `no_proxy` defaults and management commands.
- npm, pnpm, yarn, and Git proxy configuration support.
- SSH `ProxyCommand` generation via `~/.ssh/proxyctl.conf`.
- SSH rules for exclude, chain, wrap, remove, and reset.
- `proxy status` and `proxy status --verbose`.
- `proxy test` connectivity checks.
- `proxy doctor` diagnostics.
- zsh completion.
