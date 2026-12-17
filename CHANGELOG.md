# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-17

### Added

- Download verification: the APK size and SHA-256 from ReleaseHub are checked before the installer is opened
- `requireChecksum` option to refuse updates that the server sent without a SHA-256 checksum
- iOS update notice with an App Store link (`iosAppStoreUrl`) or a ReleaseHub link (`releaseHubWebUrl`)

### Changed

- APKs are streamed to disk instead of being held in memory
- A failed or cut download never replaces an existing APK file
- Cancelling a download returns `DownloadCancelled` and removes the partial file
- Dialog auto-dismiss is configurable with `dialogAutoDismissDelay`; `null` waits for the user to close the dialog
- Navigator readiness polling is shorter (five attempts of 200 ms)

## [1.0.2] - 2026-02-01

### Changed

- Updated repository and issue tracker URLs to new GitHub location

## [1.0.1] - 2026-02-01

### Changed

- Version bump for pub.dev publishing

## [1.0.0] - 2026-02-01

### Added

- Initial release
- Automatic update checking on app startup (configurable)
- Manual update checking via API
- APK download with real-time progress tracking
- Automatic installation triggering via system installer
- Android permission handling (install packages, storage)
- Architecture-aware APK selection (arm64-v8a, armeabi-v7a, x86_64, x86)
- Build number normalization for Flutter split APK builds
- Framework-agnostic core service (`AutoUpdaterCore`)
- Standalone adapter using `ValueNotifier` (no dependencies)
- GetX adapter with reactive state management
- Simple static API (`AutoUpdater`) for quick integration
- Built-in Material Design UI dialogs
- Customizable UI callbacks for all dialogs and notifications
- Localization support via `AutoUpdaterStrings`
- ReleaseHub backend integration
- Custom backend support with configurable field mapping
- Pre-built widgets: `VersionCheckButton`, `UpdateAvailableBanner`, `DownloadProgressWidget`
- Comprehensive debug info generation for troubleshooting
