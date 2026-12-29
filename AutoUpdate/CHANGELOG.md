# Kiln Development Updater — Changelog

All notable changes to the Kiln Development Updater are documented here.

Updater version numbers are independent of Kiln release versions.

## [0.4.4] — 2026-12-30

### Added

- Internal updater version identifier.
- Updater version displayed in menu and operation headers.
- `-ShowUpdaterVersion` command-line switch for retrieving the updater version without performing an update.
- `updaterVersion` metadata in newly created restore manifests.
- Changelog to track updater development and releases.

### Compatibility

- Existing restore manifests remain supported.
- Restore manifest schema version remains unchanged.
- Existing update and rollback behaviour is preserved.

### Verification

- Tested using Windows PowerShell 5.1.
- Verified normal CLI updates, CLI rollback and project rollback using isolated test environments.
- Verified restored file integrity using SHA256 hashes.
- Confirmed existing restore history remains readable.

### Known issues

- CLI rollback confirmation does not display the target version.
- Locked CLI executables may produce misleading error messages.
- CLI version formatting is inconsistent in some restore manifests.
- Disabled components may still display target versions during update checks.
- PowerShell 7 compatibility has not yet been verified.

## [0.4.3] — 2026-12-30

### Added

- Standalone Kiln CLI rollback support.
- CLI backup integrity and version verification.
- Undo restore points for CLI rollback.
- Protection against modified executables, corrupt backups and incorrect executable paths.
- Component selection within the recovery menu.

### Development

- Recovered and merged the tested Stage 4.3 implementation.
- Established the recovered baseline in GitHub through pull request #1.

## Earlier development

Earlier development stages introduced configuration management, project registration and discovery, component update controls, restore point creation, project rollback and backup integrity verification.

Detailed historical changes are retained in Git where available.