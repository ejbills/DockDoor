import AppKit
import Carbon
import Carbon.HIToolbox.Events
import Defaults

private class KeybindHelperUserInfo {
    let instance: KeybindHelper
    init(instance: KeybindHelper) {
        self.instance = instance
    }
}

struct UserKeyBind: Codable, Defaults.Serializable {
    var keyCode: UInt16
    var modifierFlags: Int
}

struct AlternateKeybind: Codable, Defaults.Serializable, Identifiable, Equatable {
    var id = UUID()
    var keyCode: UInt16 = 0
    var modifierFlags: Int = 0
    var mode: SwitcherInvocationMode = .activeAppOnly

    func resolved(primaryModifierFlags: Int) -> UserKeyBind? {
        guard keyCode != 0 else { return nil }
        return UserKeyBind(keyCode: keyCode, modifierFlags: modifierFlags == 0 ? primaryModifierFlags : modifierFlags)
    }

    static var first: AlternateKeybind {
        get {
            AlternateKeybind(
                keyCode: Defaults[.alternateKeybindKey],
                modifierFlags: Defaults[.alternateKeybindModifierFlags],
                mode: Defaults[.alternateKeybindMode]
            )
        }
        set {
            Defaults[.alternateKeybindKey] = newValue.keyCode
            Defaults[.alternateKeybindModifierFlags] = newValue.modifierFlags
            Defaults[.alternateKeybindMode] = newValue.mode
        }
    }

    static var all: [AlternateKeybind] {
        [first] + Defaults[.additionalAlternateKeybinds]
    }
}

enum ShortcutModifier: CaseIterable, Identifiable {
    case control
    case option
    case command

    var id: Self { self }

    init?(keyCode: UInt16) {
        switch Int(keyCode) {
        case kVK_Control, kVK_RightControl: self = .control
        case kVK_Option, kVK_RightOption: self = .option
        case kVK_Command, kVK_RightCommand: self = .command
        default: return nil
        }
    }

    var mask: Int {
        switch self {
        case .control: Defaults[.Int64maskControl]
        case .option: Defaults[.Int64maskAlternate]
        case .command: Defaults[.Int64maskCommand]
        }
    }

    var symbol: String {
        switch self {
        case .control: "⌃"
        case .option: "⌥"
        case .command: "⌘"
        }
    }

    var localizedName: String {
        switch self {
        case .control: String(localized: "Control")
        case .option: String(localized: "Option")
        case .command: String(localized: "Command")
        }
    }

    private var eventFlag: CGEventFlags {
        switch self {
        case .control: .maskControl
        case .option: .maskAlternate
        case .command: .maskCommand
        }
    }

    func isContained(in modifierFlags: Int) -> Bool {
        modifierFlags & Int(eventFlag.rawValue) != 0
    }

    static func contained(in modifierFlags: Int) -> [ShortcutModifier] {
        allCases.filter { $0.isContained(in: modifierFlags) }
    }

    static func modifierFlags(for modifiers: [ShortcutModifier]) -> Int {
        modifiers.reduce(0) { $0 | $1.mask }
    }

    func turns(_ shortcut: UserKeyBind, into other: UserKeyBind) -> Bool {
        guard shortcut.keyCode != 0, shortcut.keyCode == other.keyCode, !isContained(in: shortcut.modifierFlags) else { return false }
        let shortcutModifiers = Set(Self.contained(in: shortcut.modifierFlags))
        return Set(Self.contained(in: other.modifierFlags)) == shortcutModifiers.union([self])
    }
}

private class WindowSwitchingCoordinator {
    private var isProcessingSwitcher = false
    private var uiRenderingTask: Task<Void, Never>?
    private var windowRefreshTask: Task<Void, Never>?
    private var currentSessionId = UUID()
    /// When true, initialization should complete but immediately select the window instead of showing UI
    private var shouldSelectImmediately = false
    var trackpadOpenedCurrentSession = false

    private static var lastUpdateAllWindowsTime: Date?
    private static let updateAllWindowsThrottleInterval: TimeInterval = 5.0

    @MainActor
    func handleWindowSwitching(
        previewCoordinator: SharedPreviewWindowCoordinator,
        isModifierPressed: Bool,
        isShiftPressed: Bool,
        mode: SwitcherInvocationMode = .allWindows,
        opensBackward: Bool = false
    ) async {
        guard !isProcessingSwitcher else { return }
        isProcessingSwitcher = true
        defer { isProcessingSwitcher = false }

        let coordinator = previewCoordinator.windowSwitcherCoordinator

        if coordinator.isKeybindSessionActive {
            coordinator.hasMovedSinceOpen = false
            coordinator.initialHoverLocation = NSEvent.mouseLocation

            if isShiftPressed {
                coordinator.cycleBackward()
            } else {
                coordinator.cycleForward()
            }

            if isModifierPressed {
                skipOpenDelay()
            }
        } else if isModifierPressed {
            await initializeWindowSwitching(
                previewCoordinator: previewCoordinator,
                mode: mode,
                opensBackward: opensBackward
            )
        }
    }

    @MainActor
    private func initializeWindowSwitching(
        previewCoordinator: SharedPreviewWindowCoordinator,
        mode: SwitcherInvocationMode = .allWindows,
        opensBackward: Bool = false
    ) async {
        // Reset the immediate-select flag at start of initialization
        shouldSelectImmediately = false
        windowRefreshTask?.cancel()

        currentSessionId = UUID()
        let sessionId = currentSessionId
        let targetScreen = getTargetScreenForSwitcher()
        let currentMouseLocation = DockObserver.getMousePosition()
        let dockPosition = DockUtils.getDockPosition()

        var windows = buildSwitcherWindows(mode: mode)
        if windows.isEmpty, mode == .minimizedOrHiddenOnly {
            scheduleWindowRefresh(
                previewCoordinator: previewCoordinator,
                mode: mode,
                dockPosition: dockPosition,
                targetScreen: targetScreen,
                sessionId: sessionId
            )
            return
        }
        if windows.isEmpty {
            // Empty cache: discover in the background and open as soon as the first windows land.
            startBackgroundRefresh(
                previewCoordinator: previewCoordinator,
                mode: mode,
                dockPosition: dockPosition,
                targetScreen: targetScreen,
                sessionId: sessionId,
                priority: .userInitiated
            )
            let deadline = Date().addingTimeInterval(1.5)
            while windows.isEmpty, Date() < deadline {
                try? await Task.sleep(nanoseconds: 30_000_000)
                guard sessionId == currentSessionId else { return }
                windows = buildSwitcherWindows(mode: mode)
            }
        }
        guard !windows.isEmpty else { return }

        let coordinator = previewCoordinator.windowSwitcherCoordinator
        if Defaults[.windowSwitcherOpenDelay] > 0, previewCoordinator.isVisible, !coordinator.windowSwitcherActive {
            previewCoordinator.hideWindow()
        }
        coordinator.initializeForWindowSwitcher(
            with: windows,
            dockPosition: dockPosition,
            bestGuessMonitor: targetScreen,
            startsOnLastWindow: opensBackward,
            includesActiveWindow: mode != .minimizedOrHiddenOnly && !mode.excludesActiveApp()
        )
        coordinator.activateKeybindSession()

        // If modifier was released during initialization, immediately select and exit
        if shouldSelectImmediately {
            if let selectedWindow = coordinator.getCurrentWindow() {
                selectedWindow.bringToFront()
                selectedWindow.warpMouseToCenterIfNeeded()
                if selectedWindow.isWindowlessApp, Defaults[.openNewWindowForWindowlessApps] {
                    WindowUtil.activateAndOpenNewWindow(app: selectedWindow.app)
                }
            }
            coordinator.deactivateKeybindSession()
            previewCoordinator.hideWindow()
            shouldSelectImmediately = false
            return
        }

        uiRenderingTask?.cancel()
        uiRenderingTask = Task { @MainActor in
            let delay = Defaults[.windowSwitcherOpenDelay]
            if delay > 0 {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            await renderWindowSwitcherUI(
                previewCoordinator: previewCoordinator,
                mode: mode,
                dockPosition: dockPosition,
                currentMouseLocation: currentMouseLocation,
                targetScreen: targetScreen,
                sessionId: sessionId
            )
        }
    }

    @MainActor
    private func skipOpenDelay() {
        uiRenderingTask?.cancel()
    }

    @MainActor
    fileprivate func buildSwitcherWindows(mode: SwitcherInvocationMode) -> [WindowInfo] {
        if mode == .minimizedOrHiddenOnly {
            let windows = WindowUtil.getAllWindowsIgnoringSwitcherFilters().filter { $0.isMinimized || $0.isHidden }
            return WindowUtil.groupWindowsByApp(WindowUtil.collapseNativeTabsIfNeeded(windows))
        }

        let excludesActiveApp = mode.excludesActiveApp()
        var windows = WindowUtil.getAllWindowsOfAllApps(limitedToFrontmostApp: Defaults[.limitSwitcherToFrontmostApp] && !excludesActiveApp)
        let windowsForWindowlessDetection = windows

        let filterBySpace = (mode == .currentSpaceOnly || mode == .activeAppCurrentSpace)
            || (mode == .allWindows && Defaults[.showWindowsFromCurrentSpaceOnlyInSwitcher])
        if filterBySpace {
            windows = WindowUtil.filterWindowsByCurrentSpace(windows)
        }

        if mode == .allWindows, Defaults[.showWindowsFromCurrentMonitorOnlyInSwitcher] {
            windows = WindowUtil.filterWindowsByCurrentMonitor(windows)
        }

        let filterByApp = isActiveAppMode(mode)
        if filterByApp {
            windows = WindowUtil.getWindowsForFrontmostApp(from: windows)
        } else if excludesActiveApp {
            windows = WindowUtil.getWindowsExcludingFrontmostApp(from: windows)
        }

        if !Defaults[.includeHiddenWindowsInSwitcher] {
            windows = windows.filter { !$0.isHidden && !$0.isMinimized }
        }

        windows = WindowUtil.sortWindowsForSwitcher(windows)

        if !filterByApp {
            windows = WindowUtil.groupWindowsByApp(windows)
        }

        if !filterByApp, Defaults[.showWindowlessAppsInSwitcher] {
            let windowlessApps = WindowUtil.getWindowlessRunningApps(existingWindows: windowsForWindowlessDetection)
            windows.append(contentsOf: excludesActiveApp ? WindowUtil.getWindowsExcludingFrontmostApp(from: windowlessApps) : windowlessApps)
        }

        return windows
    }

    private func isActiveAppMode(_ mode: SwitcherInvocationMode) -> Bool {
        (mode == .activeAppOnly || mode == .activeAppCurrentSpace)
            || (mode == .allWindows && Defaults[.limitSwitcherToFrontmostApp])
    }

    @MainActor
    private func scheduleWindowRefresh(
        previewCoordinator: SharedPreviewWindowCoordinator,
        mode: SwitcherInvocationMode,
        dockPosition: DockPosition,
        targetScreen: NSScreen,
        sessionId: UUID
    ) {
        let now = Date()
        if let lastUpdate = WindowSwitchingCoordinator.lastUpdateAllWindowsTime,
           now.timeIntervalSince(lastUpdate) < WindowSwitchingCoordinator.updateAllWindowsThrottleInterval
        {
            return
        }
        startBackgroundRefresh(
            previewCoordinator: previewCoordinator,
            mode: mode,
            dockPosition: dockPosition,
            targetScreen: targetScreen,
            sessionId: sessionId,
            priority: .low
        )
    }

    @MainActor
    private func startBackgroundRefresh(
        previewCoordinator: SharedPreviewWindowCoordinator,
        mode: SwitcherInvocationMode,
        dockPosition: DockPosition,
        targetScreen: NSScreen,
        sessionId: UUID,
        priority: TaskPriority
    ) {
        WindowSwitchingCoordinator.lastUpdateAllWindowsTime = Date()

        windowRefreshTask?.cancel()
        windowRefreshTask = Task.detached(priority: priority) { [weak self, weak previewCoordinator, mode, dockPosition, targetScreen, sessionId] in
            await WindowUtil.updateAllWindowsInCurrentSpace()
            guard !Task.isCancelled else { return }

            await MainActor.run { [weak self, weak previewCoordinator] in
                guard let self, let previewCoordinator else { return }
                guard sessionId == currentSessionId else { return }

                let coordinator = previewCoordinator.windowSwitcherCoordinator
                guard coordinator.isKeybindSessionActive else { return }

                let freshWindows = buildSwitcherWindows(mode: mode)
                guard !freshWindows.isEmpty else { return }

                applyRefreshedSwitcherWindows(
                    freshWindows,
                    coordinator: coordinator,
                    dockPosition: dockPosition,
                    bestGuessMonitor: targetScreen
                )
            }
        }
    }

    @MainActor
    private func applyRefreshedSwitcherWindows(
        _ freshWindows: [WindowInfo],
        coordinator: PreviewStateCoordinator,
        dockPosition: DockPosition,
        bestGuessMonitor: NSScreen
    ) {
        let selectedWindow = coordinator.getCurrentWindow()
        let previousWindowCount = coordinator.windows.count

        // Replace the global switcher list rather than using the single-app merge path.
        // Windowless entries can share window ID 0, so preserving the full rebuilt list is safer.
        coordinator.setWindows(freshWindows, dockPosition: dockPosition, bestGuessMonitor: bestGuessMonitor)

        if let selectedWindow,
           let newIndex = coordinator.windows.firstIndex(where: { isSameSwitcherWindow($0, selectedWindow) })
        {
            coordinator.setIndex(to: newIndex)
        }

        if coordinator.windows.count != previousWindowCount {
            coordinator.onFrameRefreshNeeded?()
        }
    }

    private func isSameSwitcherWindow(_ first: WindowInfo, _ second: WindowInfo) -> Bool {
        // Window ID alone is not enough here because placeholder/windowless entries use 0.
        first.id == second.id &&
            first.app.processIdentifier == second.app.processIdentifier
    }

    @MainActor
    private func renderWindowSwitcherUI(
        previewCoordinator: SharedPreviewWindowCoordinator,
        mode: SwitcherInvocationMode,
        dockPosition: DockPosition,
        currentMouseLocation: CGPoint,
        targetScreen: NSScreen,
        sessionId: UUID
    ) async {
        guard sessionId == currentSessionId else { return }
        let coordinator = previewCoordinator.windowSwitcherCoordinator
        guard coordinator.isKeybindSessionActive else { return }

        if previewCoordinator.isVisible, coordinator.windowSwitcherActive {
            return
        }
        let showWindowLambda = { (mouseLocation: NSPoint?, mouseScreen: NSScreen?) in
            let windows = coordinator.windows
            guard !windows.isEmpty else { return }
            previewCoordinator.showWindow(
                appName: "Window Switcher",
                windows: windows,
                mouseLocation: mouseLocation,
                mouseScreen: mouseScreen,
                dockItemElement: nil,
                overrideDelay: true,
                centeredHoverWindowState: .windowSwitcher,
                onWindowTap: {
                    self.cancelSwitching(previewCoordinator: previewCoordinator)
                    Task { @MainActor in
                        previewCoordinator.hideWindow()
                    }
                },
                initialIndex: coordinator.currIndex
            )
        }

        switch Defaults[.windowSwitcherPlacementStrategy] {
        case .pinnedToScreen:
            let screenCenter = NSPoint(x: targetScreen.frame.midX, y: targetScreen.frame.midY)
            showWindowLambda(screenCenter, targetScreen)
        case .screenWithLastActiveWindow:
            showWindowLambda(nil, nil)
        case .screenWithMouse:
            let mouseScreen = NSScreen.screenFromQuartzPoint(currentMouseLocation)
            let convertedMouseLocation = DockObserver.nsPointFromCGPoint(currentMouseLocation, forScreen: mouseScreen)
            showWindowLambda(convertedMouseLocation, mouseScreen)
        }

        if Defaults[.focusSearchOnWindowSwitcherOpen], Defaults[.enableWindowSwitcherSearch] {
            previewCoordinator.focusSearchWindow()
        }

        // Refresh only once the switcher is actually on screen, so quick press-release
        // invocations that never render skip the discovery pass entirely.
        scheduleWindowRefresh(
            previewCoordinator: previewCoordinator,
            mode: mode,
            dockPosition: dockPosition,
            targetScreen: targetScreen,
            sessionId: sessionId
        )
    }

    fileprivate func getTargetScreenForSwitcher() -> NSScreen {
        if Defaults[.windowSwitcherPlacementStrategy] == .pinnedToScreen,
           let pinnedScreen = NSScreen.findScreen(byIdentifier: Defaults[.pinnedScreenIdentifier])
        {
            return pinnedScreen
        }
        let mouseLocation = DockObserver.getMousePosition()
        return NSScreen.screenFromQuartzPoint(mouseLocation)
    }

    @MainActor
    func selectCurrentWindow(previewCoordinator: SharedPreviewWindowCoordinator) -> WindowInfo? {
        let coordinator = previewCoordinator.windowSwitcherCoordinator
        guard coordinator.isKeybindSessionActive else { return nil }

        let selectedWindow = coordinator.getCurrentWindow()
        currentSessionId = UUID()
        coordinator.deactivateKeybindSession()
        uiRenderingTask?.cancel()
        windowRefreshTask?.cancel()
        return selectedWindow
    }

    func isActive(previewCoordinator: SharedPreviewWindowCoordinator) -> Bool {
        previewCoordinator.windowSwitcherCoordinator.isKeybindSessionActive
    }

    @MainActor
    func cancelSwitching(previewCoordinator: SharedPreviewWindowCoordinator) {
        currentSessionId = UUID()
        shouldSelectImmediately = false
        previewCoordinator.windowSwitcherCoordinator.deactivateKeybindSession()
        uiRenderingTask?.cancel()
        windowRefreshTask?.cancel()
    }

    /// Signals that the modifier was released during initialization.
    /// If initialization is still in progress, it will complete but immediately select the window.
    /// If initialization already completed, this just cancels the UI rendering task.
    @MainActor
    func cancelPendingRender() {
        currentSessionId = UUID()
        shouldSelectImmediately = true
        uiRenderingTask?.cancel()
        windowRefreshTask?.cancel()
    }
}

class KeybindHelper: ToggleableFeature {
    private let previewCoordinator: SharedPreviewWindowCoordinator
    private let windowSwitchingCoordinator = WindowSwitchingCoordinator()

    private var isSwitcherModifierKeyPressed: Bool = false
    private var isShiftKeyPressedGeneral: Bool = false
    private var hasProcessedModifierRelease: Bool = false
    private var preventSwitcherHideOnRelease: Bool = false
    private var heldKeyRepeatTask: Task<Void, Never>?
    private var windowStashedByShortcut: WindowInfo?
    private var nativeSelectionSyncDebounce: DispatchWorkItem?
    private var secureInputWatchTimer: Timer?

    /// Track the invocation mode for alternate keybinds
    private var currentInvocationMode: SwitcherInvocationMode = .allWindows

    // Track Command key state to detect key-up fallback for lingering previews
    private var isCommandKeyCurrentlyDown: Bool = false
    private var lastCmdTabObservedActive: Bool = false
    private var cmdTabActionPerformed: Bool = false
    /// Set on event tap thread when switcher keybind fires, so other keyDown handlers
    /// can detect the switcher is active without reading MainActor-only state.
    private var switcherSessionActive: Bool = false
    private var activeSessionKeybind: UserKeyBind = Defaults[.UserKeybind]

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var monitorTimer: Timer?
    private var unmanagedEventTapUserInfo: Unmanaged<KeybindHelperUserInfo>?
    private var trackpadSwipeTrigger: TrackpadSwipeTrigger?

    init(previewCoordinator: SharedPreviewWindowCoordinator) {
        self.previewCoordinator = previewCoordinator
        setupEventTap()
        startMonitoring()
        updateTrackpadSwipe()
    }

    func updateTrackpadSwipe() {
        let isEnabled = Defaults[.enableWindowSwitcher] && Defaults[.enableTrackpadSwitcherSwipe]
        if isEnabled, trackpadSwipeTrigger == nil {
            trackpadSwipeTrigger = TrackpadSwipeTrigger { [weak self] event in
                self?.handleTrackpadSwipe(event)
            }
        } else if !isEnabled {
            trackpadSwipeTrigger?.stop()
            trackpadSwipeTrigger = nil
        }
    }

    func stop() {
        cleanup()
        secureInputWatchTimer?.invalidate()
        trackpadSwipeTrigger?.stop()
        trackpadSwipeTrigger = nil
        EventTapThread.shared.releaseAfterPendingCallbacks(self)
    }

    func reset() {
        cleanup()
        resetState()
        setupEventTap()
        startMonitoring()
        trackpadSwipeTrigger?.reset()
    }

    func recover() {
        reset()
        switcherSessionActive = false
        hasProcessedModifierRelease = true
        isCommandKeyCurrentlyDown = false
        lastCmdTabObservedActive = false
        cmdTabActionPerformed = false
        Task { @MainActor in
            if self.windowSwitchingCoordinator.isActive(previewCoordinator: self.previewCoordinator) {
                self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                self.previewCoordinator.hideWindow()
            }
        }
    }

    private func cleanup() {
        monitorTimer?.invalidate()
        monitorTimer = nil
        heldKeyRepeatTask?.cancel()
        heldKeyRepeatTask = nil
        removeEventTap()
    }

    /// Cancels any running held-key repeat task to prevent main thread blocking
    func cancelHeldKeyRepeatTask() {
        heldKeyRepeatTask?.cancel()
        heldKeyRepeatTask = nil
    }

    private func resetState() {
        isSwitcherModifierKeyPressed = false
        isShiftKeyPressedGeneral = false
        preventSwitcherHideOnRelease = false
        currentInvocationMode = .allWindows
        cancelHeldKeyRepeatTask()
    }

    private func startMonitoring() {
        monitorTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            self?.checkEventTapStatus()
        }
    }

    private func checkEventTapStatus() {
        guard let eventTap, CGEvent.tapIsEnabled(tap: eventTap) else {
            reset()
            return
        }
    }

    private static let eventCallback: CGEventTapCallBack = { proxy, type, event, refcon in
        guard let refcon else { return Unmanaged.passUnretained(event) }
        return Unmanaged<KeybindHelperUserInfo>.fromOpaque(refcon).takeUnretainedValue().instance.handleEvent(proxy: proxy, type: type, event: event)
    }

    private func setupEventTap() {
        guard eventTap == nil, DockObserver.canPostEvents else { return }

        let eventMask = (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue)

        let userInfo = KeybindHelperUserInfo(instance: self)
        let retainedUserInfo = Unmanaged.passRetained(userInfo)

        guard let newEventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: KeybindHelper.eventCallback,
            userInfo: retainedUserInfo.toOpaque()
        ) else {
            retainedUserInfo.release()
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                print("Retrying KeybindHelper event tap setup...")
                self?.setupEventTap()
            }
            return
        }

        unmanagedEventTapUserInfo = retainedUserInfo
        eventTap = newEventTap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, newEventTap, 0)

        if let runLoopSource {
            EventTapThread.shared.add(runLoopSource)
            CGEvent.tapEnable(tap: newEventTap, enable: true)
        }
    }

    private func removeEventTap() {
        if let eventTap {
            let userInfo = unmanagedEventTapUserInfo
            EventTapThread.shared.remove(eventTap, source: runLoopSource) { userInfo?.release() }
        }
        unmanagedEventTapUserInfo = nil
        eventTap = nil
        runLoopSource = nil
    }

    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput, DockObserver.isCmdTabSearchSession {
            DispatchQueue.main.async { DockObserver.activeInstance?.endCmdTabSearchSession(keepSwallowingKeys: true) }
        }
        if let passthrough = reEnableIfNeeded(tap: eventTap, type: type, event: event) {
            return passthrough
        }

        switch type {
        case .flagsChanged:
            let keyBoardShortcutSaved = sessionKeybind()
            let (currentSwitcherModifierIsPressed, currentShiftState) = updateModifierStatesFromFlags(event: event, keyBoardShortcutSaved: keyBoardShortcutSaved)

            // Track Command up/down explicitly for Cmd+Tab fallback behavior
            let cmdNowDown = event.flags.contains(.maskCommand)
            if isCommandKeyCurrentlyDown, !cmdNowDown {
                let observedCmdTab = Defaults[.enableCmdTabEnhancements] && lastCmdTabObservedActive
                let actionAlreadyHandled = cmdTabActionPerformed
                let wasVisible = previewCoordinator.tapSnapshot.isVisible
                let nativeSessionGeneration = DockObserver.cmdTabNativeSessionGeneration
                Task { @MainActor in
                    guard nativeSessionGeneration == DockObserver.cmdTabNativeSessionGeneration else { return }
                    DockObserver.activeInstance?.applyNativeSelectionToSearchPanel()
                    self.flushNativeSelectionSync()
                    if observedCmdTab {
                        if actionAlreadyHandled {
                            self.previewCoordinator.hideWindow()
                        } else if wasVisible, self.previewCoordinator.windowSwitcherCoordinator.currIndex >= 0 {
                            self.previewCoordinator.selectAndBringToFrontCurrentWindow()
                        } else {
                            self.previewCoordinator.hideWindow()
                        }
                        self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                    }
                    DockObserver.activeInstance?.teardownCmdTabObserver()
                }
                lastCmdTabObservedActive = false
                cmdTabActionPerformed = false
            }
            isCommandKeyCurrentlyDown = cmdNowDown

            var effectiveSwitcherModifierIsPressed = currentSwitcherModifierIsPressed
            if switcherSessionActive {
                let saved = keyBoardShortcutSaved.modifierFlags
                let f = event.flags
                let requiredModifiersHeld =
                    ((saved & Int(CGEventFlags.maskAlternate.rawValue)) == 0 || f.contains(.maskAlternate)) &&
                    ((saved & Int(CGEventFlags.maskControl.rawValue)) == 0 || f.contains(.maskControl)) &&
                    ((saved & Int(CGEventFlags.maskCommand.rawValue)) == 0 || f.contains(.maskCommand))
                if requiredModifiersHeld {
                    effectiveSwitcherModifierIsPressed = true
                } else {
                    switcherSessionActive = false
                }
            }

            Task { @MainActor [weak self] in
                self?.handleModifierEvent(currentSwitcherModifierIsPressed: effectiveSwitcherModifierIsPressed, currentShiftState: currentShiftState)
            }

        case .keyDown:
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let flags = event.flags
            let shouldRouteCmdTabToWindowSwitcher = isCmdTabWindowSwitcherKeybind(keyCode: keyCode, flags: flags)

            // Consume bare spacebar for a visible media preview so it doesn't also reach the focused app and double-toggle playback.
            if keyCode == Int64(kVK_Space),
               event.getIntegerValueField(.keyboardEventAutorepeat) == 0,
               !flags.hasSuperfluousModifiers(),
               MediaKeyboardShortcutCoordinator.shared.handleSpaceKeyDown()
            {
                return nil
            }

            let backwardKeyCode = Defaults[.switcherBackwardKeyCode]
            if Self.eventFlagForKeyCode(backwardKeyCode) == nil,
               keyCode == Int64(backwardKeyCode),
               previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive
            {
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    handleModifierEvent(
                        currentSwitcherModifierIsPressed: isSwitcherModifierKeyPressed,
                        currentShiftState: true
                    )
                }
                return nil
            }

            if !shouldRouteCmdTabToWindowSwitcher, isSystemCmdTabOverDockPreview(keyCode: keyCode, flags: flags) {
                DispatchQueue.main.async {
                    self.previewCoordinator.hideWindow()
                    DockObserver.activeInstance?.startCmdTabPolling()
                }
                return Unmanaged.passUnretained(event)
            }

            // Detect Cmd+Tab press to start on-demand polling for the switcher
            if Defaults[.enableCmdTabEnhancements],
               keyCode == Int64(kVK_Tab),
               flags.contains(.maskCommand)
            {
                if !shouldRouteCmdTabToWindowSwitcher {
                    DispatchQueue.main.async { DockObserver.activeInstance?.startCmdTabPolling() }
                }
            }

            // If system Cmd+Tab switcher is active, optionally handle arrows when enhancements are enabled
            if DockObserver.isCmdTabSwitcherActive, shouldRouteCmdTabToWindowSwitcher {
                DispatchQueue.main.async { DockObserver.activeInstance?.teardownCmdTabObserver() }
                lastCmdTabObservedActive = false
                cmdTabActionPerformed = false
            } else if DockObserver.isCmdTabSwitcherActive {
                lastCmdTabObservedActive = true
                let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
                if !DockObserver.isCmdTabSearchSession, keyCode == Int64(Defaults[.searchTriggerKey]),
                   canBeginCmdTabSearch(), !previewCoordinator.tapSnapshot.isSearchFocused
                {
                    DockObserver.isCmdTabSearchSession = true
                    Task { @MainActor in
                        self.convertCmdTabOverlayToSearch()
                    }
                    return nil
                }
                if DockObserver.isCmdTabSearchSession {
                    switch CmdTabSessionKey.disposition(forKeyCode: keyCode) {
                    case .escape:
                        DispatchQueue.main.async { DockObserver.activeInstance?.endCmdTabSearchSession() }
                    case .passToSystem:
                        return Unmanaged.passUnretained(event)
                    case .consume:
                        let (_, actionTask) = determineActionForKeyDown(event: event)
                        if let actionTask {
                            dispatchHeldKeyAction(actionTask)
                        }
                        return nil
                    }
                }

                if Defaults[.enableCmdTabEnhancements],
                   previewCoordinator.tapSnapshot.isVisible
                {
                    let hasSelection = previewCoordinator.windowSwitcherCoordinator.currIndex >= 0
                    let flags = event.flags
                    switch keyCode {
                    case Int64(kVK_Escape):
                        Task { @MainActor in
                            self.previewCoordinator.hideWindow()
                        }
                        // Pass Escape through so the Dock can dismiss the system switcher too
                        return Unmanaged.passUnretained(event)
                    case Int64(kVK_LeftArrow):
                        if hasSelection {
                            Task { @MainActor in
                                self.previewCoordinator.navigateWithArrowKey(direction: .left)
                            }
                            // Consume only when a selection is active (focused mode)
                            return nil
                        } else {
                            // Let system Cmd+Tab handle left/right until user focuses with Up
                            return Unmanaged.passUnretained(event)
                        }
                    case Int64(kVK_RightArrow):
                        if hasSelection {
                            Task { @MainActor in
                                self.previewCoordinator.navigateWithArrowKey(direction: .right)
                            }
                            return nil
                        } else {
                            return Unmanaged.passUnretained(event)
                        }
                    case Int64(kVK_UpArrow):
                        return Unmanaged.passUnretained(event)
                    case Int64(kVK_DownArrow):
                        // If a preview is selected, first Down just deselects and is consumed.
                        // Subsequent Down (with no selection) is passed through to system Exposé.
                        if hasSelection {
                            Task { @MainActor in
                                self.previewCoordinator.windowSwitcherCoordinator.setIndex(to: -1)
                            }
                            return nil
                        } else {
                            return Unmanaged.passUnretained(event)
                        }
                    case Int64(kVK_ANSI_H), Int64(kVK_ANSI_L):
                        if Defaults[.enableVimMotions], hasSelection {
                            let dir: ArrowDirection = keyCode == Int64(kVK_ANSI_H) ? .left : .right
                            Task { @MainActor in
                                self.previewCoordinator.navigateWithArrowKey(direction: dir)
                            }
                            return nil
                        } else {
                            return Unmanaged.passUnretained(event)
                        }
                    case Int64(kVK_ANSI_J):
                        if Defaults[.enableVimMotions], hasSelection {
                            Task { @MainActor in
                                self.previewCoordinator.windowSwitcherCoordinator.setIndex(to: -1)
                            }
                            return nil
                        } else {
                            return Unmanaged.passUnretained(event)
                        }
                    default:
                        // Allow activation via customizable Cmd+key (when not yet focused) and
                        // Command-based actions when a preview is focused
                        if flags.contains(.maskCommand) {
                            // Backward cycle key (default: `)
                            if hasSelection, keyCode == Int64(Defaults[.cmdTabBackwardCycleKey]) {
                                Task { @MainActor in
                                    let currentIndex = self.previewCoordinator.windowSwitcherCoordinator.currIndex
                                    let windowCount = self.previewCoordinator.windowSwitcherCoordinator.windows.count
                                    let newIndex = currentIndex > 0 ? currentIndex - 1 : windowCount - 1
                                    self.previewCoordinator.windowSwitcherCoordinator.setIndex(to: newIndex)
                                }
                                return nil
                            }

                            // Forward cycle key (default: A)
                            if keyCode == Int64(Defaults[.cmdTabCycleKey]) {
                                Task { @MainActor in
                                    let currentIndex = self.previewCoordinator.windowSwitcherCoordinator.currIndex
                                    let windowCount = self.previewCoordinator.windowSwitcherCoordinator.windows.count
                                    let isShift = flags.contains(.maskShift)

                                    if !hasSelection {
                                        // First activation: select first preview
                                        self.previewCoordinator.windowSwitcherCoordinator.setIndex(to: 0)
                                        Defaults[.hasSeenCmdTabFocusHint] = true
                                    } else if isShift {
                                        // Cmd+Shift+A: cycle backward
                                        let newIndex = currentIndex > 0 ? currentIndex - 1 : windowCount - 1
                                        self.previewCoordinator.windowSwitcherCoordinator.setIndex(to: newIndex)
                                    } else {
                                        // Cmd+A: cycle forward
                                        let newIndex = (currentIndex + 1) % windowCount
                                        self.previewCoordinator.windowSwitcherCoordinator.setIndex(to: newIndex)
                                    }
                                }
                                return nil
                            }
                        }

                        if hasSelection, flags.contains(.maskCommand) {
                            // Check configurable Cmd+key shortcuts
                            if let action = getActionForCmdShortcut(keyCode: keyCode) {
                                cmdTabActionPerformed = true
                                Task { @MainActor in
                                    self.previewCoordinator.performActionOnCurrentWindow(action: action)
                                }
                                return nil
                            }
                        }
                    }
                }
                // Not enhancing or not in our cmdTab context — let the system handle it.
                return Unmanaged.passUnretained(event)
            }
            let (shouldConsume, actionTask) = determineActionForKeyDown(event: event)
            if let actionTask {
                dispatchHeldKeyAction(actionTask)
            }
            if shouldConsume { return nil }

        case .leftMouseDown:
            let isWindowSwitcherActive = previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive
            let isCmdTabActive = DockObserver.isCmdTabSwitcherActive

            let snapshot = previewCoordinator.tapSnapshot
            if snapshot.isVisible, isWindowSwitcherActive || isCmdTabActive {
                let clickLocation = NSEvent.mouseLocation
                let isInSearchWindow = snapshot.searchFrame?.contains(clickLocation) ?? false
                if snapshot.frame.contains(clickLocation) || isInSearchWindow {
                    let flags = event.flags
                    if flags.contains(.maskControl) {
                        var newFlags = flags
                        newFlags.remove(.maskControl)
                        event.flags = newFlags
                    }
                } else {
                    switcherSessionActive = false
                    Task { @MainActor in
                        if isWindowSwitcherActive {
                            self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                            self.preventSwitcherHideOnRelease = false
                            self.hasProcessedModifierRelease = true
                        }
                        if isCmdTabActive {
                            DockObserver.activeInstance?.teardownCmdTabObserver()
                        }
                        self.previewCoordinator.hideWindow()
                    }
                }
            }

        case .keyUp:
            let backwardKeyCode = Defaults[.switcherBackwardKeyCode]
            if Self.eventFlagForKeyCode(backwardKeyCode) == nil,
               event.getIntegerValueField(.keyboardEventKeycode) == Int64(backwardKeyCode)
            {
                Task { @MainActor [weak self] in
                    self?.isShiftKeyPressedGeneral = false
                    self?.cancelHeldKeyRepeatTask()
                }
            }

        default:
            break
        }
        return Unmanaged.passUnretained(event)
    }

    private static func eventFlagForKeyCode(_ keyCode: UInt16) -> CGEventFlags? {
        switch Int(keyCode) {
        case kVK_Shift, kVK_RightShift: .maskShift
        case kVK_Control, kVK_RightControl: .maskControl
        case kVK_Option, kVK_RightOption: .maskAlternate
        case kVK_Command, kVK_RightCommand: .maskCommand
        default: nil
        }
    }

    private func alternateKeybinds() -> [(keybind: UserKeyBind, mode: SwitcherInvocationMode)] {
        let primaryModifierFlags = Defaults[.UserKeybind].modifierFlags
        return AlternateKeybind.all.compactMap { alternate in
            alternate.resolved(primaryModifierFlags: primaryModifierFlags).map { ($0, alternate.mode) }
        }
    }

    private func sessionKeybind() -> UserKeyBind {
        switcherSessionActive ? activeSessionKeybind : Defaults[.UserKeybind]
    }

    private func beginSwitcherSession(with keybind: UserKeyBind) {
        activeSessionKeybind = keybind
        switcherSessionActive = true
    }

    private var backwardOpeningFlag: CGEventFlags? {
        guard Defaults[.useClassicWindowOrdering], Defaults[.startOnLastWindowWhenOpeningBackward] else { return nil }
        return Self.eventFlagForKeyCode(Defaults[.switcherBackwardKeyCode])
    }

    private func shouldOpenBackward(with keybind: UserKeyBind, flags: CGEventFlags) -> Bool {
        guard let backwardFlag = backwardOpeningFlag else { return false }
        return flags.contains(backwardFlag) && keybind.modifierFlags & Int(backwardFlag.rawValue) == 0
    }

    private func isCmdTabWindowSwitcherKeybind(keyCode: Int64, flags: CGEventFlags) -> Bool {
        guard keyCode == Int64(kVK_Tab), flags.contains(.maskCommand) else { return false }
        return tabKeybinds().contains { modifierFlagsMatch($0.modifierFlags, flags: flags) }
    }

    private func isSystemCmdTabOverDockPreview(keyCode: Int64, flags: CGEventFlags) -> Bool {
        keyCode == Int64(kVK_Tab)
            && modifierFlagsMatch(Int(CGEventFlags.maskCommand.rawValue), flags: flags)
            && previewCoordinator.tapSnapshot.isVisible
            && !isWindowSwitcherOpen
            && !DockObserver.isCmdTabSwitcherActive
            && !DockObserver.isCmdTabSearchSession
    }

    private var isWindowSwitcherOpen: Bool {
        previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive
            || windowSwitchingCoordinator.isActive(previewCoordinator: previewCoordinator)
    }

    private func usesCmdTabWindowSwitcherKeybind() -> Bool {
        tabKeybinds().contains { modifierFlagsMatch($0.modifierFlags, flags: .maskCommand) }
    }

    private func tabKeybinds() -> [UserKeyBind] {
        guard Defaults[.enableWindowSwitcher] else { return [] }
        return ([Defaults[.UserKeybind]] + alternateKeybinds().map(\.keybind)).filter { $0.keyCode == UInt16(kVK_Tab) }
    }

    private func modifierFlagsMatch(_ saved: Int, flags: CGEventFlags) -> Bool {
        let wantsAlt = (saved & Int(CGEventFlags.maskAlternate.rawValue)) != 0
        let wantsCtrl = (saved & Int(CGEventFlags.maskControl.rawValue)) != 0
        let wantsCmd = (saved & Int(CGEventFlags.maskCommand.rawValue)) != 0

        return wantsAlt == flags.contains(.maskAlternate) &&
            wantsCtrl == flags.contains(.maskControl) &&
            wantsCmd == flags.contains(.maskCommand)
    }

    private func updateModifierStatesFromFlags(event: CGEvent, keyBoardShortcutSaved: UserKeyBind) -> (currentSwitcherModifierIsPressed: Bool, currentShiftState: Bool) {
        let saved = keyBoardShortcutSaved.modifierFlags
        let wantsAlt = (saved & Int(CGEventFlags.maskAlternate.rawValue)) != 0
        let wantsCtrl = (saved & Int(CGEventFlags.maskControl.rawValue)) != 0
        let wantsCmd = (saved & Int(CGEventFlags.maskCommand.rawValue)) != 0

        let flags = event.flags
        let hasAlt = flags.contains(.maskAlternate)
        let hasCtrl = flags.contains(.maskControl)
        let hasCmd = flags.contains(.maskCommand)

        let backwardFlag = Self.eventFlagForKeyCode(Defaults[.switcherBackwardKeyCode])
        let altMatch = backwardFlag == .maskAlternate || (wantsAlt == hasAlt)
        let ctrlMatch = backwardFlag == .maskControl || (wantsCtrl == hasCtrl)
        let cmdMatch = backwardFlag == .maskCommand || (wantsCmd == hasCmd)
        let currentSwitcherModifierIsPressed = altMatch && ctrlMatch && cmdMatch

        let currentShiftState: Bool = if let flag = backwardFlag {
            flags.contains(flag)
        } else {
            isShiftKeyPressedGeneral
        }

        return (currentSwitcherModifierIsPressed, currentShiftState)
    }

    @MainActor
    private func handleModifierEvent(currentSwitcherModifierIsPressed: Bool, currentShiftState: Bool) {
        // If system Cmd+Tab switcher is active, do not engage DockDoor's own switcher logic
        if DockObserver.isCmdTabSwitcherActive {
            guard usesCmdTabWindowSwitcherKeybind() else { return }
            DockObserver.activeInstance?.teardownCmdTabObserver()
        }
        let oldSwitcherModifierState = isSwitcherModifierKeyPressed
        let oldShiftState = isShiftKeyPressedGeneral

        isSwitcherModifierKeyPressed = currentSwitcherModifierIsPressed
        isShiftKeyPressedGeneral = currentShiftState

        if preventSwitcherHideOnRelease, !previewCoordinator.isVisible {
            preventSwitcherHideOnRelease = false
        }

        if !oldSwitcherModifierState && currentSwitcherModifierIsPressed {
            hasProcessedModifierRelease = false
        }

        let isWindowSwitcherActive = previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive
        let shouldSkipShiftOnlyBackward = Defaults[.requireShiftTabToGoBack] && isWindowSwitcherActive

        // Only allow Shift-only backward cycling when the window switcher is already active.
        if !oldShiftState, currentShiftState,
           previewCoordinator.isVisible,
           isWindowSwitcherActive,
           currentSwitcherModifierIsPressed || Defaults[.preventSwitcherHide]
        {
            if !shouldSkipShiftOnlyBackward {
                Task { @MainActor in
                    await self.windowSwitchingCoordinator.handleWindowSwitching(
                        previewCoordinator: self.previewCoordinator,
                        isModifierPressed: currentSwitcherModifierIsPressed,
                        isShiftPressed: true,
                        mode: self.currentInvocationMode
                    )
                }

                if isWindowSwitcherActive {
                    heldKeyRepeatTask?.cancel()
                    heldKeyRepeatTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 400_000_000)

                        while !Task.isCancelled,
                              self.isShiftKeyPressedGeneral,
                              self.previewCoordinator.isVisible,
                              self.previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive
                        {
                            await self.windowSwitchingCoordinator.handleWindowSwitching(
                                previewCoordinator: self.previewCoordinator,
                                isModifierPressed: self.isSwitcherModifierKeyPressed,
                                isShiftPressed: true,
                                mode: self.currentInvocationMode
                            )
                            try? await Task.sleep(nanoseconds: 80_000_000)
                        }
                    }
                }
            }
        }

        if oldShiftState, !currentShiftState {
            cancelHeldKeyRepeatTask()
        }

        if !Defaults[.preventSwitcherHide], !preventSwitcherHideOnRelease, !(previewCoordinator.isSearchWindowFocused) {
            if oldSwitcherModifierState, !isSwitcherModifierKeyPressed, !hasProcessedModifierRelease {
                hasProcessedModifierRelease = true
                preventSwitcherHideOnRelease = false
                selectOnSwitcherRelease()
            }
        }
    }

    @MainActor
    private func selectOnSwitcherRelease() {
        windowSwitchingCoordinator.cancelPendingRender()
        let stashedWindow = windowStashedByShortcut
        windowStashedByShortcut = nil

        Task { @MainActor in
            if let stashedWindow,
               let selectedWindow = self.previewCoordinator.windowSwitcherCoordinator.getCurrentWindow(),
               selectedWindow.id == stashedWindow.id,
               selectedWindow.app.processIdentifier == stashedWindow.app.processIdentifier,
               selectedWindow.isMinimized || selectedWindow.isHidden
            {
                self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                self.previewCoordinator.hideWindow()
                return
            }

            if self.previewCoordinator.isVisible, self.previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive {
                self.previewCoordinator.selectAndBringToFrontCurrentWindow()
                self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
            } else if let selectedWindow = self.windowSwitchingCoordinator.selectCurrentWindow(previewCoordinator: self.previewCoordinator) {
                selectedWindow.bringToFront()
                selectedWindow.warpMouseToCenterIfNeeded()
                if selectedWindow.isWindowlessApp, Defaults[.openNewWindowForWindowlessApps] {
                    WindowUtil.activateAndOpenNewWindow(app: selectedWindow.app)
                }
                self.previewCoordinator.hideWindow()
            }
        }
    }

    @MainActor
    func handleGestureSwitcher(_ event: TrackpadSwipeEvent) {
        handleTrackpadSwipe(event, requiresSwipeSetting: false)
    }

    @MainActor
    private func handleTrackpadSwipe(_ event: TrackpadSwipeEvent, requiresSwipeSetting: Bool = true) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            switch event {
            case .open, .cycleForward, .cycleBackward:
                guard Defaults[.enableWindowSwitcher], !requiresSwipeSetting || Defaults[.enableTrackpadSwitcherSwipe] else { return }
                if event == .open {
                    guard !WindowUtil.shouldIgnoreKeybindForFrontmostApp() else { return }
                    if !windowSwitchingCoordinator.isActive(previewCoordinator: previewCoordinator) {
                        windowSwitchingCoordinator.trackpadOpenedCurrentSession = true
                    }
                }
                await windowSwitchingCoordinator.handleWindowSwitching(
                    previewCoordinator: previewCoordinator,
                    isModifierPressed: event == .open,
                    isShiftPressed: event == .cycleBackward
                )
            case .release:
                guard windowSwitchingCoordinator.trackpadOpenedCurrentSession else { return }
                windowSwitchingCoordinator.trackpadOpenedCurrentSession = false
                guard !Defaults[.preventSwitcherHide],
                      !(Defaults[.focusSearchOnWindowSwitcherOpen] && Defaults[.enableWindowSwitcherSearch]),
                      !previewCoordinator.isSearchWindowFocused
                else { return }
                selectOnSwitcherRelease()
            case .cancel:
                guard windowSwitchingCoordinator.trackpadOpenedCurrentSession else { return }
                windowSwitchingCoordinator.trackpadOpenedCurrentSession = false
                windowSwitchingCoordinator.cancelSwitching(previewCoordinator: previewCoordinator)
                previewCoordinator.hideWindow()
            }
        }
    }

    private func determineActionForKeyDown(event: CGEvent) -> (shouldConsume: Bool, actionTask: (() async -> Void)?) {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags
        let keyBoardShortcutSaved: UserKeyBind = Defaults[.UserKeybind]
        let alternateShortcuts = alternateKeybinds()
        let snapshot = previewCoordinator.tapSnapshot
        let previewIsCurrentlyVisible = snapshot.isVisible || switcherSessionActive

        let isDesiredModifierPressedNow = modifierFlagsMatch(keyBoardShortcutSaved.modifierFlags, flags: flags)
        var isExactSwitcherShortcutPressed = keyCode == keyBoardShortcutSaved.keyCode &&
            (isDesiredModifierPressedNow || keyBoardShortcutSaved.modifierFlags == 0)
        var pressedAlternateShortcut = alternateShortcuts.first {
            keyCode == $0.keybind.keyCode && modifierFlagsMatch($0.keybind.modifierFlags, flags: flags)
        }

        if !previewIsCurrentlyVisible, !isExactSwitcherShortcutPressed, pressedAlternateShortcut == nil,
           let backwardFlag = backwardOpeningFlag, backwardFlag != .maskShift, flags.contains(backwardFlag)
        {
            let flagsWithoutBackwardKey = flags.subtracting(backwardFlag)
            isExactSwitcherShortcutPressed = keyCode == keyBoardShortcutSaved.keyCode &&
                modifierFlagsMatch(keyBoardShortcutSaved.modifierFlags, flags: flagsWithoutBackwardKey)
            pressedAlternateShortcut = alternateShortcuts.first {
                keyCode == $0.keybind.keyCode && modifierFlagsMatch($0.keybind.modifierFlags, flags: flagsWithoutBackwardKey)
            }
        }

        if previewIsCurrentlyVisible || snapshot.fullPreviewFrame != nil,
           keyCode == kVK_Escape, !isExactSwitcherShortcutPressed, pressedAlternateShortcut == nil
        {
            switcherSessionActive = false
            return (true, { @MainActor in
                self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                self.previewCoordinator.hideWindow()
                self.preventSwitcherHideOnRelease = false
                self.hasProcessedModifierRelease = true
            })
        }

        if previewIsCurrentlyVisible {
            if isPreviewShortcutModifierHeld(flags), previewCoordinator.windowSwitcherCoordinator.currIndex >= 0,
               !DockObserver.isCmdTabSearchSession
            {
                if let action = getActionForCmdShortcut(keyCode: keyCode)
                    ?? switcherFallbackAction(keyCode: keyCode, flags: flags, isSearchFocused: snapshot.isSearchFocused)
                {
                    if action == .hide, event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
                        return (true, nil)
                    }
                    preventSwitcherHideOnRelease = true
                    return (true, { @MainActor in
                        let keepsSwitcherOpen = self.previewCoordinator.performActionOnCurrentWindow(action: action)
                        self.windowStashedByShortcut = action == .minimize || action == .hide
                            ? self.previewCoordinator.windowSwitcherCoordinator.getCurrentWindow()
                            : nil
                        if !keepsSwitcherOpen || self.previewCoordinator.windowSwitcherCoordinator.windows.isEmpty {
                            self.switcherSessionActive = false
                            self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                            self.preventSwitcherHideOnRelease = false
                            self.hasProcessedModifierRelease = true
                        } else {
                            self.preventSwitcherHideOnRelease = false

                            if !Defaults[.preventSwitcherHide], !self.isSwitcherModifierKeyPressed {
                                self.switcherSessionActive = false
                                self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                                self.hasProcessedModifierRelease = true
                                self.previewCoordinator.hideWindow()
                            }
                        }
                    })
                }
            }
        }

        if isExactSwitcherShortcutPressed {
            guard Defaults[.enableWindowSwitcher] else { return (false, nil) }
            if WindowUtil.shouldIgnoreKeybindForFrontmostApp() { return (false, nil) }
            beginSwitcherSession(with: keyBoardShortcutSaved)
            let opensBackward = shouldOpenBackward(with: keyBoardShortcutSaved, flags: flags)
            return (true, {
                await self.handleKeybindActivation(
                    mode: .allWindows,
                    isModifierPressed: true,
                    isShiftPressed: flags.contains(.maskShift) || opensBackward,
                    opensBackward: opensBackward
                )
            })
        }

        if let pressedAlternateShortcut {
            guard Defaults[.enableWindowSwitcher] else { return (false, nil) }
            if WindowUtil.shouldIgnoreKeybindForFrontmostApp() { return (false, nil) }
            beginSwitcherSession(with: pressedAlternateShortcut.keybind)
            let mode = pressedAlternateShortcut.mode
            let opensBackward = shouldOpenBackward(with: pressedAlternateShortcut.keybind, flags: flags)
            return (true, {
                await self.handleKeybindActivation(
                    mode: mode,
                    isModifierPressed: true,
                    isShiftPressed: flags.contains(.maskShift) || opensBackward,
                    opensBackward: opensBackward
                )
            })
        }

        if previewIsCurrentlyVisible {
            if keyCode == kVK_Tab {
                let isShiftPressed = isShiftKeyPressedGeneral

                return (true, { @MainActor in
                    if self.previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive {
                        if !self.previewCoordinator.windowSwitcherCoordinator.hasActiveSearch {
                            let shouldGoBackward = isShiftPressed &&
                                (!Defaults[.requireShiftTabToGoBack] ||
                                    self.isSwitcherModifierKeyPressed ||
                                    Defaults[.preventSwitcherHide])

                            await self.windowSwitchingCoordinator.handleWindowSwitching(
                                previewCoordinator: self.previewCoordinator,
                                isModifierPressed: self.isSwitcherModifierKeyPressed,
                                isShiftPressed: shouldGoBackward,
                                mode: self.currentInvocationMode
                            )
                        }
                    } else {
                        self.previewCoordinator.navigateWithArrowKey(direction: .right)
                    }
                })
            }

            switch keyCode {
            case Int64(kVK_LeftArrow), Int64(kVK_RightArrow), Int64(kVK_UpArrow), Int64(kVK_DownArrow):
                if Defaults[.passArrowsThroughToSystem], flags.contains(.maskControl) {
                    return (false, nil)
                }
                let dir: ArrowDirection = switch keyCode {
                case Int64(kVK_LeftArrow):
                    .left
                case Int64(kVK_RightArrow):
                    .right
                case Int64(kVK_UpArrow):
                    .up
                default:
                    .down
                }
                return (true, { @MainActor in
                    self.previewCoordinator.navigateWithArrowKey(direction: dir)
                })
            case Int64(kVK_ANSI_H), Int64(kVK_ANSI_J), Int64(kVK_ANSI_K), Int64(kVK_ANSI_L):
                if Defaults[.enableVimMotions],
                   !snapshot.isSearchFocused,
                   allowsVimMotionNavigation(flags: flags, keyBoardShortcutSaved: sessionKeybind()),
                   !DockObserver.isCmdTabSearchSession
                {
                    let dir: ArrowDirection = switch keyCode {
                    case Int64(kVK_ANSI_H): .left
                    case Int64(kVK_ANSI_L): .right
                    case Int64(kVK_ANSI_K): .up
                    default: .down
                    }
                    return (true, { @MainActor in
                        self.previewCoordinator.navigateWithArrowKey(direction: dir)
                    })
                }
            case Int64(Defaults[.windowSwitcherSelectionKeyCode]), Int64(kVK_Return), Int64(kVK_ANSI_KeypadEnter):
                if previewCoordinator.windowSwitcherCoordinator.currIndex >= 0 {
                    return (true, makeEnterSelectionTask())
                }
            default:
                break
            }
        }

        if previewIsCurrentlyVisible,
           previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive,
           Defaults[.enableWindowSwitcherSearch],
           keyCode == Int64(Defaults[.searchTriggerKey]),
           !snapshot.isSearchFocused
        {
            let focusField = !DockObserver.isCmdTabSearchSession
            return (true, { @MainActor in
                self.previewCoordinator.focusSearchWindow(focusField: focusField)
                self.preventSwitcherHideOnRelease = true
            })
        }
        if previewIsCurrentlyVisible,
           previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive,
           Defaults[.enableWindowSwitcherSearch],
           !snapshot.isSearchFocused
        {
            if keyCode == Int64(kVK_Delete) {
                return (true, { @MainActor in
                    var query = self.previewCoordinator.windowSwitcherCoordinator.searchQuery
                    if !query.isEmpty {
                        query.removeLast()
                        self.previewCoordinator.windowSwitcherCoordinator.searchQuery = query
                        SharedPreviewWindowCoordinator.activeInstance?.updateSearchWindow(with: query)

                        if query.isEmpty {
                            self.preventSwitcherHideOnRelease = false
                        }
                    }
                })
            }

            if !flags.contains(.maskCommand) || DockObserver.isCmdTabSearchSession {
                var length = 0
                var buffer = [UniChar](repeating: 0, count: 4)
                event.keyboardGetUnicodeString(maxStringLength: buffer.count, actualStringLength: &length, unicodeString: &buffer)
                let characters = String(utf16CodeUnits: buffer, count: length)
                let filteredChars = characters.filter { char in
                    char.isLetter || char.isNumber || char.isWhitespace ||
                        ".,!?-_()[]{}@#$%^&*+=|\\:;\"'<>/~`".contains(char)
                }
                if !filteredChars.isEmpty {
                    return (true, { @MainActor in
                        self.previewCoordinator.windowSwitcherCoordinator.searchQuery.append(contentsOf: filteredChars)
                        let newQuery = self.previewCoordinator.windowSwitcherCoordinator.searchQuery
                        SharedPreviewWindowCoordinator.activeInstance?.updateSearchWindow(with: newQuery)

                        if !newQuery.isEmpty {
                            self.preventSwitcherHideOnRelease = true
                        }
                    })
                }
            }
        }

        if previewIsCurrentlyVisible,
           previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive,
           !isSwitcherModifierKeyPressed,
           !flags.hasSuperfluousModifiers(ignoring: [Self.eventFlagForKeyCode(Defaults[.switcherBackwardKeyCode]) ?? .maskShift, .maskAlphaShift, .maskNumericPad])
        {
            let retriggerMode: SwitcherInvocationMode? = if keyCode == keyBoardShortcutSaved.keyCode, keyBoardShortcutSaved.modifierFlags != 0 {
                .allWindows
            } else if let alternate = alternateShortcuts.first(where: { keyCode == $0.keybind.keyCode && $0.keybind.modifierFlags != 0 }) {
                alternate.mode
            } else {
                nil
            }
            if let retriggerMode {
                if WindowUtil.shouldIgnoreKeybindForFrontmostApp() { return (false, nil) }
                return (true, { await self.handleKeybindActivation(mode: retriggerMode) })
            }
        }

        return (false, nil)
    }

    private func isPreviewShortcutModifierHeld(_ flags: CGEventFlags) -> Bool {
        if flags.contains(.maskCommand) { return true }
        guard switcherSessionActive || previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive else { return false }
        let switcherModifiers = CGEventFlags(rawValue: UInt64(activeSessionKeybind.modifierFlags))
            .intersection([.maskAlternate, .maskControl, .maskCommand])
        return !switcherModifiers.isEmpty && flags.contains(switcherModifiers)
    }

    private func allowsVimMotionNavigation(flags: CGEventFlags, keyBoardShortcutSaved: UserKeyBind) -> Bool {
        var allowedModifiers: CGEventFlags = [.maskShift, .maskAlphaShift, .maskNumericPad]
        let saved = keyBoardShortcutSaved.modifierFlags

        if (saved & Int(CGEventFlags.maskAlternate.rawValue)) != 0 {
            allowedModifiers.insert(.maskAlternate)
        }
        if (saved & Int(CGEventFlags.maskControl.rawValue)) != 0 {
            allowedModifiers.insert(.maskControl)
        }
        if (saved & Int(CGEventFlags.maskCommand.rawValue)) != 0 {
            allowedModifiers.insert(.maskCommand)
        }
        if let backwardFlag = Self.eventFlagForKeyCode(Defaults[.switcherBackwardKeyCode]) {
            allowedModifiers.insert(backwardFlag)
        }

        let activeModifiers = flags.intersection([.maskControl, .maskCommand, .maskAlternate, .maskShift])
        return activeModifiers.subtracting(allowedModifiers).isEmpty
    }

    private func makeEnterSelectionTask() -> (() async -> Void) {
        { @MainActor in
            self.preventSwitcherHideOnRelease = false

            if self.previewCoordinator.isVisible, self.previewCoordinator.windowSwitcherCoordinator.windowSwitcherActive {
                self.previewCoordinator.selectAndBringToFrontCurrentWindow()
                self.windowSwitchingCoordinator.cancelSwitching(previewCoordinator: self.previewCoordinator)
                return
            }

            if let selectedWindow = self.windowSwitchingCoordinator.selectCurrentWindow(previewCoordinator: self.previewCoordinator) {
                selectedWindow.bringToFront()
                selectedWindow.warpMouseToCenterIfNeeded()
                if selectedWindow.isWindowlessApp, Defaults[.openNewWindowForWindowlessApps] {
                    WindowUtil.activateAndOpenNewWindow(app: selectedWindow.app)
                }
                self.previewCoordinator.hideWindow()
            } else {
                self.previewCoordinator.selectAndBringToFrontCurrentWindow()
            }
        }
    }

    private func dispatchHeldKeyAction(_ actionTask: @escaping () async -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            heldKeyRepeatTask?.cancel()
            heldKeyRepeatTask = Task { @MainActor in
                await actionTask()
            }
        }
    }

    // MARK: - Cmd+Tab search conversion

    private func canBeginCmdTabSearch() -> Bool {
        DockObserver.isCmdTabSwitcherActive
            && Defaults[.enableCmdTabEnhancements]
            && Defaults[.enableWindowSwitcherSearch]
            && !usesCmdTabWindowSwitcherKeybind()
            && !IsSecureEventInputEnabled()
    }

    @MainActor
    private func watchSecureInputDuringCmdTabSearch() {
        secureInputWatchTimer?.invalidate()
        secureInputWatchTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { timer in
            guard DockObserver.isCmdTabSearchSession else {
                timer.invalidate()
                return
            }
            if IsSecureEventInputEnabled() {
                timer.invalidate()
                DockObserver.activeInstance?.endCmdTabSearchSession(keepSwallowingKeys: true)
            }
        }
    }

    @MainActor
    func convertCmdTabOverlayToSearch() {
        guard DockObserver.isCmdTabSearchSession else { return }
        watchSecureInputDuringCmdTabSearch()
        let coordinator = previewCoordinator.windowSwitcherCoordinator

        DockObserver.activeInstance?.cmdTabSelection.markInSync(with: coordinator.getCurrentWindow()?.app.processIdentifier)

        previewCoordinator.hideWindow()
        previewCoordinator.prepareSearchWindow()

        let windows = windowSwitchingCoordinator.buildSwitcherWindows(mode: .allWindows)
        guard !windows.isEmpty else { return }

        let strip = DockObserver.activeInstance?.cmdTabSwitcherFrame()
        let screen = strip.flatMap { frame in
            NSScreen.screens.first { $0.frame.contains(CGPoint(x: frame.midX, y: frame.midY)) }
        } ?? windowSwitchingCoordinator.getTargetScreenForSwitcher()

        let visibleFrame = screen.visibleFrame
        previewCoordinator.customOriginProvider = { CmdTabSearchLayout.origin(for: $0, in: visibleFrame) }
        coordinator.panelHeightBudget = strip.map { CmdTabSearchLayout.heightBudget(in: visibleFrame, stripTop: $0.maxY) }

        coordinator.onSelectedIndexChanged = nil
        coordinator.setShowing(.windowSwitcher, toState: true)
        coordinator.initializeForWindowSwitcher(
            with: windows,
            dockPosition: .cmdTab,
            bestGuessMonitor: screen,
            includesActiveWindow: !SwitcherInvocationMode.allWindows.excludesActiveApp()
        )
        coordinator.onSelectedIndexChanged = { [weak self] _ in
            Task { @MainActor in
                self?.syncNativeCmdTabSelection()
            }
        }

        previewCoordinator.showWindow(
            appName: "Window Switcher",
            windows: windows,
            mouseLocation: nil,
            mouseScreen: screen,
            dockItemElement: nil,
            overrideDelay: true,
            centeredHoverWindowState: .none,
            onWindowTap: {
                DockObserver.activeInstance?.hideWindowAndResetLastApp()
            },
            bundleIdentifier: nil,
            bypassDockMouseValidation: true,
            dockPositionOverride: .cmdTab,
            initialIndex: coordinator.currIndex
        )
    }

    @MainActor
    func flushNativeSelectionSync() {
        let pending = nativeSelectionSyncDebounce
        nativeSelectionSyncDebounce = nil
        guard let pending, !pending.isCancelled else { return }
        pending.perform()
        pending.cancel()
    }

    @MainActor
    func syncNativeCmdTabSelection() {
        nativeSelectionSyncDebounce?.cancel()
        nativeSelectionSyncDebounce = nil
        guard DockObserver.isCmdTabSearchSession else { return }
        guard let app = previewCoordinator.windowSwitcherCoordinator.getCurrentWindow()?.app else { return }
        let generation = DockObserver.activeInstance?.cmdTabSelection.userMoveGeneration
        let item = DispatchWorkItem { [weak self] in
            guard self != nil, DockObserver.isCmdTabSearchSession,
                  DockObserver.activeInstance?.cmdTabSelection.userMoveGeneration == generation
            else { return }
            DockObserver.activeInstance?.selectCmdTabRow(for: app)
        }
        nativeSelectionSyncDebounce = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: item)
    }

    @MainActor
    private func handleKeybindActivation(
        mode: SwitcherInvocationMode = .allWindows,
        isModifierPressed: Bool? = nil,
        isShiftPressed: Bool? = nil,
        opensBackward: Bool = false
    ) {
        guard Defaults[.enableWindowSwitcher] else { return }
        windowSwitchingCoordinator.trackpadOpenedCurrentSession = false
        windowStashedByShortcut = nil
        hasProcessedModifierRelease = false
        currentInvocationMode = mode
        let modifierPressedForActivation = isModifierPressed ?? isSwitcherModifierKeyPressed
        let shiftPressedForActivation = isShiftPressed ?? isShiftKeyPressedGeneral
        if modifierPressedForActivation {
            isSwitcherModifierKeyPressed = true
        }
        isShiftKeyPressedGeneral = shiftPressedForActivation
        if Defaults[.focusSearchOnWindowSwitcherOpen], Defaults[.enableWindowSwitcherSearch] {
            preventSwitcherHideOnRelease = true
        }
        Task { @MainActor in
            await windowSwitchingCoordinator.handleWindowSwitching(
                previewCoordinator: previewCoordinator,
                isModifierPressed: modifierPressedForActivation,
                isShiftPressed: shiftPressedForActivation,
                mode: mode,
                opensBackward: opensBackward
            )
        }
    }

    /// Returns the action for a Cmd+key shortcut if the keyCode matches any configured shortcut
    private func getActionForCmdShortcut(keyCode: Int64) -> WindowAction? {
        let shortcut1Key = Defaults[.cmdShortcut1Key]
        let shortcut2Key = Defaults[.cmdShortcut2Key]
        let shortcut3Key = Defaults[.cmdShortcut3Key]

        switch keyCode {
        case Int64(shortcut1Key):
            let action = Defaults[.cmdShortcut1Action]
            return action != .none ? action : nil
        case Int64(shortcut2Key):
            let action = Defaults[.cmdShortcut2Action]
            return action != .none ? action : nil
        case Int64(shortcut3Key):
            let action = Defaults[.cmdShortcut3Action]
            return action != .none ? action : nil
        default:
            return nil
        }
    }

    private func switcherFallbackAction(keyCode: Int64, flags: CGEventFlags, isSearchFocused: Bool) -> WindowAction? {
        guard isWindowSwitcherOpen, !isSearchFocused || flags.contains(.maskCommand) else { return nil }
        let assignedKeyCodes = [
            Defaults[.cmdShortcut1Key],
            Defaults[.cmdShortcut2Key],
            Defaults[.cmdShortcut3Key],
            Defaults[.windowSwitcherSelectionKeyCode],
            Defaults[.searchTriggerKey],
            Defaults[.switcherBackwardKeyCode],
            Defaults[.UserKeybind].keyCode,
        ] + alternateKeybinds().map(\.keybind.keyCode)
        return Self.switcherFallbackAction(
            forKeyCode: keyCode,
            assignedKeyCodes: assignedKeyCodes,
            vimMotionsUseH: Defaults[.enableVimMotions] && allowsVimMotionNavigation(flags: flags, keyBoardShortcutSaved: sessionKeybind())
        )
    }

    static func switcherFallbackAction(forKeyCode keyCode: Int64, assignedKeyCodes: [UInt16], vimMotionsUseH: Bool) -> WindowAction? {
        guard !assignedKeyCodes.contains(where: { Int64($0) == keyCode }) else { return nil }
        switch keyCode {
        case Int64(kVK_ANSI_H): return vimMotionsUseH ? nil : .hide
        case Int64(kVK_ANSI_N): return .openNewWindow
        default: return nil
        }
    }
}

/// Re-enables a disabled event tap and returns a passthrough result, or nil if the event type is not tap-disabled.
func reEnableIfNeeded(tap: CFMachPort?, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
    guard type == .tapDisabledByTimeout || type == .tapDisabledByUserInput else { return nil }
    if let tap {
        CGEvent.tapEnable(tap: tap, enable: true)
    }
    return Unmanaged.passUnretained(event)
}

extension CGEventFlags {
    func hasSuperfluousModifiers(ignoring: CGEventFlags = []) -> Bool {
        let significantModifiers: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand]
        let relevantToCheck = significantModifiers.subtracting(ignoring)
        return !intersection(relevantToCheck).isEmpty
    }
}
