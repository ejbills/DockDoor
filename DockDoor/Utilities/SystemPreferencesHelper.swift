import AppKit

class SystemPreferencesHelper {
    private static var resetServices: Set<String> = []

    static let requiresManualGrant: Bool = if #available(macOS 27.3, *) { true } else { false }

    static var accessibilityName: String {
        if requiresManualGrant {
            return String(localized: "System & App Protection Override", comment: "Permission name for Accessibility on macOS 27.3 and later")
        }
        if #available(macOS 27, *) {
            return String(localized: "Device Control and Data Access", comment: "Permission name for Accessibility on macOS 27 and later")
        }
        return String(localized: "Accessibility", comment: "Permission name")
    }

    static var screenRecordingName: String {
        if #available(macOS 15, *) {
            return String(localized: "Screen & System Audio Recording", comment: "Permission name for Screen Recording on macOS 15 and later")
        }
        return String(localized: "Screen Recording", comment: "Permission name")
    }

    static func openAccessibilityPreferences() {
        if !AXIsProcessTrusted(), resetPermissionOnce("Accessibility") {
            AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        }
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        if requiresManualGrant {
            PermissionGrantCoach.shared.show(.accessibility)
        }
    }

    static func openCalendarPreferences() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
    }

    static func openTrackpadPreferences() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension")!)
    }

    static func openScreenRecordingPreferences() {
        if !CGPreflightScreenCaptureAccess(), resetPermissionOnce("ScreenCapture") {
            CGRequestScreenCaptureAccess()
        }
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
        if requiresManualGrant {
            PermissionGrantCoach.shared.show(.screenRecording)
        }
    }

    private static func resetPermissionOnce(_ service: String) -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier, resetServices.insert(service).inserted else { return false }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        task.arguments = ["reset", service, bundleID]
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        do {
            try task.run()
        } catch {
            return false
        }
        task.waitUntilExit()
        return true
    }
}
