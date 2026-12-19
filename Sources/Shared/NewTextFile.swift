import AppKit
import Foundation

enum NewTextFile {
    static let baseName = "Nový soubor"

    static func createUnique(in folder: URL) throws -> URL {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw NSError(
                domain: "cz.samekt.newfilemenu",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Cíl není složka."]
            )
        }

        for suffix in 1...10_000 {
            let fileName = suffix == 1 ? "\(baseName).txt" : "\(baseName) \(suffix).txt"
            let candidate = folder.appendingPathComponent(fileName)
            do {
                try Data().write(to: candidate, options: .withoutOverwriting)
                return candidate
            } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSFileWriteFileExistsError {
                continue
            }
        }

        throw NSError(
            domain: "cz.samekt.newfilemenu",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Ve složce už je příliš mnoho souborů s názvem Nový soubor."]
        )
    }

    static func folder(from url: URL) -> URL {
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
            return url
        }
        return url.deletingLastPathComponent()
    }

    static func reveal(_ fileURL: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([fileURL])
    }

    static func presentError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Nový soubor"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.runModal()
    }
}
