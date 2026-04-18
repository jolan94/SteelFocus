import AppKit

if let app = NSWorkspace.shared.runningApplications.first(where: { $0.localizedName == "Activity Monitor" }) {
    app.forceTerminate()
    print("Terminated")
}
