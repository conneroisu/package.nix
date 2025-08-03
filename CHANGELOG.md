# Changelog

All notable changes to package.nix will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-08-03

### Added
- Initial release of package.nix
- `lib.mkShellHook` function for generating shell hooks that display package.json scripts
- `lib.parsePackageJsonScripts` function for low-level script parsing
- Default devShell with automatic script command generation
- Support for all major platforms (Linux, macOS, x86_64, ARM64)
- Automatic script name to description conversion
- Built-in `scripts-help` and `scripts-list` utility commands
- Comprehensive documentation and examples

### Features
- 🔍 Automatic package.json script discovery
- 📝 Smart script name → description conversion (test:watch → Test Watch)
- 🚀 Clean shell hook integration for custom devShells
- 🌍 Cross-platform support
- 🔄 Graceful fallback when package.json is missing
- 🛠️ Runtime dependencies included (Node.js, npm, yarn, pnpm)

## [Unreleased]

### Planned
- Template support for easy project initialization
- Additional package manager support (bun, etc.)
- Enhanced monorepo workflow support

---

**Legend:**
- 🔍 Discovery
- 📝 Documentation
- 🚀 Performance
- 🌍 Platform Support
- 🔄 Reliability
- 🛠️ Dependencies