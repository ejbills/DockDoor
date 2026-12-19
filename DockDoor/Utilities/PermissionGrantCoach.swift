import AppKit
import SwiftUI

enum SettingsGrantSignal {
    case list
    case picker
    case choice
    case warnings
    case password
    case perAppList
    case confirm
}

/// Reads the grant step from which System Settings windows exist, which needs no permission: every sheet is its own window.
struct SettingsGrantTracker {
    struct Window {
        let id: CGWindowID
        let layer: Int
        let bounds: CGRect
    }

    let flow: PermissionGrantCoach.Flow

    private var paneID: CGWindowID?
    private var pickerID: CGWindowID?
    private var stages: [CGWindowID: SettingsGrantSignal] = [:]
    private var lastStage: SettingsGrantSignal?
    private var choiceHeight: CGFloat?

    init(flow: PermissionGrantCoach.Flow) {
        self.flow = flow
    }

    mutating func update(settingsWindows: [Window]) -> (signal: SettingsGrantSignal, pane: CGRect, active: CGRect)? {
        let pickerLevel = Int(CGWindowLevelForKey(.modalPanelWindow))
        if let picker = settingsWindows.first(where: { $0.layer == pickerLevel }) {
            pickerID = picker.id
        }
        let normal = settingsWindows.filter { $0.layer == 0 }.sorted { $0.id < $1.id }
        guard let pane = normal.first(where: { $0.id == paneID }) ?? normal.first(where: { $0.id != pickerID }) else { return nil }
        paneID = pane.id

        if let picker = settingsWindows.first(where: { $0.id == pickerID }) {
            lastStage = .picker
            return (.picker, pane.bounds, picker.bounds)
        }
        pickerID = nil

        let sheets = normal.filter { $0.id != pane.id }
        guard let newest = sheets.last else {
            return (.list, pane.bounds, pane.bounds)
        }
        if stages[newest.id] == nil {
            let stage = stage(ofNew: newest, stackedOnAnother: sheets.count > 1)
            stages[newest.id] = stage
            lastStage = stage
            if stage == .choice { choiceHeight = newest.bounds.height }
        } else if stages[newest.id] == .choice, let choiceHeight, newest.bounds.height != choiceHeight {
            // The choice sheet turns into the next one in place: taller is the warnings, otherwise the per-app list.
            let stage: SettingsGrantSignal = newest.bounds.height > choiceHeight ? .warnings : .perAppList
            stages[newest.id] = stage
            lastStage = stage
        }
        return (stages[newest.id] ?? .choice, pane.bounds, newest.bounds)
    }

    private func stage(ofNew sheet: Window, stackedOnAnother: Bool) -> SettingsGrantSignal {
        if flow == .screenRecording { return .confirm }
        if stackedOnAnother { return .password }
        switch lastStage {
        case .picker:
            return .choice
        case .choice:
            guard let choiceHeight else { return .warnings }
            return sheet.bounds.height > choiceHeight ? .warnings : .perAppList
        case .warnings, .perAppList:
            return .password
        case .password, .list, .confirm, nil:
            return .perAppList
        }
    }
}

final class PermissionGrantCoach: ObservableObject {
    static let shared = PermissionGrantCoach()

    enum Flow {
        case accessibility
        case screenRecording

        var signals: [SettingsGrantSignal] {
            switch self {
            case .accessibility: [.list, .picker, .choice, .warnings, .password]
            case .screenRecording: [.list, .picker, .confirm]
            }
        }
    }

    enum Recovery {
        case perAppList
        case stillListed
        case removing
    }

    @Published private(set) var flow = Flow.accessibility
    @Published private(set) var stepIndex: Int?
    @Published private(set) var recovery: Recovery?
    @Published private(set) var isGranted = false
    @Published private(set) var width = PermissionGrantCoach.fullWidth

    private var panel: NSPanel?
    private var timer: Timer?
    private var sawConfirm = false
    private var tracker = SettingsGrantTracker(flow: .accessibility)

    static let fullWidth: CGFloat = 290
    private static let narrowWidth: CGFloat = 215
    private static let gap: CGFloat = 12
    private static let settingsBundleIdentifier = "com.apple.systempreferences"

    func show(_ flow: Flow) {
        if panel != nil, self.flow != flow {
            close()
        }
        guard panel == nil, !hasGrant(flow) else { return }
        self.flow = flow
        tracker = SettingsGrantTracker(flow: flow)
        isGranted = false
        recovery = nil
        sawConfirm = false
        stepIndex = 0

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: Self.fullWidth, height: 380),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let host = NSHostingController(rootView: PermissionGrantCoachView(coach: self))
        host.sizingOptions = [.preferredContentSize]
        panel.contentViewController = host
        self.panel = panel
        refresh()
        panel.orderFrontRegardless()

        let timer = Timer(timeInterval: 0.35, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func close() {
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel = nil
    }

    private func hasGrant(_ flow: Flow) -> Bool {
        switch flow {
        case .accessibility: AXIsProcessTrusted()
        case .screenRecording: CGPreflightScreenCaptureAccess()
        }
    }

    private func refresh() {
        guard panel != nil else { return }
        if hasGrant(flow) {
            guard !isGranted else { return }
            isGranted = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                self?.close()
                NSApp.activate(ignoringOtherApps: true)
            }
            return
        }
        guard let settings = NSRunningApplication.runningApplications(withBundleIdentifier: Self.settingsBundleIdentifier).first,
              let reading = tracker.update(settingsWindows: Self.onScreenWindows(of: settings.processIdentifier))
        else {
            if stepIndex != nil { stepIndex = nil }
            return
        }
        apply(reading.signal)
        place(pane: reading.pane, active: reading.active)
    }

    private static func onScreenWindows(of pid: pid_t) -> [SettingsGrantTracker.Window] {
        let descriptors = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        return descriptors.compactMap { descriptor in
            guard (descriptor[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid,
                  let id = (descriptor[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let layer = (descriptor[kCGWindowLayer as String] as? NSNumber)?.intValue,
                  let boundsDictionary = descriptor[kCGWindowBounds as String],
                  let bounds = CGRect(dictionaryRepresentation: boundsDictionary as! CFDictionary)
            else { return nil }
            return SettingsGrantTracker.Window(id: id, layer: layer, bounds: bounds)
        }
    }

    private func apply(_ signal: SettingsGrantSignal) {
        var newRecovery = recovery
        switch signal {
        case .perAppList:
            newRecovery = .perAppList
        case .password:
            if recovery != nil { newRecovery = .removing }
        case .list:
            if recovery == .removing {
                newRecovery = nil
            } else if recovery == .perAppList {
                newRecovery = .stillListed
            }
        case .picker, .choice, .warnings, .confirm:
            newRecovery = nil
        }
        if recovery != newRecovery {
            recovery = newRecovery
        }

        if signal == .confirm {
            sawConfirm = true
        } else if sawConfirm, flow == .screenRecording {
            close()
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let index = flow.signals.firstIndex(of: signal)
        if stepIndex != index {
            stepIndex = index
        }
    }

    /// Both rects are in global display coordinates with a top-left origin.
    private func place(pane: CGRect, active: CGRect) {
        guard let panel, let primaryHeight = NSScreen.screens.first?.frame.height else { return }
        let activeMidpoint = CGPoint(x: active.midX, y: primaryHeight - active.midY)
        let screen = NSScreen.screens.first { $0.frame.contains(activeMidpoint) } ?? NSScreen.screens.first
        guard let visible = screen?.visibleFrame else { return }
        let margin: CGFloat = 8
        let leftRoom = active.minX - Self.gap - (visible.minX + margin)
        let rightRoom = visible.maxX - margin - (active.maxX + Self.gap)

        var newWidth = Self.fullWidth
        var x = visible.minX + margin
        var pinsToBottom = false
        if leftRoom >= Self.fullWidth {
            x = active.minX - Self.gap - Self.fullWidth
        } else if rightRoom >= Self.fullWidth {
            x = active.maxX + Self.gap
        } else if leftRoom >= Self.narrowWidth {
            newWidth = leftRoom
        } else {
            pinsToBottom = active != pane
        }
        if width != newWidth {
            width = newWidth
        }

        let height = panel.frame.height
        let top = primaryHeight - pane.minY
        let y = pinsToBottom
            ? visible.minY + margin
            : min(max(top - height, visible.minY + margin), visible.maxY - height - margin)
        let origin = CGPoint(x: x, y: y)
        if panel.frame.origin != origin {
            panel.setFrameOrigin(origin)
        }
    }
}
