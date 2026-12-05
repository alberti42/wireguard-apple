# Changelog

All notable changes to this fork of WireGuard for macOS are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). The fork starts from upstream WireGuard 1.0.16 (build 27), tag `1.0.16-27` of https://git.zx2c4.com/wireguard-apple; earlier versions are upstream's.

## [Unreleased]

### Added

- The tunnel's UDP socket follows the routing table. Before sending, the extension asks the kernel which interface the routing table chooses for the endpoint and binds the socket to that interface. A tunnel can then run inside another VPN, for example a WireGuard server that is reachable only through a full-tunnel eduVPN. Without this, macOS sends the packets of a VPN extension through the physical interface, past the other VPN.
- Releases are signed with Developer ID and notarized, built by GitHub Actions from a tag.

### Changed

- The app is `io.alberti42.wireguard.macos`, named "WireGuard Fork", and is distributed outside the App Store. It does not see the tunnels of the App Store's WireGuard: import them again.
- The network extension is a system extension, which Apple requires for a VPN distributed outside the App Store. The app installs it at launch; allow it once in System Settings → General → Login Items & Extensions → Network Extensions. macOS installs it only from an app in /Applications.
- The extension runs as root and cannot read the login keychain. The app keeps each configuration in the keychain as before and passes it to the extension when it starts the tunnel. The extension keeps a copy, readable only by root, for starts that do not come from the app.
- The extension writes its log to /Library/Logs/io.alberti42.wireguard.macos/. The log window shows it together with the app's log, and Save writes both.

[Unreleased]: https://github.com/alberti42/wireguard-apple/compare/1.0.16-27...HEAD
