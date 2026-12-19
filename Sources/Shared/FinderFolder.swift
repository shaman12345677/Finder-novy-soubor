import AppKit
import ApplicationServices
import Foundation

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
