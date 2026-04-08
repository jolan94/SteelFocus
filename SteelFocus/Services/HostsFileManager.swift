import Foundation
import AppKit

/// Manages reading and writing the /etc/hosts file safely.
/// - Our entries are wrapped in SteelFocus markers so they can be cleanly removed.
/// - All writes require admin privileges (prompts user via osascript).
class HostsFileManager {
    static let shared = HostsFileManager()

    private let hostsPath = "/etc/hosts"
    private let beginMarker = "# ---- SteelFocus BEGIN ----"
    private let endMarker = "# ---- SteelFocus END ----"

    // MARK: - Apply block list

    func applyBlocking(domains: [String]) -> Bool {
        guard var content = readHostsFile() else { return false }

        // Remove any existing SteelFocus entries first
        content = removeOurEntries(from: content)

        // Build new entries block
        var newEntries = "\n\(beginMarker)\n"
        newEntries += "# Added by SteelFocus – do not edit manually\n"
        for domain in domains {
            newEntries += "0.0.0.0 \(domain)\n"
        }
        newEntries += "\(endMarker)\n"

        let newContent = content + newEntries
        return writeHostsFile(content: newContent)
    }

    // MARK: - Remove block list (clean restore)

    func removeBlocking() -> Bool {
        guard var content = readHostsFile() else { return false }
        content = removeOurEntries(from: content)
        return writeHostsFile(content: content)
    }

    // MARK: - Check if currently blocking

    var isApplied: Bool {
        guard let content = readHostsFile() else { return false }
        return content.contains(beginMarker)
    }

    // MARK: - Private helpers

    private func readHostsFile() -> String? {
        try? String(contentsOfFile: hostsPath, encoding: .utf8)
    }

    private func removeOurEntries(from content: String) -> String {
        var result = content
        // Remove everything between our markers (inclusive)
        while let beginRange = result.range(of: beginMarker),
              let endRange = result.range(of: endMarker) {
            let removeTo = result.index(endRange.upperBound, offsetBy: 0)
            // Also remove the trailing newline after END marker if present
            var fullRange = beginRange.lowerBound..<removeTo
            // Extend range to include preceding newline if present
            if beginRange.lowerBound > result.startIndex {
                let prevIndex = result.index(before: beginRange.lowerBound)
                if result[prevIndex] == "\n" {
                    fullRange = prevIndex..<removeTo
                }
            }
            result.removeSubrange(fullRange)
        }
        return result
    }

    private func writeHostsFile(content: String) -> Bool {
        // Write to a temp file first
        let tempPath = NSTemporaryDirectory() + "steelfocus_hosts_\(Int(Date().timeIntervalSince1970))"
        do {
            try content.write(toFile: tempPath, atomically: true, encoding: .utf8)
        } catch {
            return false
        }

        // Use osascript to copy with admin privileges
        let escapedTemp = tempPath.replacingOccurrences(of: "\"", with: "\\\"")
        let script = """
        do shell script "cp '\(escapedTemp)' /etc/hosts && dscacheutil -flushcache && killall -HUP mDNSResponder" with administrator privileges
        """
        let result = runAppleScript(script)

        // Cleanup temp file
        try? FileManager.default.removeItem(atPath: tempPath)

        return result
    }

    @discardableResult
    private func runAppleScript(_ script: String) -> Bool {
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            return error == nil
        }
        return false
    }

    // MARK: - Flush DNS only

    func flushDNS() {
        let script = """
        do shell script "dscacheutil -flushcache && killall -HUP mDNSResponder" with administrator privileges
        """
        runAppleScript(script)
    }
}
