import Defaults
import SwiftUI

struct CompactModeSection: View {
    @Default(.disableImagePreview) var disableImagePreview
    @Default(.compactModeTitleFormat) var compactModeTitleFormat
    @Default(.compactModeItemSize) var compactModeItemSize
    @Default(.compactModeWidth) var compactModeWidth
    @Default(.compactModeRowSpacing) var compactModeRowSpacing
    @Default(.compactModeHideAppIcons) var compactModeHideAppIcons
    @Default(.compactModeHideTrafficLights) var compactModeHideTrafficLights
    @Default(.windowSwitcherCompactThreshold) var windowSwitcherCompactThreshold
    @Default(.dockPreviewCompactThreshold) var dockPreviewCompactThreshold
    @Default(.cmdTabCompactThreshold) var cmdTabCompactThreshold

    let hasScreenRecordingPermission: Bool

    private var isCompactModeForced: Bool {
        disableImagePreview || !hasScreenRecordingPermission
    }

    private var matchesPreviewWidthBinding: Binding<Bool> {
        Binding(
            get: { compactModeWidth == 0 },
            set: { compactModeWidth = $0 ? 0 : Defaults[.previewWidth] }
        )
    }

    var body: some View {
        SettingsSection("Compact Mode (Titles Only)", footer: "Compact mode displays windows as a streamlined vertical list with app icons and titles.") {
            Toggle(isOn: Binding(
                get: { !hasScreenRecordingPermission || disableImagePreview },
                set: { disableImagePreview = $0 }
            )) {
                Text("Always use compact mode")
            }
            .settingsSearchTarget("appearance.compactMode")
            .disabled(!hasScreenRecordingPermission)

            if !hasScreenRecordingPermission {
                SettingsCallout(icon: "lock.fill", message: Text("Screen Recording permission is required for window thumbnails."))
            }
        }

        if !isCompactModeForced {
            SettingsSection("Window Threshold", footer: "Set a threshold to automatically switch to compact mode when an app has that many or more windows. Set to 0 to disable.") {
                compactThresholdSlider(
                    title: "Window Switcher",
                    value: $windowSwitcherCompactThreshold,
                    description: "Switch to compact list in window switcher when window count reaches threshold."
                )
                .settingsSearchTarget("appearance.compactThresholdSwitcher")

                compactThresholdSlider(
                    title: "Dock Previews",
                    value: $dockPreviewCompactThreshold,
                    description: "Switch to compact list in dock previews when window count reaches threshold."
                )
                .settingsSearchTarget("appearance.compactThresholdDock")

                compactThresholdSlider(
                    title: "Cmd+Tab Enhancement",
                    value: $cmdTabCompactThreshold,
                    description: "Switch to compact list in Cmd+Tab overlay when window count reaches threshold."
                )
                .settingsSearchTarget("appearance.compactThresholdCmdTab")
            }
        }

        SettingsSection("Compact list appearance") {
            Picker("Item Size", selection: $compactModeItemSize) {
                ForEach(CompactModeItemSize.allCases) { size in
                    Text(size.localizedName).tag(size)
                }
            }
            .settingsSearchTarget("appearance.compactItemSize")

            Toggle("Same width as previews", isOn: matchesPreviewWidthBinding)
                .settingsSearchTarget("appearance.compactWidth")

            if compactModeWidth > 0 {
                SettingsSliderRow(
                    title: "List Width",
                    value: $compactModeWidth,
                    range: 100 ... 800,
                    unit: " px",
                    step: 10
                )
            }

            SettingsSliderRow(
                title: "Row Spacing",
                value: $compactModeRowSpacing,
                range: 0 ... 20,
                defaultValue: 4,
                unit: " px"
            )
            .settingsSearchTarget("appearance.compactRowSpacing")

            Picker("Title Format", selection: $compactModeTitleFormat) {
                ForEach(CompactModeTitleFormat.allCases) { format in
                    Text(format.localizedName).tag(format)
                }
            }
            .settingsSearchTarget("appearance.compactTitleFormat")

            Toggle("Hide App Icons", isOn: $compactModeHideAppIcons)
                .settingsSearchTarget("appearance.compactHideAppIcons")
                .settingsAnnotation("Only affects Dock previews and the Cmd+Tab overlay, where every row belongs to the same app.")

            Toggle("Hide Traffic Lights", isOn: $compactModeHideTrafficLights)
                .settingsSearchTarget("appearance.hideTrafficLights")
                .settingsAnnotation("Hides the close, minimize, and other window control buttons in compact mode to provide more room for window titles.")
        }
    }

    private func compactThresholdSlider(title: String, value: Binding<Int>, description: String) -> some View {
        SettingsSliderRow(
            title: LocalizedStringKey(title),
            value: Binding(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = Int($0) }),
            range: 0 ... 10,
            valueText: { $0 == 0 ? String(localized: "Disabled") : String(localized: "\(Int($0))+ windows") }
        )
        .settingsAnnotation(LocalizedStringKey(description))
    }
}
