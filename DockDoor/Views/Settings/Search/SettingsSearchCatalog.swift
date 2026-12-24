import Foundation

enum SettingsSearchCatalog {
    static let items: [SettingsSearchItem] = generalItems + dockPreviewItems + windowSwitcherItems
        + gestureItems + cmdTabItems + dockLockingItems + appearanceItems + glassItems + keybindItems + filtersItems
        + widgetItems + pinningItems + advancedItems + supportItems

    // MARK: - General

    private static let generalItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "general.leaveReview",
            title: String(localized: "Leave a Review"),
            description: String(localized: "Share your experience on Product Hunt"),
            keywords: ["review", "product hunt", "rating", "feedback"],
            tab: "General",
            section: String(localized: "Support & Contributions"),
            icon: "star.bubble.fill"
        ),
        SettingsSearchItem(
            id: "general.dockDoorPro",
            title: String(localized: "Get DockDoor Pro"),
            description: String(localized: "Replace the Dock entirely with the paid app from the same developer"),
            keywords: ["pro", "premium", "upgrade", "paid", "dock replacement"],
            tab: "General",
            section: String(localized: "Support & Contributions"),
            icon: "sparkles"
        ),
        SettingsSearchItem(
            id: "general.launchAtLogin",
            title: String(localized: "Launch DockDoor at login"),
            keywords: ["startup", "boot", "open", "auto"],
            tab: "General",
            section: String(localized: "Application Basics"),
            icon: "power"
        ),
        SettingsSearchItem(
            id: "general.menuBarIcon",
            title: String(localized: "Show menu bar icon"),
            keywords: ["status", "tray", "menu"],
            tab: "General",
            section: String(localized: "Application Basics"),
            icon: "menubar.rectangle"
        ),
        SettingsSearchItem(
            id: "general.reduceMotion",
            title: String(localized: "Reduce motion"),
            keywords: ["animation", "animations", "motion", "accessibility"],
            tab: "General",
            section: String(localized: "Application Basics"),
            icon: "figure.roll"
        ),
        SettingsSearchItem(
            id: "general.showSettingDescriptions",
            title: String(localized: "Show setting descriptions"),
            description: String(localized: "Explain what each setting does underneath its row."),
            keywords: ["captions", "descriptions", "explanations", "hide", "simple"],
            tab: "General",
            section: String(localized: "Application Basics"),
            icon: "text.bubble"
        ),
        SettingsSearchItem(
            id: "general.sortMinimized",
            title: String(localized: "Sort minimized/hidden windows to end"),
            description: String(localized: "Minimized and hidden windows will appear after all visible windows in previews and switcher."),
            keywords: ["sort", "minimized", "hidden", "order"],
            tab: "General",
            section: String(localized: "Application Basics"),
            icon: "arrow.down.to.line"
        ),
        SettingsSearchItem(
            id: "general.activeAppIndicator",
            title: String(localized: "Show active app indicator below dock icon"),
            description: String(localized: "Displays a colored line below the currently active application's dock icon."),
            keywords: ["indicator", "active", "dot", "highlight", "color"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "line.horizontal.star.fill.line.horizontal"
        ),
        SettingsSearchItem(
            id: "general.indicatorColor",
            title: String(localized: "Indicator Color"),
            keywords: ["indicator", "color", "picker"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "paintbrush"
        ),
        SettingsSearchItem(
            id: "general.indicatorStyle",
            title: String(localized: "Indicator Style"),
            keywords: ["indicator", "style", "dots", "window", "count", "number"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "number.circle"
        ),
        SettingsSearchItem(
            id: "general.indicatorHighlightFrontmost",
            title: String(localized: "Highlight the frontmost app"),
            keywords: ["indicator", "dots", "frontmost", "dim", "gray", "contrast", "two colors"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "circle.lefthalf.filled"
        ),
        SettingsSearchItem(
            id: "general.indicatorAutoSize",
            title: String(localized: "Automatically set height and offset"),
            keywords: ["indicator", "auto", "height", "offset"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "arrow.up.and.down.text.horizontal"
        ),
        SettingsSearchItem(
            id: "general.indicatorHeight",
            title: String(localized: "Indicator Height"),
            keywords: ["indicator", "height", "thickness"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "arrow.up.and.down"
        ),
        SettingsSearchItem(
            id: "general.indicatorOffset",
            title: String(localized: "Position Offset"),
            keywords: ["indicator", "offset", "position"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "arrow.up.and.down"
        ),
        SettingsSearchItem(
            id: "general.indicatorAutoLength",
            title: String(localized: "Automatically set length"),
            keywords: ["indicator", "auto", "length", "width"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "general.indicatorLength",
            title: String(localized: "Indicator Length"),
            keywords: ["indicator", "length", "width"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "general.indicatorShift",
            title: String(localized: "Shift Indicator"),
            keywords: ["indicator", "shift", "nudge"],
            tab: "General",
            section: String(localized: "Active App Indicator"),
            icon: "arrow.left.arrow.right"
        ),
        SettingsSearchItem(
            id: "general.exportSettings",
            title: String(localized: "Export Settings…"),
            description: String(localized: "Settings are saved as a JSON file you can keep in iCloud Drive or a dotfiles repository. Importing replaces your current settings and restarts DockDoor."),
            keywords: ["backup", "export", "save", "json", "sync", "dotfiles", "icloud"],
            tab: "General",
            section: String(localized: "Backup & Restore"),
            icon: "square.and.arrow.up"
        ),
        SettingsSearchItem(
            id: "general.importSettings",
            title: String(localized: "Import Settings…"),
            keywords: ["backup", "import", "restore", "load", "json", "migrate", "transfer"],
            tab: "General",
            section: String(localized: "Backup & Restore"),
            icon: "square.and.arrow.down"
        ),
    ]

    // MARK: - Dock Previews

    private static let dockPreviewItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "dockPreviews.enable",
            title: String(localized: "Enable Dock Previews"),
            description: String(localized: "Show window previews for Dock icons."),
            keywords: ["dock", "hover", "preview"],
            tab: "DockPreviews",
            section: "",
            icon: "dock.rectangle"
        ),
        SettingsSearchItem(
            id: "dockPreviews.currentSpaceOnly",
            title: String(localized: "Show windows from current Space only"),
            description: String(localized: "Only display windows that are in the current virtual desktop/Space."),
            keywords: ["space", "desktop", "virtual"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "dockPreviews.currentMonitorOnly",
            title: String(localized: "Show windows from current monitor only"),
            description: String(localized: "Only display windows that are on the same display as the Dock icon you're hovering."),
            keywords: ["monitor", "display", "screen"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "display"
        ),
        SettingsSearchItem(
            id: "dockPreviews.sortOrder",
            title: String(localized: "Window sort order"),
            keywords: ["sort", "order", "arrange"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "arrow.up.arrow.down"
        ),
        SettingsSearchItem(
            id: "dockPreviews.includeHidden",
            title: String(localized: "Include hidden/minimized windows"),
            keywords: ["hidden", "minimized", "include"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "eye.slash"
        ),
        SettingsSearchItem(
            id: "dockPreviews.showWindowless",
            title: String(localized: "Show preview for apps with no open windows"),
            description: String(localized: "Show a placeholder preview when hovering dock apps that have no windows."),
            keywords: ["windowless", "placeholder", "empty"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "macwindow.badge.plus"
        ),
        SettingsSearchItem(
            id: "dockPreviews.keepOnTerminate",
            title: String(localized: "Keep preview when app terminates"),
            description: String(localized: "Remove only terminated app's windows instead of hiding the entire preview."),
            keywords: ["terminate", "quit", "close", "keep"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "xmark.app"
        ),
        SettingsSearchItem(
            id: "dockPreviews.groupInstances",
            title: String(localized: "Group multiple app instances together"),
            description: String(localized: "Show windows from all instances of an app when hovering its dock icon."),
            keywords: ["group", "instance", "multiple"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "square.stack"
        ),
        SettingsSearchItem(
            id: "dockPreviews.collapseNativeTabs",
            title: String(localized: "Collapse native tabs into a single window"),
            description: String(localized: "Show one preview for apps that use native macOS window tabs (e.g. Ghostty, Finder, Terminal) instead of one preview per tab."),
            keywords: ["tab", "tabs", "native", "collapse", "ghostty", "finder", "terminal"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "square.on.square"
        ),
        SettingsSearchItem(
            id: "dockPreviews.ignoreSingleWindow",
            title: String(localized: "Ignore apps with one window"),
            description: String(localized: "Prevents apps that only ever have a single window from appearing in previews."),
            keywords: ["single", "ignore", "one"],
            tab: "DockPreviews",
            section: String(localized: "Window Display"),
            icon: "1.square"
        ),
        SettingsSearchItem(
            id: "dockPreviews.activationTrigger",
            title: String(localized: "Dock Preview Trigger"),
            description: String(localized: "Show previews automatically on hover, or require a click trigger on the Dock icon."),
            keywords: ["trigger", "hover", "middle", "click", "modifier", "dock", "taskbar"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "cursorarrow.click"
        ),
        SettingsSearchItem(
            id: "dockPreviews.activationModifier",
            title: String(localized: "Dock Preview Modifier"),
            keywords: ["modifier", "option", "control", "shift", "command", "click"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "keyboard"
        ),
        SettingsSearchItem(
            id: "dockPreviews.hideOnClick",
            title: String(localized: "Dock Click Action"),
            description: String(localized: "What clicking the icon of an app that is already in front does to its windows."),
            keywords: ["hide", "click", "minimize", "preview", "taskbar"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "cursorarrow.click.2"
        ),
        SettingsSearchItem(
            id: "dockPreviews.restoreAllMinimizedOnClick",
            title: String(localized: "Restore all minimized windows on dock icon click"),
            keywords: ["restore", "click", "minimize", "open"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "rectangle.stack"
        ),
        SettingsSearchItem(
            id: "dockPreviews.hoverAction",
            title: String(localized: "Dock Preview Hover Action"),
            keywords: ["hover", "action", "click", "tap"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "cursorarrow.click"
        ),
        SettingsSearchItem(
            id: "dockPreviews.keepOnHoverActivation",
            title: String(localized: "Keep preview open after hover activation"),
            description: String(localized: "Keep Dock previews visible while the pointer remains over them after a hover brings a window to the front."),
            keywords: ["hover", "activate", "front", "keep", "preview", "windows"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "dockPreviews.hoverDelay",
            title: String(localized: "Preview Hover Action Delay"),
            keywords: ["delay", "tap", "interval"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "timer"
        ),
        SettingsSearchItem(
            id: "dockPreviews.dragging",
            title: String(localized: "Drag previews to move windows"),
            description: String(localized: "Drop a preview anywhere on screen to move its window there. Also applies to Cmd+Tab previews."),
            keywords: ["drag", "drop", "move", "reposition", "accidental", "disable"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "hand.draw"
        ),
        SettingsSearchItem(
            id: "dockPreviews.mouseFollowsFocus",
            title: String(localized: "Mouse follows focus", comment: "Mouse follows focus setting label"),
            description: String(localized: "Move the cursor to the center of a window when you click its preview."),
            keywords: ["mouse", "cursor", "warp", "teleport", "focus"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "computermouse"
        ),
        SettingsSearchItem(
            id: "dockPreviews.cmdRightClickQuit",
            title: String(localized: "CMD + Right Click on dock icon to quit app"),
            keywords: ["quit", "right click", "command", "force"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "xmark.circle"
        ),
        SettingsSearchItem(
            id: "dockPreviews.quitOnClose",
            title: String(localized: "Quit app when closing its last window"),
            description: String(localized: "When an app has only one window left, closing it will quit the app. Useful as a replacement for Swift Quit."),
            keywords: ["quit", "close", "last window"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "xmark.app.fill"
        ),
        SettingsSearchItem(
            id: "dockPreviews.quitOnCloseScope",
            title: String(localized: "Apps to quit"),
            keywords: ["quit", "close", "last window", "whitelist", "blacklist", "allowlist", "only", "selected"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "xmark.app"
        ),
        SettingsSearchItem(
            id: "dockPreviews.quitOnCloseExclusions",
            title: String(localized: "Never quit these apps"),
            keywords: ["quit", "close", "last window", "exclude", "exclusion", "ignore", "only quit these apps", "include"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "xmark.app"
        ),
        SettingsSearchItem(
            id: "dockPreviews.buffer",
            title: String(localized: "Window Buffer from Dock (pixels)"),
            keywords: ["buffer", "distance", "gap", "offset", "pixels"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "arrow.up.and.down"
        ),
    ]

    // MARK: - Window Switcher

    private static let windowSwitcherItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "windowSwitcher.enable",
            title: String(localized: "Enable Window Switcher"),
            description: String(localized: "The Window Switcher (often Alt/Cmd-Tab) lets you quickly cycle between open app windows with a keyboard shortcut."),
            keywords: ["switcher", "alt tab", "window"],
            tab: "WindowSwitcher",
            section: "",
            icon: "uiwindow.split.2x1"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.openDelay",
            title: String(localized: "Window Switcher Open Delay"),
            description: String(localized: "Lower values feel snappier but can cause flickering if you quickly release the key. Pressing the shortcut again shows the Switcher right away."),
            keywords: ["delay", "wait", "instant", "fast", "speed", "flicker"],
            tab: "WindowSwitcher",
            section: String(localized: "Behavior"),
            icon: "timer"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.releaseToSelect",
            title: String(localized: "Release initializer key to select window"),
            keywords: ["release", "select", "key"],
            tab: "WindowSwitcher",
            section: String(localized: "Behavior"),
            icon: "hand.raised"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.startOnSecond",
            title: String(localized: "Initial window selection"),
            description: String(localized: "Which window is selected when the Switcher opens. \"Second/Last\" starts on the second window, or on the last one when you hold the backward key with a shortcut."),
            keywords: ["second", "start", "classic", "ordering", "first", "last", "backward", "reverse", "shift"],
            tab: "WindowSwitcher",
            section: String(localized: "Behavior"),
            icon: "2.circle"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.mouseFollowsFocus",
            title: String(localized: "Mouse follows focus", comment: "Mouse follows focus setting label"),
            description: String(localized: "Move the cursor to the center of the selected window."),
            keywords: ["mouse", "cursor", "warp", "teleport", "focus"],
            tab: "WindowSwitcher",
            section: String(localized: "Behavior"),
            icon: "computermouse"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.currentSpaceOnly",
            title: String(localized: "Show windows from current Space only"),
            description: String(localized: "Only display windows that are in the current virtual desktop/Space."),
            keywords: ["space", "desktop", "virtual"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Display"),
            icon: "rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.currentMonitorOnly",
            title: String(localized: "Show windows from current monitor only"),
            description: String(localized: "Only display windows that are on the same display as the mouse cursor."),
            keywords: ["monitor", "display", "screen"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Display"),
            icon: "display"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.limitToFrontmost",
            title: String(localized: "Limit to active app only"),
            description: String(localized: "Only show windows from the currently active/frontmost application."),
            keywords: ["frontmost", "active", "limit", "current"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Display"),
            icon: "app.dashed"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.excludeFrontmost",
            title: String(localized: "Exclude active app"),
            description: String(localized: "Only show windows from other applications, starting on the first one."),
            keywords: ["frontmost", "other", "exclude", "skip"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Display"),
            icon: "rectangle.stack.badge.minus"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.includeHidden",
            title: String(localized: "Include hidden/minimized windows"),
            keywords: ["hidden", "minimized", "include"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Display"),
            icon: "eye.slash"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.showWindowless",
            title: String(localized: "Show running apps with no open windows"),
            description: String(localized: "Dock-visible apps without any windows will appear as icon-only entries at the end."),
            keywords: ["windowless", "running", "empty", "icon"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Display"),
            icon: "macwindow.badge.plus"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.enableSearch",
            title: String(localized: "Enable search"),
            keywords: ["search", "find", "filter", "type"],
            tab: "WindowSwitcher",
            section: String(localized: "Search & Input"),
            icon: "magnifyingglass"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.focusSearch",
            title: String(localized: "Focus search on open"),
            description: String(localized: "Automatically focus the search bar when the window switcher opens."),
            keywords: ["focus", "search", "auto", "bar"],
            tab: "WindowSwitcher",
            section: String(localized: "Search & Input"),
            icon: "text.cursor"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.mouseHover",
            title: String(localized: "Enable mouse hover selection"),
            description: String(localized: "Select and scroll to windows when hovering with mouse."),
            keywords: ["mouse", "hover", "select"],
            tab: "WindowSwitcher",
            section: String(localized: "Search & Input"),
            icon: "cursorarrow"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.sortOrder",
            title: String(localized: "Window sort order"),
            keywords: ["sort", "order", "arrange"],
            tab: "WindowSwitcher",
            section: String(localized: "Sorting & Grouping"),
            icon: "arrow.up.arrow.down"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.groupByApp",
            title: String(localized: "Group windows by app"),
            description: String(localized: "Selected apps show only their most recent window. All windows shown in active-app-only mode."),
            keywords: ["group", "app", "bundle"],
            tab: "WindowSwitcher",
            section: String(localized: "Sorting & Grouping"),
            icon: "square.stack"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.placement",
            title: String(localized: "Screen"),
            keywords: ["placement", "screen", "position", "where"],
            tab: "WindowSwitcher",
            section: String(localized: "Placement"),
            icon: "rectangle.center.inset.filled"
        ),
        SettingsSearchItem(
            id: "windowSwitcher.offsetPosition",
            title: String(localized: "Offset position"),
            keywords: ["offset", "shift", "move", "position"],
            tab: "WindowSwitcher",
            section: String(localized: "Placement"),
            icon: "arrow.up.left.and.arrow.down.right"
        ),
    ]

    // MARK: - Cmd+Tab

    private static let cmdTabItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "cmdTab.enable",
            title: String(localized: "Enable Cmd+Tab Enhancements"),
            description: String(localized: "Show previews while holding Cmd+Tab."),
            keywords: ["cmd tab", "command tab", "enhance"],
            tab: "CmdTab",
            section: "",
            icon: "command"
        ),
        SettingsSearchItem(
            id: "cmdTab.cycleKey",
            title: String(localized: "Preview cycle key:"),
            keywords: ["cycle", "key", "forward", "tab"],
            tab: "CmdTab",
            section: String(localized: "Configuration"),
            icon: "arrow.right"
        ),
        SettingsSearchItem(
            id: "cmdTab.backwardKey",
            title: String(localized: "Backward cycle key:"),
            keywords: ["backward", "reverse", "shift"],
            tab: "CmdTab",
            section: String(localized: "Configuration"),
            icon: "arrow.left"
        ),
        SettingsSearchItem(
            id: "cmdTab.autoSelect",
            title: String(localized: "Automatically select first window"),
            description: String(localized: "When Cmd+Tab opens, highlight the first window preview automatically."),
            keywords: ["auto", "select", "first", "highlight"],
            tab: "CmdTab",
            section: String(localized: "Configuration"),
            icon: "1.circle"
        ),
        SettingsSearchItem(
            id: "cmdTab.currentSpaceOnly",
            title: String(localized: "Show windows from current Space only"),
            description: String(localized: "Only display windows that are in the current virtual desktop/Space."),
            keywords: ["space", "desktop"],
            tab: "CmdTab",
            section: String(localized: "Window Display"),
            icon: "rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "cmdTab.currentMonitorOnly",
            title: String(localized: "Show windows from current monitor only"),
            description: String(localized: "Only display windows that are on the same display as the mouse cursor."),
            keywords: ["monitor", "display", "screen"],
            tab: "CmdTab",
            section: String(localized: "Window Display"),
            icon: "display"
        ),
        SettingsSearchItem(
            id: "cmdTab.includeHidden",
            title: String(localized: "Include hidden/minimized windows"),
            keywords: ["hidden", "minimized"],
            tab: "CmdTab",
            section: String(localized: "Window Display"),
            icon: "eye.slash"
        ),
        SettingsSearchItem(
            id: "cmdTab.showWindowless",
            title: String(localized: "Show preview for apps with no open windows"),
            description: String(localized: "Show a placeholder preview when Cmd+Tab lands on an app that has no windows."),
            keywords: ["windowless", "placeholder"],
            tab: "CmdTab",
            section: String(localized: "Window Display"),
            icon: "macwindow.badge.plus"
        ),
        SettingsSearchItem(
            id: "cmdTab.ignoreSingleWindow",
            title: String(localized: "Ignore apps with one window"),
            description: String(localized: "Prevents apps with a single window from appearing in Cmd+Tab previews."),
            keywords: ["single", "one", "window", "ignore"],
            tab: "CmdTab",
            section: String(localized: "Window Display"),
            icon: "macwindow.badge.minus"
        ),
        SettingsSearchItem(
            id: "cmdTab.sortOrder",
            title: String(localized: "Window sort order"),
            keywords: ["sort", "order"],
            tab: "CmdTab",
            section: String(localized: "Window Display"),
            icon: "arrow.up.arrow.down"
        ),
    ]

    // MARK: - Gestures

    private static let gestureItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "windowGestures.enable",
            title: String(localized: "Window Gestures"),
            description: String(localized: "Manage windows and apps with two-finger swipes, pinches and taps on title bars, Dock icons and the menu bar."),
            keywords: ["swish", "gesture", "trackpad", "snap", "tile", "window management", "pinch", "swipe", "title bar"],
            tab: "Gestures",
            icon: "rectangle.split.2x2.fill"
        ),
    ] + WindowGesture.allCases.map { gesture in
        SettingsSearchItem(
            id: "windowGestures.\(gesture.rawValue)",
            title: gesture == .appMinimize ? String(localized: "Swipe Down") : gesture.title(),
            description: gesture == .appMinimize ? String(localized: "Swipe down on a running app's Dock icon.") : gesture.summary(),
            keywords: ["gesture", "trackpad", "swish"],
            tab: "Gestures",
            section: gesture.area.title,
            icon: gesture.symbolName
        )
    } + [
        SettingsSearchItem(
            id: "windowGestures.dockSwipeDownQuitsApp",
            title: String(localized: "Quit app on swipe down"),
            description: String(localized: "Swipe down on a Dock icon to quit the entire app instead of minimizing its front window."),
            keywords: ["dock", "swipe", "down", "quit", "close", "minimize", "gesture", "trackpad"],
            tab: "Gestures",
            section: WindowGestureArea.dock.title,
            icon: "power"
        ),
        SettingsSearchItem(
            id: "windowGestures.sensitivity",
            title: String(localized: "Sensitivity"),
            description: String(localized: "Turn this up if gestures need too much finger movement."),
            keywords: ["sensitivity", "distance", "trackpad", "gesture"],
            tab: "Gestures",
            section: String(localized: "Options"),
            icon: "slider.horizontal.3"
        ),
        SettingsSearchItem(
            id: "windowGestures.livePreview",
            title: String(localized: "Show where the window will land"),
            keywords: ["preview", "live", "snap", "overlay"],
            tab: "Gestures",
            section: String(localized: "Options"),
            icon: "rectangle.dashed"
        ),
        SettingsSearchItem(
            id: "windowGestures.haptics",
            title: String(localized: "Haptic feedback"),
            keywords: ["haptic", "vibration", "click", "feedback"],
            tab: "Gestures",
            section: String(localized: "Options"),
            icon: "waveform"
        ),
        SettingsSearchItem(
            id: "windowGestures.dockSpace",
            title: String(localized: "Space for a Custom Dock"),
            description: String(localized: "Keep a strip of the screen free so snapped windows don't cover a custom dock."),
            keywords: ["custom dock", "reserve", "edge", "height", "space", "ubar"],
            tab: "Gestures",
            section: String(localized: "Space for a Custom Dock"),
            icon: "dock.rectangle"
        ),
    ] + [
        SettingsSearchItem(
            id: "gestures.dockScroll",
            title: String(localized: "Enable scroll gestures on dock icons"),
            description: String(localized: "Choose what happens when scrolling directly on a dock icon."),
            keywords: ["scroll", "dock", "gesture", "hide", "front"],
            tab: "Gestures",
            section: String(localized: "Dock Icon Scroll Gesture"),
            icon: "arrow.up.and.down.circle"
        ),
        SettingsSearchItem(
            id: "gestures.titleBarScroll",
            title: String(localized: "Enable scroll gestures on active window title bars"),
            description: String(localized: "Scroll up on a focused window title bar to maximize it, scroll down to center it using the configured window size, and scroll left or right to switch desktop spaces. Repeat the same up/down scroll within the configured restore time to restore the previous window size."),
            keywords: ["title bar", "scroll", "maximize", "center", "spaces"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "arrow.up.and.down.text.horizontal"
        ),
        SettingsSearchItem(
            id: "gestures.dockPreview",
            title: String(localized: "Enable gestures on dock window previews"),
            description: String(localized: "Swipe on window previews in the dock popup. Direction is relative to dock position — swipe towards the dock (e.g., down when dock is at bottom, left when dock is on left)."),
            keywords: ["swipe", "gesture", "preview", "dock"],
            tab: "Gestures",
            section: String(localized: "Dock Preview Gestures"),
            icon: "hand.draw"
        ),
        SettingsSearchItem(
            id: "gestures.sensitivity",
            title: String(localized: "Gesture Sensitivity"),
            description: String(localized: "Lower values make gestures more sensitive. Higher values require longer swipes. Applies to both dock previews and window switcher."),
            keywords: ["sensitivity", "threshold", "swipe"],
            tab: "Gestures",
            section: String(localized: "Gesture Settings"),
            icon: "slider.horizontal.3"
        ),
        SettingsSearchItem(
            id: "gestures.dockIconScroll",
            title: String(localized: "Dock icon scroll:"),
            description: String(localized: "Choose what happens when scrolling directly on a dock icon."),
            keywords: ["scroll", "dock", "space", "desktop", "activate", "hide"],
            tab: "Gestures",
            section: String(localized: "Dock Icon Scroll Gesture"),
            icon: "dock.rectangle"
        ),
        SettingsSearchItem(
            id: "gestures.musicScroll",
            title: String(localized: "Music & Spotify dock icon scroll"),
            description: String(localized: "Only applies when scrolling directly on Apple Music or Spotify dock icons."),
            keywords: ["music", "spotify", "scroll", "volume", "track"],
            tab: "Gestures",
            section: String(localized: "Dock Icon Scroll Gesture"),
            icon: "music.note"
        ),
        SettingsSearchItem(
            id: "gestures.centeredSizingMode",
            title: String(localized: "Centered Window Sizing"),
            keywords: ["centered", "sizing", "uniform", "separate"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "rectangle.center.inset.filled"
        ),
        SettingsSearchItem(
            id: "gestures.centeredWindowSize",
            title: String(localized: "Centered Window Size"),
            keywords: ["centered", "size", "scale", "percent"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "arrow.up.left.and.arrow.down.right"
        ),
        SettingsSearchItem(
            id: "gestures.centeredLockAspect",
            title: String(localized: "Lock aspect ratio (uniform scaling)"),
            keywords: ["aspect", "ratio", "lock", "centered"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "aspectratio"
        ),
        SettingsSearchItem(
            id: "gestures.centeredWidth",
            title: String(localized: "Centered Window Width"),
            keywords: ["centered", "width", "size"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "gestures.centeredHeight",
            title: String(localized: "Centered Window Height"),
            keywords: ["centered", "height", "size"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "arrow.up.and.down"
        ),
        SettingsSearchItem(
            id: "gestures.restoreTime",
            title: String(localized: "Restore Window Time"),
            description: String(localized: "Repeat the same up/down scroll within this time to restore the previous window size."),
            keywords: ["restore", "time", "interval", "undo"],
            tab: "Gestures",
            section: String(localized: "Title Bar Scroll Gesture"),
            icon: "clock.arrow.circlepath"
        ),
        SettingsSearchItem(
            id: "gestures.swipeTowardsDock",
            title: String(localized: "Towards Dock"),
            description: String(localized: "Swipe toward the dock edge"),
            keywords: ["swipe", "towards", "dock", "action"],
            tab: "Gestures",
            section: String(localized: "Dock Preview Gestures"),
            icon: "arrow.down.to.line"
        ),
        SettingsSearchItem(
            id: "gestures.swipeAwayFromDock",
            title: String(localized: "Away from Dock"),
            description: String(localized: "Swipe away from the dock edge"),
            keywords: ["swipe", "away", "dock", "action"],
            tab: "Gestures",
            section: String(localized: "Dock Preview Gestures"),
            icon: "arrow.up.to.line"
        ),
        SettingsSearchItem(
            id: "gestures.aeroShake",
            title: String(localized: "Aero Shake"),
            description: String(localized: "Shake a window preview rapidly"),
            keywords: ["aero", "shake", "rapid", "action"],
            tab: "Gestures",
            section: String(localized: "Dock Preview Gestures"),
            icon: "hand.point.up.left.and.text"
        ),
        SettingsSearchItem(
            id: "gestures.trackpadSwitcherSwipe",
            title: String(localized: "Open window switcher with a trackpad swipe"),
            description: String(localized: "Swipe to open the switcher, keep your fingers down and move left or right to change the selection, then lift your fingers to switch."),
            keywords: ["trackpad", "swipe", "three finger", "four finger", "gesture", "switcher", "alt tab"],
            tab: "WindowSwitcher",
            section: String(localized: "Trackpad Swipe for Window Switcher"),
            icon: "hand.draw"
        ),
        SettingsSearchItem(
            id: "gestures.trackpadSwitcherSwipeFingers",
            title: String(localized: "Fingers:"),
            keywords: ["trackpad", "fingers", "three", "four", "swipe"],
            tab: "WindowSwitcher",
            section: String(localized: "Trackpad Swipe for Window Switcher"),
            icon: "hand.raised"
        ),
        SettingsSearchItem(
            id: "gestures.trackpadSwitcherSwipeDirection",
            title: String(localized: "Direction:"),
            keywords: ["trackpad", "direction", "horizontal", "vertical", "swipe"],
            tab: "WindowSwitcher",
            section: String(localized: "Trackpad Swipe for Window Switcher"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "gestures.trackpadSwitcherSwipeSensitivity",
            title: String(localized: "Swipe Sensitivity"),
            description: String(localized: "Higher values open the switcher and change the selection with shorter swipes."),
            keywords: ["trackpad", "sensitivity", "swipe", "distance", "speed"],
            tab: "WindowSwitcher",
            section: String(localized: "Trackpad Swipe for Window Switcher"),
            icon: "slider.horizontal.3"
        ),
    ]

    // MARK: - Dock Locking

    private static let dockLockingItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "dockLocking.enable",
            title: String(localized: "Lock Dock to Screen"),
            description: String(localized: "Prevent the Dock from jumping to other monitors when your cursor reaches the screen edge."),
            keywords: ["lock", "pin", "monitor", "screen", "multi"],
            tab: "Advanced",
            section: "",
            icon: "lock.fill"
        ),
        SettingsSearchItem(
            id: "dockLocking.screen",
            title: String(localized: "Lock Dock to"),
            keywords: ["screen", "display", "which"],
            tab: "Advanced",
            section: String(localized: "Configuration"),
            icon: "display"
        ),
        SettingsSearchItem(
            id: "dockLocking.bypass",
            title: String(localized: "Bypass modifier key"),
            description: String(localized: "Hold this key to temporarily allow the Dock to move freely."),
            keywords: ["bypass", "override", "modifier", "temporarily"],
            tab: "Advanced",
            section: String(localized: "Configuration"),
            icon: "key"
        ),
    ]

    // MARK: - Appearance

    private static let appearanceItems: [SettingsSearchItem] = [
        // Window Preview Size
        SettingsSearchItem(
            id: "appearance.lockAspect",
            title: String(localized: "Lock aspect ratio (16:10)"),
            keywords: ["aspect", "ratio", "lock", "16:10"],
            tab: "Appearance",
            section: String(localized: "Window Preview Size"),
            icon: "aspectratio"
        ),
        SettingsSearchItem(
            id: "appearance.dynamicSizing",
            title: String(localized: "Dynamic image sizing"),
            description: String(localized: "Scale previews to match actual window proportions instead of using fixed dimensions."),
            keywords: ["dynamic", "scale", "size", "proportional"],
            tab: "Appearance",
            section: String(localized: "Window Preview Size"),
            icon: "arrow.up.left.and.arrow.down.right"
        ),
        SettingsSearchItem(
            id: "appearance.previewWidth",
            title: String(localized: "Preview Width"),
            keywords: ["width", "size", "preview"],
            tab: "Appearance",
            section: String(localized: "Window Preview Size"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "appearance.previewHeight",
            title: String(localized: "Preview Height"),
            keywords: ["height", "size", "preview"],
            tab: "Appearance",
            section: String(localized: "Window Preview Size"),
            icon: "arrow.up.and.down"
        ),
        // Background
        SettingsSearchItem(
            id: "appearance.backgroundStyle",
            title: String(localized: "Style"),
            keywords: ["background", "style", "glass", "blur", "material"],
            tab: "Appearance",
            section: String(localized: "Background"),
            icon: "rectangle.fill"
        ),
        // General Appearance
        SettingsSearchItem(
            id: "appearance.theme",
            title: String(localized: "Appearance"),
            keywords: ["theme", "dark", "light", "system"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "circle.lefthalf.filled"
        ),
        SettingsSearchItem(
            id: "appearance.roundedCorners",
            title: String(localized: "Rounded corners"),
            description: String(localized: "Round the corners of window preview images for a modern look."),
            keywords: ["rounded", "corners", "radius"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "rectangle.roundedtop"
        ),
        SettingsSearchItem(
            id: "appearance.cornerRadius",
            title: String(localized: "Corner Radius"),
            keywords: ["rounded", "corners", "radius", "roundness"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "rectangle.roundedtop"
        ),
        SettingsSearchItem(
            id: "appearance.marquee",
            title: String(localized: "Long title overflow"),
            description: String(localized: "How to display window titles that are too long to fit."),
            keywords: ["marquee", "scroll", "title", "truncate", "overflow"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "text.badge.star"
        ),
        SettingsSearchItem(
            id: "appearance.distinguishMinimized",
            title: String(localized: "Distinguish minimized/hidden windows"),
            description: String(localized: "When enabled, shows visual indicators and dims minimized/hidden windows. When disabled, treats them as normal windows with full functionality."),
            keywords: ["minimized", "hidden", "dim", "visual"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "eye.trianglebadge.exclamationmark"
        ),
        SettingsSearchItem(
            id: "appearance.controlsOnMinimized",
            title: String(localized: "Show window controls on minimized/hidden windows"),
            description: String(localized: "Keeps the close, minimize and other buttons on dimmed previews instead of the Minimized or Hidden label."),
            keywords: ["minimized", "hidden", "traffic lights", "buttons", "controls", "close"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "circle.grid.2x1"
        ),
        SettingsSearchItem(
            id: "appearance.spaceNumber",
            title: String(localized: "Show Space number on previews"),
            description: String(localized: "Labels each preview with the number of the desktop (Space) its window is on. Only shown when you have more than one desktop."),
            keywords: ["space", "desktop", "number", "badge", "mission control"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "appearance.windowlessQuitButton",
            title: String(localized: "Show quit button for apps with no open windows"),
            description: String(localized: "Shows a quit-only control on previews for running apps with no open windows."),
            keywords: ["windowless", "quit", "button", "running", "no windows"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "power"
        ),
        SettingsSearchItem(
            id: "appearance.hidePreviewBackground",
            title: String(localized: "Hide preview card background"),
            description: String(localized: "Removes the background panel from individual window previews."),
            keywords: ["background", "card", "hide", "transparent"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "rectangle.dashed"
        ),
        SettingsSearchItem(
            id: "appearance.hideContainerBackground",
            title: String(localized: "Hide hover container background"),
            description: String(localized: "Removes the container background from window preview panels."),
            keywords: ["container", "background", "hide", "transparent"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "rectangle.dashed.and.arrow.up"
        ),
        SettingsSearchItem(
            id: "appearance.hideWidgetBackground",
            title: String(localized: "Hide widget container background"),
            description: String(localized: "Removes the container background from widget panels (media controls, calendar)."),
            keywords: ["widget", "background", "hide"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "widget.small.badge.minus"
        ),
        SettingsSearchItem(
            id: "appearance.activeBorder",
            title: String(localized: "Show active window border"),
            description: String(localized: "Highlights the currently focused window with a colored border."),
            keywords: ["border", "active", "highlight", "focused"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "rectangle.inset.filled.and.person.filled"
        ),
        // Compact Mode
        SettingsSearchItem(
            id: "appearance.compactMode",
            title: String(localized: "Always use compact mode"),
            keywords: ["compact", "list", "titles", "minimal"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "list.bullet"
        ),
        SettingsSearchItem(
            id: "appearance.hideTrafficLights",
            title: String(localized: "Hide Traffic Lights"),
            description: String(localized: "Hides the close, minimize, and other window control buttons in compact mode to provide more room for window titles."),
            keywords: ["traffic", "lights", "close", "minimize", "buttons"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "minus.circle"
        ),
        // Advanced Appearance
        SettingsSearchItem(
            id: "appearance.opaqueBackground",
            title: String(localized: "Use opaque background"),
            description: String(localized: "Replaces the blurred/transparent background with a solid color. Useful for accessibility or readability."),
            keywords: ["opaque", "solid", "transparent", "blur"],
            tab: "Appearance",
            section: String(localized: "Dock Preview Transparency"),
            icon: "square.fill"
        ),
        SettingsSearchItem(
            id: "appearance.dockPreviewOpacity",
            title: String(localized: "Background Opacity"),
            description: String(localized: "Control the transparency of the dock preview background."),
            keywords: ["opacity", "transparency", "background", "dock"],
            tab: "Appearance",
            section: String(localized: "Dock Preview Transparency"),
            icon: "circle.lefthalf.filled"
        ),
        // General Appearance - sliders
        SettingsSearchItem(
            id: "appearance.spacingScale",
            title: String(localized: "Spacing Scale"),
            keywords: ["spacing", "padding", "scale", "gap"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "appearance.unselectedOpacity",
            title: String(localized: "Unselected Content Opacity"),
            keywords: ["opacity", "unselected", "dim", "fade"],
            tab: "Appearance",
            section: String(localized: "General Appearance"),
            icon: "circle.lefthalf.filled"
        ),
        // Compact Mode - additional
        SettingsSearchItem(
            id: "appearance.compactThresholdSwitcher",
            title: String(localized: "Window Switcher"),
            description: String(localized: "Switch to compact list in window switcher when window count reaches threshold."),
            keywords: ["compact", "threshold", "switcher", "auto"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "list.bullet"
        ),
        SettingsSearchItem(
            id: "appearance.compactThresholdDock",
            title: String(localized: "Dock Previews"),
            description: String(localized: "Switch to compact list in dock previews when window count reaches threshold."),
            keywords: ["compact", "threshold", "dock", "auto"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "list.bullet"
        ),
        SettingsSearchItem(
            id: "appearance.compactThresholdCmdTab",
            title: String(localized: "Cmd+Tab Enhancement"),
            description: String(localized: "Switch to compact list in Cmd+Tab overlay when window count reaches threshold."),
            keywords: ["compact", "threshold", "cmd tab", "auto"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "list.bullet"
        ),
        SettingsSearchItem(
            id: "appearance.compactItemSize",
            title: String(localized: "Item Size"),
            keywords: ["compact", "item", "size", "row"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "textformat.size"
        ),
        SettingsSearchItem(
            id: "appearance.compactWidth",
            title: String(localized: "List Width"),
            keywords: ["compact", "width", "size", "row", "preview"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "appearance.compactRowSpacing",
            title: String(localized: "Row Spacing"),
            keywords: ["compact", "row", "spacing", "gap"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "arrow.up.and.down"
        ),
        SettingsSearchItem(
            id: "appearance.compactTitleFormat",
            title: String(localized: "Title Format"),
            keywords: ["compact", "title", "format", "display"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "textformat"
        ),
        SettingsSearchItem(
            id: "appearance.compactHideAppIcons",
            title: String(localized: "Hide App Icons"),
            description: String(localized: "Only affects Dock previews and the Cmd+Tab overlay, where every row belongs to the same app."),
            keywords: ["compact", "app", "icon", "hide", "row"],
            tab: "Appearance",
            section: String(localized: "Compact Mode (Titles Only)"),
            icon: "app.dashed"
        ),
        // Background - additional
        SettingsSearchItem(
            id: "appearance.material",
            title: String(localized: "Material"),
            keywords: ["material", "frosted", "background"],
            tab: "Appearance",
            section: String(localized: "Background"),
            icon: "rectangle.fill"
        ),
        SettingsSearchItem(
            id: "appearance.previewShadow",
            title: String(localized: "Show shadow beneath previews"),
            description: String(localized: "Casts a soft shadow around preview panels so their edges stay visible over light backgrounds."),
            keywords: ["shadow", "depth", "drop shadow", "edge", "contrast", "size", "opacity"],
            tab: "Appearance",
            section: String(localized: "Background"),
            icon: "shadow"
        ),
        // Window Background
        SettingsSearchItem(
            id: "appearance.hoverHighlightColor",
            title: String(localized: "Custom Hover Highlight Color"),
            keywords: ["hover", "highlight", "color", "accent", "selection"],
            tab: "Appearance",
            section: String(localized: "Window Background"),
            icon: "paintbrush"
        ),
        SettingsSearchItem(
            id: "appearance.selectionOpacity",
            title: String(localized: "Background Opacity"),
            description: String(localized: "Controls the opacity of the selection highlight background."),
            keywords: ["selection", "opacity", "highlight"],
            tab: "Appearance",
            section: String(localized: "Window Background"),
            icon: "circle.lefthalf.filled"
        ),
        SettingsSearchItem(
            id: "appearance.customBackgroundColor",
            title: String(localized: "Custom Background Color"),
            description: String(localized: "Override the default blurred background with a solid custom color."),
            keywords: ["background", "color", "custom", "solid"],
            tab: "Appearance",
            section: String(localized: "Dock Preview Transparency"),
            icon: "paintbrush.fill"
        ),
        // Color Customization
        SettingsSearchItem(
            id: "appearance.gradientColors",
            title: String(localized: "Highlight Gradient Colors"),
            keywords: ["gradient", "color", "palette", "rainbow"],
            tab: "Appearance",
            section: String(localized: "Color Customization"),
            icon: "paintpalette"
        ),
        SettingsSearchItem(
            id: "appearance.gradientSpeed",
            title: String(localized: "Animation speed"),
            keywords: ["gradient", "animation", "speed"],
            tab: "Appearance",
            section: String(localized: "Color Customization"),
            icon: "hare"
        ),
        SettingsSearchItem(
            id: "appearance.gradientBlur",
            title: String(localized: "Blur amount"),
            keywords: ["gradient", "blur", "amount"],
            tab: "Appearance",
            section: String(localized: "Color Customization"),
            icon: "aqi.medium"
        ),
        // Dock Preview Appearance
        SettingsSearchItem(
            id: "appearance.dockAppHeader",
            title: String(localized: "App Header Style"),
            description: String(localized: "Show the app name and icon above dock previews. Shared with widget headers."),
            keywords: ["app", "header", "name", "icon", "style", "shadowed", "popover", "dock"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "text.below.photo"
        ),
        SettingsSearchItem(
            id: "appearance.dockControlPosition",
            title: String(localized: "Position Dock Preview Controls"),
            keywords: ["position", "controls", "toolbar", "dock"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "rectangle.topthird.inset.filled"
        ),
        SettingsSearchItem(
            id: "appearance.dockWindowTitle",
            title: String(localized: "Window Title"),
            description: String(localized: "Show window title in dock previews."),
            keywords: ["title", "window", "dock", "show", "visibility", "hover", "always"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "textformat.abc"
        ),
        SettingsSearchItem(
            id: "appearance.dockDisableTitleStyling",
            title: String(localized: "Disable dock styling on window titles"),
            description: String(localized: "Removes the pill-shaped background styling from window titles in dock previews for a cleaner look."),
            keywords: ["styling", "pill", "title", "dock"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "textformat.abc.dottedunderline"
        ),
        SettingsSearchItem(
            id: "appearance.dockWindowTitleFontSize",
            title: String(localized: "Window Title Font Size"),
            keywords: ["font", "size", "title", "dock"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "textformat.size"
        ),
        SettingsSearchItem(
            id: "appearance.dockDisableTrafficLightStyling",
            title: String(localized: "Disable dock styling on traffic light buttons"),
            description: String(localized: "Removes the pill-shaped background styling from traffic light buttons in dock previews for a cleaner look."),
            keywords: ["traffic light", "styling", "pill", "dock"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "minus.circle"
        ),
        SettingsSearchItem(
            id: "appearance.dockMassActionButtons",
            title: String(localized: "Show Close All and Minimize All buttons"),
            description: String(localized: "Displays Close All and Minimize All buttons when hovering the app icon in dock previews."),
            keywords: ["close all", "minimize all", "mass", "buttons"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "xmark.circle"
        ),
        SettingsSearchItem(
            id: "appearance.dockEmbedControls",
            title: String(localized: "Embed controls in preview frames"),
            description: String(localized: "Places traffic light buttons and window titles directly inside the dock preview frames for a more compact and minimal appearance."),
            keywords: ["embed", "controls", "frame", "dock"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "rectangle.inset.filled"
        ),
        SettingsSearchItem(
            id: "appearance.dockMaxRows",
            title: String(localized: "Max Rows (Bottom Dock)"),
            description: String(localized: "Controls how many rows of windows are shown in dock previews."),
            keywords: ["rows", "layout", "dock", "grid"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "rectangle.grid.1x2"
        ),
        SettingsSearchItem(
            id: "appearance.dockMaxColumns",
            title: String(localized: "Max Columns (Left/Right Dock)"),
            description: String(localized: "Controls how many columns of windows are shown in dock previews."),
            keywords: ["columns", "layout", "dock", "grid"],
            tab: "DockPreviews",
            section: String(localized: "Dock Preview Appearance"),
            icon: "rectangle.grid.2x1"
        ),
        // Window Switcher Appearance
        SettingsSearchItem(
            id: "appearance.switcherShowAppHeader",
            title: String(localized: "Show App Header"),
            description: String(localized: "Show app header in the window switcher."),
            keywords: ["app", "header", "name", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "textformat"
        ),
        SettingsSearchItem(
            id: "appearance.switcherShowAppName",
            title: String(localized: "Show App Name"),
            description: String(localized: "When off, the app name only appears for windows without a visible title."),
            keywords: ["app", "name", "header", "hide", "title", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "textformat"
        ),
        SettingsSearchItem(
            id: "appearance.switcherAppIconSize",
            title: String(localized: "App Icon Size"),
            keywords: ["app", "icon", "size", "header", "switcher", "title"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "app"
        ),
        SettingsSearchItem(
            id: "appearance.switcherControlPosition",
            title: String(localized: "Position Window Controls"),
            description: String(localized: "Position of window controls in the switcher."),
            keywords: ["position", "controls", "toolbar", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "rectangle.topthird.inset.filled"
        ),
        SettingsSearchItem(
            id: "appearance.switcherTrafficLightVisibility",
            title: String(localized: "Visibility"),
            description: String(localized: "Controls when traffic light buttons appear in the window switcher."),
            keywords: ["traffic light", "visibility", "switcher", "buttons"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "eye"
        ),
        SettingsSearchItem(
            id: "appearance.switcherMonochrome",
            title: String(localized: "Use Monochrome Colors"),
            keywords: ["monochrome", "gray", "traffic light", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "circle.fill"
        ),
        SettingsSearchItem(
            id: "appearance.switcherDisableTrafficLightStyling",
            title: String(localized: "Disable dock styling on traffic light buttons"),
            description: String(localized: "Removes the pill-shaped background styling from traffic light buttons."),
            keywords: ["traffic light", "styling", "pill", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "minus.circle"
        ),
        SettingsSearchItem(
            id: "appearance.switcherWindowTitle",
            title: String(localized: "Window Title"),
            description: String(localized: "Show window title in the window switcher."),
            keywords: ["title", "window", "switcher", "show", "visibility", "hover", "always"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "textformat.abc"
        ),
        SettingsSearchItem(
            id: "appearance.switcherScrollDirection",
            title: String(localized: "Scroll Direction"),
            keywords: ["scroll", "direction", "horizontal", "vertical", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "appearance.switcherEmbedControls",
            title: String(localized: "Embed controls in preview frames"),
            description: String(localized: "Places traffic light buttons and window titles directly inside the window switcher preview frames."),
            keywords: ["embed", "controls", "frame", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "rectangle.inset.filled"
        ),
        SettingsSearchItem(
            id: "appearance.switcherMaxRows",
            title: String(localized: "Max Rows"),
            description: String(localized: "Controls how many rows of windows are shown in the window switcher."),
            keywords: ["rows", "columns", "layout", "grid", "switcher"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "rectangle.grid.1x2"
        ),
        SettingsSearchItem(
            id: "appearance.switcherIgnoreScreenLimit",
            title: String(localized: "Ignore screen size limit"),
            description: String(localized: "Allow columns/rows to exceed what fits on screen."),
            keywords: ["screen", "limit", "overflow", "exceed"],
            tab: "WindowSwitcher",
            section: String(localized: "Window Switcher Appearance"),
            icon: "arrow.up.left.and.arrow.down.right"
        ),
        // Cmd+Tab Appearance
        SettingsSearchItem(
            id: "appearance.cmdTabAppHeader",
            title: String(localized: "App Header Style"),
            description: String(localized: "Show app header in Cmd+Tab overlay."),
            keywords: ["app", "header", "name", "icon", "style", "shadowed", "popover", "cmd tab"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "text.below.photo"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabControlPosition",
            title: String(localized: "Position Window Controls"),
            description: String(localized: "Position of window controls in Cmd+Tab overlay."),
            keywords: ["position", "controls", "toolbar", "cmd tab"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "rectangle.topthird.inset.filled"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabWindowTitle",
            title: String(localized: "Window Title"),
            description: String(localized: "Show window title in Cmd+Tab overlay."),
            keywords: ["title", "window", "cmd tab", "show", "visibility", "hover", "always"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "textformat.abc"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabDisableTitleStyling",
            title: String(localized: "Disable dock styling on window titles"),
            description: String(localized: "Removes the pill-shaped background styling from window titles."),
            keywords: ["styling", "pill", "title", "cmd tab"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "textformat.abc.dottedunderline"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabTrafficLightVisibility",
            title: String(localized: "Visibility"),
            description: String(localized: "Controls when traffic light buttons appear in Cmd+Tab overlay."),
            keywords: ["traffic light", "visibility", "cmd tab", "buttons"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "eye"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabMonochrome",
            title: String(localized: "Use Monochrome Colors"),
            keywords: ["monochrome", "gray", "traffic light", "cmd tab"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "circle.fill"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabDisableTrafficLightStyling",
            title: String(localized: "Disable dock styling on traffic light buttons"),
            description: String(localized: "Removes the pill-shaped background styling from traffic light buttons."),
            keywords: ["traffic light", "styling", "pill", "cmd tab"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "minus.circle"
        ),
        SettingsSearchItem(
            id: "appearance.cmdTabEmbedControls",
            title: String(localized: "Embed controls in preview frames"),
            description: String(localized: "Places traffic light buttons and window titles directly inside the preview frames."),
            keywords: ["embed", "controls", "frame", "cmd tab"],
            tab: "CmdTab",
            section: String(localized: "Cmd+Tab Appearance"),
            icon: "rectangle.inset.filled"
        ),
    ]

    private static let glassItems: [SettingsSearchItem] = {
        if #available(macOS 26.0, *), LiquidGlass.usesModernPipeline {
            return [
                SettingsSearchItem(
                    id: "appearance.glassOpacity",
                    title: String(localized: "Opacity"),
                    description: String(localized: "Adjusts how much of the screen shows through the Liquid Glass background."),
                    keywords: ["glass", "opacity", "liquid", "clear", "opaque", "transparency"],
                    tab: "Appearance",
                    section: String(localized: "Background"),
                    icon: "circle.lefthalf.filled"
                ),
                SettingsSearchItem(
                    id: "appearance.glassRefraction",
                    title: String(localized: "Refraction"),
                    description: String(localized: "Bends the background at the edges and adds a bright rim. Turn off for softer frosted glass that is easier to read over busy backgrounds."),
                    keywords: ["glass", "refraction", "liquid", "rim", "lens", "frosted"],
                    tab: "Appearance",
                    section: String(localized: "Background"),
                    icon: "sparkles"
                ),
            ]
        }
        return [
            SettingsSearchItem(
                id: "appearance.glassTuning",
                title: String(localized: "Glass Tuning"),
                description: String(localized: "Fine-tune opacity, blur, saturation, tint, and border for glass background style."),
                keywords: ["glass", "opacity", "blur", "saturation", "tint", "border", "tuning", "variant"],
                tab: "Appearance",
                section: String(localized: "Background"),
                icon: "slider.horizontal.3"
            ),
            SettingsSearchItem(
                id: "appearance.glassVariant",
                title: String(localized: "Glass Variant"),
                description: String(localized: "Selects the liquid glass material variant used for the background."),
                keywords: ["glass", "variant", "liquid", "material", "style", "look"],
                tab: "Appearance",
                section: String(localized: "Background"),
                icon: "sparkles"
            ),
        ]
    }()

    // MARK: - Keybinds

    private static let keybindItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "gestures.middleClick",
            title: String(localized: "Middle Click"),
            description: String(localized: "Action performed when middle-clicking on a window preview."),
            keywords: ["middle", "click", "mouse", "button", "open", "activate", "window", "app"],
            tab: "Gestures",
            section: String(localized: "Mouse Actions"),
            icon: "computermouse"
        ),
        SettingsSearchItem(
            id: "gestures.cmdShortcuts",
            title: String(localized: "Window Preview Keyboard Shortcuts"),
            description: String(localized: "Hold Cmd, or the window switcher's modifier while the switcher is open, and press a key to act on the selected window preview. Cmd+Tab enhancement mode uses Cmd only."),
            keywords: ["shortcut", "cmd", "option", "alt", "modifier", "keyboard", "hotkey", "close", "minimize", "quit", "hide"],
            tab: "Keybinds",
            section: String(localized: "Window Preview Keyboard Shortcuts"),
            icon: "command"
        ),
        SettingsSearchItem(
            id: "gestures.switcherKeybind",
            title: String(localized: "Window Switcher Shortcuts"),
            keywords: ["keybind", "shortcut", "alt tab", "switcher", "initializer", "modifier", "combination", "control", "option", "command"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "keyboard"
        ),
        SettingsSearchItem(
            id: "gestures.vimMotions",
            title: String(localized: "Enable Vim Motions"),
            description: String(localized: "Use H/J/K/L keys to navigate left/down/up/right in the window switcher. Disabled while search is focused."),
            keywords: ["vim", "hjkl", "navigation"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "character.textbox"
        ),
        SettingsSearchItem(
            id: "gestures.arrowPassthrough",
            title: String(localized: "Pass Arrow Keys Through to System"),
            description: String(localized: "When enabled, Ctrl+Arrow keys will be passed through to the system instead of navigating the switcher. Useful for Spaces switching."),
            keywords: ["arrow", "passthrough", "spaces", "ctrl"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "arrow.left.arrow.right"
        ),
        SettingsSearchItem(
            id: "gestures.backwardKey",
            title: String(localized: "Backward Key"),
            description: String(localized: "The key used to navigate backward in the window switcher."),
            keywords: ["backward", "key", "navigate", "back"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "arrow.left"
        ),
        SettingsSearchItem(
            id: "gestures.requireShiftTab",
            title: String(localized: "Require \u{21E7}+Tab to go back in Switcher"),
            keywords: ["shift", "tab", "back", "require"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "arrow.uturn.backward"
        ),
        SettingsSearchItem(
            id: "gestures.selectionKey",
            title: String(localized: "Selection Key"),
            description: String(localized: "The key used to select and bring to front the highlighted window in the switcher."),
            keywords: ["selection", "key", "enter", "return", "select"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "return"
        ),
        SettingsSearchItem(
            id: "gestures.alternateShortcut",
            title: String(localized: "Alternate Shortcuts"),
            description: String(localized: "Additional trigger keys, each with its own modifier if desired, invoking the switcher with a different filter mode."),
            keywords: ["alternate", "shortcut", "shortcuts", "multiple", "trigger", "mode", "modifier", "escape"],
            tab: "Keybinds",
            section: String(localized: "Alternate Shortcuts"),
            icon: "keyboard"
        ),
        SettingsSearchItem(
            id: "gestures.searchTriggerKey",
            title: String(localized: "Search Trigger Key"),
            description: String(localized: "The key that activates search while the window switcher is open."),
            keywords: ["search", "trigger", "key", "activate"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "magnifyingglass"
        ),
        SettingsSearchItem(
            id: "gestures.fullscreenBlacklist",
            title: String(localized: "Fullscreen App Blacklist"),
            description: String(localized: "Apps in this list will not respond to window switcher shortcuts when in fullscreen mode."),
            keywords: ["fullscreen", "blacklist", "exclude", "app"],
            tab: "Keybinds",
            section: String(localized: "Window Switcher Shortcuts"),
            icon: "app.badge.checkmark"
        ),
        SettingsSearchItem(
            id: "gestures.blacklistOutsideFullscreen",
            title: String(localized: "Apply blacklist even when apps are not in fullscreen"),
            description: String(localized: "Useful for virtual machines and remote desktops, so they receive the shortcuts instead."),
            keywords: ["fullscreen", "blacklist", "windowed", "exclude", "app", "vm", "virtual", "remote"],
            tab: "Keybinds",
            section: String(localized: "Fullscreen App Blacklist"),
            icon: "macwindow"
        ),
    ]

    // MARK: - Filters

    private static let filtersItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "filters.appDirectories",
            title: String(localized: "Custom Application Directories"),
            description: String(localized: "Add additional directories to scan for applications. This is useful if you keep apps outside standard locations."),
            keywords: ["directory", "folder", "path", "scan"],
            tab: "Filters",
            section: String(localized: "Custom Application Directories"),
            icon: "folder"
        ),
        SettingsSearchItem(
            id: "filters.appFilters",
            title: String(localized: "Application Filters"),
            description: String(localized: "Hide specific applications from DockDoor previews."),
            keywords: ["blacklist", "hide", "exclude", "app", "block"],
            tab: "Filters",
            section: String(localized: "Application Filters"),
            icon: "app.badge.checkmark"
        ),
        SettingsSearchItem(
            id: "filters.windowTitle",
            title: String(localized: "Window Title Filters"),
            description: String(localized: "Exclude windows from capture by filtering specific text in their titles (case-insensitive)."),
            keywords: ["title", "filter", "exclude", "text"],
            tab: "Filters",
            section: String(localized: "Window Title Filters"),
            icon: "textformat"
        ),
        SettingsSearchItem(
            id: "filters.widgetApps",
            title: String(localized: "Widget App Filters"),
            description: String(localized: "Disable dock hover widgets for selected apps while keeping their regular previews. Useful for browsers that expose media sessions like YouTube."),
            keywords: ["widget", "disable", "media", "youtube"],
            tab: "Filters",
            section: String(localized: "Widget App Filters"),
            icon: "square.grid.2x2"
        ),
    ]

    // MARK: - Widgets

    private static let widgetItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "widgets.enable",
            title: String(localized: "Enable widget controls on Dock hover"),
            keywords: ["widget", "controls", "dock", "hover"],
            tab: "Widgets",
            section: String(localized: "Widget Controls"),
            icon: "square.grid.2x2"
        ),
        SettingsSearchItem(
            id: "widgets.media",
            title: String(localized: "Media controls"),
            description: String(localized: "Show now playing controls when hovering the active media source's Dock icon. Works with any app."),
            keywords: ["media", "music", "now playing", "controls"],
            tab: "Widgets",
            section: String(localized: "Widget Controls"),
            icon: "play.circle"
        ),
        SettingsSearchItem(
            id: "widgets.calendar",
            title: String(localized: "Calendar widget"),
            description: String(localized: "Show your events when hovering the Calendar Dock icon."),
            keywords: ["calendar", "events", "today", "schedule"],
            tab: "Widgets",
            section: String(localized: "Widget Controls"),
            icon: "calendar"
        ),
        SettingsSearchItem(
            id: "widgets.calendarRange",
            title: String(localized: "Events to show:"),
            description: String(localized: "Upcoming shows the next 10 events within two weeks."),
            keywords: ["calendar", "events", "today", "upcoming", "next", "tomorrow", "appointments"],
            tab: "Widgets",
            section: String(localized: "Widget Controls"),
            icon: "calendar.badge.clock"
        ),
        SettingsSearchItem(
            id: "widgets.embedded",
            title: String(localized: "Show widget controls alongside window previews"),
            description: String(localized: "Keeps window previews visible when widget controls are shown."),
            keywords: ["embed", "inline", "alongside", "previews"],
            tab: "Widgets",
            section: String(localized: "Display"),
            icon: "rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "widgets.fullSize",
            title: String(localized: "Use full-size controls when all windows are minimized or hidden"),
            keywords: ["full", "size", "big", "large", "minimized", "hidden"],
            tab: "Widgets",
            section: String(localized: "Display"),
            icon: "rectangle.expand.vertical"
        ),
        SettingsSearchItem(
            id: "widgets.scrollBehavior",
            title: String(localized: "Behavior:"),
            description: String(localized: "Controls what happens when you scroll on the media widget preview."),
            keywords: ["scroll", "media", "volume", "track"],
            tab: "Widgets",
            section: String(localized: "Media Widget Scroll"),
            icon: "arrow.up.and.down"
        ),
        SettingsSearchItem(
            id: "widgets.detectionMode",
            title: String(localized: "Detection mode:"),
            keywords: ["detection", "mode", "media", "source"],
            tab: "Widgets",
            section: String(localized: "Widget Controls"),
            icon: "antenna.radiowaves.left.and.right"
        ),
        SettingsSearchItem(
            id: "widgets.scrollDirection",
            title: String(localized: "Direction:"),
            description: String(localized: "Horizontal scrolling may interfere with dock preview gestures."),
            keywords: ["scroll", "direction", "horizontal", "vertical", "media"],
            tab: "Widgets",
            section: String(localized: "Media Widget Scroll"),
            icon: "arrow.left.and.right"
        ),
        SettingsSearchItem(
            id: "widgets.folder",
            title: String(localized: "Show folder contents on hover"),
            description: String(localized: "Preview a folder's contents when hovering it in the Dock."),
            keywords: ["folder", "directory", "dock", "hover", "files", "widget"],
            tab: "Widgets",
            section: String(localized: "Folder Previews"),
            icon: "folder"
        ),
        SettingsSearchItem(
            id: "widgets.folderSort",
            title: String(localized: "Default sort:"),
            keywords: ["folder", "sort", "order", "name", "date", "kind", "size"],
            tab: "Widgets",
            section: String(localized: "Folder Previews"),
            icon: "arrow.up.arrow.down"
        ),
        SettingsSearchItem(
            id: "widgets.folderSortDirection",
            title: String(localized: "Sort descending by default"),
            keywords: ["folder", "sort", "descending", "ascending", "direction"],
            tab: "Widgets",
            section: String(localized: "Folder Previews"),
            icon: "arrow.down"
        ),
        SettingsSearchItem(
            id: "widgets.folderRememberSort",
            title: String(localized: "Remember sorting per folder"),
            keywords: ["folder", "sort", "remember", "per", "directory"],
            tab: "Widgets",
            section: String(localized: "Folder Previews"),
            icon: "folder.badge.gearshape"
        ),
        SettingsSearchItem(
            id: "widgets.folderHiddenFiles",
            title: String(localized: "Show hidden files"),
            keywords: ["folder", "hidden", "dotfiles", "files"],
            tab: "Widgets",
            section: String(localized: "Folder Previews"),
            icon: "eye"
        ),
    ]

    private static let pinningItems: [SettingsSearchItem] = {
        guard #available(macOS 15.0, *) else { return [] }
        return [
            SettingsSearchItem(
                id: "widgets.pinning",
                title: String(localized: "Allow pinning controls to screen"),
                description: String(localized: "Right-click a media or calendar widget to pin it."),
                keywords: ["pin", "stick", "float", "always"],
                tab: "Widgets",
                section: String(localized: "Display"),
                icon: "pin"
            ),
        ]
    }()

    // MARK: - Advanced

    private static let advancedItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "advanced.openDelay",
            title: String(localized: "Preview Window Open Delay"),
            keywords: ["delay", "open", "hover", "timer"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "timer"
        ),
        SettingsSearchItem(
            id: "advanced.delayOnlyInitial",
            title: String(localized: "Only use delay for initial window opening"),
            description: String(localized: "Switching between dock icons while a preview is already open will show previews instantly."),
            keywords: ["delay", "initial", "instant"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "bolt"
        ),
        SettingsSearchItem(
            id: "advanced.fadeOut",
            title: String(localized: "Preview Window Fade Out Duration"),
            keywords: ["fade", "duration", "close", "animation"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "rectangle.portrait.and.arrow.right"
        ),
        SettingsSearchItem(
            id: "advanced.inactivity",
            title: String(localized: "Preview Window Inactivity Timer"),
            keywords: ["inactivity", "timeout", "idle", "timer"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "clock"
        ),
        SettingsSearchItem(
            id: "advanced.debounce",
            title: String(localized: "Window Processing Debounce Interval"),
            keywords: ["debounce", "processing", "performance"],
            tab: "Advanced",
            section: String(localized: "Performance Tuning"),
            icon: "gauge.with.dots.needle.bottom.50percent"
        ),
        SettingsSearchItem(
            id: "advanced.anchorPosition",
            title: String(localized: "Anchor preview to initial dock icon position"),
            description: String(localized: "Keeps the preview pinned where the dock icon was when first hovered, preventing it from jumping when the dock auto-hides."),
            keywords: ["anchor", "pin", "position", "auto-hide"],
            tab: "Advanced",
            section: String(localized: "Performance Tuning"),
            icon: "pin.circle"
        ),
        SettingsSearchItem(
            id: "advanced.preventDockHide",
            title: String(localized: "Prevent dock from hiding during previews"),
            keywords: ["dock", "hide", "auto-hide", "prevent"],
            tab: "Advanced",
            section: String(localized: "Performance Tuning"),
            icon: "dock.rectangle"
        ),
        SettingsSearchItem(
            id: "advanced.raisedLevel",
            title: String(localized: "Show preview above app labels"),
            keywords: ["above", "level", "layer", "z-index", "raised"],
            tab: "Advanced",
            section: String(localized: "Performance Tuning"),
            icon: "square.3.layers.3d.top.filled"
        ),
        SettingsSearchItem(
            id: "advanced.smallWindows",
            title: String(localized: "Show small windows (under 100px)"),
            description: String(localized: "Includes small windows like Finder's copy progress dialog in previews."),
            keywords: ["small", "tiny", "100px", "filter"],
            tab: "Advanced",
            section: String(localized: "Performance Tuning"),
            icon: "rectangle.arrowtriangle.2.inward"
        ),
        SettingsSearchItem(
            id: "advanced.preventReentry",
            title: String(localized: "Prevent preview reappearance during fade-out"),
            description: String(localized: "Moving the mouse back over the preview during fade-out will not reactivate it."),
            keywords: ["reentry", "fade", "reappear", "prevent"],
            tab: "DockPreviews",
            section: String(localized: "Dock Interaction"),
            icon: "arrow.uturn.backward"
        ),
        SettingsSearchItem(
            id: "advanced.openNewWindow",
            title: String(localized: "Open a new window when clicking windowless apps"),
            description: String(localized: "Automatically sends ⌘N to open a new window when activating an app with no windows."),
            keywords: ["windowless", "new window", "open", "cmd+n"],
            tab: "Advanced",
            section: String(localized: "Performance Tuning"),
            icon: "plus.rectangle.on.rectangle"
        ),
        SettingsSearchItem(
            id: "advanced.captureQuality",
            title: String(localized: "Window Image Capture Quality"),
            keywords: ["quality", "capture", "resolution", "image"],
            tab: "Advanced",
            section: String(localized: "Preview Quality"),
            icon: "photo"
        ),
        SettingsSearchItem(
            id: "advanced.cacheLifespan",
            title: String(localized: "Window Image Cache Lifespan"),
            keywords: ["cache", "lifespan", "refresh", "stale"],
            tab: "Advanced",
            section: String(localized: "Preview Quality"),
            icon: "clock.arrow.circlepath"
        ),
        SettingsSearchItem(
            id: "advanced.imageScale",
            title: String(localized: "Window Image Resolution Scale (1=Best)"),
            keywords: ["scale", "resolution", "retina", "quality"],
            tab: "Advanced",
            section: String(localized: "Preview Quality"),
            icon: "arrow.up.left.and.arrow.down.right"
        ),
        SettingsSearchItem(
            id: "advanced.livePreview",
            title: String(localized: "Enable Live Preview (Video)"),
            description: String(localized: "Window previews show live video instead of static screenshots. Uses ScreenCaptureKit for real-time capture."),
            keywords: ["live", "video", "stream", "real-time", "screen capture"],
            tab: "Advanced",
            section: String(localized: "Live Preview"),
            icon: "video"
        ),
        SettingsSearchItem(
            id: "advanced.livePreviewDock",
            title: String(localized: "Enable for Dock Preview"),
            keywords: ["live", "dock", "video"],
            tab: "Advanced",
            section: String(localized: "Dock Live Preview"),
            icon: "video"
        ),
        SettingsSearchItem(
            id: "advanced.livePreviewSwitcher",
            title: String(localized: "Enable for Window Switcher"),
            keywords: ["live", "switcher", "video"],
            tab: "Advanced",
            section: String(localized: "Switcher Live Preview"),
            icon: "video"
        ),
        SettingsSearchItem(
            id: "advanced.streamKeepAlive",
            title: String(localized: "Stream Keep-Alive Duration"),
            description: String(localized: "How long to keep video streams active after closing preview. Longer duration means faster reopening but uses more resources."),
            keywords: ["keep alive", "stream", "duration", "resource"],
            tab: "Advanced",
            section: String(localized: "Stream Management"),
            icon: "waveform.path"
        ),
    ]

    // MARK: - Support

    private static let supportItems: [SettingsSearchItem] = [
        SettingsSearchItem(
            id: "support.accessibility",
            title: SystemPreferencesHelper.accessibilityName,
            description: String(localized: "Required for dock hover detection and window switcher hotkeys"),
            keywords: ["permission", "accessibility", "grant", "axui", "device control", "data access", "protection", "override"],
            tab: "Support",
            section: String(localized: "Permissions"),
            icon: "accessibility"
        ),
        SettingsSearchItem(
            id: "support.screenRecording",
            title: SystemPreferencesHelper.screenRecordingName,
            description: String(localized: "Required for capturing window previews. Without this, only compact list view is available."),
            keywords: ["permission", "screen", "recording", "capture", "grant"],
            tab: "Support",
            section: String(localized: "Permissions"),
            icon: "record.circle"
        ),
        SettingsSearchItem(
            id: "support.updateChannel",
            title: String(localized: "Update Channel"),
            description: String(localized: "Choose between stable releases and beta versions"),
            keywords: ["update", "channel", "beta", "stable", "release"],
            tab: "Support",
            section: String(localized: "Updates"),
            icon: "arrow.triangle.branch"
        ),
        SettingsSearchItem(
            id: "support.checkForUpdates",
            title: String(localized: "Check for Updates"),
            keywords: ["update", "check", "new version"],
            tab: "Support",
            section: String(localized: "Updates"),
            icon: "arrow.triangle.2.circlepath"
        ),
        SettingsSearchItem(
            id: "support.automaticUpdates",
            title: String(localized: "Automatic Updates"),
            description: String(localized: "Automatically check for updates in the background"),
            keywords: ["update", "automatic", "background", "check"],
            tab: "Support",
            section: String(localized: "Updates"),
            icon: "clock.arrow.2.circlepath"
        ),
        SettingsSearchItem(
            id: "support.debugLogging",
            title: String(localized: "Debug Logging"),
            description: String(localized: "Capture performance metrics for troubleshooting"),
            keywords: ["debug", "log", "logging", "performance", "troubleshoot"],
            tab: "Support",
            section: String(localized: "Updates"),
            icon: "ant.fill"
        ),
    ]
}
