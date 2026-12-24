import ApplicationServices
import Carbon.HIToolbox.Events
import Cocoa
import Defaults
import IOKit

struct ApplicationInfo: Sendable {
    let processIdentifier: pid_t
    let bundleIdentifier: String?
    let localizedName: String?

    func app() -> NSRunningApplication? {
        LauncherShortcutResolver.application(forProcessIdentifier: processIdentifier)
    }
}

struct ApplicationReturnType {
    enum Status: Equatable {
        case success(NSRunningApplication)
        case unresolvedInstance(bundleIdentifier: String, fallback: NSRunningApplication)
        case notRunning(bundleIdentifier: String)
        case notFound

        var previewOrGestureApplication: NSRunningApplication? {
            switch self {
            case let .success(app), let .unresolvedInstance(_, app): app
            case .notRunning, .notFound: nil
            }
        }

        var resolvedApplication: NSRunningApplication? {
            guard case let .success(app) = self else { return nil }
            return app
        }
    }

    let status: Status
    let dockItemElement: AXUIElement?
    let isRunning: Bool?

    init(status: Status, dockItemElement: AXUIElement?, isRunning: Bool? = nil) {
        self.status = status
        self.dockItemElement = dockItemElement
        self.isRunning = isRunning
    }
}

struct FolderDockItemInfo {
    let url: URL
    let title: String
    let dockItemElement: AXUIElement
}

struct ApplicationDockItem {
    let element: AXUIElement
    let url: URL
    let bundleIdentifier: String
}

func handleSelectedDockItemChangedNotification(observer _: AXObserver, element _: AXUIElement, notificationName _: CFString, context: UnsafeMutableRawPointer?) {
    DispatchQueue.main.async {
        DockObserver.activeInstance?.processSelectedDockItemChanged()
    }
}

final class DockObserver {
    private enum VerticalScrollAction {
        case maximize
        case center
    }

    private struct PendingRestoreState {
        let windowId: CGWindowID
        let processIdentifier: pid_t
        let action: VerticalScrollAction
        let originalFrame: CGRect
        let expirationDate: Date
    }

    private struct CachedTitleBarInfo {
        let window: WindowInfo
        let windowFrame: CGRect
        let titleBarRect: CGRect
        let timestamp: Date
    }

    weak static var activeInstance: DockObserver?
    let previewCoordinator: SharedPreviewWindowCoordinator
    private let instanceOrdering = DockAppInstanceOrdering()

    var axObserver: AXObserver?
    private var previousStatus: ApplicationReturnType.Status?

    private var currentDockPID: pid_t?
    private var healthCheckTimer: Timer?
    private static let postingCanarySubtype: Int16 = 0x0D0D
    private(set) static var canPostEvents = true
    private var postingCanaryMonitor: Any?
    private var postingCanaryPending = false
    private var postingCanaryMisses = 0
    private var lastPostingCanaryUptime: TimeInterval = 0
    private var subscribedDockList: AXUIElement?
    private var accessibilityPromptShown = false
    private var awaitingAccessibilityGrant = false

    // Cmd+Tab switcher monitoring (accessed from extension file)
    var cmdTabObserver: AXObserver?
    var cmdTabPollingTimer: Timer?
    var cmdTabSelection = CmdTabSelectionTracker()
    var cmdTabSwitcherElement: AXUIElement?
    var cmdTabRows: [CmdTabRow]?

    private var eventTap: CFMachPort?
    private var eventTapRunLoopSource: CFRunLoopSource?
    private var eventTapSettingsObserver: Defaults.Observation?
    private var heldDockMouseDown: CGEvent?

    // Dock click behavior state
    var currentClickedAppPID: pid_t?
    var lastHoveredPID: pid_t?
    var lastHoveredAppWasFrontmost: Bool = false
    var lastHoveredAppNeedsRestore: Bool = false
    var lastHoveredAppHadWindows: Bool = false

    // Scroll gesture state
    private var lastDockScrollActionTime: Date = .distantPast
    private let dockScrollActionDebounceInterval: TimeInterval = 0.3
    private var lastTitleBarScrollActionTime: Date = .distantPast
    private var pendingTitleBarRestoreState: PendingRestoreState?

    private let titleBarScrollActionDebounceInterval: TimeInterval = 0.35
    private let minimumTitleBarScrollDelta: Double = 0.15
    private let fallbackTitleBarHeight: CGFloat = 48
    private let maximumTitleBarHeight: CGFloat = 72

    private var cachedTitleBarInfo: CachedTitleBarInfo?
    private var titleBarRefreshScheduled = false
    private let titleBarCacheMaxAge: TimeInterval = 1.0

    private var centeredWindowScale: CGFloat {
        min(max(Defaults[.titleBarScrollCenteredWindowScale], 0.2), 1.0)
    }

    private var centeredWindowWidthScale: CGFloat {
        min(max(Defaults[.titleBarScrollCenteredWindowWidthScale], 0.2), 1.0)
    }

    private var centeredWindowHeightScale: CGFloat {
        min(max(Defaults[.titleBarScrollCenteredWindowHeightScale], 0.2), 1.0)
    }

    private var centeredWindowLockAspectRatio: Bool {
        Defaults[.titleBarScrollCenteredWindowLockAspectRatio]
    }

    private var centeredWindowSizingMode: TitleBarCenteredWindowSizingMode {
        Defaults[.titleBarScrollCenteredWindowSizingMode]
    }

    @MainActor private static func isSpecialControlsApp(_ bundleId: String?) -> Bool {
        (bundleId == calendarAppIdentifier && Defaults[.enableCalendarWidget]) ||
            (isMediaApp(bundleId) && Defaults[.enableMediaWidget])
    }

    init(previewCoordinator: SharedPreviewWindowCoordinator) {
        self.previewCoordinator = previewCoordinator
        DockObserver.activeInstance = self
        postingCanaryMonitor = NSEvent.addLocalMonitorForEvents(matching: .applicationDefined) { [weak self] event in
            guard event.subtype.rawValue == DockObserver.postingCanarySubtype else { return event }
            self?.postingCanaryArrived()
            return nil
        }
        setupSelectedDockItemObserver()
        startHealthCheckTimer()
        enableDockClickDetection()
        eventTapSettingsObserver = Defaults.observe(
            keys: .dockPreviewActivationMode, .shouldHideOnDockItemClick, .dockClickAction,
            .enableDockScrollGesture, .enableTitleBarScrollGesture,
            options: []
        ) { [weak self] in
            DispatchQueue.main.async {
                self?.removeEventTap()
                self?.setupEventTap()
            }
        }
    }

    deinit {
        if DockObserver.activeInstance === self {
            DockObserver.activeInstance = nil
        }
        if let postingCanaryMonitor {
            NSEvent.removeMonitor(postingCanaryMonitor)
        }
        healthCheckTimer?.invalidate()
        eventTapSettingsObserver?.invalidate()
        teardownObserver()
        teardownCmdTabObserver()

        removeEventTap()
    }

    private func startHealthCheckTimer() {
        healthCheckTimer?.invalidate()
        healthCheckTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.performHealthCheck()
        }
    }

    private func resetAfterDockRebuild() {
        instanceOrdering.reset()
        reset()
    }

    func reset() {
        teardownObserver()
        teardownCmdTabObserver()
        setupSelectedDockItemObserver()
        removeEventTap()
        setupEventTap()
    }

    private func performHealthCheck() {
        if awaitingAccessibilityGrant, AXIsProcessTrusted() {
            awaitingAccessibilityGrant = false
            askUserToRestartApplication()
            return
        }

        if hasInputSinceLastPostingCanary {
            sendPostingCanary()
        }

        guard let currentDockPID else {
            setupSelectedDockItemObserver()
            return
        }

        let currentDockApp = DockUtils.runningDock

        if currentDockApp?.processIdentifier != currentDockPID {
            resetAfterDockRebuild()
            return
        }

        // Verify the subscribed dock list element is still valid
        // If the dock rebuilds its UI, the element becomes invalid and notifications stop
        if let subscribedElement = subscribedDockList {
            var role: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(subscribedElement, kAXRoleAttribute as CFString, &role)
            if result == .invalidUIElement || result == .cannotComplete {
                resetAfterDockRebuild()
            }
        } else if axObserver != nil {
            // We have an observer but no subscribed element reference - reset to fix state
            resetAfterDockRebuild()
        }

        if let subscribedElement = subscribedDockList,
           let children = try? AXUIElementCreateApplication(currentDockPID).children(),
           let currentList = children.first(where: { (try? $0.role()) == kAXListRole }),
           !CFEqual(currentList, subscribedElement)
        {
            resetAfterDockRebuild()
            return
        }

        // Check event tap health
        if let eventTap {
            if !CGEvent.tapIsEnabled(tap: eventTap) {
                removeEventTap()
                setupEventTap()
            }
        } else {
            setupEventTap()
        }
    }

    private var hasInputSinceLastPostingCanary: Bool {
        guard let idle = DockObserver.hidIdleSeconds else { return true }
        return idle + 0.5 < ProcessInfo.processInfo.systemUptime - lastPostingCanaryUptime
    }

    private static var hidIdleSeconds: TimeInterval? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }
        let idle = IORegistryEntryCreateCFProperty(service, "HIDIdleTime" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? NSNumber
        return idle.map { $0.doubleValue / 1_000_000_000 }
    }

    private func sendPostingCanary() {
        if postingCanaryPending {
            postingCanaryMisses += 1
            if postingCanaryMisses >= 2, DockObserver.canPostEvents {
                updateCanPostEvents(false)
            }
        }
        postingCanaryPending = true
        NSEvent.otherEvent(
            with: .applicationDefined,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: DockObserver.postingCanarySubtype,
            data1: 0,
            data2: 0
        )?.cgEvent?.postToPid(getpid())
        lastPostingCanaryUptime = ProcessInfo.processInfo.systemUptime
    }

    private func postingCanaryArrived() {
        postingCanaryPending = false
        postingCanaryMisses = 0
        if !DockObserver.canPostEvents {
            updateCanPostEvents(true)
        }
    }

    private func updateCanPostEvents(_ canPostEvents: Bool) {
        DockObserver.canPostEvents = canPostEvents
        DebugLogger.log("DockObserver", details: "Event posting \(canPostEvents ? "allowed" : "refused"), rebuilding event taps")
        (NSApp.delegate as? AppDelegate)?.recoverObserversAndTaps()
    }

    private func teardownObserver() {
        if let observer = axObserver {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        axObserver = nil
        currentDockPID = nil
        subscribedDockList = nil
    }

    private func setupSelectedDockItemObserver() {
        guard let dockApp = DockUtils.runningDock else {
            return
        }

        let dockAppPID = dockApp.processIdentifier
        let dockAppElement = AXUIElementCreateApplication(dockAppPID)

        guard AXIsProcessTrusted() else {
            // The health check retries setup every 5 seconds until trusted; show the prompt once per launch.
            awaitingAccessibilityGrant = true
            guard !accessibilityPromptShown else { return }
            accessibilityPromptShown = true
            let permissionName = SystemPreferencesHelper.accessibilityName
            MessageUtil.showAlert(
                title: String(localized: "\(permissionName) Permission Required", comment: "Alert title, with the permission's name"),
                message: SystemPreferencesHelper.requiresManualGrant
                    ? String(localized: "DockDoor needs the \(permissionName) permission to function. Click OK to open System Settings, where a guide walks you through adding DockDoor. A restart is required after granting permissions.", comment: "Alert message on macOS 27.3 and later, with the permission's name")
                    : String(localized: "You need to enable the \(permissionName) permission for DockDoor to function, click OK to open System Settings. A restart is required after granting permissions.", comment: "Alert message, with the permission's name"),
                actions: [.ok, .cancel],
                completion: { _ in
                    SystemPreferencesHelper.openAccessibilityPreferences()
                }
            )
            return
        }

        currentDockPID = dockAppPID

        guard let children = try? dockAppElement.children(),
              let axList = children.first(where: { element in
                  (try? element.role()) == kAXListRole
              })
        else {
            return
        }

        if AXObserverCreate(dockAppPID, handleSelectedDockItemChangedNotification, &axObserver) != .success {
            return
        }

        guard let axObserver else { return }

        do {
            try axList.subscribeToNotification(axObserver, kAXSelectedChildrenChangedNotification) {
                CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(axObserver), .commonModes)
            }
            subscribedDockList = axList
        } catch {
            return
        }
    }

    func hideWindowAndResetLastApp() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            previewCoordinator.hideWindow()
        }
    }

    @MainActor func processSelectedDockItemChanged() {
        let currentMouseLocation = DockObserver.getMousePosition()

        guard !previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive else {
            return
        }

        guard Defaults[.dockPreviewActivationMode] == .hover else {
            return
        }

        if handleHoveredFolderDockItemIfNeeded(mouseLocation: currentMouseLocation) {
            return
        }

        showPreviewForHoveredDockApp(
            mouseLocation: currentMouseLocation,
            overrideDelay: false,
            refreshLogContext: "dock hover"
        )
    }

    private static func previewInstances(of app: NSRunningApplication) -> [NSRunningApplication] {
        Defaults[.groupAppInstancesInDock] ? LauncherShortcutResolver.siblingInstances(of: app) : [app]
    }

    private static func previewableWindows(from cachedWindows: [WindowInfo], mouseLocation: CGPoint) -> [WindowInfo] {
        var windows = WindowUtil.collapseNativeTabsIfNeeded(cachedWindows)

        if Defaults[.ignoreAppsWithSingleWindow], windows.count <= 1 {
            windows = []
        }

        if Defaults[.showWindowsFromCurrentSpaceOnly], !windows.isEmpty {
            windows = WindowUtil.filterWindowsByCurrentSpace(windows)
        }

        if Defaults[.showWindowsFromCurrentMonitorOnly], !windows.isEmpty {
            windows = WindowUtil.filterWindowsByCurrentMonitor(windows, mouseLocation: mouseLocation)
        }

        if !Defaults[.includeHiddenWindowsInDockPreview] {
            windows = windows.filter { !$0.isHidden && !$0.isMinimized }
        }

        return windows
    }

    @MainActor
    private func showPreviewForHoveredDockApp(mouseLocation currentMouseLocation: CGPoint, overrideDelay: Bool, refreshLogContext: String) {
        let appUnderMouseElement = DebugLogger.measureSlow("getDockItemAppStatusUnderMouse", thresholdMs: 100) {
            getDockItemAppStatusUnderMouse()
        }

        guard let dockItemElement = appUnderMouseElement.dockItemElement
        else {
            return
        }

        guard Defaults[.enableDockPreviews] else { return }

        if case let .notRunning(bundleIdentifier) = appUnderMouseElement.status {
            if canShowSpecialPreview(forNotRunningBundleIdentifier: bundleIdentifier) {
                let mouseScreen = NSScreen.screenFromQuartzPoint(currentMouseLocation)
                let convertedMouseLocation = DockObserver.nsPointFromCGPoint(currentMouseLocation, forScreen: mouseScreen)
                let appName = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier)
                    .flatMap { Bundle(url: $0) }
                    .flatMap { $0.infoDictionary?["CFBundleDisplayName"] as? String ?? $0.infoDictionary?["CFBundleName"] as? String }
                    ?? MediaRemoteService.shared.activeAppName
                    ?? "Unknown"
                previewCoordinator.showWindow(
                    appName: appName,
                    windows: [],
                    mouseLocation: convertedMouseLocation,
                    mouseScreen: mouseScreen,
                    dockItemElement: dockItemElement,
                    overrideDelay: overrideDelay,
                    onWindowTap: { [weak self] in self?.hideWindowAndResetLastApp() },
                    bundleIdentifier: bundleIdentifier
                )
            }
            return
        }

        guard let currentApp = appUnderMouseElement.status.previewOrGestureApplication else {
            return
        }

        if WindowUtil.isAppFiltered(currentApp) {
            return
        }

        let currentAppInfo = ApplicationInfo(
            processIdentifier: currentApp.processIdentifier,
            bundleIdentifier: currentApp.bundleIdentifier,
            localizedName: currentApp.localizedName
        )

        let appsToFetchWindowsFrom = Self.previewInstances(of: currentApp)

        guard !appsToFetchWindowsFrom.isEmpty else { return }

        var cachedWindows: [WindowInfo] = []
        for appInstance in appsToFetchWindowsFrom {
            cachedWindows.append(contentsOf: WindowUtil.readCachedWindows(for: appInstance.processIdentifier))
        }

        lastHoveredPID = currentApp.processIdentifier
        lastHoveredAppWasFrontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier == currentApp.processIdentifier
        lastHoveredAppNeedsRestore = currentApp.isHidden || cachedWindows.contains(where: \.isMinimized)
        lastHoveredAppHadWindows = !cachedWindows.isEmpty

        cachedWindows = Self.previewableWindows(from: cachedWindows, mouseLocation: currentMouseLocation)

        let mouseScreen = NSScreen.screenFromQuartzPoint(currentMouseLocation)
        let convertedMouseLocation = DockObserver.nsPointFromCGPoint(currentMouseLocation, forScreen: mouseScreen)
        let screenOrigin = mouseScreen.frame.origin
        let currentAppPID = currentApp.processIdentifier
        let currentAppBundleId = currentApp.bundleIdentifier

        if cachedWindows.isEmpty, Defaults[.showWindowlessAppsInDockPreview] {
            cachedWindows = [WindowInfo.windowlessEntry(for: currentApp)]
        }

        let shouldShowCachedPreview = !cachedWindows.isEmpty ||
            (Self.isSpecialControlsApp(currentApp.bundleIdentifier) && Defaults[.showSpecialAppControls])

        if shouldShowCachedPreview {
            previewCoordinator.showWindow(
                appName: currentAppInfo.localizedName ?? "Unknown",
                windows: cachedWindows,
                mouseLocation: convertedMouseLocation,
                mouseScreen: mouseScreen,
                dockItemElement: dockItemElement,
                overrideDelay: overrideDelay,
                onWindowTap: { [weak self] in
                    self?.hideWindowAndResetLastApp()
                },
                bundleIdentifier: currentAppInfo.bundleIdentifier
            )
            previousStatus = .success(currentApp)
        }

        Task.detached { [weak self] in
            guard let self else { return }

            do {
                var windows: [WindowInfo] = []
                for appInstance in appsToFetchWindowsFrom {
                    try await windows.append(contentsOf: DebugLogger.measureAsync("getActiveWindows (\(refreshLogContext))", details: "PID: \(appInstance.processIdentifier)") {
                        try await WindowUtil.getActiveWindows(of: appInstance)
                    })
                }

                if Defaults[.showWindowsFromCurrentSpaceOnly] {
                    windows = WindowUtil.filterWindowsByCurrentSpace(windows)
                }

                if Defaults[.showWindowsFromCurrentMonitorOnly] {
                    windows = WindowUtil.filterWindowsByCurrentMonitor(windows, mouseLocation: currentMouseLocation)
                }

                if !Defaults[.includeHiddenWindowsInDockPreview] {
                    windows = windows.filter { !$0.isHidden && !$0.isMinimized }
                }

                let freshWindows = windows

                await MainActor.run { [weak self] in
                    guard let self else { return }

                    let currentAppStatus = getDockItemAppStatusUnderMouse()
                    guard let stillHoveredApp = currentAppStatus.status.previewOrGestureApplication,
                          stillHoveredApp.processIdentifier == currentAppPID
                    else { return }

                    let dockPosition = DockUtils.getDockPosition()
                    guard let monitor = screenOrigin.screen() else { return }

                    if freshWindows.isEmpty {
                        if !Self.isSpecialControlsApp(currentAppBundleId) || !Defaults[.showSpecialAppControls] {
                            return
                        }
                    }

                    let didMerge = previewCoordinator.mergeWindowsIfNeeded(
                        currentAppPID,
                        windows: freshWindows,
                        dockPosition: dockPosition,
                        bestGuessMonitor: monitor
                    )
                    DebugLogger.log("WindowRefresh", details: "\(refreshLogContext) final merge, PID: \(currentAppPID), windows: \(freshWindows.count), merged: \(didMerge)")
                }
            } catch {
                DebugLogger.log("DockObserver", details: "Failed to fetch windows for \(refreshLogContext): \(error)")
            }
        }
    }

    @MainActor
    private func handleHoveredFolderDockItemIfNeeded(mouseLocation: CGPoint) -> Bool {
        guard let folderItem = getHoveredFolderDockItem() else { return false }

        _ = showFolderPreviewIfPossible(folderItem: folderItem, mouseLocation: mouseLocation)
        return true
    }

    @MainActor
    private func showHoveredFolderDockItemPreviewIfPossible(mouseLocation: CGPoint) -> Bool {
        guard let folderItem = getHoveredFolderDockItem() else { return false }
        return showFolderPreviewIfPossible(folderItem: folderItem, mouseLocation: mouseLocation)
    }

    @MainActor
    private func showFolderPreviewIfPossible(folderItem: FolderDockItemInfo, mouseLocation: CGPoint) -> Bool {
        guard Defaults[.enableDockPreviews],
              Defaults[.enableFolderWidget]
        else {
            return false
        }

        guard let accessibleURL = FolderWidgetAuthorization.accessibleURL(for: folderItem.url) else {
            return false
        }

        let mouseScreen = NSScreen.screenFromQuartzPoint(mouseLocation)
        let convertedMouseLocation = DockObserver.nsPointFromCGPoint(mouseLocation, forScreen: mouseScreen)

        previewCoordinator.showFolderWidget(
            folderURL: accessibleURL,
            folderName: folderItem.title,
            mouseLocation: convertedMouseLocation,
            mouseScreen: mouseScreen,
            dockItemElement: folderItem.dockItemElement
        )

        return true
    }

    /// Returns the currently selected (hovered) dock item, if any.
    private func getSelectedDockItem() -> AXUIElement? {
        guard let dockAppPID = currentDockPID else {
            return nil
        }

        let dockAppElement = AXUIElementCreateApplication(dockAppPID)

        var dockItems: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dockAppElement, kAXChildrenAttribute as CFString, &dockItems) == .success,
              let dockItems = dockItems as? [AXUIElement],
              !dockItems.isEmpty
        else {
            return nil
        }

        var selectedChildren: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dockItems.first!, kAXSelectedChildrenAttribute as CFString, &selectedChildren) == .success,
              let selected = selectedChildren as? [AXUIElement],
              let hoveredItem = selected.first
        else {
            return nil
        }

        if previewCoordinator.isDockRevealActive, !isPointOverDockItem(DockObserver.getMousePosition(), item: hoveredItem) {
            return nil
        }

        return hoveredItem
    }

    func getHoveredDockItemElement() -> AXUIElement? {
        getSelectedDockItem()
    }

    func getHoveredApplicationDockItem() -> AXUIElement? {
        guard let item = getSelectedDockItem(),
              (try? item.subrole()) == "AXApplicationDockItem"
        else {
            return nil
        }
        return item
    }

    func getHoveredFolderDockItem() -> FolderDockItemInfo? {
        guard let item = getSelectedDockItem() else { return nil }
        guard (try? item.subrole()) != "AXApplicationDockItem" else { return nil }
        guard let url = try? item.attribute(kAXURLAttribute, NSURL.self)?.absoluteURL else { return nil }
        guard url.pathExtension != "app" else { return nil }

        let values = try? url.resourceValues(forKeys: [.isDirectoryKey])
        guard values?.isDirectory == true else { return nil }

        let title = (try? item.title()) ?? FileManager.default.displayName(atPath: url.path)
        return FolderDockItemInfo(url: url, title: title, dockItemElement: item)
    }

    /// Returns all dock item children from the dock list.
    private func getAllDockItemChildren() -> [AXUIElement]? {
        guard let dockAppPID = currentDockPID else {
            return nil
        }

        let dockAppElement = AXUIElementCreateApplication(dockAppPID)

        var dockItems: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dockAppElement, kAXChildrenAttribute as CFString, &dockItems) == .success,
              let dockItemsList = dockItems as? [AXUIElement],
              let dockList = dockItemsList.first
        else {
            return nil
        }

        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dockList, kAXChildrenAttribute as CFString, &children) == .success,
              let dockChildren = children as? [AXUIElement]
        else {
            return nil
        }

        return dockChildren
    }

    static func applicationDockItems(from elements: [AXUIElement], reusing knownItem: ApplicationDockItem? = nil) -> [ApplicationDockItem] {
        elements.compactMap { item in
            if let knownItem, CFEqual(knownItem.element, item) { return knownItem }
            guard (try? item.subrole()) == "AXApplicationDockItem",
                  let url = try? item.attribute(kAXURLAttribute, NSURL.self)?.absoluteURL,
                  let bundleIdentifier = Bundle(url: url)?.bundleIdentifier
            else { return nil }
            return ApplicationDockItem(element: item, url: url, bundleIdentifier: bundleIdentifier)
        }
    }

    func resolveInstances(of items: [ApplicationDockItem], runningApps: [NSRunningApplication]? = nil) -> [ApplicationReturnType] {
        guard let first = items.first else { return [] }
        let apps = runningApps ?? LauncherShortcutResolver.runningApplications(forBundleAt: first.url, bundleIdentifier: first.bundleIdentifier)
        let states = items.map { try? $0.element.appIsRunning() }
        let pids: [pid_t?] = if items.count > 1 {
            instanceOrdering.processIdentifiers(
                for: apps.map(DockAppInstanceOrdering.Process.init),
                items: zip(items, states).map { .init(element: $0.element, isRunning: $1) },
                bundleIdentifier: first.bundleIdentifier
            )
        } else {
            [states[0] == false ? nil : apps.first?.processIdentifier]
        }
        let fallbacks = DockAppInstanceOrdering.fallbackProcessIdentifiers(
            runningPIDs: apps.map(\.processIdentifier),
            runningStates: states,
            resolvedPIDs: pids
        )
        return items.indices.map { index in
            let status: ApplicationReturnType.Status = if apps.isEmpty || states[index] == false {
                .notRunning(bundleIdentifier: first.bundleIdentifier)
            } else if let pid = pids[index], let app = apps.first(where: { $0.processIdentifier == pid }) {
                .success(app)
            } else if let app = apps.first(where: { $0.processIdentifier == fallbacks[index] }) ?? apps.first {
                .unresolvedInstance(bundleIdentifier: first.bundleIdentifier, fallback: app)
            } else {
                .notFound
            }
            return ApplicationReturnType(status: status, dockItemElement: items[index].element, isRunning: states[index])
        }
    }

    func resolvedApplicationDockItems() -> [ApplicationReturnType] {
        let elements = (getAllDockItemChildren() ?? []).filter { (try? $0.subrole()) == "AXApplicationDockItem" }
        let items = Self.applicationDockItems(from: elements)
        var resolutions: [String: [ApplicationReturnType]] = [:]
        for item in items where resolutions[item.bundleIdentifier] == nil {
            resolutions[item.bundleIdentifier] = resolveInstances(of: items.filter { $0.bundleIdentifier == item.bundleIdentifier })
        }
        return elements.map { element in
            guard let item = items.first(where: { CFEqual($0.element, element) }),
                  let result = resolutions[item.bundleIdentifier]?.first(where: {
                      $0.dockItemElement.map { CFEqual($0, element) } == true
                  })
            else { return Self.unidentifiedDockItemStatus(element) }
            return result
        }
    }

    private static func unidentifiedDockItemStatus(_ element: AXUIElement) -> ApplicationReturnType {
        let app = (try? element.title()).flatMap { WindowUtil.findRunningApplicationByName(named: $0) }
        return ApplicationReturnType(status: app.map { .success($0) } ?? .notFound, dockItemElement: element, isRunning: try? element.appIsRunning())
    }

    func runningApplicationsInDockOrder() -> [NSRunningApplication] {
        var seen = Set<pid_t>()
        return resolvedApplicationDockItems().compactMap { result in
            guard result.isRunning == true, let app = result.status.previewOrGestureApplication,
                  seen.insert(app.processIdentifier).inserted
            else { return nil }
            return app
        }
    }

    func recordAppActivation(_ activatedApp: NSRunningApplication) {
        let now = Date()
        guard instanceOrdering.hasPendingClick else { return }
        let app = LauncherShortcutResolver.resolvingInPlaceReexec(activatedApp)
        guard let bundleIdentifier = LauncherShortcutResolver.owningShortcutBundleIdentifier(of: app) ?? app.bundleIdentifier else { return }
        instanceOrdering.recordActivation(of: .init(app), bundleIdentifier: bundleIdentifier, now: now)
    }

    func getDockItemAppStatusUnderMouse() -> ApplicationReturnType {
        guard let hoveredDockItem = getHoveredApplicationDockItem() else {
            return ApplicationReturnType(status: .notFound, dockItemElement: nil)
        }
        guard let item = Self.applicationDockItems(from: [hoveredDockItem]).first else {
            return Self.unidentifiedDockItemStatus(hoveredDockItem)
        }

        let apps = LauncherShortcutResolver.runningApplications(forBundleAt: item.url, bundleIdentifier: item.bundleIdentifier)
        let matchingItems = apps.count > 1
            ? Self.applicationDockItems(from: getAllDockItemChildren() ?? [], reusing: item).filter { $0.bundleIdentifier == item.bundleIdentifier }
            : [item]
        return resolveInstances(of: matchingItems, runningApps: apps).first { result in
            result.dockItemElement.map { CFEqual($0, hoveredDockItem) } == true
        } ?? ApplicationReturnType(status: .notFound, dockItemElement: hoveredDockItem)
    }

    func dockItemAppStatus(at point: CGPoint) -> ApplicationReturnType {
        let status = getDockItemAppStatusUnderMouse()
        guard let item = status.dockItemElement, isPointOverDockItem(point, item: item) else {
            return ApplicationReturnType(status: .notFound, dockItemElement: nil)
        }
        return status
    }

    static func getMousePosition() -> NSPoint {
        guard let event = CGEvent(source: nil) else {
            fatalError("Unable to get mouse event")
        }

        let mouseLocation = event.location

        let mousePosition = NSPoint(x: mouseLocation.x, y: mouseLocation.y)
        return mousePosition
    }

    private static func computeOffsets(for screen: NSScreen, primaryScreen: NSScreen) -> (CGFloat, CGFloat) {
        var offsetLeft = screen.frame.origin.x
        var offsetTop = primaryScreen.frame.size.height - (screen.frame.origin.y + screen.frame.size.height)

        if screen == primaryScreen {
            offsetTop = 0
            offsetLeft = 0
        }

        return (offsetLeft, offsetTop)
    }

    static func nsPointFromCGPoint(_ point: CGPoint, forScreen: NSScreen?) -> NSPoint {
        guard let screen = forScreen,
              let primaryScreen = NSScreen.screens.first
        else {
            return NSPoint(x: point.x, y: point.y)
        }

        let (_, offsetTop) = computeOffsets(for: screen, primaryScreen: primaryScreen)

        let y: CGFloat
        if screen == primaryScreen {
            y = screen.frame.size.height - point.y
        } else {
            let screenBottomOffset = primaryScreen.frame.size.height - (screen.frame.size.height + offsetTop)
            y = screen.frame.size.height + screenBottomOffset - (point.y - offsetTop)
        }

        return NSPoint(x: point.x, y: y)
    }

    static func cgPointFromNSPoint(_ point: CGPoint, forScreen: NSScreen?) -> CGPoint {
        guard let screen = forScreen,
              let primaryScreen = NSScreen.screens.first
        else {
            return CGPoint(x: point.x, y: point.y)
        }

        let (_, offsetTop) = computeOffsets(for: screen, primaryScreen: primaryScreen)
        let menuScreenHeight = screen.frame.maxY

        return CGPoint(x: point.x, y: menuScreenHeight - point.y + offsetTop)
    }

    // Enable dock click detection
    func enableDockClickDetection() {
        setupEventTap()
    }

    private func removeEventTap() {
        if let eventTap {
            EventTapThread.shared.remove(eventTap, source: eventTapRunLoopSource)
        }
        eventTap = nil
        eventTapRunLoopSource = nil
    }

    static let dockProximityBand: CGFloat = 220
    private static let dockItemHoverSlop: CGFloat = 8
    private static let dockItemDragThreshold: CGFloat = 4

    func isPointNearDock(_ point: CGPoint, band: CGFloat = DockObserver.dockProximityBand) -> Bool {
        let position = DockUtils.getDockPosition()
        var displayCount: UInt32 = 0
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        guard CGGetActiveDisplayList(16, &displays, &displayCount) == .success else { return true }
        for display in displays.prefix(Int(displayCount)) {
            let bounds = CGDisplayBounds(display)
            guard bounds.contains(point) else { continue }
            switch position {
            case .left: return point.x - bounds.minX <= band
            case .right: return bounds.maxX - point.x <= band
            case .bottom: return bounds.maxY - point.y <= band
            case .top: return point.y - bounds.minY <= band
            default: return true
            }
        }
        return false
    }

    func isPointOverDockItem(_ point: CGPoint, item: AXUIElement) -> Bool {
        guard let position = try? item.position(), let size = try? item.size() else { return true }
        let frame = CGRect(origin: position, size: size).insetBy(dx: -Self.dockItemHoverSlop, dy: -Self.dockItemHoverSlop)
        switch DockUtils.getDockPosition() {
        case .left, .right:
            return point.y >= frame.minY && point.y <= frame.maxY && isPointNearDock(point, band: frame.width)
        case .top, .bottom:
            return point.x >= frame.minX && point.x <= frame.maxX && isPointNearDock(point, band: frame.height)
        default:
            return true
        }
    }

    private func setupEventTap() {
        guard eventTap == nil, DockObserver.canPostEvents else { return }
        var eventMask: CGEventMask = (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.otherMouseDown.rawValue)

        if Defaults[.enableDockScrollGesture] || Defaults[.enableTitleBarScrollGesture] {
            eventMask |= (1 << CGEventType.scrollWheel.rawValue)
        }

        if Self.dockClickShowsPreviews {
            eventMask |= (1 << CGEventType.leftMouseUp.rawValue) | (1 << CGEventType.leftMouseDragged.rawValue)
        }

        guard let eventTap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .tailAppendEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: { proxy, type, event, refcon -> Unmanaged<CGEvent>? in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let observer = Unmanaged<DockObserver>.fromOpaque(refcon).takeUnretainedValue()
                return observer.eventTapCallback(proxy: proxy, type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            print("Failed to create event tap")
            return
        }

        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)!
        EventTapThread.shared.add(runLoopSource)

        self.eventTap = eventTap
        eventTapRunLoopSource = runLoopSource
    }

    private func eventTapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if let passthrough = reEnableIfNeeded(tap: eventTap, type: type, event: event) {
            return passthrough
        }

        if type == .leftMouseUp || type == .leftMouseDragged {
            return continueHeldDockClick(proxy: proxy, type: type, event: event)
        }

        if type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown {
            heldDockMouseDown = nil
            instanceOrdering.cancelPendingClick()
        }

        if previewCoordinator.containsQuartzPoint(event.location) {
            return Unmanaged.passUnretained(event)
        }

        if type == .scrollWheel {
            if Defaults[.enableTitleBarScrollGesture], !Defaults[.enableWindowGestures], handleTitleBarScroll(event) {
                return nil
            }

            guard Defaults[.enableDockScrollGesture], !Defaults[.enableWindowGestures], isPointNearDock(event.location) else {
                return Unmanaged.passUnretained(event)
            }

            let appUnderMouse = dockItemAppStatus(at: event.location)
            if let app = appUnderMouse.status.previewOrGestureApplication {
                let handled = handleDockScroll(app: app, event: event)
                if handled {
                    return nil
                }
            }
            return Unmanaged.passUnretained(event)
        }

        guard isPointNearDock(event.location) else {
            return Unmanaged.passUnretained(event)
        }

        let appUnderMouse = dockItemAppStatus(at: event.location)

        if handleDockPreviewActivation(type: type, event: event, appUnderMouse: appUnderMouse) {
            return nil
        }

        if type == .leftMouseDown, clickShouldShowPreviews(event: event, appUnderMouse: appUnderMouse), let mouseDown = event.copy() {
            heldDockMouseDown = mouseDown
            return nil
        }

        if type == .leftMouseDown, appUnderMouse.dockItemElement != nil {
            DispatchQueue.main.async { [weak self] in
                self?.previewCoordinator.cancelPendingShow()
                self?.previewCoordinator.releaseDockReveal()
                if case .unresolvedInstance = appUnderMouse.status {
                    self?.lastHoveredPID = nil
                }
            }
        }

        if case let .unresolvedInstance(bundleIdentifier, _) = appUnderMouse.status {
            if type == .leftMouseDown,
               !event.flags.contains(.maskShift), !event.flags.contains(.maskControl),
               !event.flags.contains(.maskCommand), !event.flags.contains(.maskAlternate),
               let item = appUnderMouse.dockItemElement
            {
                instanceOrdering.observeNativeClick(on: item, bundleIdentifier: bundleIdentifier)
            }
            return Unmanaged.passUnretained(event)
        }

        if case let .success(app) = appUnderMouse.status {
            if type == .rightMouseDown, event.flags.contains(.maskCommand), Defaults[.enableCmdRightClickQuit] {
                handleCmdRightClickQuit(app: app, event: event)
                return nil
            }

            if type == .leftMouseDown, event.flags.contains(.maskShift),
               app.bundleIdentifier != Bundle.main.bundleIdentifier
            {
                handleShiftClickNewWindow(app: app)
                return nil
            }

            if type == .leftMouseDown, !event.flags.contains(.maskControl), !previewCoordinator.mouseIsWithinPreviewWindow {
                let shouldIntercept = handleDockClick(app: app)
                if shouldIntercept {
                    return nil
                }
            }
        }

        return Unmanaged.passUnretained(event)
    }

    private func handleDockPreviewActivation(type: CGEventType, event: CGEvent, appUnderMouse: ApplicationReturnType) -> Bool {
        guard Defaults[.enableDockPreviews],
              !previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive
        else {
            return false
        }

        let shouldActivate = switch Defaults[.dockPreviewActivationMode] {
        case .hover, .click:
            false
        case .middleClick:
            type == .otherMouseDown &&
                event.getIntegerValueField(.mouseEventButtonNumber) == Int64(CGMouseButton.center.rawValue)
        case .modifierClick:
            type == .leftMouseDown && modifierFlagsExactlyMatch(event.flags, Defaults[.dockPreviewActivationModifier].eventFlag)
        }

        guard shouldActivate else { return false }

        let mouseLocation = DockObserver.getMousePosition()

        if let folderItem = getHoveredFolderDockItem(), isPointOverDockItem(event.location, item: folderItem.dockItemElement) {
            guard Defaults[.enableFolderWidget],
                  FolderWidgetAuthorization.accessibleURL(for: folderItem.url) != nil
            else {
                return false
            }

            Task { @MainActor [weak self] in
                self?.showHoveredFolderDockItemPreviewIfPossible(mouseLocation: mouseLocation)
            }
            return true
        }

        guard appUnderMouse.dockItemElement != nil else {
            return false
        }

        switch appUnderMouse.status {
        case .success, .unresolvedInstance:
            break
        case let .notRunning(bundleIdentifier):
            guard canShowSpecialPreview(forNotRunningBundleIdentifier: bundleIdentifier) else {
                return false
            }
        case .notFound:
            return false
        }

        Task { @MainActor [weak self] in
            self?.showPreviewForHoveredDockApp(
                mouseLocation: mouseLocation,
                overrideDelay: true,
                refreshLogContext: "dock preview trigger"
            )
        }
        return true
    }

    private static var dockClickShowsPreviews: Bool {
        switch Defaults[.dockPreviewActivationMode] {
        case .hover: Defaults[.shouldHideOnDockItemClick] && Defaults[.dockClickAction] == .showPreviews
        case .click: true
        case .middleClick, .modifierClick: false
        }
    }

    private func clickShouldShowPreviews(event: CGEvent, appUnderMouse: ApplicationReturnType) -> Bool {
        guard Defaults[.enableDockPreviews],
              Self.dockClickShowsPreviews,
              !previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive,
              modifierFlagsExactlyMatch(event.flags, [])
        else { return false }

        if Defaults[.dockPreviewActivationMode] == .click, Defaults[.enableFolderWidget],
           let folderItem = getHoveredFolderDockItem(), isPointOverDockItem(event.location, item: folderItem.dockItemElement)
        {
            return FolderWidgetAuthorization.accessibleURL(for: folderItem.url) != nil
        }

        guard let app = Defaults[.groupAppInstancesInDock]
            ? appUnderMouse.status.previewOrGestureApplication
            : appUnderMouse.status.resolvedApplication,
            app.bundleIdentifier != Bundle.main.bundleIdentifier,
            !WindowUtil.isAppFiltered(app)
        else { return false }

        let cachedWindows = Self.previewInstances(of: app).flatMap { WindowUtil.readCachedWindows(for: $0.processIdentifier) }
        return !Self.previewableWindows(from: cachedWindows, mouseLocation: event.location).isEmpty
    }

    private func continueHeldDockClick(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        guard let mouseDown = heldDockMouseDown else { return Unmanaged.passUnretained(event) }

        if type == .leftMouseUp {
            heldDockMouseDown = nil
            let mouseLocation = event.location
            Task { @MainActor [weak self] in
                guard let self, !showHoveredFolderDockItemPreviewIfPossible(mouseLocation: mouseLocation) else { return }
                showPreviewForHoveredDockApp(
                    mouseLocation: mouseLocation,
                    overrideDelay: true,
                    refreshLogContext: "dock click"
                )
            }
            return nil
        }

        let distance = hypot(event.location.x - mouseDown.location.x, event.location.y - mouseDown.location.y)
        if distance > Self.dockItemDragThreshold {
            heldDockMouseDown = nil
            mouseDown.tapPostEvent(proxy)
            DispatchQueue.main.async { [weak self] in
                self?.previewCoordinator.cancelPendingShow()
                self?.previewCoordinator.releaseDockReveal()
            }
        }
        return Unmanaged.passUnretained(event)
    }

    private func canShowSpecialPreview(forNotRunningBundleIdentifier bundleIdentifier: String) -> Bool {
        guard Defaults[.showSpecialAppControls] else { return false }

        let isCalendar = bundleIdentifier == calendarAppIdentifier && Defaults[.enableCalendarWidget]
        let mr = MediaRemoteService.shared
        let mediaSourceMatches = mr.matchesMediaSource(bundleIdentifier: bundleIdentifier)
        let isActiveMedia = mediaSourceMatches
            && Defaults[.enableMediaWidget]
            && (!mr.isUniversalSource || Defaults[.mediaDetectionMode] == .universal)

        return isCalendar || isActiveMedia
    }

    private func modifierFlagsExactlyMatch(_ flags: CGEventFlags, _ expectedModifier: CGEventFlags) -> Bool {
        let activeModifiers = flags.intersection([.maskShift, .maskControl, .maskAlternate, .maskCommand])
        return activeModifiers == expectedModifier
    }

    private func handleDockClick(app: NSRunningApplication) -> Bool {
        let pid = app.processIdentifier
        let appName = app.localizedName ?? "Unknown"

        // Skip DockDoor itself to prevent crashes when clicking own dock icon
        if app.bundleIdentifier == Bundle.main.bundleIdentifier {
            return false
        }

        currentClickedAppPID = pid

        let isFrontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
        let hasValidHoverState = lastHoveredPID == pid
        let wasFrontmostOnHover = hasValidHoverState ? lastHoveredAppWasFrontmost : isFrontmost

        guard Defaults[.shouldHideOnDockItemClick], Defaults[.dockClickAction] != .showPreviews,
              !(Defaults[.enableDockPreviews] && Defaults[.dockPreviewActivationMode] == .click)
        else { return false }

        // Defer to native behavior for simple activation
        if hasValidHoverState, !lastHoveredAppWasFrontmost, !lastHoveredAppNeedsRestore {
            lastHoveredPID = nil
            return false
        }

        // If app had no windows at hover time, defer to native behavior
        // This prevents minimizing newly created windows when clicking an app with no windows
        if hasValidHoverState, !lastHoveredAppHadWindows, !app.isHidden {
            lastHoveredPID = nil
            return false
        }

        // If no hover state, query AX directly to check if windows are minimized at click time
        var hasMinimizedWindowsAtClickTime = false
        var hadAnyWindowsAtClickTime = true
        if !hasValidHoverState {
            let axApp = AXUIElementCreateApplication(pid)
            if let windowList = try? axApp.windows() {
                hadAnyWindowsAtClickTime = !windowList.isEmpty
                for window in windowList {
                    if (try? window.isMinimized()) == true {
                        hasMinimizedWindowsAtClickTime = true
                        break
                    }
                }
            } else {
                hadAnyWindowsAtClickTime = false
            }
        }

        // Capture restoration need from hover state OR from AX query at click time
        let restorationNeededFromHover = hasValidHoverState && lastHoveredAppNeedsRestore
        let restorationNeededAtClickTime = restorationNeededFromHover || hasMinimizedWindowsAtClickTime || app.isHidden

        lastHoveredPID = nil
        DispatchQueue.main.async { [weak self] in self?.previewCoordinator.cancelPendingShow() }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self else { return }

            previewCoordinator.hideWindow()

            _ = Task { @MainActor [weak self] in
                guard let self else { return }

                if !hadAnyWindowsAtClickTime {
                    return
                }

                let windows = try await WindowUtil.getActiveWindows(of: app, ignoreSingleWindowFilter: true)
                let currentlyHasMinimizedWindows = windows.contains(where: \.isMinimized)

                // Use the state captured at click time to determine intent
                // This prevents native dock's restore from confusing our logic
                let needsRestore = restorationNeededAtClickTime || currentlyHasMinimizedWindows

                if needsRestore, Defaults[.restoreAllMinimizedWindowsOnDockClick] {
                    DebugLogger.log("DockClick", details: "\(appName): restoring (needsRestore=true, minimized=\(currentlyHasMinimizedWindows))")
                    restoreAppWindows(windows: windows, app: app, appName: appName)
                } else if wasFrontmostOnHover, !windows.isEmpty {
                    DebugLogger.log("DockClick", details: "\(appName): hiding (wasFrontmost=true, windows=\(windows.count))")
                    hideAppWindows(windows: windows, app: app, appName: appName)
                }
            }
        }

        return false
    }

    private func handleShiftClickNewWindow(app: NSRunningApplication) {
        DispatchQueue.main.async { [weak self] in
            self?.previewCoordinator.cancelPendingShow()
            WindowUtil.activateAndOpenNewWindow(app: app)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.previewCoordinator.hideWindow()
        }
    }

    private func hideAppWindows(windows: [WindowInfo], app: NSRunningApplication, appName: String) {
        let windowsToMinimize = windows.filter { !$0.isMinimized }
        guard !windowsToMinimize.isEmpty else { return }

        if Defaults[.dockClickAction] == .hide {
            DispatchQueue.main.async {
                app.hide()
            }
        } else {
            WindowUtil.minimizeWindowsAsync(windowsToMinimize)
        }
    }

    private func restoreAppWindows(windows: [WindowInfo], app: NSRunningApplication, appName: String) {
        let windowsToRestore = windows.filter(\.isMinimized)
        guard !windowsToRestore.isEmpty || app.isHidden else { return }

        if Defaults[.dockClickAction] == .hide {
            app.activate()
        } else {
            for window in windowsToRestore {
                var mutableWindow = window
                _ = mutableWindow.toggleMinimize()
            }
            app.activate()
        }
    }

    private func showPreviewForFocusedApp(app: NSRunningApplication) {
        if WindowUtil.isAppFiltered(app) {
            return
        }

        Task { @MainActor [weak self] in
            guard let self else { return }

            let currentMouseLocation = DockObserver.getMousePosition()
            let appUnderMouseElement = getDockItemAppStatusUnderMouse()

            guard let currentApp = appUnderMouseElement.status.previewOrGestureApplication,
                  currentApp.processIdentifier == app.processIdentifier,
                  let dockItemElement = appUnderMouseElement.dockItemElement
            else {
                return
            }

            do {
                let windows = try await WindowUtil.getActiveWindows(of: app)
                let mouseScreen = NSScreen.screenFromQuartzPoint(currentMouseLocation)
                let convertedMouseLocation = DockObserver.nsPointFromCGPoint(currentMouseLocation, forScreen: mouseScreen)

                previewCoordinator.showWindow(
                    appName: app.localizedName ?? "Unknown",
                    windows: windows,
                    mouseLocation: convertedMouseLocation,
                    mouseScreen: mouseScreen,
                    dockItemElement: dockItemElement,
                    overrideDelay: true,
                    onWindowTap: { [weak self] in
                        self?.hideWindowAndResetLastApp()
                    },
                    bundleIdentifier: app.bundleIdentifier
                )
            } catch {
                // If we can't get windows, still show the preview for special apps if enabled
                if Self.isSpecialControlsApp(app.bundleIdentifier), Defaults[.showSpecialAppControls] {
                    let mouseScreen = NSScreen.screenFromQuartzPoint(currentMouseLocation)
                    let convertedMouseLocation = DockObserver.nsPointFromCGPoint(currentMouseLocation, forScreen: mouseScreen)

                    previewCoordinator.showWindow(
                        appName: app.localizedName ?? "Unknown",
                        windows: [],
                        mouseLocation: convertedMouseLocation,
                        mouseScreen: mouseScreen,
                        dockItemElement: dockItemElement,
                        overrideDelay: true,
                        onWindowTap: { [weak self] in
                            self?.hideWindowAndResetLastApp()
                        },
                        bundleIdentifier: app.bundleIdentifier
                    )
                }
            }
        }
    }

    private func handleCmdRightClickQuit(app: NSRunningApplication, event: CGEvent) {
        Task { @MainActor in
            if event.flags.contains(.maskAlternate) {
                app.forceTerminate()
            } else {
                app.terminate()
            }
        }
    }

    private func handleDockScroll(app: NSRunningApplication, event: CGEvent) -> Bool {
        let deltaY = event.getDoubleValueField(.scrollWheelEventDeltaAxis1)

        // Ignore noise (very small scroll amounts)
        guard abs(deltaY) > 0.1 else { return false }

        let nsEvent = NSEvent(cgEvent: event)
        let isNaturalScrolling = nsEvent?.isDirectionInvertedFromDevice ?? false
        let normalizedDeltaY = isNaturalScrolling ? -deltaY : deltaY

        if Defaults[.dockIconScrollBehavior] == .bringAppWindowsToCurrentSpace {
            let now = Date()
            guard now.timeIntervalSince(lastDockScrollActionTime) >= dockScrollActionDebounceInterval else {
                return true
            }
            lastDockScrollActionTime = now

            WindowUtil.moveAppWindowsToCurrentManagedSpace(for: app)
            Task { @MainActor in
                previewCoordinator.hideWindow()
            }
            return true
        }

        if app.bundleIdentifier == spotifyAppIdentifier || app.bundleIdentifier == appleMusicAppIdentifier {
            if Defaults[.dockIconMediaScrollBehavior] == .adjustVolume {
                handleVolumeScroll(deltaY: normalizedDeltaY)
                return true
            }
        }

        let now = Date()
        guard now.timeIntervalSince(lastDockScrollActionTime) >= dockScrollActionDebounceInterval else {
            return true // Still consume the event during debounce
        }
        lastDockScrollActionTime = now

        if normalizedDeltaY > 0 {
            activateApp(app)
        } else {
            hideApp(app)
        }

        return true
    }

    private func handleVolumeScroll(deltaY: Double) {
        let sensitivity: Float = 0.015
        let current = AudioDeviceManager.getSystemVolume()
        let newVolume = max(0, min(1, current + Float(deltaY) * sensitivity))
        AudioDeviceManager.setSystemVolume(newVolume)
    }

    private func activateApp(_ app: NSRunningApplication) {
        Task { @MainActor in
            if app.isHidden {
                app.unhide()
            }
            app.activate(options: [.activateIgnoringOtherApps])
            previewCoordinator.hideWindow()
        }
    }

    private func hideApp(_ app: NSRunningApplication) {
        Task { @MainActor in
            app.hide()
            previewCoordinator.hideWindow()
        }
    }

    private func scheduleTitleBarCacheRefresh() {
        guard !titleBarRefreshScheduled else { return }
        titleBarRefreshScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            titleBarRefreshScheduled = false
            refreshTitleBarCache()
        }
    }

    private func refreshTitleBarCache() {
        guard let focusedWindow = WindowUtil.getFocusedWindowForFrontmostApp(),
              let windowFrame = focusedWindow.currentWindowFrame()
        else {
            cachedTitleBarInfo = nil
            return
        }

        let titleBarHeight = resolvedTitleBarHeight(for: focusedWindow, windowFrame: windowFrame)
        let titleBarRect = CGRect(
            x: windowFrame.minX,
            y: windowFrame.maxY - titleBarHeight,
            width: windowFrame.width,
            height: titleBarHeight
        )

        cachedTitleBarInfo = CachedTitleBarInfo(
            window: focusedWindow,
            windowFrame: windowFrame,
            titleBarRect: titleBarRect,
            timestamp: Date()
        )
    }

    private func handleTitleBarScroll(_ event: CGEvent) -> Bool {
        let deltaX = event.getDoubleValueField(.scrollWheelEventDeltaAxis2)
        let deltaY = event.getDoubleValueField(.scrollWheelEventDeltaAxis1)

        guard abs(deltaX) > minimumTitleBarScrollDelta || abs(deltaY) > minimumTitleBarScrollDelta else {
            return false
        }

        if event.getIntegerValueField(.scrollWheelEventMomentumPhase) != 0 {
            return false
        }

        if let cached = cachedTitleBarInfo, Date().timeIntervalSince(cached.timestamp) > titleBarCacheMaxAge {
            cachedTitleBarInfo = nil
        }

        if cachedTitleBarInfo == nil {
            scheduleTitleBarCacheRefresh()
            return false
        }

        guard let cached = cachedTitleBarInfo,
              cached.titleBarRect.contains(NSEvent.mouseLocation)
        else {
            return false
        }

        let nsEvent = NSEvent(cgEvent: event)
        let isNaturalScrolling = nsEvent?.isDirectionInvertedFromDevice ?? false
        let normalizedDeltaX = isNaturalScrolling ? -deltaX : deltaX
        let normalizedDeltaY = isNaturalScrolling ? -deltaY : deltaY

        let now = Date()
        guard now.timeIntervalSince(lastTitleBarScrollActionTime) >= titleBarScrollActionDebounceInterval else {
            return true
        }
        lastTitleBarScrollActionTime = now

        let window = cached.window

        if abs(normalizedDeltaX) > abs(normalizedDeltaY) {
            DispatchQueue.main.async { [weak self] in
                if normalizedDeltaX > 0 {
                    self?.switchToNextSpace()
                } else {
                    self?.switchToPreviousSpace()
                }
            }
            return true
        }

        DispatchQueue.main.async { [weak self] in
            if normalizedDeltaY > 0 {
                self?.handleTitleBarVerticalScroll(.maximize, for: window, now: now)
            } else {
                self?.handleTitleBarVerticalScroll(.center, for: window, now: now)
            }
        }

        return true
    }

    private func handleTitleBarVerticalScroll(_ action: VerticalScrollAction, for window: WindowInfo, now: Date) {
        if let pendingTitleBarRestoreState,
           pendingTitleBarRestoreState.windowId == window.id,
           pendingTitleBarRestoreState.processIdentifier == window.app.processIdentifier,
           pendingTitleBarRestoreState.action == action,
           pendingTitleBarRestoreState.expirationDate > now
        {
            window.setWindowFrame(pendingTitleBarRestoreState.originalFrame)
            self.pendingTitleBarRestoreState = nil
            return
        }

        guard let originalFrame = window.currentWindowFrame() else {
            performTitleBarVerticalScrollAction(action, on: window)
            pendingTitleBarRestoreState = nil
            return
        }

        performTitleBarVerticalScrollAction(action, on: window)
        pendingTitleBarRestoreState = PendingRestoreState(
            windowId: window.id,
            processIdentifier: window.app.processIdentifier,
            action: action,
            originalFrame: originalFrame,
            expirationDate: now.addingTimeInterval(Double(Defaults[.titleBarScrollRestoreWindowInterval]))
        )
    }

    private func performTitleBarVerticalScrollAction(_ action: VerticalScrollAction, on window: WindowInfo) {
        switch action {
        case .maximize:
            window.zoom()
        case .center:
            switch centeredWindowSizingMode {
            case .uniform:
                window.centerWindow(scale: centeredWindowScale)
            case .separate:
                window.centerWindow(
                    widthScale: centeredWindowWidthScale,
                    heightScale: centeredWindowHeightScale,
                    lockAspectRatio: centeredWindowLockAspectRatio
                )
            }
        }
    }

    private func resolvedTitleBarHeight(for window: WindowInfo, windowFrame: CGRect) -> CGFloat {
        let closeButton = window.closeButton ?? ((try? window.axElement.closeButton()) ?? nil)
        guard let closeButton,
              let closeButtonFrame = WindowInfo.currentWindowFrame(for: closeButton)
        else {
            return fallbackTitleBarHeight
        }

        let inferredHeight = windowFrame.maxY - closeButtonFrame.minY + 12
        return min(max(inferredHeight, fallbackTitleBarHeight), maximumTitleBarHeight)
    }

    private func switchToPreviousSpace() {
        postControlArrowKey(CGKeyCode(kVK_LeftArrow))
    }

    private func switchToNextSpace() {
        postControlArrowKey(CGKeyCode(kVK_RightArrow))
    }

    private func postControlArrowKey(_ keyCode: CGKeyCode) {
        guard let source = CGEventSource(stateID: .combinedSessionState) else {
            return
        }

        let controlDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Control), keyDown: true)
        controlDown?.flags = .maskControl

        let arrowDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
        arrowDown?.flags = .maskControl

        let arrowUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        arrowUp?.flags = .maskControl

        let controlUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Control), keyDown: false)

        controlDown?.post(tap: .cghidEventTap)
        arrowDown?.post(tap: .cghidEventTap)
        arrowUp?.post(tap: .cghidEventTap)
        controlUp?.post(tap: .cghidEventTap)
    }
}
