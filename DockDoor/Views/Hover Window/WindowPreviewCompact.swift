import Defaults
import SwiftUI

struct WindowPreviewCompact: View, Equatable {
    let windowInfo: WindowInfo
    let index: Int
    let dockPosition: DockPosition
    let bestGuessMonitor: NSScreen
    let width: CGFloat
    let handleWindowAction: (WindowAction) -> Void
    let isSelected: Bool
    let windowSwitcherActive: Bool
    let mockPreviewActive: Bool
    let onTap: (() -> Void)?
    let onHoverIndexChange: ((Int?, CGPoint?) -> Void)?
    var appearance: PreviewAppearanceSettings
    let backgroundAppearance: BackgroundAppearance
    let focusedWindowID: CGWindowID?
    var spaceNumber: Int? = nil

    @State private var isHovering = false
    @State private var hoverAction = PreviewHoverActionController()

    private var isHighlighted: Bool {
        isSelected || (!windowSwitcherActive && isHovering)
    }

    static func == (l: Self, r: Self) -> Bool {
        l.index == r.index && l.isSelected == r.isSelected
            && l.width == r.width
            && l.windowSwitcherActive == r.windowSwitcherActive
            && l.appearance == r.appearance
            && l.windowInfo.viewSnapshot == r.windowInfo.viewSnapshot
            && l.backgroundAppearance == r.backgroundAppearance
            && l.focusedWindowID == r.focusedWindowID
            && l.spaceNumber == r.spaceNumber
    }

    /// Checks if this window is the currently active (focused) window on the system and adds a border if so.
    private var isActiveWindow: Bool {
        guard appearance.showActiveWindowBorder else { return false }
        guard windowInfo.app.isActive else { return false }
        return windowInfo.id == focusedWindowID
    }

    private var appName: String {
        windowInfo.app.localizedName ?? "Unknown"
    }

    private var windowTitle: String? {
        let title = windowInfo.windowName ?? ""
        if title.allSatisfy(\.isWhitespace) || title == appName {
            return nil
        }
        return title
    }

    private var stateIndicator: String? {
        if windowInfo.isWindowlessApp {
            return String(localized: "No Open Windows", comment: "Label for running apps without any open windows in the window switcher")
        }
        guard appearance.showMinimizedHiddenLabels,
              appearance.trafficLightVisibility != .never
        else { return nil }
        if windowInfo.isMinimized {
            return String(localized: "Minimized", comment: "Window state badge")
        } else if windowInfo.isHidden {
            return String(localized: "Hidden", comment: "Window state badge")
        }
        return nil
    }

    private var shouldShowTrafficLightButtons: Bool {
        guard !appearance.compactModeHideTrafficLights else { return false }
        guard appearance.trafficLightVisibility != .never else { return false }

        if windowInfo.isWindowlessApp {
            return appearance.showWindowlessAppQuitButton
        }

        guard windowInfo.closeButton != nil else { return false }
        let distinguished = appearance.showMinimizedHiddenLabels && (windowInfo.isMinimized || windowInfo.isHidden)
        return appearance.showControlsOnMinimizedHidden || !distinguished
    }

    private var enabledTrafficLightButtons: Set<WindowAction> {
        windowInfo.isWindowlessApp ? [.quit] : appearance.enabledTrafficLightButtons
    }

    var body: some View {
        HStack(spacing: 10) {
            // App icon
            if !appearance.compactModeHideAppIcons {
                if let appIcon = windowInfo.app.icon {
                    Image(nsImage: appIcon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: appearance.compactModeItemSize.iconSize, height: appearance.compactModeItemSize.iconSize)
                } else {
                    Image(systemName: "app.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: appearance.compactModeItemSize.iconSize, height: appearance.compactModeItemSize.iconSize)
                        .foregroundStyle(.secondary)
                }
            }

            if appearance.showAppHeader {
                // Title content based on format
                VStack(alignment: .leading, spacing: 2) {
                    switch appearance.compactModeTitleFormat {
                    case .appNameAndTitle:
                        titleText(appName, isPrimary: true)
                        // Show state instead of window title when minimized/hidden
                        if let state = stateIndicator {
                            stateText(state)
                        } else if let title = windowTitle {
                            titleText(title, isPrimary: false)
                        }

                    case .titleOnly:
                        titleText(windowTitle ?? appName, isPrimary: true)
                        // Show state below the title
                        if let state = stateIndicator {
                            stateText(state)
                        }

                    case .appNameOnly:
                        titleText(appName, isPrimary: true)
                        // Show state below app name
                        if let state = stateIndicator {
                            stateText(state)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            if let spaceNumber {
                SpaceNumberBadge(
                    number: spaceNumber,
                    font: appearance.compactModeItemSize.secondaryFont,
                    backgroundAppearance: backgroundAppearance
                )
            }

            // Traffic light buttons
            if shouldShowTrafficLightButtons {
                TrafficLightButtons(
                    displayMode: appearance.trafficLightVisibility,
                    hoveringOverParentWindow: isSelected || isHovering,
                    onWindowAction: handleWindowAction,
                    pillStyling: !appearance.disableDockStyleTrafficLights,
                    mockPreviewActive: mockPreviewActive,
                    enabledButtons: enabledTrafficLightButtons,
                    useMonochrome: appearance.useMonochromeTrafficLights,
                    buttonScale: appearance.trafficLightButtonScale,
                    backgroundAppearance: backgroundAppearance
                )
            }
        }
        .padding(.vertical, 8)
        .padding(.leading, appearance.compactModeHideAppIcons ? 10 : 0)
        .frame(width: width, height: appearance.compactModeItemSize.rowHeight, alignment: .leading)
        .clipped()
        .background {
            let cornerRadius = appearance.radii.card

            if !appearance.hidePreviewCardBackground {
                BlurView(cornerRadius: cornerRadius, appearance: backgroundAppearance)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                    .borderedBackground(.primary.opacity(0.1), lineWidth: 1.75, cornerRadius: cornerRadius)
                    .padding(.horizontal, -CardRadius.innerPadding)
                    .overlay {
                        if isHighlighted {
                            let highlightColor = appearance.hoverHighlightColor ?? Color(nsColor: .controlAccentColor)
                            RoundedRectangle(cornerRadius: cornerRadius)
                                .fill(highlightColor.opacity(appearance.selectionOpacity))
                                .padding(.horizontal, -CardRadius.innerPadding)
                        }
                    }
                    .overlay {
                        if isActiveWindow {
                            RoundedRectangle(cornerRadius: cornerRadius)
                                .strokeBorder(appearance.activeAppIndicatorColor, lineWidth: 2.5)
                                .padding(.horizontal, -CardRadius.innerPadding)
                        }
                    }
            }

            // Selection border drawn outside the card-background branch so the
            // selected item stays visible when hidePreviewCardBackground is on.
            if isHighlighted {
                let highlightColor = appearance.hoverHighlightColor ?? Color(nsColor: .controlAccentColor)
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(highlightColor, lineWidth: 2.5)
                    .padding(.horizontal, -CardRadius.innerPadding)
            }
        }
        .opacity(isHighlighted ? 1.0 : appearance.unselectedContentOpacity)
        .padding(.horizontal, CardRadius.innerPadding)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            let setHoverState: (Bool) -> Void = { newState in
                if appearance.showAnimations {
                    withAnimation(.snappy(duration: 0.175)) { isHovering = newState }
                } else {
                    isHovering = newState
                }
            }

            switch phase {
            case let .active(location):
                if !isHovering {
                    setHoverState(true)
                    if !windowSwitcherActive { beginHoverAction() }
                }
                if windowSwitcherActive { onHoverIndexChange?(index, location) }
            case .ended:
                if windowSwitcherActive { onHoverIndexChange?(nil, nil) }
                if isHovering {
                    setHoverState(false)
                    hoverAction.cancel()
                }
            }
        }
        .windowPreviewInteractions(
            windowInfo: windowInfo,
            windowSwitcherActive: windowSwitcherActive,
            dockPosition: dockPosition,
            useCompactMode: true,
            handleWindowAction: { action in
                hoverAction.cancel()
                handleWindowAction(action)
            },
            onTap: {
                hoverAction.cancel()
                onTap?()
            }
        )
        .allowsHitTesting(!mockPreviewActive)
        .onDisappear {
            hoverAction.cancel()
        }
    }

    private func beginHoverAction() {
        guard !windowInfo.isWindowlessApp else { return }
        hoverAction.begin(appearance.previewHoverAction, after: appearance.tapEquivalentInterval, windowInfo: windowInfo, screen: bestGuessMonitor) {
            PreviewHoverActionController.activate(
                windowInfo,
                keepPreview: appearance.keepPreviewOnHoverActivation,
                handleWindowAction: handleWindowAction,
                onTap: onTap
            )
        }
    }

    @ViewBuilder
    private func titleText(_ text: String, isPrimary: Bool) -> some View {
        let font = isPrimary ? appearance.compactModeItemSize.primaryFont : appearance.compactModeItemSize.secondaryFont
        switch appearance.titleOverflowStyle {
        case .marquee:
            MarqueeText(text: text, startDelay: 1)
                .font(font)
                .foregroundStyle(isPrimary ? .primary : .secondary)
        case .truncateTail:
            Text(text).font(font).foregroundStyle(isPrimary ? .primary : .secondary)
                .lineLimit(1).truncationMode(.tail)
        case .truncateMiddle:
            Text(text).font(font).foregroundStyle(isPrimary ? .primary : .secondary)
                .lineLimit(1).truncationMode(.middle)
        case .truncateHead:
            Text(text).font(font).foregroundStyle(isPrimary ? .primary : .secondary)
                .lineLimit(1).truncationMode(.head)
        }
    }

    @ViewBuilder
    private func stateText(_ text: String) -> some View {
        Text(text)
            .font(appearance.compactModeItemSize.secondaryFont)
            .foregroundStyle(.secondary)
            .italic()
    }
}
