# Mac Create File 1.2.0

Updated: 2026-11-28.

## Changed

- New native settings window with grouped switches, descriptions, and resizable content.
- System Liquid Glass buttons on macOS 26+, with standard native buttons on earlier supported macOS versions.
- System appearance and accessibility preferences are handled by the native controls.
- Extension management, Finder restart, and cleanup run asynchronously; progress remains visible and conflicting actions are disabled until the operation completes.
- Finder extension status refreshes when returning from System Settings.
- Native uninstall confirmation. Failure to disable the extension stops cleanup, and cleanup errors produce warnings.

## Compatibility

- Runtime: macOS 13 or newer.
- Build: Xcode or Command Line Tools with macOS SDK 26 or newer.
- English and Ukrainian localizations.
- Download: `MacCreateFile-1.2.0-mac-arm64.dmg` for Apple silicon. The image contains the app, Applications shortcut, and executable `uninstall.command`.
- The app is ad-hoc signed and is not Apple-notarized; see the README for first-launch instructions.
- After copying the app to Applications, eject the installer image and launch the installed copy. Extra development app copies can appear as separate Finder extension entries.

SHA-256 of the installer:

```text
d1f74e4f1dea16b63e75cf7f03553c81241ee1b54132f29a25bdac1d912578e3
```

## Validation

- Swift parsing, plist/string validation, and command-runner regression tests passed.
- Swift 6 strict type checking passed with a macOS 13 deployment target.
- Native UI checked in Ukrainian and English, light and dark appearance, and with Reduce Transparency enabled. System appearance and transparency preferences were restored afterward.
- Finder restart and opening Extension Settings were exercised from the app; uninstall confirmation was opened and cancelled without running destructive cleanup.
- Final signed app and `.dmg` verification passed. The image was mounted read-only, its app matched the build byte-for-byte, the Applications link pointed to `/Applications`, and `uninstall.command` was executable. The image was detached afterward.
- Final Ukrainian UI and bounded window zoom were checked after the sizing refinement.
- Older macOS runtime behavior requires a separate macOS 13–15 machine or VM. Destructive uninstall cleanup requires a disposable test account.
