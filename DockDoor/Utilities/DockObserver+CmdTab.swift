import ApplicationServices
import Carbon
import Cocoa
import Defaults

// AXObserver callback for Cmd+Tab switcher changes
func handleCmdTabSwitcherNotification(observer _: AXObserver, element _: AXUIElement, notificationName: CFString, context: UnsafeMutableRawPointer?) {
    DockObserver.activeInstance?.processCmdTabSwitcherEvent(notificationName)
}

extension DockObserver {
    // MARK: - Cmd+Tab Switcher Monitoring

    func teardownCmdTabObserver() {
        if let observer = cmdTabObserver {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        cmdTabObserver = nil
        cmdTabSwitcherElement = nil
        cmdTabRows = nil
        stopCmdTabPolling()
        DockObserver.isCmdTabSwitcherActive = false

        cmdTabSelection.reset()
        endCmdTabSearchSession()
    }

    func endCmdTabSearchSession(keepSwallowingKeys: Bool = false) {
        let preview = previewCoordinator
        let nativeSessionGeneration = DockObserver.cmdTabNativeSessionGeneration
        Task { @MainActor in
            guard nativeSessionGeneration == DockObserver.cmdTabNativeSessionGeneration else { return }
            DockObserver.dismissCmdTabSearchSession(preview, keepSwallowingKeys: keepSwallowingKeys)
        }
    }

    @MainActor
    private static func dismissCmdTabSearchSession(_ preview: SharedPreviewWindowCoordinator, keepSwallowingKeys: Bool) {
        guard isCmdTabSearchSession else { return }
        if !keepSwallowingKeys {
            isCmdTabSearchSession = false
        }

        let coordinator = preview.windowSwitcherCoordinator
        coordinator.onSelectedIndexChanged = nil
        coordinator.searchQuery = ""
        preview.hideWindow()
        if coordinator.windowSwitcherActive {
            coordinator.setShowing(.both, toState: false)
        }
    }

    // MARK: - On-Demand Polling (Event-Driven)

    func startCmdTabPolling() {
        guard Defaults[.enableCmdTabEnhancements] else { return }
        guard cmdTabObserver == nil else { return }

        attemptCmdTabSubscription()

        if cmdTabObserver == nil {
            cmdTabPollingTimer?.invalidate()
            cmdTabPollingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] timer in
                guard let self else {
                    timer.invalidate()
                    return
                }
                attemptCmdTabSubscription()

                if cmdTabObserver != nil {
                    timer.invalidate()
                    cmdTabPollingTimer = nil
                }
            }
        }
    }

    func stopCmdTabPolling() {
        cmdTabPollingTimer?.invalidate()
        cmdTabPollingTimer = nil
    }

    private func attemptCmdTabSubscription() {
        guard let dockApp = DockUtils.runningDock else {
            return
        }

        let dockAppPID = dockApp.processIdentifier
        let dockAppElement = AXUIElementCreateApplication(dockAppPID)

        guard let processSwitcherList = findCmdTabSwitcherElement(in: dockAppElement) else {
            return
        }

        stopCmdTabPolling()
        subscribeToProcessSwitcher(processSwitcherList: processSwitcherList, dockAppPID: dockAppPID)
        processCmdTabSwitcherChanged()
    }

    private func subscribeToProcessSwitcher(processSwitcherList: AXUIElement, dockAppPID: pid_t) {
        DockObserver.cmdTabNativeSessionGeneration += 1
        if cmdTabObserver != nil {
            teardownCmdTabObserver()
        }
        cmdTabSwitcherElement = processSwitcherList

        guard AXObserverCreate(dockAppPID, handleCmdTabSwitcherNotification, &cmdTabObserver) == .success,
              let cmdTabObserver
        else {
            return
        }

        do {
            try processSwitcherList.subscribeToNotification(cmdTabObserver, kAXSelectedChildrenChangedNotification as String) {
                CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(cmdTabObserver), .commonModes)
            }
            try processSwitcherList.subscribeToNotification(cmdTabObserver, kAXUIElementDestroyedNotification as String)
            DockObserver.isCmdTabSwitcherActive = true
        } catch {
            // Ignore subscription errors
        }
    }

    func processCmdTabSwitcherEvent(_ notification: CFString) {
        guard Defaults[.enableCmdTabEnhancements] else { return }

        let notif = notification as String

        if notif == (kAXSelectedChildrenChangedNotification as String) {
            processCmdTabSwitcherChanged()
            return
        }

        if notif == (kAXUIElementDestroyedNotification as String) {
            teardownCmdTabObserver()
            return
        }
    }

    func processCmdTabSwitcherChanged() {
        guard Defaults[.enableCmdTabEnhancements] else { return }

        if DockObserver.isCmdTabSearchSession {
            reflectNativeSelectionIntoSearchSession()
            return
        }

        guard let dockApp = DockUtils.runningDock else {
            return
        }

        let dockAppElement = AXUIElementCreateApplication(dockApp.processIdentifier)

        guard let selectedItem = getSelectedCmdTabItem(dockElement: dockAppElement) else {
            _ = findCmdTabSwitcherElement(in: dockAppElement)
            return
        }

        let resolvedApp = selectedItem.app
        let appName = resolvedApp?.localizedName ?? selectedItem.title ?? "Unknown"
        let bundleId = resolvedApp?.bundleIdentifier ?? selectedItem.bundleId

        var cachedWindows: [WindowInfo] = []
        if let app = resolvedApp {
            cachedWindows = WindowUtil.collapseNativeTabsIfNeeded(WindowUtil.readCachedWindows(for: app.processIdentifier, sortedBy: .cmdTab))
        }

        let shouldIgnoreSingleWindowApp = Defaults[.ignoreAppsWithSingleWindowInCmdTab] && cachedWindows.count == 1

        if Defaults[.showWindowsFromCurrentSpaceOnlyInCmdTab] {
            cachedWindows = WindowUtil.filterWindowsByCurrentSpace(cachedWindows)
        }

        if Defaults[.showWindowsFromCurrentMonitorOnlyInCmdTab] {
            cachedWindows = WindowUtil.filterWindowsByCurrentMonitor(cachedWindows)
        }

        if !Defaults[.includeHiddenWindowsInCmdTab] {
            cachedWindows = cachedWindows.filter { !$0.isHidden && !$0.isMinimized }
        }

        let elementPos = try? selectedItem.element.position()
        let bestScreen = if let elementPos { NSScreen.screenFromQuartzPoint(elementPos) } else { NSScreen.main! }

        Task { @MainActor [weak self] in
            guard let self else { return }

            if shouldIgnoreSingleWindowApp {
                previewCoordinator.hideWindow()
                return
            }

            if cachedWindows.isEmpty {
                if let app = resolvedApp, Defaults[.showWindowlessAppsInCmdTab] {
                    cachedWindows = [WindowInfo.windowlessEntry(for: app)]
                } else {
                    previewCoordinator.hideWindow()
                    return
                }
            }

            let initialIndex = Defaults[.cmdTabAutoSelectFirstWindow] ? 0 : nil
            previewCoordinator.showWindow(
                appName: appName,
                windows: cachedWindows,
                mouseLocation: DockObserver.getMousePosition(),
                mouseScreen: bestScreen,
                dockItemElement: selectedItem.element,
                overrideDelay: true,
                centeredHoverWindowState: .none,
                onWindowTap: { [weak self] in
                    self?.hideWindowAndResetLastApp()
                },
                bundleIdentifier: bundleId,
                bypassDockMouseValidation: true,
                dockPositionOverride: .cmdTab,
                initialIndex: initialIndex
            )
        }

        if let app = resolvedApp {
            let appPID = app.processIdentifier
            let screenOrigin = bestScreen.frame.origin

            Task.detached { [weak self] in
                guard let self else { return }

                do {
                    var windows = try await WindowUtil.getActiveWindows(of: app, context: .cmdTab)

                    if Defaults[.showWindowsFromCurrentSpaceOnlyInCmdTab] {
                        windows = WindowUtil.filterWindowsByCurrentSpace(windows)
                    }

                    if Defaults[.showWindowsFromCurrentMonitorOnlyInCmdTab] {
                        windows = WindowUtil.filterWindowsByCurrentMonitor(windows)
                    }

                    if !Defaults[.includeHiddenWindowsInCmdTab] {
                        windows = windows.filter { !$0.isHidden && !$0.isMinimized }
                    }

                    guard !windows.isEmpty else { return }
                    let freshWindows = windows

                    await MainActor.run { [weak self] in
                        guard let self else { return }
                        guard let screen = screenOrigin.screen() else { return }

                        let didMerge = previewCoordinator.mergeWindowsIfNeeded(
                            appPID,
                            windows: freshWindows,
                            dockPosition: .cmdTab,
                            bestGuessMonitor: screen
                        )
                        DebugLogger.log("WindowRefresh", details: "Cmd+Tab final merge, PID: \(appPID), windows: \(freshWindows.count), merged: \(didMerge)")
                    }
                } catch {
                    DebugLogger.log("DockObserver+CmdTab", details: "Failed to fetch windows for Cmd+Tab: \(error)")
                }
            }
        }
    }

    // MARK: - Cmd+Tab Session State

    /// Cached state tracking whether the Cmd+Tab switcher is currently active.
    /// Updated by the AXObserver when the switcher appears/disappears.
    static var isCmdTabSwitcherActive = false
    static var isCmdTabSearchSession = false
    private(set) static var cmdTabNativeSessionGeneration = 0

    private func getSelectedCmdTabItem(dockElement: AXUIElement) -> (element: AXUIElement, app: NSRunningApplication?, bundleId: String?, title: String?)? {
        guard let appSwitcherElement = findCmdTabSwitcherElement(in: dockElement) else {
            return nil
        }

        var selectedChildren: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appSwitcherElement, kAXSelectedChildrenAttribute as CFString, &selectedChildren)

        if result == .success,
           let selectedArray = selectedChildren as? [AXUIElement],
           let selectedElement = selectedArray.first
        {
            let resolved = resolveCmdTabRow(selectedElement)
            return (element: selectedElement, app: resolved.app, bundleId: resolved.bundleId, title: resolved.title)
        }

        return nil
    }

    private func resolveCmdTabRow(_ element: AXUIElement) -> (app: NSRunningApplication?, bundleId: String?, title: String?) {
        var resolvedApp: NSRunningApplication?
        var resolvedBundleId: String?
        var resolvedTitle: String?

        if let appURL = try? element.attribute(kAXURLAttribute as String, NSURL.self)?.absoluteURL,
           let bundle = Bundle(url: appURL),
           let bundleIdentifier = bundle.bundleIdentifier
        {
            resolvedBundleId = bundleIdentifier
            resolvedApp = LauncherShortcutResolver.runningApplications(forBundleAt: appURL, bundleIdentifier: bundleIdentifier).first
        }

        if resolvedApp == nil {
            do {
                if let title = try element.title(), !title.isEmpty {
                    resolvedTitle = title
                    let allApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
                    if let app = allApps.first(where: { $0.localizedName == title }) {
                        resolvedApp = app
                    } else {
                        let lowerTitle = title.lowercased()
                        if let app = allApps.first(where: { ($0.localizedName ?? "").lowercased().contains(lowerTitle) || lowerTitle.contains(($0.localizedName ?? "").lowercased()) }) {
                            resolvedApp = app
                        }
                    }
                    if resolvedBundleId == nil { resolvedBundleId = resolvedApp?.bundleIdentifier }
                }
            } catch {
                // ignore
            }
        }

        return (app: resolvedApp, bundleId: resolvedBundleId, title: resolvedTitle)
    }

    func cmdTabSwitcherFrame() -> CGRect? {
        cmdTabSwitcherElement.flatMap { ActiveAppIndicatorDockDetection.appKitFrame(of: $0) }
    }

    func selectedCmdTabPID() -> pid_t? {
        guard let dockApp = DockUtils.runningDock else { return nil }
        let item = getSelectedCmdTabItem(dockElement: AXUIElementCreateApplication(dockApp.processIdentifier))
        return item?.app?.processIdentifier
    }

    func reflectNativeSelectionIntoSearchSession() {
        Task { @MainActor [weak self] in
            self?.applyNativeSelectionToSearchPanel()
        }
    }

    @MainActor
    func applyNativeSelectionToSearchPanel() {
        guard DockObserver.isCmdTabSearchSession,
              let pid = selectedCmdTabPID(),
              cmdTabSelection.nativeSelectionChanged(to: pid) else { return }
        let coordinator = previewCoordinator.windowSwitcherCoordinator
        coordinator.setIndex(to: coordinator.firstSearchIndex(forPID: pid) ?? -1)
    }

    func selectCmdTabRow(for app: NSRunningApplication) {
        let appPID = app.processIdentifier
        guard DockObserver.isCmdTabSwitcherActive,
              let appSwitcherElement = cmdTabSwitcherElement,
              cmdTabSelection.needsWrite(for: appPID)
        else { return }

        func row(in rows: [CmdTabRow]) -> AXUIElement? {
            rows.first { $0.pid == appPID }?.element
                ?? rows.first { row in
                    guard let bundleId = app.bundleIdentifier, let rowBundle = row.bundleId else { return false }
                    return rowBundle.caseInsensitiveCompare(bundleId) == .orderedSame
                }?.element
        }

        var target = cmdTabRows.flatMap(row(in:))
        if target == nil {
            let rows = ((try? appSwitcherElement.children()) ?? []).map { element in
                let resolved = resolveCmdTabRow(element)
                return CmdTabRow(element: element, pid: resolved.app?.processIdentifier, bundleId: resolved.bundleId)
            }
            cmdTabRows = rows
            target = row(in: rows)
        }
        guard let target else {
            DebugLogger.log("CmdTabSelection", details: "no matching row found")
            return
        }

        var setResult = AXUIElementSetAttributeValue(appSwitcherElement, kAXSelectedChildrenAttribute as CFString, [target] as NSArray)
        if setResult != .success {
            setResult = AXUIElementSetAttributeValue(target, kAXSelectedAttribute as CFString, kCFBooleanTrue)
        }
        if setResult != .success {
            DebugLogger.log("CmdTabSelection", details: "Failed to move native Cmd+Tab selection (AXError \(setResult.rawValue))")
            cmdTabSelection.writeFailed()
            return
        }
        cmdTabSelection.markInSync(with: appPID)
    }

    private func findCmdTabSwitcherElement(in dockElement: AXUIElement) -> AXUIElement? {
        do {
            let children = try dockElement.children() ?? []

            for child in children {
                let subrole = try? child.subrole()
                if let subrole, subrole == "AXProcessSwitcherList" {
                    return child
                }

                if let found = findCmdTabSwitcherElement(in: child) {
                    return found
                }
            }
        } catch {
            // Element might not be accessible
        }

        return nil
    }
}

struct CmdTabRow {
    let element: AXUIElement
    let pid: pid_t?
    let bundleId: String?
}

struct CmdTabSelectionTracker: Equatable {
    private(set) var lastSyncedPID: pid_t?
    private(set) var userMoveGeneration = 0
    private(set) var writesDisabled = false

    mutating func nativeSelectionChanged(to pid: pid_t) -> Bool {
        guard pid != lastSyncedPID else { return false }
        userMoveGeneration += 1
        lastSyncedPID = pid
        return true
    }

    func needsWrite(for pid: pid_t?) -> Bool {
        guard !writesDisabled else { return false }
        guard let pid else { return true }
        return pid != lastSyncedPID
    }

    mutating func markInSync(with pid: pid_t?) { lastSyncedPID = pid }
    mutating func writeFailed() { writesDisabled = true }
    mutating func reset() {
        let next = userMoveGeneration + 1
        self = CmdTabSelectionTracker()
        userMoveGeneration = next
    }
}

enum CmdTabSearchLayout {
    static let barHeight: CGFloat = 40
    static let topGap: CGFloat = 8
    static let stripGap: CGFloat = 12
    static let minimumHeight: CGFloat = 120

    static func panelTop(in visibleFrame: CGRect) -> CGFloat {
        visibleFrame.maxY - barHeight - topGap
    }

    static func origin(for size: CGSize, in visibleFrame: CGRect) -> CGPoint {
        CGPoint(
            x: max(visibleFrame.minX, min(visibleFrame.midX - size.width / 2, visibleFrame.maxX - size.width)),
            y: max(visibleFrame.minY, panelTop(in: visibleFrame) - size.height)
        )
    }

    static func heightBudget(in visibleFrame: CGRect, stripTop: CGFloat) -> CGFloat {
        max(panelTop(in: visibleFrame) - (stripTop + stripGap), minimumHeight)
    }
}

enum CmdTabSessionKey {
    enum Disposition: Equatable {
        case escape
        case passToSystem
        case consume
    }

    static func disposition(forKeyCode keyCode: Int64) -> Disposition {
        switch keyCode {
        case Int64(kVK_Escape): .escape
        case Int64(kVK_Tab), Int64(kVK_ANSI_Grave): .passToSystem
        default: .consume
        }
    }
}
