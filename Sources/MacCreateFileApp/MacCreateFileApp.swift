import AppKit
import SwiftUI

@main
struct MacCreateFileApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window(AppInfo.windowTitle, id: "settings") {
            ContentView()
                .frame(minWidth: 560, maxWidth: 760, minHeight: 560, maxHeight: 800)
        }
        .defaultPosition(.center)
        .defaultSize(width: 620, height: 640)
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        DockVisibility.applySavedPreference()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DockVisibility.applySavedPreference()
        NSApp.activate(ignoringOtherApps: true)
    }
}

struct ContentView: View {
    @StateObject private var state = AppState()
    @State private var showsUninstallConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            header

            Form {
                Section {
                    Toggle(isOn: Binding(
                        get: { state.isExtensionEnabled },
                        set: { state.setExtensionEnabled($0) }
                    )) {
                        SettingsLabel(
                            title: "extensionToggle.title",
                            subtitle: "extensionToggle.subtitle",
                            systemImage: "puzzlepiece.extension"
                        )
                    }
                    .accessibilityLabel(Text("extensionToggle.title"))
                    .accessibilityHint(Text("extensionToggle.subtitle"))

                    Toggle(isOn: Binding(
                        get: { state.showInDock },
                        set: { state.setShowInDock($0) }
                    )) {
                        SettingsLabel(
                            title: "dockToggle.title",
                            subtitle: "dockToggle.subtitle",
                            systemImage: "dock.rectangle"
                        )
                    }
                    .accessibilityLabel(Text("dockToggle.title"))
                    .accessibilityHint(Text("dockToggle.subtitle"))
                } header: {
                    Text("section.preferences")
                }
                .toggleStyle(.switch)
                .disabled(state.isBusy)

                Section {
                    Text("app.toolbarHint")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } header: {
                    Label("section.finder", systemImage: "info.circle")
                }

                Section {
                    HStack(spacing: 16) {
                        SettingsLabel(
                            title: "uninstall.sectionTitle",
                            subtitle: "uninstall.subtitle",
                            systemImage: "trash"
                        )
                        Spacer(minLength: 0)
                        Button("button.uninstall", role: .destructive) {
                            showsUninstallConfirmation = true
                        }
                        .buttonStyle(.bordered)
                        .disabled(state.isBusy)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            VStack(alignment: .leading, spacing: 16) {
                ActionButtons(
                    isBusy: state.isBusy,
                    openSettings: { state.openExtensionSettings() },
                    restartFinder: { state.restartFinder() }
                )

                if state.statusIsError {
                    ScrollView {
                        statusView
                    }
                    .frame(maxHeight: 120)
                } else {
                    statusView
                }
            }
            .padding(20)
        }
        .onAppear {
            state.refreshPreferences()
            DockVisibility.applySavedPreference()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            state.refreshPreferences()
        }
        .alert("uninstall.confirmTitle", isPresented: $showsUninstallConfirmation) {
            Button("uninstall.confirmButton", role: .destructive) {
                state.uninstallCompletely()
            }
            Button("uninstall.cancelButton", role: .cancel) {}
        } message: {
            Text("uninstall.confirmMessage")
        }
    }

    private var statusView: some View {
        HStack(alignment: .top, spacing: 10) {
            if state.isBusy {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel(Text(state.statusText))
            } else {
                Image(systemName: state.statusIsError
                    ? "exclamationmark.triangle.fill"
                    : state.isExtensionEnabled ? "checkmark.circle" : "info.circle")
                    .foregroundStyle(state.statusIsError ? Color.red : Color.secondary)
                    .accessibilityHidden(true)
            }

            Text(state.statusText)
                .font(.callout)
                .foregroundStyle(state.statusIsError ? Color.primary : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private var header: some View {
        HStack(spacing: 16) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text("app.title")
                    .font(.title2.weight(.semibold))
                Text("app.subtitle")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 4)
    }
}

private struct SettingsLabel: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ActionButtons: View {
    let isBusy: Bool
    let openSettings: () -> Void
    let restartFinder: () -> Void

    var body: some View {
        Group {
            if #available(macOS 26.0, *) {
                GlassEffectContainer(spacing: 12) {
                    HStack(spacing: 12) {
                        settingsButton.buttonStyle(.glassProminent)
                        restartButton.buttonStyle(.glass)
                    }
                }
            } else {
                HStack(spacing: 12) {
                    settingsButton.buttonStyle(.borderedProminent)
                    restartButton.buttonStyle(.bordered)
                }
            }
        }
        .controlSize(.large)
        .disabled(isBusy)
    }

    private var settingsButton: some View {
        Button(action: openSettings) {
            Label("button.openSettingsShort", systemImage: "gearshape")
                .frame(maxWidth: .infinity)
        }
        .help("button.openSettings")
    }

    private var restartButton: some View {
        Button(action: restartFinder) {
            Label("button.restartFinder", systemImage: "arrow.clockwise")
                .frame(maxWidth: .infinity)
        }
    }
}
