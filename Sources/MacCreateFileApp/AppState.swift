import AppKit
import FinderSync
import SwiftUI

enum AppInfo {
    static var windowTitle: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return "Mac Create File v \(version ?? "unknown")"
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var isExtensionEnabled = FIFinderSyncController.isExtensionEnabled
    @Published private(set) var showInDock = DockVisibility.isShown
    @Published private(set) var isBusy = false
    @Published private(set) var statusIsError = false
    @Published private var message: String?

    var statusText: String {
        message ?? (isExtensionEnabled
            ? String(localized: "status.extensionAlreadyEnabled")
            : String(localized: "status.extensionAlreadyDisabled"))
    }

    func refreshPreferences() {
        guard !isBusy else { return }
        let enabled = FIFinderSyncController.isExtensionEnabled
        if isExtensionEnabled != enabled {
            message = nil
            statusIsError = false
        }
        isExtensionEnabled = enabled
        showInDock = DockVisibility.isShown
    }

    func setExtensionEnabled(_ enabled: Bool) {
        guard !isBusy else { return }
        beginOperation(enabled
            ? String(localized: "status.enablingExtension")
            : String(localized: "status.disablingExtension"))

        Task {
            if enabled {
                await enableExtension()
            } else {
                await disableExtension()
            }
            finishOperation()
        }
    }

    func setShowInDock(_ shown: Bool) {
        guard !isBusy else { return }
        DockVisibility.setShown(shown)
        showInDock = shown
        setStatus(shown ? String(localized: "status.dockShown") : String(localized: "status.dockHidden"))
    }

    func openExtensionSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences")!
        if NSWorkspace.shared.open(url) {
            setStatus(String(localized: "status.openedSettings"))
        } else {
            setStatus(String(localized: "status.settingsUnavailable"), isError: true)
        }
    }

    func restartFinder() {
        guard !isBusy else { return }
        beginOperation(String(localized: "status.restartingFinder"))

        Task {
            let result = await Shell.run("/usr/bin/killall", arguments: ["Finder"])
            if result.isSuccess {
                setStatus(String(localized: "status.finderRestarted"))
            } else {
                reportFailure(result)
            }
            finishOperation()
        }
    }

    func uninstallCompletely() {
        guard !isBusy else { return }
        beginOperation(String(localized: "status.uninstalling"))

        Task {
            let extensionID = "com.sdenkrua.MacCreateFileApp.FinderExtension"
            let appGroupID = "group.com.sdenkrua.MacCreateFileApp"
            let result = await Shell.run("/usr/bin/pluginkit", arguments: ["-e", "ignore", "-i", extensionID])
            guard result.isSuccess else {
                reportFailure(result)
                finishOperation()
                return
            }

            _ = await Shell.run("/usr/bin/killall", arguments: ["Finder"])

            let paths = [
                "/Library/Application Scripts/" + extensionID,
                "/Library/Logs/MacCreateFileApp.log",
                "/Library/Application Support/MacCreateFileApp",
                "/Library/Group Containers/" + appGroupID,
                "/Library/Preferences/" + appGroupID + ".plist",
                "/Library/Containers/" + extensionID
            ]
            var failures: [String] = []
            for path in paths {
                let cleanup = await Shell.run("/bin/rm", arguments: ["-rf", NSHomeDirectory() + path])
                if !cleanup.isSuccess {
                    failures.append(cleanup.output)
                }
            }

            _ = await Shell.run("/usr/bin/killall", arguments: ["cfprefsd"])

            if failures.isEmpty {
                setStatus(String(localized: "status.uninstallReady"))
            } else {
                setStatus(String(format: String(localized: "status.uninstallPartial"), failures.joined(separator: "\n")), isError: true)
            }
            finishOperation()
        }
    }

    private func enableExtension() async {
        guard let extensionURL = Bundle.main.builtInPlugInsURL?
            .appendingPathComponent("MacCreateFileFinderExtension.appex"),
              FileManager.default.fileExists(atPath: extensionURL.path) else {
            setStatus(String(localized: "status.extensionMissing"), isError: true)
            return
        }

        let registration = await Shell.run("/usr/bin/pluginkit", arguments: ["-a", extensionURL.path])
        guard registration.isSuccess else {
            reportFailure(registration)
            return
        }

        let result = await Shell.run("/usr/bin/pluginkit", arguments: [
            "-e", "use", "-i", "com.sdenkrua.MacCreateFileApp.FinderExtension"
        ])
        guard result.isSuccess else {
            reportFailure(result)
            return
        }

        _ = await Shell.run("/usr/bin/killall", arguments: ["Finder"])
        if FIFinderSyncController.isExtensionEnabled {
            setStatus(String(localized: "status.extensionEnabled"))
        } else {
            openExtensionSettings()
            if !statusIsError {
                setStatus(String(localized: "status.extensionEnabledNeedsSettings"))
            }
        }
    }

    private func disableExtension() async {
        let result = await Shell.run("/usr/bin/pluginkit", arguments: [
            "-e", "ignore", "-i", "com.sdenkrua.MacCreateFileApp.FinderExtension"
        ])
        guard result.isSuccess else {
            reportFailure(result)
            return
        }

        _ = await Shell.run("/usr/bin/killall", arguments: ["Finder"])
        setStatus(String(localized: "status.extensionDisabled"))
    }

    private func beginOperation(_ text: String) {
        isBusy = true
        setStatus(text)
    }

    private func finishOperation() {
        isExtensionEnabled = FIFinderSyncController.isExtensionEnabled
        showInDock = DockVisibility.isShown
        isBusy = false
    }

    private func setStatus(_ text: String, isError: Bool = false) {
        message = text
        statusIsError = isError
    }

    private func reportFailure(_ result: Shell.Result) {
        setStatus(String(format: String(localized: "status.commandFailed"), result.output), isError: true)
    }
}

@MainActor
enum DockVisibility {
    private static let key = "showInDock"

    static var isShown: Bool {
        if UserDefaults.standard.object(forKey: key) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: key)
    }

    static func setShown(_ shown: Bool) {
        UserDefaults.standard.set(shown, forKey: key)
        apply(shown)
    }

    static func applySavedPreference() {
        let shown = isShown
        apply(shown)
        DispatchQueue.main.async {
            apply(shown)
        }
    }

    private static func apply(_ shown: Bool) {
        NSApp.setActivationPolicy(shown ? .regular : .accessory)
    }
}
