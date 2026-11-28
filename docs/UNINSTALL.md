# Uninstall and Stale Finder Menu Notes

## Problem

After deleting `Mac Create File.app`, the Finder right-click menu item can remain visible.

This happens because macOS manages Finder Sync extensions through PlugInKit. The extension can stay registered or cached even when the app bundle has been removed.

## Manual Fix

Run:

```sh
pluginkit -e ignore -i com.sdenkrua.MacCreateFileApp.FinderExtension
killall Finder
```

Check status:

```sh
pluginkit -m -A | grep -i "MacCreate"
```

If the result starts with `-`, the extension is disabled.

## Optional Cleanup

```sh
rm -rf "$HOME/Library/Application Scripts/com.sdenkrua.MacCreateFileApp.FinderExtension"
rm -rf "$HOME/Library/Containers/com.sdenkrua.MacCreateFileApp.FinderExtension" 2>/dev/null || true
rm -f "$HOME/Library/Logs/MacCreateFileApp.log"
rm -rf "$HOME/Library/Application Support/MacCreateFileApp"
killall cfprefsd
```

## Built-In Fix

Updated: 2026-11-28 for `v1.2.0`.

- Use the extension switch to disable Finder integration without removing support files.
- Use `Uninstall Completely` to open a native confirmation alert. Cancelling the alert performs no cleanup.
- After confirmation, the app disables the extension, restarts Finder, and removes support files asynchronously. Conflicting controls stay disabled while the operation runs.
- If disabling the extension fails, cleanup stops and the command error is shown. Cleanup failures are reported as warnings, including protected container metadata that macOS refuses to remove.
- Long error details can be selected and scrolled in the status area.
- Move the app to Trash after successful cleanup; the app does not delete itself.
- The release `.dmg` includes an executable `uninstall.command` as a standalone, best-effort fallback.
