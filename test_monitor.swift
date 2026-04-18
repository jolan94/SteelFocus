import AppKit

let apps = NSWorkspace.shared.runningApplications
for app in apps {
    if app.localizedName == "Activity Monitor" {
        print("Found Activity Monitor")
    }
}
