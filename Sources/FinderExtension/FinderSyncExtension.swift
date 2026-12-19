import AppKit
import Carbon
import FinderSync

final class FinderSyncExtension: FIFinderSync {
    private let controller = FIFinderSyncController.default()
    private var hotKeyRef: EventHotKeyRef?
    private var hotKeyHandler: EventHandlerRef?

    override init() {
        super.init()
        controller.directoryURLs = [URL(fileURLWithPath: "/", isDirectory: true)]
        registerShortcut()
    }

    deinit {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let hotKeyHandler {
            RemoveEventHandler(hotKeyHandler)
        }
    }

    override var toolbarItemName: String { "Nový soubor" }

    override var toolbarItemToolTip: String { "Vytvoří prázdný textový soubor v této složce" }

    override var toolbarItemImage: NSImage {
        let image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: "Nový soubor") ?? NSImage()
        image.isTemplate = true
        return image
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        switch menuKind {
        case .contextualMenuForContainer, .contextualMenuForItems, .contextualMenuForSidebar, .toolbarItemMenu:
            return makeMenu()
        default:
            return nil
        }
    }

    @objc private func createBlankFile(_ sender: Any?) {
        guard let folder = targetFolder() ?? FinderFolder.current() else {
            NewTextFile.presentError("Otevři složku ve Finderu a zkus to znovu.")
            return
        }

        do {
            let fileURL = try NewTextFile.createUnique(in: folder)
            NewTextFile.reveal(fileURL)
        } catch {
            NewTextFile.presentError(error.localizedDescription)
        }
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        let item = NSMenuItem(
            title: "Nový soubor",
            action: #selector(createBlankFile(_:)),
            keyEquivalent: "n"
        )
        item.keyEquivalentModifierMask = [.control, .option, .command]
        item.target = self
        menu.addItem(item)
        return menu
    }

    private func targetFolder() -> URL? {
        if let targeted = controller.targetedURL() {
            return NewTextFile.folder(from: targeted)
        }
        if let selected = controller.selectedItemURLs()?.first {
            return NewTextFile.folder(from: selected)
        }
        return nil
    }

    private func registerShortcut() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let installed = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData -> OSStatus in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                let sync = Unmanaged<FinderSyncExtension>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    sync.createFromShortcut()
                }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &hotKeyHandler
        )
        guard installed == noErr else { return }

        let hotKeyID = EventHotKeyID(signature: OSType(0x4E464D4E), id: 1)
        RegisterEventHotKey(
            UInt32(kVK_ANSI_N),
            UInt32(controlKey | optionKey | cmdKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    private func createFromShortcut() {
        guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder" else {
            return
        }
        createBlankFile(nil)
    }
}
