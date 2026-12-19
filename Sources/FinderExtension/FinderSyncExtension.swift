import AppKit
import FinderSync

final class FinderSyncExtension: FIFinderSync {
    private let controller = FIFinderSyncController.default()

    override init() {
        super.init()
        controller.directoryURLs = [URL(fileURLWithPath: "/", isDirectory: true)]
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
        guard let folder = targetFolder() else {
            requestHostCreation()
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

    private func requestHostCreation() {
        guard let url = URL(string: "cz.samekt.newfilemenu://create") else {
            NewTextFile.presentError("Složku se nepodařilo určit.")
            return
        }
        NSWorkspace.shared.open(url)
    }
}
