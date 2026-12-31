import ApplicationServices
import Cocoa
import Defaults
import ScreenCaptureKit

let filteredBundleIdentifiers: [String] = ["com.apple.notificationcenterui"] // filters desktop widgets

/// Context for fetching windows - determines which settings to use
enum WindowFetchContext {
    case dockPreview
    case cmdTab
}

protocol WindowPropertiesProviding {
    var windowID: CGWindowID { get }
    var frame: CGRect { get }
    var title: String? { get }
    var owningApplicationBundleIdentifier: String? { get }
    var owningApplicationProcessID: pid_t? { get }
    var isOnScreen: Bool { get }
    var windowLayer: Int { get }
}

extension SCWindow: WindowPropertiesProviding {
    var owningApplicationBundleIdentifier: String? {
        owningApplication?.bundleIdentifier
    }

    var owningApplicationProcessID: pid_t? {
        owningApplication?.processID
    }
}

enum WindowAction: String, Hashable, CaseIterable, Defaults.Serializable {
    // Existing actions
    case quit
    case close
    case minimize
    case toggleFullScreen
    case hide
    case openAppWindow
    case openNewWindow
    case maximize
    case bringToCurrentSpace

    // Window positioning actions
    case fillLeftHalf
    case fillRightHalf
    case fillTopHalf
    case fillBottomHalf
    case fillTopLeftQuarter
    case fillTopRightQuarter
    case fillBottomLeftQuarter
    case fillBottomRightQuarter
    case center

    /// No action
    case none

    var localizedName: String {
        switch self {
        case .quit:
            String(localized: "Quit App", comment: "Window action")
        case .close:
            String(localized: "Close Window", comment: "Window action")
        case .minimize:
            String(localized: "Minimize", comment: "Window action")
        case .toggleFullScreen:
            String(localized: "Toggle Full Screen", comment: "Window action")
        case .hide:
            String(localized: "Hide App", comment: "Window action")
        case .openAppWindow:
            String(localized: "Open App Window", comment: "Window action")
        case .openNewWindow:
            String(localized: "Open New Window", comment: "Window action")
        case .maximize:
            String(localized: "Maximize", comment: "Window action")
        case .bringToCurrentSpace:
            String(localized: "Bring to Current Space", comment: "Window action")
        case .fillLeftHalf:
            String(localized: "Fill Left Half", comment: "Window action")
        case .fillRightHalf:
            String(localized: "Fill Right Half", comment: "Window action")
        case .fillTopHalf:
            String(localized: "Fill Top Half", comment: "Window action")
        case .fillBottomHalf:
            String(localized: "Fill Bottom Half", comment: "Window action")
        case .fillTopLeftQuarter:
            String(localized: "Fill Top Left", comment: "Window action")
        case .fillTopRightQuarter:
            String(localized: "Fill Top Right", comment: "Window action")
        case .fillBottomLeftQuarter:
            String(localized: "Fill Bottom Left", comment: "Window action")
        case .fillBottomRightQuarter:
            String(localized: "Fill Bottom Right", comment: "Window action")
        case .center:
            String(localized: "Center Window", comment: "Window action")
        case .none:
            String(localized: "No Action", comment: "Window action")
        }
    }

    var iconName: String {
        switch self {
        case .quit: "xmark.circle.fill"
        case .close: "xmark.square"
        case .minimize: "minus.circle"
        case .toggleFullScreen: "arrow.up.left.and.arrow.down.right"
        case .hide: "eye.slash"
        case .openAppWindow: "macwindow"
        case .openNewWindow: "plus.rectangle.on.rectangle"
        case .maximize: "arrow.up.backward.and.arrow.down.forward"
        case .bringToCurrentSpace: "arrow.right.to.line"
        case .fillLeftHalf: "rectangle.lefthalf.filled"
        case .fillRightHalf: "rectangle.righthalf.filled"
        case .fillTopHalf: "rectangle.tophalf.filled"
        case .fillBottomHalf: "rectangle.bottomhalf.filled"
        case .fillTopLeftQuarter: "rectangle.split.2x2.fill"
        case .fillTopRightQuarter: "rectangle.split.2x2.fill"
        case .fillBottomLeftQuarter: "rectangle.split.2x2.fill"
        case .fillBottomRightQuarter: "rectangle.split.2x2.fill"
        case .center: "rectangle.center.inset.filled"
        case .none: "nosign"
        }
    }

    /// Actions that can be assigned to trackpad gestures
    static var gestureActions: [WindowAction] {
        [.none, .close, .minimize, .maximize, .toggleFullScreen, .hide, .quit, .bringToCurrentSpace,
         .fillLeftHalf, .fillRightHalf, .fillTopHalf, .fillBottomHalf,
         .fillTopLeftQuarter, .fillTopRightQuarter, .fillBottomLeftQuarter, .fillBottomRightQuarter, .center]
    }

    /// Actions that can be assigned to middle-clicking a window preview
    static var middleClickActions: [WindowAction] {
        [.none, .openAppWindow, .close, .minimize, .maximize, .toggleFullScreen, .hide, .quit,
         .fillLeftHalf, .fillRightHalf, .fillTopHalf, .fillBottomHalf,
         .fillTopLeftQuarter, .fillTopRightQuarter, .fillBottomLeftQuarter, .fillBottomRightQuarter, .center]
    }

    /// Result of performing a window action
    enum ActionResult {
        case dismissed
        case windowUpdated(WindowInfo)
        case windowRemoved
        case appWindowsRemoved(pid: pid_t)
        case noChange
    }

    /// Performs the action on the given window
    /// - Parameters:
    ///   - window: The window to perform the action on
    ///   - keepPreviewOnQuit: Whether to keep the preview open after quitting (removes app windows instead of dismissing)
    /// - Returns: The result indicating what happened
    func perform(on window: WindowInfo, keepPreviewOnQuit: Bool = false) -> ActionResult {
        switch self {
        case .quit:
            window.quit(force: NSEvent.modifierFlags.contains(.option))
            if keepPreviewOnQuit {
                return .appWindowsRemoved(pid: window.app.processIdentifier)
            } else {
                return .dismissed
            }

        case .close:
            let pid = window.app.processIdentifier
            switch window.close() {
            case .appQuit:
                if keepPreviewOnQuit {
                    return .appWindowsRemoved(pid: pid)
                } else {
                    return .dismissed
                }
            case .closed:
                return .windowRemoved
            case .noChange:
                return .noChange
            }

        case .minimize:
            var updatedWindow = window
            if updatedWindow.toggleMinimize() != nil {
                return .windowUpdated(updatedWindow)
            }
            return .noChange

        case .toggleFullScreen:
            var updatedWindow = window
            updatedWindow.toggleFullScreen()
            return .dismissed

        case .hide:
            var updatedWindow = window
            if updatedWindow.toggleHidden() != nil {
                return .windowUpdated(updatedWindow)
            }
            return .noChange

        case .openAppWindow:
            if window.isWindowlessApp {
                window.app.activate(options: [.activateIgnoringOtherApps])
                return .dismissed
            }

            if window.isMinimized {
                var updatedWindow = window
                return updatedWindow.toggleMinimize() != nil ? .dismissed : .noChange
            }

            if window.isHidden {
                var updatedWindow = window
                return updatedWindow.toggleHidden() != nil ? .dismissed : .noChange
            }

            window.bringToFront()
            return .dismissed

        case .openNewWindow:
            WindowUtil.activateAndOpenNewWindow(app: window.app)
            return .dismissed

        case .maximize:
            window.zoom()
            return .dismissed

        case .bringToCurrentSpace:
            guard WindowUtil.moveWindowToCurrentManagedSpace(window) else { return .noChange }
            if window.app.isHidden {
                window.app.unhide()
            }
            if window.isMinimized {
                var updatedWindow = window
                _ = updatedWindow.toggleMinimize()
            } else {
                window.bringToFront()
            }
            return .dismissed

        case .fillLeftHalf:
            window.fillLeftHalf()
            return .dismissed

        case .fillRightHalf:
            window.fillRightHalf()
            return .dismissed

        case .fillTopHalf:
            window.fillTopHalf()
            return .dismissed

        case .fillBottomHalf:
            window.fillBottomHalf()
            return .dismissed

        case .fillTopLeftQuarter:
            window.fillTopLeftQuarter()
            return .dismissed

        case .fillTopRightQuarter:
            window.fillTopRightQuarter()
            return .dismissed

        case .fillBottomLeftQuarter:
            window.fillBottomLeftQuarter()
            return .dismissed

        case .fillBottomRightQuarter:
            window.fillBottomRightQuarter()
            return .dismissed

        case .center:
            window.centerWindow()
            return .dismissed

        case .none:
            return .noChange
        }
    }
}

enum WindowUtil {
    private static let desktopSpaceWindowCacheManager = SpaceWindowCacheManager()
    private static let operationTimeout: UInt64 = 10_000_000_000

    /// Runs an async operation with a timeout, returning nil if it exceeds the limit
    private static func withTimeout<T>(_ operation: @escaping () async -> T) async -> T? {
        let result = await withTaskGroup(of: T?.self) { group in
            group.addTask { await operation() }
            group.addTask {
                try? await Task.sleep(nanoseconds: operationTimeout)
                return nil
            }
            let result = await group.next() ?? nil
            group.cancelAll()
            return result
        }
        if result == nil {
            DebugLogger.log("WindowUtil", details: "Operation timed out after 10 seconds")
        }
        return result
    }

    /// Fetches SCShareableContent with built-in timeout protection
    static func getShareableContent(onScreenWindowsOnly: Bool) async -> SCShareableContent? {
        await withTimeout { try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: onScreenWindowsOnly) }.flatMap { $0 }
    }

    static func hasScreenRecordingPermission() -> Bool {
        PermissionsChecker.hasScreenRecordingPermission()
    }

    static func shouldCaptureWindowImages() -> Bool {
        !Defaults[.disableImagePreview] && hasScreenRecordingPermission()
    }

    static func matchesAppFilters(bundleIdentifier: String?, appName: String, filters: [String]) -> Bool {
        guard !filters.isEmpty else { return false }

        if let bundleIdentifier, filters.contains(bundleIdentifier) {
            return true
        }

        return filters.contains(where: { $0.caseInsensitiveCompare(appName) == .orderedSame })
    }

    static func isAppFiltered(_ app: NSRunningApplication) -> Bool {
        matchesAppFilters(
            bundleIdentifier: app.bundleIdentifier,
            appName: app.localizedName ?? "",
            filters: Defaults[.appNameFilters]
        )
    }

    /// Returns window IDs that are cached with fresh images (within cache lifespan)
    static func freshCachedWindowIDs(for pid: pid_t, from cachedWindows: Set<WindowInfo>? = nil) -> Set<CGWindowID> {
        let cacheLifespan = Defaults[.screenCaptureCacheLifespan]
        let windows = cachedWindows ?? desktopSpaceWindowCacheManager.readCache(pid: pid)
        return Set(windows.compactMap { window -> CGWindowID? in
            guard window.image != nil,
                  Date().timeIntervalSince(window.imageCapturedTime) <= cacheLifespan
            else { return nil }
            return window.id
        })
    }

    // Track windows explicitly updated by bringWindowToFront to prevent observer duplication
    private static var timestampUpdates: [AXUIElement: Date] = [:]
    private static let updateTimestampLock = NSLock()
    private static let windowUpdateTimeWindow: TimeInterval = 1.5

    private static let captureError = NSError(
        domain: "WindowCaptureError",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Error encountered during image capture"]
    )
}

// MARK: - Cache Management

extension WindowUtil {
    /// Reads cached windows for an app without triggering any SCK/AX fetches.
    /// Returns immediately with whatever is in cache, sorted by the given context.
    static func readCachedWindows(for pid: pid_t, sortedBy context: WindowFetchContext = .dockPreview) -> [WindowInfo] {
        let cached = deduplicatedByWindowID(desktopSpaceWindowCacheManager.readCache(pid: pid).filter {
            WindowOwnerResolver.ownerBelongsToDisplayApp($0.ownerApp, displayApp: $0.app)
        })
        return sortWindows(cached, for: context)
    }

    static func saveWindowOrderFromCache() {
        let allWindows = desktopSpaceWindowCacheManager.getAllWindows()
        WindowOrderPersistence.saveOrder(from: allWindows)
    }

    static func clearWindowCache(for app: NSRunningApplication) {
        desktopSpaceWindowCacheManager.writeCache(pid: app.processIdentifier, windowSet: [])
    }

    static func updateWindowCache(for app: NSRunningApplication, update: @escaping (inout Set<WindowInfo>) -> Void) {
        desktopSpaceWindowCacheManager.updateCache(pid: app.processIdentifier, update: update)
    }

    static func updateWindowDateTime(element: AXUIElement, app: NSRunningApplication) {
        updateTimestampLock.lock()
        defer { updateTimestampLock.unlock() }

        // Check if this window was recently updated
        let now = Date()
        if let lastUpdate = timestampUpdates[element],
           now.timeIntervalSince(lastUpdate) < windowUpdateTimeWindow
        {
            // Clean up expired timestamp entries
            cleanupExpiredUpdates(currentTime: now)
            return // Skip update
        }

        let windowID = try? element.cgWindowId()
        desktopSpaceWindowCacheManager.updateCache(pid: app.processIdentifier) { windowSet in
            if let index = windowSet.firstIndex(where: { cachedWindow in
                if cachedWindow.axElement == element {
                    return true
                }
                guard let windowID else { return false }
                return cachedWindow.id == windowID
            }) {
                var updatedWindow = windowSet[index]
                updatedWindow.lastAccessedTime = now
                windowSet.remove(at: index)
                windowSet.insert(updatedWindow)
            }
        }

        timestampUpdates[element] = now
    }

    /// Updates window timestamp optimistically and records breadcrumb for observer deduplication
    static func updateTimestampOptimistically(for windowInfo: WindowInfo) {
        let now = Date()
        desktopSpaceWindowCacheManager.updateCache(pid: windowInfo.app.processIdentifier) { windowSet in
            if let index = windowSet.firstIndex(where: { $0.axElement == windowInfo.axElement || $0.id == windowInfo.id }) {
                var updatedWindow = windowSet[index]
                updatedWindow.lastAccessedTime = now
                windowSet.remove(at: index)
                windowSet.insert(updatedWindow)
            }
        }
    }

    /// Removes expired entries from timestamp tracking (must be called with lock held)
    static func cleanupExpiredUpdates(currentTime: Date) {
        timestampUpdates = timestampUpdates.filter { _, date in
            currentTime.timeIntervalSince(date) < windowUpdateTimeWindow
        }
    }

    static func updateCachedWindowState(_ windowInfo: WindowInfo, isMinimized: Bool? = nil, isHidden: Bool? = nil, spaceID: Int?? = nil, screenIdentifier: String?? = nil) {
        desktopSpaceWindowCacheManager.updateCache(pid: windowInfo.app.processIdentifier) { windowSet in
            if let existingIndex = windowSet.firstIndex(where: { $0.id == windowInfo.id || $0.axElement == windowInfo.axElement }) {
                var updatedWindow = windowSet[existingIndex]
                if let isMinimized {
                    updatedWindow.isMinimized = isMinimized
                }
                if let isHidden {
                    updatedWindow.isHidden = isHidden
                }
                if let spaceID {
                    updatedWindow.spaceID = spaceID
                }
                if let screenIdentifier {
                    updatedWindow.screenIdentifier = screenIdentifier
                }
                windowSet.remove(at: existingIndex)
                windowSet.insert(updatedWindow)
            }
        }
    }

    @discardableResult
    static func moveWindowToCurrentManagedSpace(_ windowInfo: WindowInfo, mouseLocation: CGPoint = NSEvent.mouseLocation) -> Bool {
        guard !windowInfo.isWindowlessApp,
              let targetSpaceID = WindowSpaces.currentManagedSpaceID(mouseLocation: mouseLocation)
        else {
            return false
        }

        if WindowSpaces.movesWholeApp {
            if windowInfo.id.cgsSpaces().contains(targetSpaceID) { return true }
            return moveAllWindows(ofProcess: windowInfo.app.processIdentifier, toManagedSpace: targetSpaceID)
        }

        let moved = WindowSpaces.move(windowID: windowInfo.id, toManagedSpace: targetSpaceID)
        if moved {
            updateCachedWindowState(windowInfo, spaceID: .some(Int(targetSpaceID)))
        }
        return moved
    }

    private static func moveAllWindows(ofProcess pid: pid_t, toManagedSpace targetSpaceID: CGSSpaceID) -> Bool {
        guard WindowSpaces.moveWindows(ofProcess: pid, toManagedSpace: targetSpaceID) else { return false }
        for window in desktopSpaceWindowCacheManager.readCache(pid: pid) where !window.isWindowlessApp {
            updateCachedWindowState(window, spaceID: .some(Int(targetSpaceID)))
        }
        return true
    }

    @discardableResult
    static func moveAppWindowsToCurrentManagedSpace(for app: NSRunningApplication, mouseLocation: CGPoint = NSEvent.mouseLocation) -> Bool {
        guard let targetSpaceID = WindowSpaces.currentManagedSpaceID(mouseLocation: mouseLocation) else {
            return false
        }

        let windows = desktopSpaceWindowCacheManager.readCache(pid: app.processIdentifier)
        let appWindows = windows.filter { !$0.isWindowlessApp }
        let mostRecentWindow = appWindows.max { first, second in
            first.lastAccessedTime < second.lastAccessedTime
        }

        var movedAnyWindow = false
        if WindowSpaces.movesWholeApp {
            movedAnyWindow = !appWindows.isEmpty && moveAllWindows(ofProcess: app.processIdentifier, toManagedSpace: targetSpaceID)
        } else {
            for window in appWindows {
                let moved = WindowSpaces.move(windowID: window.id, toManagedSpace: targetSpaceID)
                if moved {
                    updateCachedWindowState(window, spaceID: .some(Int(targetSpaceID)))
                    movedAnyWindow = true
                }
            }
        }

        if movedAnyWindow, var mostRecentWindow {
            if app.isHidden {
                app.unhide()
            }

            if mostRecentWindow.isMinimized {
                _ = mostRecentWindow.toggleMinimize()
            } else {
                mostRecentWindow.bringToFront()
            }
        }

        return movedAnyWindow
    }
}

// MARK: - Window Capture

extension WindowUtil {
    private static let windowManagerDefaults = UserDefaults(suiteName: "com.apple.WindowManager")

    static var isStageManagerEnabled: Bool {
        windowManagerDefaults?.bool(forKey: "GloballyEnabled") == true
    }

    static func refreshStageManagerPreviews(for app: NSRunningApplication) async {
        let pid = app.processIdentifier
        var pending = desktopSpaceWindowCacheManager.readCache(pid: pid).filter {
            (cgWindowEntry($0.id)?[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue == true
        }

        for _ in 0 ..< 15 where !pending.isEmpty {
            let settled = pending.filter { !isTransformedByStageManager($0.id, cgEntry: cgWindowEntry($0.id)) }
            // Captures stay shifted for a few frames after a window reaches its real frame.
            guard await (try? Task.sleep(nanoseconds: 100_000_000)) != nil, app.isActive else { return }

            for window in settled {
                guard let image = try? await captureWindowImage(windowID: window.id, pid: pid, forceRefresh: true) else { continue }
                pending.remove(window)
                updateWindowCache(for: app) { windows in
                    guard var cached = windows.first(where: { $0 == window }) else { return }
                    cached.image = image
                    cached.imageCapturedTime = Date()
                    windows.update(with: cached)
                }
            }
        }
    }

    private static func cgWindowEntry(_ windowID: CGWindowID) -> [String: AnyObject]? {
        (CGWindowListCopyWindowInfo(.optionIncludingWindow, windowID) as? [[String: AnyObject]])?.first
    }

    private static func isTransformedByStageManager(_ windowID: CGWindowID, cgEntry: [String: AnyObject]?) -> Bool {
        guard isStageManagerEnabled,
              let realFrame = SLSGetWindowBounds(windowID),
              let listedFrame = (cgEntry?[kCGWindowBounds as String] as? NSDictionary).flatMap({ CGRect(dictionaryRepresentation: $0) })
        else { return false }
        return isTransformedByStageManager(listedFrame: listedFrame, realFrame: realFrame)
    }

    /// CGWindowList reports the drawn frame rounded outward to whole points.
    static func isTransformedByStageManager(listedFrame: CGRect, realFrame: CGRect) -> Bool {
        listedFrame != realFrame.integral
    }

    static func captureWindowImage(window: SCWindow, forceRefresh: Bool = false) async throws -> CGImage {
        guard let pid = window.owningApplication?.processID else {
            throw captureError
        }

        return try await captureWindowImage(
            windowID: window.windowID,
            pid: pid,
            windowTitle: window.title,
            forceRefresh: forceRefresh
        )
    }

    static func captureWindowImage(windowID: CGWindowID, pid: pid_t, windowTitle: String? = nil, forceRefresh: Bool = false) async throws -> CGImage {
        // CGSHWCaptureWindowList requires screen recording permission
        guard shouldCaptureWindowImages() else {
            throw captureError
        }

        // Check cache first if not forcing refresh
        if !forceRefresh {
            if let cachedWindow = desktopSpaceWindowCacheManager.readCache(pid: pid)
                .first(where: { $0.id == windowID && (windowTitle == nil || $0.windowName == windowTitle) }),
                let cachedImage = cachedWindow.image
            {
                let cacheLifespan = Defaults[.screenCaptureCacheLifespan]
                if Date().timeIntervalSince(cachedWindow.imageCapturedTime) <= cacheLifespan {
                    return cachedImage
                }
            }
        }

        return try await withCheckedThrowingContinuation { continuation in
            captureQueue.addOperation {
                continuation.resume(with: Result {
                    try autoreleasepool {
                        try captureWindowBitmap(windowID: windowID, pid: pid, windowTitle: windowTitle)
                    }
                })
            }
        }
    }

    // CGSHWCaptureWindowList blocks its thread until the capture arrives. If captures occupy every thread of
    // Swift's cooperative pool, macOS cannot deliver any of them, gives up after 30 seconds and leaks the images.
    private static let captureQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 4
        queue.qualityOfService = .userInitiated
        return queue
    }()

    private static func captureWindowBitmap(windowID: CGWindowID, pid: pid_t, windowTitle: String?) throws -> CGImage {
        guard !isTransformedByStageManager(windowID, cgEntry: cgWindowEntry(windowID)) else {
            throw captureError
        }

        let connectionID = CGSMainConnectionID()
        var windowIDUInt32 = UInt32(windowID)
        let qualityOption: CGSWindowCaptureOptions = (Defaults[.windowImageCaptureQuality] == .best) ? .bestResolution : .nominalResolution
        let capturedWindows = CGSHWCaptureWindowList(
            connectionID,
            &windowIDUInt32,
            1,
            [.ignoreGlobalClipShape, .fullSize, qualityOption]
        ) as? [CGImage]
        let capturedImage = capturedWindows?.first
        let entry = cgWindowEntry(windowID)
        let bounds = (entry?[kCGWindowBounds as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0) }
        let transparent = capturedImage.map(isFullyTransparent) ?? false
        let clipped = capturedImage.map { isClippedBySpaceTransition($0, bounds: bounds, windowID: windowID) } ?? false
        logCapture(windowID: windowID, pid: pid, title: windowTitle, image: capturedImage, transparent: transparent, clipped: clipped, entry: entry, quality: qualityOption)
        guard let capturedImage, !transparent, !clipped, !isTransformedByStageManager(windowID, cgEntry: entry) else {
            throw captureError
        }

        // Even at 1:1, caching the original image keeps WindowServer's IOSurface alive.
        let scale = max(1, Int(Defaults[.windowPreviewImageScale]))
        let width = max(1, capturedImage.width / scale)
        let height = max(1, capturedImage.height / scale)
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: capturedImage.bitsPerComponent,
            bytesPerRow: 0,
            space: capturedImage.colorSpace ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: capturedImage.bitmapInfo.rawValue
        ) ?? CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw captureError
        }
        context.setBlendMode(.copy)
        context.interpolationQuality = .high
        context.draw(capturedImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let image = context.makeImage() else { throw captureError }
        return image
    }

    private static func isClippedBySpaceTransition(_ image: CGImage, bounds: CGRect?, windowID: CGWindowID) -> Bool {
        guard let bounds, bounds.width > 0, bounds.height > 0, image.height > 0 else { return false }
        let imageAspect = CGFloat(image.width) / CGFloat(image.height)
        let boundsAspect = bounds.width / bounds.height
        guard abs(imageAspect - boundsAspect) / boundsAspect > 0.02 else { return false }
        let spaces = Set(windowID.cgsSpaces().map { Int($0) })
        return !spaces.isEmpty && spaces.isDisjoint(with: currentActiveSpaceIDs())
    }

    private static func logCapture(windowID: CGWindowID, pid: pid_t, title: String?, image: CGImage?, transparent: Bool, clipped: Bool, entry: [String: AnyObject]?, quality: CGSWindowCaptureOptions) {
        guard Defaults[.debugMode] else { return }
        let bounds = (entry?[kCGWindowBounds as String] as? [String: AnyObject]).map {
            "\(($0["Width"] as? NSNumber)?.intValue ?? -1)x\(($0["Height"] as? NSNumber)?.intValue ?? -1)@\(($0["X"] as? NSNumber)?.intValue ?? -1),\(($0["Y"] as? NSNumber)?.intValue ?? -1)"
        } ?? "none"
        let onscreen = (entry?[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false
        let spaces = windowID.cgsSpaces()
        let active = currentActiveSpaceIDs()
        let result = image.map { "\($0.width)x\($0.height)\(transparent ? " transparent" : "")\(clipped ? " clipped" : "")" } ?? "nil"
        DebugLogger.log("captureWindowImage", details: "PID: \(pid), window: \(windowID), title: \(title ?? ""), image: \(result), bounds: \(bounds), onscreen: \(onscreen), spaces: \(spaces), activeSpaces: \(active.sorted()), quality: \(quality == .bestResolution ? "best" : "nominal")")
    }

    private static func isFullyTransparent(_ image: CGImage) -> Bool {
        let alphaOffset: Int
        switch image.alphaInfo {
        case .premultipliedFirst, .first: alphaOffset = 0
        case .premultipliedLast, .last: alphaOffset = 3
        default: return false
        }
        guard image.bitsPerPixel == 32,
              let data = image.dataProvider?.data,
              let bytes = CFDataGetBytePtr(data)
        else { return false }
        let length = CFDataGetLength(data)
        let stepX = max(image.width / 16, 1)
        let stepY = max(image.height / 16, 1)
        var y = 0
        while y < image.height {
            var x = 0
            while x < image.width {
                let offset = y * image.bytesPerRow + x * 4 + alphaOffset
                if offset < length, bytes[offset] != 0 { return false }
                x += stepX
            }
            y += stepY
        }
        return true
    }

    static func cachedWindowElements(for pid: pid_t) -> [AXUIElement] {
        desktopSpaceWindowCacheManager.readCache(pid: pid).map(\.axElement)
    }

    static func isValidElement(_ element: AXUIElement) -> Bool {
        DebugLogger.measureSlow("isValidElement", thresholdMs: 50) {
            var pid = pid_t(0)
            if AXUIElementGetPid(element, &pid) == .success, AXResponsiveness.isUnresponsive(pid) {
                return true
            }

            // Fast path: check geometry
            do {
                let position = try element.position()
                let size = try element.size()
                if position != nil, size != nil {
                    return true
                }
            } catch AxError.runtimeError {
                return true
            } catch {
                // Geometry check failed, fall through to AX windows list validation
            }

            // Slow path: enumerate windows
            do {
                if let pid = try element.pid() {
                    let appElement = AXUIElementCreateApplication(pid)
                    if let windows = try? appElement.windows() {
                        if let elementWindowId = try? element.cgWindowId() {
                            for window in windows {
                                if let windowId = try? window.cgWindowId(), windowId == elementWindowId {
                                    return true
                                }
                            }
                        }
                        for window in windows {
                            if CFEqual(element, window) {
                                return true
                            }
                        }
                    }
                }
            } catch {
                // Both checks failed
            }

            return false
        }
    }

    static func findWindow(matchingWindow window: SCWindow, in axWindows: [AXUIElement]) -> AXUIElement? {
        if let matchedWindow = axWindows.first(where: { axWindow in
            (try? axWindow.cgWindowId()) == window.windowID
        }) {
            return matchedWindow
        }

        let windowTitle = window.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        for axWindow in axWindows {
            if !windowTitle.isEmpty, let axTitle = try? axWindow.title(), isFuzzyMatch(windowTitle: windowTitle, axTitleString: axTitle) {
                return axWindow
            }

            if let axPosition = try? axWindow.position(), let axSize = try? axWindow.size(), axPosition != .zero, axSize != .zero {
                let positionThreshold: CGFloat = 10
                let sizeThreshold: CGFloat = 10

                let positionMatch = abs(axPosition.x - window.frame.origin.x) <= positionThreshold &&
                    abs(axPosition.y - window.frame.origin.y) <= positionThreshold

                let sizeMatch = abs(axSize.width - window.frame.size.width) <= sizeThreshold &&
                    abs(axSize.height - window.frame.size.height) <= sizeThreshold

                if positionMatch, sizeMatch {
                    return axWindow
                }
            }
        }

        return nil
    }

    static func isFuzzyMatch(windowTitle: String, axTitleString: String) -> Bool {
        let axTitleWords = axTitleString.lowercased().split(separator: " ")
        let windowTitleWords = windowTitle.lowercased().split(separator: " ")
        guard !windowTitleWords.isEmpty else { return false }

        let matchingWords = axTitleWords.filter { windowTitleWords.contains($0) }
        let matchPercentage = Double(matchingWords.count) / Double(windowTitleWords.count)

        return matchPercentage >= 0.90 || axTitleString.lowercased().contains(windowTitle.lowercased())
    }

    static func findRunningApplicationByName(named applicationName: String) -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first { $0.localizedName == applicationName }
    }
}

// MARK: - Window Discovery

extension WindowUtil {
    static func isProcessAlive(_ pid: pid_t) -> Bool {
        pid > 0 && (kill(pid, 0) == 0 || errno == EPERM)
    }

    static func evictTerminatedApps() {
        let dead = desktopSpaceWindowCacheManager.cachedPIDs().filter { !isProcessAlive($0) }
        guard !dead.isEmpty else { return }
        for pid in dead {
            DebugLogger.log("evictTerminatedApp", details: "PID: \(pid)")
            purgeAppCache(with: pid)
        }
        Task { @MainActor in WindowManipulationObservers.didEvictTerminatedApps(dead) }
    }

    static func getAllWindowsOfAllApps(limitedToFrontmostApp: Bool = Defaults[.limitSwitcherToFrontmostApp]) -> [WindowInfo] {
        evictTerminatedApps()
        let windows = desktopSpaceWindowCacheManager.getAllWindows()
        var filteredWindows = !Defaults[.includeHiddenWindowsInSwitcher]
            ? windows.filter { !$0.isHidden && !$0.isMinimized }
            : windows

        // Filter by frontmost app if enabled
        if limitedToFrontmostApp {
            filteredWindows = getWindowsForFrontmostApp(from: filteredWindows)
        }

        return sortWindowsForSwitcher(collapseNativeTabsIfNeeded(filteredWindows))
    }

    static func getAllWindowsIgnoringSwitcherFilters() -> [WindowInfo] {
        evictTerminatedApps()
        return sortWindowsForSwitcher(desktopSpaceWindowCacheManager.getAllWindows())
    }

    static func getWindowsForFrontmostApp(from windows: [WindowInfo]) -> [WindowInfo] {
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else {
            return windows
        }

        return windows.filter { windowInfo in
            windowInfo.app.processIdentifier == frontmostApp.processIdentifier
        }
    }

    static func getWindowsExcludingFrontmostApp(from windows: [WindowInfo]) -> [WindowInfo] {
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else {
            return windows
        }

        let displayPID = WindowOwnerResolver.displayApp(forOwner: frontmostApp).processIdentifier
        return windows.filter { $0.app.processIdentifier != displayPID }
    }

    static func getWindowlessRunningApps(existingWindows: [WindowInfo]) -> [WindowInfo] {
        let pidsWithWindows = Set(existingWindows.map(\.app.processIdentifier))
        let ownBundleId = Bundle.main.bundleIdentifier

        return LauncherShortcutResolver.resolvingInPlaceReexecs(NSWorkspace.shared.runningApplications)
            .filter { app in
                app.activationPolicy == .regular &&
                    !pidsWithWindows.contains(app.processIdentifier) &&
                    !WindowOwnerResolver.isAuxiliaryOwner(app) &&
                    !filteredBundleIdentifiers.contains(app.bundleIdentifier ?? "") &&
                    !isAppFiltered(app) &&
                    app.bundleIdentifier != ownBundleId
            }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
            .map { WindowInfo.windowlessEntry(for: $0) }
    }

    static func getFocusedWindowForFrontmostApp() -> WindowInfo? {
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else {
            return nil
        }

        let appElement = AXUIElementCreateApplication(frontmostApp.processIdentifier)
        let focusedWindow = (try? appElement.focusedWindow()) ?? nil
        let focusedWindowId = focusedWindow.flatMap { try? $0.cgWindowId() }

        let cachedWindows = readCachedWindows(for: frontmostApp.processIdentifier)
        if let focusedWindowId,
           let cachedMatch = cachedWindows.first(where: { $0.id == focusedWindowId })
        {
            return cachedMatch
        }

        let allWindows = getAllWindowsOfAllApps()
        if let focusedWindowId,
           let anyMatch = allWindows.first(where: { $0.id == focusedWindowId })
        {
            return anyMatch
        }

        return getWindowsForFrontmostApp(from: allWindows)
            .sorted { $0.lastAccessedTime > $1.lastAccessedTime }
            .first
    }

    static func windowInfo(for axWindow: AXUIElement, app: NSRunningApplication, windowID: CGWindowID? = nil) -> WindowInfo? {
        guard let windowID = windowID ?? (try? axWindow.cgWindowId()) else { return nil }
        if let cached = readCachedWindows(for: app.processIdentifier).first(where: { $0.id == windowID }) {
            return cached
        }
        return WindowInfo(
            windowProvider: AXFallbackProvider(cgID: windowID),
            app: app,
            image: nil,
            axElement: axWindow,
            appAxElement: AXUIElementCreateApplication(app.processIdentifier),
            closeButton: try? axWindow.closeButton(),
            lastAccessedTime: Date(),
            isMinimized: (try? axWindow.isMinimized()) ?? false,
            isHidden: app.isHidden,
            readsAXTitle: false
        )
    }

    /// Returns whether a single window belongs to one of the given active Spaces.
    static func windowBelongsToActiveSpace(_ windowInfo: WindowInfo, activeSpaceIDs: Set<Int>) -> Bool {
        let windowSpaces = Set(windowInfo.id.cgsSpaces().map { Int($0) })

        if !windowSpaces.isEmpty {
            return !windowSpaces.isDisjoint(with: activeSpaceIDs)
        }

        if let spaceID = windowInfo.spaceID {
            return activeSpaceIDs.contains(spaceID)
        }

        return windowInfo.isMinimized || windowInfo.isHidden
    }

    /// Filters windows to only include those in the current Space.
    static func filterWindowsByCurrentSpace(_ windows: [WindowInfo]) -> [WindowInfo] {
        let activeSpaceIDs = currentActiveSpaceIDs()
        return windows.filter { windowBelongsToActiveSpace($0, activeSpaceIDs: activeSpaceIDs) }
    }

    static func screenIdentifier(forWindowAt cgPosition: CGPoint) -> String? {
        NSScreen.screenFromQuartzPoint(cgPosition).uniqueIdentifier()
    }

    static func windowBelongsToScreen(_ windowInfo: WindowInfo, screenIdentifier: String) -> Bool {
        if let winScreen = windowInfo.screenIdentifier {
            return winScreen == screenIdentifier
        }
        return windowInfo.isMinimized || windowInfo.isHidden
    }

    static func filterWindowsByCurrentMonitor(_ windows: [WindowInfo], mouseLocation: CGPoint? = nil) -> [WindowInfo] {
        let mouse = mouseLocation ?? CGEvent(source: nil)?.location ?? .zero
        let currentScreen = NSScreen.screenFromQuartzPoint(mouse)
        let id = currentScreen.uniqueIdentifier()
        return windows.filter { windowBelongsToScreen($0, screenIdentifier: id) }
    }

    /// Collapses native macOS window-tab groups (e.g. Ghostty, Finder, Terminal) so a tabbed
    /// window appears as a single entry instead of one per tab. Grouping is keyed by process and
    /// frame, so windows from different apps are never merged and passing a multi-app list is safe.
    static func collapseNativeTabsIfNeeded(_ windows: [WindowInfo]) -> [WindowInfo] {
        guard Defaults[.collapseNativeTabsIntoSingleWindow] else { return windows }

        let onScreenIDs = Set(
            ((CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]]) ?? [])
                .compactMap { $0[kCGWindowNumber as String] as? CGWindowID }
        )
        let candidates = windows.map { window in
            NativeTabGrouping.Candidate(
                id: window.id,
                pid: window.app.processIdentifier,
                frame: window.frame,
                recency: window.lastAccessedTime,
                groupable: !window.isWindowlessApp
                    && window.frame.width > 0
                    && window.frame.height > 0,
                isOnScreen: onScreenIDs.contains(window.id)
            )
        }

        let keptIDs = NativeTabGrouping.representativeIDs(from: candidates)
        guard keptIDs.count < windows.count else { return windows }
        return windows.filter { keptIDs.contains($0.id) }
    }

    static func getActiveWindows(of app: NSRunningApplication, context: WindowFetchContext = .dockPreview, ignoreSingleWindowFilter: Bool = false) async throws -> [WindowInfo] {
        if isAppFiltered(app) {
            purgeAppCache(with: app.processIdentifier)
            return []
        }

        // Dock clicks set this flag and choose between hide and restore, so they need the state after the click.
        if ignoreSingleWindowFilter {
            return try await refreshActiveWindows(of: app, context: context, ignoreSingleWindowFilter: true)
        }

        let key = RefreshKey(pid: app.processIdentifier, context: context)
        let refresh = refreshesInFlightLock.withLock { () -> Task<[WindowInfo], Error> in
            if let running = refreshesInFlight[key] { return running }
            let task = Task {
                defer { refreshesInFlightLock.withLock { refreshesInFlight[key] = nil } }
                return try await refreshActiveWindows(of: app, context: context, ignoreSingleWindowFilter: false)
            }
            refreshesInFlight[key] = task
            return task
        }
        return try await refresh.value
    }

    private struct RefreshKey: Hashable {
        let pid: pid_t
        let context: WindowFetchContext
    }

    private static let refreshesInFlightLock = NSLock()
    private static var refreshesInFlight: [RefreshKey: Task<[WindowInfo], Error>] = [:]

    private static func refreshActiveWindows(of app: NSRunningApplication, context: WindowFetchContext, ignoreSingleWindowFilter: Bool) async throws -> [WindowInfo] {
        let contextName = switch context {
        case .dockPreview: "dockPreview"
        case .cmdTab: "cmdTab"
        }

        DebugLogger.log("WindowRefresh", details: "begin, context: \(contextName), app: \(app.localizedName ?? "Unknown"), PID: \(app.processIdentifier)")
        do {
            let windows = try await desktopSpaceWindowCacheManager.withCoordinatorNotificationsSuppressed(for: app.processIdentifier) {
                try await getActiveWindowsUpdatingCache(
                    of: app,
                    context: context,
                    ignoreSingleWindowFilter: ignoreSingleWindowFilter
                )
            }
            DebugLogger.log("WindowRefresh", details: "end, context: \(contextName), app: \(app.localizedName ?? "Unknown"), PID: \(app.processIdentifier), windows: \(windows.count)")
            return windows
        } catch {
            DebugLogger.log("WindowRefresh", details: "failed, context: \(contextName), app: \(app.localizedName ?? "Unknown"), PID: \(app.processIdentifier), error: \(error)")
            throw error
        }
    }

    private static func getActiveWindowsUpdatingCache(of app: NSRunningApplication, context: WindowFetchContext, ignoreSingleWindowFilter: Bool) async throws -> [WindowInfo] {
        var sckWindowIDs = Set<CGWindowID>()

        // Skip SCK if user has disabled image previews (compact mode only) or screen recording permission not granted
        if shouldCaptureWindowImages() {
            if let content = await getShareableContent(onScreenWindowsOnly: true) {
                // Build set of SCK window IDs
                let appWindows = content.windows.filter {
                    WindowOwnerResolver.windowBelongsToDisplayApp($0, displayApp: app)
                }
                sckWindowIDs = Set(appWindows.map(\.windowID))

                // Pre-compute fresh cached IDs to avoid repeated cache reads
                let freshCachedIDs = freshCachedWindowIDs(for: app.processIdentifier)

                // Process SCK windows with limited concurrency
                await LimitedConcurrency.forEachNonThrowing(appWindows, maxConcurrent: 4, timeout: 10) { window in
                    try await captureAndCacheWindowInfo(window: window, displayApp: app, skipWindowIDs: freshCachedIDs)
                }
            }
        }

        // Discover windows via AX (minimized, hidden, other spaces, SCK-missed, or all when compact mode)
        await discoverNonSCKWindowsViaAX(app: app, sckWindowIDs: sckWindowIDs)

        // Purify cache and return
        if let finalWindows = await WindowUtil.purifyAppCache(with: app.processIdentifier, removeAll: false) {
            let shouldIgnoreSingleWindowApp = switch context {
            case .dockPreview:
                Defaults[.ignoreAppsWithSingleWindow]
            case .cmdTab:
                Defaults[.ignoreAppsWithSingleWindowInCmdTab]
            }

            let windows = collapseNativeTabsIfNeeded(Array(finalWindows))
            guard ignoreSingleWindowFilter || !shouldIgnoreSingleWindowApp || windows.count > 1 else { return [] }
            return sortWindows(windows, for: context)
        }

        return []
    }

    private static func discoverNonSCKWindowsViaAX(app: NSRunningApplication, sckWindowIDs: Set<CGWindowID>) async {
        _ = await discoverWindowsViaAX(app: app, excludeWindowIDs: sckWindowIDs)
    }

    static func discoverWindowsViaAX(
        app: NSRunningApplication,
        excludeWindowIDs: Set<CGWindowID> = [],
        restorePersistedOrder: Bool = true
    ) async -> Int {
        let pid = app.processIdentifier

        if let bundleId = app.bundleIdentifier, filteredBundleIdentifiers.contains(bundleId) {
            purgeAppCache(with: pid)
            return 0
        }

        if isAppFiltered(app) {
            purgeAppCache(with: pid)
            return 0
        }

        if AXResponsiveness.isUnresponsive(pid) {
            return 0
        }

        let appAX = AXUIElementCreateApplication(pid)
        let cgCandidates = getCGWindowCandidates(for: pid)
        let axWindows = AXUIElement.allWindows(pid, appElement: appAX, app: app, cgCandidates: cgCandidates)
        guard !axWindows.isEmpty else { return 0 }

        // Read cache once and compute sets to skip redundant processing
        let cachedWindows = desktopSpaceWindowCacheManager.readCache(pid: pid)
        let allCachedIDs = Set(cachedWindows.map(\.id))
        let freshCachedIDs = freshCachedWindowIDs(for: pid, from: cachedWindows)

        var axWindowsByID: [CGWindowID: AXUIElement]?
        let backgroundTabIDs = backgroundNativeTabIDs(in: cgCandidates) { id in
            if axWindowsByID == nil {
                axWindowsByID = Dictionary(axWindows.compactMap { window in
                    (try? window.cgWindowId()).map { ($0, window) }
                }, uniquingKeysWith: { first, _ in first })
            }
            return axWindowsByID?[id]
        }

        // Process AX windows with limited concurrency
        await LimitedConcurrency.forEachNonThrowing(axWindows, maxConcurrent: 4, timeout: 10) { axWin in
            try await captureAndCacheAXWindowInfo(
                axWindow: axWin,
                appAxElement: appAX,
                app: app,
                excludeWindowIDs: excludeWindowIDs,
                skipWindowIDs: freshCachedIDs,
                existingCachedIDs: allCachedIDs,
                cgCandidates: cgCandidates,
                backgroundNativeTabIDs: backgroundTabIDs,
                restorePersistedOrder: restorePersistedOrder
            )
        }

        return axWindows.count
    }

    static func updateNewWindowsForApp(_ app: NSRunningApplication, restorePersistedOrder: Bool = true) async {
        WindowManipulationObservers.ensureObserver(for: app)
        if shouldCaptureWindowImages() {
            if let content = await getShareableContent(onScreenWindowsOnly: false) {
                let appWindows = content.windows.filter { window in
                    WindowOwnerResolver.windowBelongsToDisplayApp(window, displayApp: app)
                }

                // Pre-compute fresh cached IDs to avoid repeated cache reads
                let freshCachedIDs = freshCachedWindowIDs(for: app.processIdentifier)

                await LimitedConcurrency.forEachNonThrowing(appWindows, maxConcurrent: 4, timeout: 10) { window in
                    try await captureAndCacheWindowInfo(window: window, displayApp: app, skipWindowIDs: freshCachedIDs, restorePersistedOrder: restorePersistedOrder)
                }
            }
        }

        // AX fallback
        _ = await discoverWindowsViaAX(app: app, restorePersistedOrder: restorePersistedOrder)
        await refreshAXFallbackWindowImages(for: app.processIdentifier)
    }

    // MARK: - AX Fallback Discovery

    /// Discovers and caches windows via AX + CGS when SCK misses them (e.g., certain Adobe apps)
    private static func discoverNewWindowsViaAXFallback(app: NSRunningApplication) async {
        _ = await discoverWindowsViaAX(app: app)
    }

    static func updateAllWindowsInCurrentSpace() async {
        var processedPIDs = Set<pid_t>()

        if shouldCaptureWindowImages() {
            if let content = await getShareableContent(onScreenWindowsOnly: false) {
                var displayAppsByOwner: [pid_t: NSRunningApplication] = [:]
                let windowAppPairs: [(window: SCWindow, displayApp: NSRunningApplication, ownerApp: NSRunningApplication)] = content.windows.compactMap { window in
                    guard let scApp = window.owningApplication,
                          !filteredBundleIdentifiers.contains(scApp.bundleIdentifier),
                          let ownerApp = LauncherShortcutResolver.application(forProcessIdentifier: scApp.processID)
                    else { return nil }
                    let displayApp = displayAppsByOwner[ownerApp.processIdentifier] ?? WindowOwnerResolver.displayApp(forOwner: ownerApp)
                    displayAppsByOwner[ownerApp.processIdentifier] = displayApp
                    return (window, displayApp, ownerApp)
                }

                for pair in windowAppPairs {
                    processedPIDs.insert(pair.displayApp.processIdentifier)
                }

                // Pre-compute fresh cached IDs per app to avoid repeated cache reads
                let freshCachedIDsByPID: [pid_t: Set<CGWindowID>] = {
                    var result: [pid_t: Set<CGWindowID>] = [:]
                    for pid in processedPIDs {
                        result[pid] = freshCachedWindowIDs(for: pid)
                    }
                    return result
                }()

                await LimitedConcurrency.forEachNonThrowing(windowAppPairs, maxConcurrent: 4, timeout: 10) { pair in
                    let skipIDs = freshCachedIDsByPID[pair.displayApp.processIdentifier] ?? []
                    try await captureAndCacheWindowInfo(
                        window: pair.window,
                        displayApp: pair.displayApp,
                        ownerApp: pair.ownerApp,
                        skipWindowIDs: skipIDs
                    )
                }
            }
        }

        // AX fallback
        let runningApps = LauncherShortcutResolver.resolvingInPlaceReexecs(NSWorkspace.shared.runningApplications).filter {
            $0.activationPolicy == .regular &&
                !WindowOwnerResolver.isAuxiliaryOwner($0) &&
                !filteredBundleIdentifiers.contains($0.bundleIdentifier ?? "") &&
                !isAppFiltered($0)
        }

        for app in runningApps {
            let pid = app.processIdentifier
            WindowManipulationObservers.ensureObserver(for: app)
            await discoverNewWindowsViaAXFallback(app: app)
            processedPIDs.insert(pid)
        }

        // Purify cache and refresh images
        for pid in processedPIDs {
            _ = await purifyAppCache(with: pid, removeAll: false)
            await refreshAXFallbackWindowImages(for: pid)
        }
    }

    /// Refresh images for windows discovered via AX fallback (no SCWindow available)
    private static func refreshAXFallbackWindowImages(for pid: pid_t) async {
        let windows = desktopSpaceWindowCacheManager.readCache(pid: pid)
        guard !windows.isEmpty else { return }
        guard shouldCaptureWindowImages() else { return }

        // Pre-compute fresh cached IDs to skip - use already-fetched windows
        let freshCachedIDs = freshCachedWindowIDs(for: pid, from: windows)

        // Filter to AX-only windows with valid elements, removing invalid ones from cache
        let axOnlyWindows = windows.filter { $0.scWindow == nil }
        var validWindows: [WindowInfo] = []
        for window in axOnlyWindows {
            // Skip windows with fresh cache
            if freshCachedIDs.contains(window.id) { continue }
            if !isValidElement(window.axElement) {
                desktopSpaceWindowCacheManager.removeFromCache(pid: pid, windowId: window.id)
            } else {
                validWindows.append(window)
            }
        }

        // Process valid windows with limited concurrency
        await LimitedConcurrency.forEachNonThrowing(validWindows, maxConcurrent: 4, timeout: 10) { window in
            let image = try await captureWindowImage(windowID: window.id, pid: pid, windowTitle: window.windowName, forceRefresh: true)
            var updated = window
            updated.image = image
            updated.imageCapturedTime = Date()
            updated.spaceID = window.id.cgsSpaces().first.map { Int($0) }
            updateDesktopSpaceWindowCache(with: updated)
        }
    }

    static func captureAndCacheWindowInfo(
        window: SCWindow,
        displayApp: NSRunningApplication,
        ownerApp: NSRunningApplication? = nil,
        skipWindowIDs: Set<CGWindowID> = [],
        restorePersistedOrder: Bool = true
    ) async throws {
        let windowID = window.windowID
        guard let ownerApp = ownerApp ?? WindowOwnerResolver.ownerApp(for: window) else {
            return
        }
        let displayPid = displayApp.processIdentifier
        let ownerPid = ownerApp.processIdentifier

        // Fast path: skip if pre-computed by caller as fresh cached
        if skipWindowIDs.contains(windowID) {
            return
        }

        guard window.owningApplication != nil else {
            return
        }
        guard window.isOnScreen else {
            return
        }
        guard window.windowLayer == 0 else {
            return
        }
        guard Defaults[.disableMinWindowSizeFilter]
            || meetsAXMinWindowSize(window.frame.size)
            || meetsAXMinWindowSize(SLSGetWindowBounds(windowID)?.size)
        else {
            return
        }

        let bundleId = displayApp.bundleIdentifier
        if let bundleId, filteredBundleIdentifiers.contains(bundleId) {
            purgeAppCache(with: displayPid)
            return
        }

        if isAppFiltered(displayApp) {
            purgeAppCache(with: displayPid)
            return
        }

        if let windowTitle = window.title {
            let windowTitleFilters = Defaults[.windowTitleFilters]
            if !windowTitleFilters.isEmpty {
                for filter in windowTitleFilters {
                    if windowTitle.lowercased().contains(filter.lowercased()) {
                        removeWindowFromDesktopSpaceCache(with: windowID, in: displayPid)
                        return
                    }
                }
            }
        }

        desktopSpaceWindowCacheManager.updateCache(pid: displayPid) { windowSet in
            windowSet = windowSet.filter { cachedWindow in
                if let cachedTitle = cachedWindow.windowName {
                    for filter in Defaults[.windowTitleFilters] {
                        if cachedTitle.lowercased().contains(filter.lowercased()) {
                            return false
                        }
                    }
                }
                return true
            }
        }

        guard ownerApp.activationPolicy != .prohibited, !AXResponsiveness.isUnresponsive(ownerPid) else {
            return
        }

        let ownerAppElement = AXUIElementCreateApplication(ownerPid)

        let windowRef: AXUIElement
        if let cached = desktopSpaceWindowCacheManager.readCache(pid: displayPid).first(where: { $0.id == windowID }),
           isValidElement(cached.axElement)
        {
            windowRef = cached.axElement
        } else {
            let axWindows = AXUIElement.allWindows(ownerPid, appElement: ownerAppElement, app: displayApp)
            guard let matched = findWindow(matchingWindow: window, in: axWindows) else {
                return
            }
            windowRef = matched
        }

        let closeButton = try? windowRef.closeButton()
        let minimizeButton = try? windowRef.minimizeButton()
        let minimizedState = (try? windowRef.isMinimized()) ?? false
        let hiddenState = displayApp.isHidden
        let attributes = WindowCandidateAttributes(axWindow: windowRef)
        let shouldWindowBeCaptured = (closeButton != nil) ||
            (minimizeButton != nil) ||
            WindowCandidateDiscriminator.isActualWindow(
                app: displayApp,
                windowID: windowID,
                level: windowID.cgsLevel(),
                attributes: attributes
            )

        if shouldWindowBeCaptured {
            let persistedData = restorePersistedOrder ? bundleId.flatMap {
                WindowOrderPersistence.getPersistedTimestamp(
                    bundleIdentifier: $0,
                    windowTitle: window.title
                )
            } : nil
            let lastAccessedTime = persistedData?.lastAccessedTime ?? Date.now
            let creationTime = persistedData?.creationTime

            var windowInfo = WindowInfo(
                windowProvider: window,
                app: displayApp,
                ownerApp: ownerApp,
                image: nil,
                axElement: windowRef,
                appAxElement: ownerAppElement,
                closeButton: closeButton,
                lastAccessedTime: lastAccessedTime,
                creationTime: creationTime,
                spaceID: window.windowID.cgsSpaces().first.map { Int($0) },
                screenIdentifier: screenIdentifier(forWindowAt: window.frame.origin),
                isMinimized: minimizedState,
                isHidden: hiddenState
            )

            if let image = try? await captureWindowImage(window: window) {
                windowInfo.image = image
                windowInfo.imageCapturedTime = Date()
            }
            updateDesktopSpaceWindowCache(with: windowInfo)
        }
    }

    static func captureAndCacheAXWindowInfo(
        axWindow: AXUIElement,
        appAxElement: AXUIElement,
        app: NSRunningApplication,
        excludeWindowIDs: Set<CGWindowID>,
        skipWindowIDs: Set<CGWindowID> = [],
        existingCachedIDs: Set<CGWindowID> = [],
        cgCandidates: [[String: AnyObject]]? = nil,
        backgroundNativeTabIDs: Set<CGWindowID> = [],
        restorePersistedOrder: Bool = true
    ) async throws {
        guard var info = buildAXWindowInfo(
            axWindow: axWindow,
            appAxElement: appAxElement,
            app: app,
            excludeWindowIDs: excludeWindowIDs,
            skipWindowIDs: skipWindowIDs,
            existingCachedIDs: existingCachedIDs,
            cgCandidates: cgCandidates,
            backgroundNativeTabIDs: backgroundNativeTabIDs,
            restorePersistedOrder: restorePersistedOrder
        ) else { return }

        if let image = try? await captureWindowImage(windowID: info.id, pid: app.processIdentifier, windowTitle: info.windowName) {
            info.image = image
            info.imageCapturedTime = Date()
        }

        updateDesktopSpaceWindowCache(with: info)
    }

    private static let createdWindowRetryDelays: [UInt64] = [0, 100_000_000, 250_000_000, 500_000_000, 1_000_000_000]
    private static let createdWindowsInFlightLock = NSLock()
    private static var createdWindowsInFlight = Set<AXUIElement>()

    static func cacheCreatedWindow(axWindow: AXUIElement, app: NSRunningApplication) async {
        let pid = app.processIdentifier
        guard app.activationPolicy != .prohibited, !AXResponsiveness.isUnresponsive(pid) else { return }
        if let bundleId = app.bundleIdentifier, filteredBundleIdentifiers.contains(bundleId) { return }
        guard !isAppFiltered(app) else { return }

        var cgID: CGWindowID = 0
        guard _AXUIElementGetWindow(axWindow, &cgID) == .success, cgID != 0 else { return }

        let alreadyInFlight = createdWindowsInFlightLock.withLock {
            !createdWindowsInFlight.insert(axWindow).inserted
        }
        guard !alreadyInFlight else { return }
        defer {
            _ = createdWindowsInFlightLock.withLock {
                createdWindowsInFlight.remove(axWindow)
            }
        }

        let appAxElement = AXUIElementCreateApplication(pid)
        for delay in createdWindowRetryDelays {
            if delay > 0 {
                try? await Task.sleep(nanoseconds: delay)
            }
            if desktopSpaceWindowCacheManager.readCache(pid: pid).contains(where: { $0.id == cgID }) { return }
            let cgCandidates = getCGWindowCandidates(for: pid)
            guard isValidCGWindowCandidate(cgID, in: cgCandidates) else { continue }
            try? await captureAndCacheAXWindowInfo(
                axWindow: axWindow,
                appAxElement: appAxElement,
                app: app,
                excludeWindowIDs: [],
                cgCandidates: cgCandidates,
                restorePersistedOrder: false
            )
        }
    }

    private static func buildAXWindowInfo(
        axWindow: AXUIElement,
        appAxElement: AXUIElement,
        app: NSRunningApplication,
        excludeWindowIDs: Set<CGWindowID>,
        skipWindowIDs: Set<CGWindowID> = [],
        existingCachedIDs: Set<CGWindowID> = [],
        cgCandidates: [[String: AnyObject]]? = nil,
        backgroundNativeTabIDs: Set<CGWindowID> = [],
        restorePersistedOrder: Bool = true
    ) -> WindowInfo? {
        let pid = app.processIdentifier

        // Quick window ID check first (fast path)
        var cgID: CGWindowID = 0
        if _AXUIElementGetWindow(axWindow, &cgID) == .success, cgID != 0 {
            // Skip if already cached with fresh image (pre-computed by caller)
            if skipWindowIDs.contains(cgID) {
                return nil
            }
            guard !excludeWindowIDs.contains(cgID) else {
                return nil
            }
        }

        let attributes = WindowCandidateAttributes(axWindow: axWindow)

        let cgCandidates = cgCandidates ?? getCGWindowCandidates(for: pid)
        // Use pre-computed cached IDs if provided, otherwise read from cache
        let usedIDs = existingCachedIDs.isEmpty
            ? Set<CGWindowID>(desktopSpaceWindowCacheManager.readCache(pid: pid).map(\.id))
            : existingCachedIDs

        if cgID == 0 {
            if let mapped = mapAXToCG(attributes: attributes, candidates: cgCandidates, excluding: usedIDs) {
                cgID = mapped
            } else {
                return nil
            }
        }

        guard !excludeWindowIDs.contains(cgID) else {
            return nil
        }
        guard !usedIDs.contains(cgID) else {
            return nil
        }
        guard WindowCandidateDiscriminator.isActualWindow(
            app: app,
            windowID: cgID,
            level: cgID.cgsLevel(),
            attributes: attributes
        ) else {
            return nil
        }

        let titleFilters = Defaults[.windowTitleFilters]
        if !titleFilters.isEmpty {
            let title = attributes.title ?? cgID.cgsTitle() ?? ""
            if titleFilters.contains(where: { title.lowercased().contains($0.lowercased()) }) {
                return nil
            }
        }

        guard isValidCGWindowCandidate(cgID, in: cgCandidates) else {
            return nil
        }
        guard let cgEntry = findCGEntry(for: cgID, in: cgCandidates) else {
            return nil
        }

        let activeSpaceIDs = currentActiveSpaceIDs()
        guard shouldAcceptWindow(
            axWindow: axWindow,
            windowID: cgID,
            cgEntry: cgEntry,
            app: app,
            activeSpaceIDs: activeSpaceIDs,
            scBacked: false,
            backgroundNativeTabIDs: backgroundNativeTabIDs
        ) else {
            return nil
        }

        let windowTitle = attributes.title ?? cgID.cgsTitle()
        let minimizedState = (try? axWindow.isMinimized()) ?? false
        let hiddenState = app.isHidden

        let persistedData: WindowOrderPersistence.PersistedWindowEntry? = if restorePersistedOrder, let bundleId = app.bundleIdentifier {
            WindowOrderPersistence.getPersistedTimestamp(bundleIdentifier: bundleId, windowTitle: windowTitle)
        } else {
            nil
        }

        var info = WindowInfo(
            windowProvider: AXFallbackProvider(cgID: cgID),
            app: app,
            image: nil,
            axElement: axWindow,
            appAxElement: appAxElement,
            closeButton: try? axWindow.closeButton(),
            lastAccessedTime: persistedData?.lastAccessedTime ?? Date(),
            creationTime: persistedData?.creationTime,
            spaceID: cgID.cgsSpaces().first.map { Int($0) },
            screenIdentifier: attributes.position.flatMap { screenIdentifier(forWindowAt: $0) },
            isMinimized: minimizedState,
            isHidden: hiddenState
        )
        info.windowName = windowTitle
        if let position = attributes.position, let size = attributes.size {
            info.frame = CGRect(origin: position, size: size)
        }
        return info
    }

    private static let minUsableImageDimension = 10

    private static func preferredCachedWindow(_ first: WindowInfo, _ second: WindowInfo) -> WindowInfo {
        if first.scWindow == nil, second.scWindow != nil { return second }
        if first.scWindow != nil, second.scWindow == nil { return first }
        if first.image == nil, second.image != nil { return second }
        if first.image != nil, second.image == nil { return first }
        return first.lastAccessedTime >= second.lastAccessedTime ? first : second
    }

    private static func deduplicatedByWindowID(_ windows: Set<WindowInfo>) -> Set<WindowInfo> {
        var windowsByID: [CGWindowID: WindowInfo] = [:]
        for window in windows {
            if let existing = windowsByID[window.id] {
                windowsByID[window.id] = preferredCachedWindow(existing, window)
            } else {
                windowsByID[window.id] = window
            }
        }
        return Set(windowsByID.values)
    }

    static func updateDesktopSpaceWindowCache(with windowInfo: WindowInfo) {
        desktopSpaceWindowCacheManager.updateCache(pid: windowInfo.app.processIdentifier) { windowSet in
            let matchingWindows = windowSet.filter { $0.id == windowInfo.id || $0.axElement == windowInfo.axElement }
            let bestMatch = matchingWindows.reduce(nil as WindowInfo?) { best, window in
                guard let best else { return window }
                return preferredCachedWindow(best, window)
            }
            if let matchingWindow = bestMatch {
                var matchingWindowCopy = matchingWindow
                matchingWindowCopy.windowName = windowInfo.windowName
                if let newSpaceID = windowInfo.spaceID {
                    matchingWindowCopy.spaceID = newSpaceID
                }
                if let newScreen = windowInfo.screenIdentifier {
                    matchingWindowCopy.screenIdentifier = newScreen
                }
                matchingWindowCopy.isMinimized = windowInfo.isMinimized
                matchingWindowCopy.isHidden = windowInfo.isHidden

                let newImageIsTiny: Bool = if let img = windowInfo.image {
                    img.width < minUsableImageDimension || img.height < minUsableImageDimension
                } else {
                    true
                }

                if newImageIsTiny, matchingWindow.image != nil {
                    // Keep the existing cached image instead of replacing with a degenerate one
                } else {
                    matchingWindowCopy.image = windowInfo.image
                    matchingWindowCopy.imageCapturedTime = windowInfo.imageCapturedTime
                }

                for duplicate in matchingWindows {
                    windowSet.remove(duplicate)
                }
                windowSet.insert(matchingWindowCopy)
            } else {
                windowSet.insert(windowInfo)
            }
        }
    }

    static func removeWindowFromDesktopSpaceCache(with windowId: CGWindowID, in pid: pid_t) {
        desktopSpaceWindowCacheManager.removeFromCache(pid: pid, windowId: windowId)
    }

    static func removeWindowFromCache(with element: AXUIElement, in pid: pid_t) {
        if let windowId = try? element.cgWindowId() {
            removeWindowFromDesktopSpaceCache(with: windowId, in: pid)
        }
    }

    static func purifyAppCache(with pid: pid_t, removeAll: Bool) async -> Set<WindowInfo>? {
        if removeAll {
            desktopSpaceWindowCacheManager.writeCache(pid: pid, windowSet: [])
            return nil
        } else {
            let existingWindowsSet = desktopSpaceWindowCacheManager.readCache(pid: pid)
            if existingWindowsSet.isEmpty {
                return nil
            }

            if !isProcessAlive(pid) {
                evictTerminatedApps()
                return nil
            }

            if AXResponsiveness.isUnresponsive(pid) {
                return existingWindowsSet
            }

            var purifiedSet = existingWindowsSet
            let cgCandidates = getCGWindowCandidates(for: pid)
            let activeSpaceIDs = currentActiveSpaceIDs()
            let backgroundTabIDs = backgroundNativeTabIDs(in: cgCandidates) { id in
                existingWindowsSet.first { $0.id == id }?.axElement
            }
            for window in existingWindowsSet {
                var shouldRemove = !isValidElement(window.axElement) ||
                    !WindowOwnerResolver.ownerBelongsToDisplayApp(window.ownerApp, displayApp: window.app)

                if !shouldRemove {
                    if let cgEntry = findCGEntry(for: window.id, in: cgCandidates) {
                        let hasValidCGWindow = isValidCGWindowCandidate(window.id, in: cgCandidates)
                        if !hasValidCGWindow, !window.isMinimized, !window.isHidden {
                            shouldRemove = true
                        } else if hasValidCGWindow {
                            shouldRemove = !shouldAcceptWindow(
                                axWindow: window.axElement,
                                windowID: window.id,
                                cgEntry: cgEntry,
                                app: window.app,
                                activeSpaceIDs: activeSpaceIDs,
                                scBacked: window.scWindow != nil,
                                backgroundNativeTabIDs: backgroundTabIDs
                            )
                        }
                    } else if !window.isMinimized, !window.isHidden {
                        shouldRemove = true
                    }
                }

                if shouldRemove {
                    purifiedSet.remove(window)
                    desktopSpaceWindowCacheManager.removeFromCache(pid: pid, windowId: window.id)
                }
            }

            let deduplicatedSet = deduplicatedByWindowID(purifiedSet)
            if deduplicatedSet.count != purifiedSet.count {
                desktopSpaceWindowCacheManager.writeCache(pid: pid, windowSet: deduplicatedSet)
            }
            return deduplicatedSet
        }
    }

    static func purgeAppCache(with pid: pid_t) {
        desktopSpaceWindowCacheManager.writeCache(pid: pid, windowSet: [])
    }

    static func purgeAllCaches() {
        desktopSpaceWindowCacheManager.purgeAll()
    }

    static func cachedWindowCount() -> Int {
        desktopSpaceWindowCacheManager.getAllWindows().count
    }

    static func cachedAppCount() -> Int {
        desktopSpaceWindowCacheManager.cachedPIDs().count
    }

    private static let pendingQuitChecksLock = NSLock()
    private static var pendingQuitChecks = Set<pid_t>()

    static func cachedWindowWasDestroyed(_ element: AXUIElement, pid: pid_t) -> Bool {
        let cached = desktopSpaceWindowCacheManager.readCache(pid: pid)
        guard !cached.isEmpty else { return false }
        if cached.contains(where: { $0.axElement == element }) { return true }
        guard let windowID = try? element.cgWindowId() else { return false }
        return cached.contains { $0.id == windowID }
    }

    static var isScreenLocked: Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return (session["CGSSessionScreenIsLocked"] as? Bool) == true
    }

    private static func quitBlockReason(for app: NSRunningApplication) -> String? {
        if isScreenLocked { return "screen locked" }
        if app.activationPolicy != .regular { return "not a regular app" }
        switch Defaults[.quitAppOnWindowCloseScope] {
        case .allExceptSelected:
            if let bundleIdentifier = app.bundleIdentifier,
               Defaults[.quitAppOnWindowCloseExcludedApps].contains(bundleIdentifier)
            {
                return "excluded"
            }
        case .onlySelected:
            guard let bundleIdentifier = app.bundleIdentifier,
                  Defaults[.quitAppOnWindowCloseIncludedApps].contains(bundleIdentifier)
            else {
                return "not selected"
            }
        }
        return nil
    }

    private static func hasOrderedInWindow(pid: pid_t) -> Bool {
        getCGWindowCandidates(for: pid).contains { desc in
            guard (desc[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
                  let id = (desc[kCGWindowNumber as String] as? NSNumber).map({ CGWindowID($0.uint32Value) })
            else { return false }
            return isValidCGWindowCandidate(id, in: [desc]) && SLSWindowIsOrderedIn(id) == true
        }
    }

    @discardableResult
    static func quitAppOnLastWindowCloseIfNeeded(app: NSRunningApplication) -> Bool {
        guard Defaults[.quitAppOnWindowClose],
              app.bundleIdentifier != finderAppIdentifier,
              !app.isTerminated
        else {
            return false
        }

        if let reason = quitBlockReason(for: app) {
            DebugLogger.log("quitAppOnLastWindowClose", details: "Skipped, \(reason): \(app.localizedName ?? "Unknown") (PID: \(app.processIdentifier))")
            return false
        }

        let pid = app.processIdentifier
        pendingQuitChecksLock.lock()
        let scheduled = pendingQuitChecks.insert(pid).inserted
        pendingQuitChecksLock.unlock()
        guard scheduled else { return true }

        DebugLogger.log("quitAppOnLastWindowClose", details: "Scheduled: \(app.localizedName ?? "Unknown") (PID: \(pid))")
        verifyNoWindowsRemain(app: app, attempt: 0, confirmed: false)
        return true
    }

    /// Live AX windows are the source of truth, and an AX failure from a busy app is never treated as "no windows".
    private static func verifyNoWindowsRemain(app: NSRunningApplication, attempt: Int, confirmed: Bool) {
        let pid = app.processIdentifier
        let delay: TimeInterval = attempt == 0 ? 0.5 : 1.0
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + delay) {
            func finish(_ reason: String) {
                pendingQuitChecksLock.lock()
                pendingQuitChecks.remove(pid)
                pendingQuitChecksLock.unlock()
                DebugLogger.log("quitAppOnLastWindowClose", details: "\(reason): \(app.localizedName ?? "Unknown") (PID: \(pid))")
            }

            guard !app.isTerminated else { return finish("Already terminated") }

            switch liveAXWindowCount(pid: pid) {
            case nil:
                if attempt < 3 {
                    verifyNoWindowsRemain(app: app, attempt: attempt + 1, confirmed: confirmed)
                } else {
                    finish("Aborted, AX unavailable")
                }
            case let count? where count > 0:
                finish("Aborted, \(count) live window(s)")
            default:
                if !confirmed {
                    verifyNoWindowsRemain(app: app, attempt: attempt + 1, confirmed: true)
                } else if hasOrderedInWindow(pid: pid) {
                    finish("Aborted, window still ordered in")
                } else {
                    DispatchQueue.main.async {
                        if let reason = quitBlockReason(for: app) {
                            finish("Aborted, \(reason)")
                            return
                        }
                        app.terminate()
                        purgeAppCache(with: pid)
                        finish("Terminated")
                    }
                }
            }
        }
    }

    private static func liveAXWindowCount(pid: pid_t) -> Int? {
        var value: AnyObject?
        switch AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), kAXWindowsAttribute as CFString, &value) {
        case .success:
            return (value as? [AXUIElement])?.count ?? 0
        case .noValue:
            return 0
        case .cannotComplete:
            AXResponsiveness.markUnresponsive(pid)
            return nil
        default:
            return nil
        }
    }

    /// Checks if the frontmost application is in the blacklist and, unless the blacklist also applies outside fullscreen, fullscreen.
    /// Runs on every switcher keypress inside the event tap, so the expensive AX
    /// fullscreen probe only happens when the frontmost app actually matches the blacklist.
    static func shouldIgnoreKeybindForFrontmostApp() -> Bool {
        let blacklist = Defaults[.fullscreenAppBlacklist]
        guard !blacklist.isEmpty else { return false }

        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else {
            return false
        }

        let appName = frontmostApp.localizedName ?? ""
        let bundleIdentifier = frontmostApp.bundleIdentifier ?? ""

        let isInBlacklist = blacklist.contains { blacklistEntry in
            appName.lowercased().contains(blacklistEntry.lowercased()) ||
                bundleIdentifier.lowercased().contains(blacklistEntry.lowercased())
        }
        guard isInBlacklist else { return false }

        return Defaults[.blacklistAppliesOutsideFullscreen] || isAppInFullscreen(frontmostApp)
    }

    /// Checks if the given application is currently in fullscreen mode
    static func isAppInFullscreen(_ app: NSRunningApplication) -> Bool {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)

        // Try to get the app's windows
        guard let windows = try? appElement.windows() else {
            return false
        }

        // Check if any window is in fullscreen mode
        for window in windows {
            if let isFullscreen = try? window.isFullscreen(), isFullscreen {
                return true
            }
        }

        return false
    }
}

// MARK: - Window Sorting

extension WindowUtil {
    /// Centralized sorting for dock preview and cmd+tab contexts (single app windows)
    static func sortWindows(_ windows: Set<WindowInfo>, for context: WindowFetchContext) -> [WindowInfo] {
        sortWindows(Array(windows), for: context)
    }

    static func sortWindows(_ windows: [WindowInfo], for context: WindowFetchContext) -> [WindowInfo] {
        let sortOrder: WindowPreviewSortOrder = switch context {
        case .dockPreview:
            Defaults[.windowPreviewSortOrder]
        case .cmdTab:
            Defaults[.cmdTabSortOrder]
        }

        return sortWindowsWithOptions(windows, sortOrder: sortOrder)
    }

    /// Centralized sorting for window switcher context (all apps windows)
    static func sortWindowsForSwitcher(_ windows: [WindowInfo]) -> [WindowInfo] {
        sortWindowsWithOptions(windows, sortOrder: Defaults[.windowSwitcherSortOrder])
    }

    /// Core sorting logic with configurable options
    private static func sortWindowsWithOptions(
        _ windows: [WindowInfo],
        sortOrder: WindowPreviewSortOrder
    ) -> [WindowInfo] {
        var sortedWindows: [WindowInfo]

            // Apply primary sort order
            = switch sortOrder
        {
        case .recentlyUsed:
            windows.sorted { $0.lastAccessedTime != $1.lastAccessedTime ? $0.lastAccessedTime > $1.lastAccessedTime : $0.id > $1.id }
        case .creationOrder:
            windows.sorted { $0.creationTime != $1.creationTime ? $0.creationTime < $1.creationTime : $0.id < $1.id }
        case .screenPosition:
            sortWindowsByScreenPosition(windows)
        case .alphabeticalByTitle:
            windows.sorted { ($0.windowName ?? "").localizedCaseInsensitiveCompare($1.windowName ?? "") == .orderedAscending }
        case .alphabeticalByAppName:
            // Group by app name, then sort within groups by recently used
            windows.sorted { first, second in
                let firstName = first.app.localizedName ?? ""
                let secondName = second.app.localizedName ?? ""
                if firstName != secondName {
                    return firstName.localizedCaseInsensitiveCompare(secondName) == .orderedAscending
                }
                // Within same app, sort by recently used
                return first.lastAccessedTime > second.lastAccessedTime
            }
        }

        // Optionally move minimized/hidden windows to the end (global setting)
        if Defaults[.sortMinimizedToEnd] {
            let (visible, minimizedOrHidden) = sortedWindows.reduce(into: ([WindowInfo](), [WindowInfo]())) { result, window in
                if window.isMinimized || window.isHidden {
                    result.1.append(window)
                } else {
                    result.0.append(window)
                }
            }
            sortedWindows = visible + minimizedOrHidden
        }

        return sortedWindows
    }

    /// Orders windows the way they sit on the desktop: screens are walked left to right,
    /// then windows are ordered by their leading edge (and top edge as a tie-breaker).
    /// Windows whose frame is unknown or entirely off-screen keep their original relative
    /// order and are placed at the end.
    private static func sortWindowsByScreenPosition(_ windows: [WindowInfo]) -> [WindowInfo] {
        guard windows.count > 1 else { return windows }

        let screens = orderedScreens()
        let keyed = windows.enumerated().map { index, window in
            (window: window, key: screenPositionKey(for: window.frame, screens: screens), index: index)
        }

        return keyed.sorted { lhs, rhs in
            switch (lhs.key, rhs.key) {
            case let (left?, right?):
                if left.screen != right.screen { return left.screen < right.screen }
                if left.minX != right.minX { return left.minX < right.minX }
                if left.minY != right.minY { return left.minY < right.minY }
                return lhs.index < rhs.index
            case (nil, _?):
                return false
            case (_?, nil):
                return true
            case (nil, nil):
                return lhs.index < rhs.index
            }
        }.map(\.window)
    }

    /// Screens in reading order (left to right, then top to bottom). `NSScreen.screens` has no
    /// documented ordering, so it is re-sorted by frame origin in Core Graphics coordinates.
    private static func orderedScreens() -> [NSScreen] {
        NSScreen.screens.sorted { lhs, rhs in
            let left = lhs.cgFrame
            let right = rhs.cgFrame
            if left.minX != right.minX { return left.minX < right.minX }
            return left.minY < right.minY
        }
    }

    /// Screen index plus leading/top edge for a window, in Core Graphics global coordinates.
    private static func screenPositionKey(for frame: CGRect, screens: [NSScreen]) -> (screen: Int, minX: CGFloat, minY: CGFloat)? {
        guard frame.width > 0, frame.height > 0, !screens.isEmpty else { return nil }

        var bestIndex: Int?
        var bestOverlap: CGFloat = 0
        for (index, screen) in screens.enumerated() {
            let intersection = screen.cgFrame.intersection(frame)
            let overlap = intersection.isNull ? 0 : intersection.width * intersection.height
            if overlap > bestOverlap {
                bestOverlap = overlap
                bestIndex = index
            }
        }

        guard let screen = bestIndex else { return nil }
        return (screen, frame.minX, frame.minY)
    }

    /// Groups windows by app for selected apps, keeping only the most recently used window for each grouped app.
    /// This maintains the original order based on the first appearance of each app in the sorted list.
    static func groupWindowsByApp(_ windows: [WindowInfo]) -> [WindowInfo] {
        let groupedApps = Set(Defaults[.groupedAppsInSwitcher])
        guard !groupedApps.isEmpty else { return windows }

        // Track which grouped apps we've already seen (to keep only first window)
        var seenGroupedApps = Set<String>()
        var result: [WindowInfo] = []

        for window in windows {
            let bundleIds = groupingBundleIdentifiers(for: window)

            if let groupedBundleId = bundleIds.first(where: { groupedApps.contains($0) }) {
                // This is a grouped app - only keep the first window we see
                if !seenGroupedApps.contains(groupedBundleId) {
                    seenGroupedApps.insert(groupedBundleId)
                    result.append(window)
                }
                // Skip subsequent windows of this grouped app
            } else {
                // Not a grouped app - keep all windows in their original position
                result.append(window)
            }
        }
        return result
    }

    private static func groupingBundleIdentifiers(for window: WindowInfo) -> [String] {
        [
            window.app.bundleIdentifier,
            window.ownerApp.bundleIdentifier,
            WindowOwnerResolver.displayApp(forOwner: window.ownerApp).bundleIdentifier,
        ].compactMap { $0 }
    }
}

// MARK: - Window Actions

extension WindowUtil {
    /// Minimizes multiple windows concurrently off the main thread to avoid UI blocking.
    static func minimizeWindowsAsync(_ windows: [WindowInfo]) {
        guard !windows.isEmpty else { return }

        let ownBundleId = Bundle.main.bundleIdentifier
        let windowsToMinimize = windows.filter { !$0.isMinimized && $0.app.bundleIdentifier != ownBundleId }
        guard !windowsToMinimize.isEmpty else { return }

        for window in windowsToMinimize {
            updateCachedWindowState(window, isMinimized: true)
        }

        // Perform AX operations concurrently in background
        Task.detached(priority: .userInitiated) {
            await withTaskGroup(of: Void.self) { group in
                for window in windowsToMinimize {
                    group.addTask {
                        try? window.axElement.setAttribute(kAXMinimizedAttribute, true)
                    }
                }
            }
        }
    }

    static func openNewWindow(app: NSRunningApplication) {
        postCommandShortcut(0x2D, to: app.processIdentifier)
    }

    static func postCommandShortcut(_ keyCode: CGKeyCode, to pid: pid_t) {
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
        keyDown?.flags = .maskCommand
        keyDown?.postToPid(pid)

        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        keyUp?.flags = .maskCommand
        keyUp?.postToPid(pid)
    }

    static func activateAndOpenNewWindow(app: NSRunningApplication) {
        app.activate(options: [.activateIgnoringOtherApps])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            openNewWindow(app: app)
        }
    }
}

// MARK: - Private Helper Methods

extension WindowUtil {
    /// Makes a window key by posting a synthetic left-click (down then up) to the Window Server.
    /// Ported from https://github.com/Hammerspoon/hammerspoon/issues/370#issuecomment-545545468
    static func makeKeyWindow(_ psn: inout ProcessSerialNumber, windowID: CGWindowID) {
        var bytes = [UInt8](repeating: 0, count: 0x100)
        bytes[0x04] = 0xF8
        bytes[0x3A] = 0x10
        var wid = UInt32(windowID)
        memcpy(&bytes[0x3C], &wid, MemoryLayout<UInt32>.size)
        // Click just outside the frame: makes the window key without hit-testing content (top-left would close Chrome PWA shims).
        var point = CGPoint(x: -1, y: -1)
        memcpy(&bytes[0x20], &point, MemoryLayout<CGPoint>.size)
        bytes[0x08] = 0x01
        _ = SLPSPostEventRecordTo(&psn, &bytes)
        bytes[0x08] = 0x02
        _ = SLPSPostEventRecordTo(&psn, &bytes)
    }
}
