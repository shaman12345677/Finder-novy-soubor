import AppKit
import ApplicationServices
import FinderSync
import SwiftUI

@main
struct NewFileMenuApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            HostView()
        }
        .windowResizability(.contentSize)
        .handlesExternalEvents(matching: ["create"])
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let serviceProvider = NewFileService()

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = serviceProvider
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = serviceProvider
        NSUpdateDynamicServices()
        ServiceShortcut.install()
        FinderFolder.requestAccess()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "cz.samekt.newfilemenu" {
            NewFileService.createInCurrentFinderFolder()
        }
    }

    @objc private func handleGetURLEvent(
        _ event: NSAppleEventDescriptor,
        withReplyEvent replyEvent: NSAppleEventDescriptor
    ) {
        guard
            let string = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
            let url = URL(string: string),
            url.scheme == "cz.samekt.newfilemenu"
        else { return }
        NewFileService.createInCurrentFinderFolder()
    }
}

final class NewFileService: NSObject {
    @objc(createNewFile:userData:error:)
    func createNewFile(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString>
    ) {
        let urls = (pasteboard.readObjects(forClasses: [NSURL.self], options: [
            .urlReadingFileURLsOnly: true
        ]) as? [URL]) ?? []

        if let first = urls.first {
            Self.create(in: NewTextFile.folder(from: first))
            return
        }

        Self.createInCurrentFinderFolder()
    }

    static func createInCurrentFinderFolder() {
        guard let folder = FinderFolder.current() else {
            NewTextFile.presentError("Otevři složku ve Finderu a zkus to znovu.")
            return
        }
        create(in: folder)
    }

    static func create(in folder: URL) {
        do {
            let fileURL = try NewTextFile.createUnique(in: folder)
            NewTextFile.reveal(fileURL)
        } catch {
            NewTextFile.presentError(error.localizedDescription)
        }
    }
}

enum FinderFolder {
    static func requestAccess() {
        let finder = NSAppleEventDescriptor(bundleIdentifier: "com.apple.finder")
        guard let descriptor = finder.aeDesc else { return }
        _ = AEDeterminePermissionToAutomateTarget(descriptor, typeWildCard, typeWildCard, true)
    }

    static func current() -> URL? {
        requestAccess()

        let source = """
        tell application "Finder"
            if (count of windows) is 0 then
                return POSIX path of (desktop as alias)
            end if
            try
                return POSIX path of ((target of front window) as alias)
            on error
                return POSIX path of (desktop as alias)
            end try
        end tell
        """

        var error: NSDictionary?
        guard let script = NSAppleScript(source: source) else { return nil }
        let result = script.executeAndReturnError(&error)
        guard error == nil, let path = result.stringValue, !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }
}

enum ServiceShortcut {
    static let statusKey = "cz.samekt.newfilemenu - Nový soubor - createNewFile"
    static let keyEquivalent = "@~^n"

    static func install() {
        let domain = "pbs" as CFString
        var status = (CFPreferencesCopyAppValue("NSServicesStatus" as CFString, domain) as? [String: Any]) ?? [:]

        for (key, value) in status {
            guard key != statusKey, var entry = value as? [String: Any] else { continue }
            if let equivalent = entry["key_equivalent"] as? String, equivalent == keyEquivalent || equivalent == "^~@n" {
                entry.removeValue(forKey: "key_equivalent")
                status[key] = entry
            }
        }

        var ours = (status[statusKey] as? [String: Any]) ?? [:]
        ours["enabled_context_menu"] = true
        ours["enabled_services_menu"] = true
        if ours["key_equivalent"] == nil {
            ours["key_equivalent"] = keyEquivalent
        }
        ours["presentation_modes"] = [
            "ContextMenu": true,
            "FinderPreview": true,
            "ServicesMenu": true,
            "TouchBar": false
        ]
        status[statusKey] = ours

        CFPreferencesSetAppValue("NSServicesStatus" as CFString, status as CFDictionary, domain)
        CFPreferencesAppSynchronize(domain)
        NSUpdateDynamicServices()
    }
}

private struct HostView: View {
    @State private var extensionEnabled = FIFinderSyncController.isExtensionEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nový soubor ve Finderu")
                .font(.title2)

            Text("Po zapnutí rozšíření klikni ve Finderu pravým tlačítkem na pozadí složky a zvol Nový soubor. Stejnou akci spustíš zkratkou Control-Option-Command-N. Vytvoří se prázdný textový soubor.")
                .fixedSize(horizontal: false, vertical: true)

            Text(extensionEnabled ? "Rozšíření je zapnuté." : "Rozšíření zatím není zapnuté.")
                .foregroundStyle(extensionEnabled ? Color.green : Color.secondary)

            Text("Na Ploše, v Dokumentech a v iCloud Drive použij zkratku Control-Option-Command-N, pravé tlačítko → Služby → Nový soubor, nebo tlačítko Nový soubor na panelu Finderu.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Tlačítko přidáš ve Finderu přes Zobrazení → Přizpůsobit panel nástrojů.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Button("Zapnout rozšíření") {
                    FIFinderSyncController.showExtensionManagementInterface()
                }
                .keyboardShortcut(.defaultAction)

                Button("Obnovit stav") {
                    refreshStatus()
                }
            }

            Text("Na jiném Macu přetáhni aplikaci do složky Aplikace, spusť ji a rozšíření zapni.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(width: 500)
        .onAppear(perform: refreshStatus)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshStatus()
        }
        .onOpenURL { url in
            if url.scheme == "cz.samekt.newfilemenu" {
                NewFileService.createInCurrentFinderFolder()
            }
        }
    }

    private func refreshStatus() {
        extensionEnabled = FIFinderSyncController.isExtensionEnabled
    }
}
