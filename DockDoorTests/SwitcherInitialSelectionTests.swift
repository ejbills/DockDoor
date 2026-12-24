@testable import DockDoor
import Testing

struct SwitcherInitialSelectionTests {
    @Test func existingSettingsMapToFirstAndSecond() {
        #expect(SwitcherInitialSelection(useClassicWindowOrdering: false, startOnLastWindowWhenOpeningBackward: false) == .first)
        #expect(SwitcherInitialSelection(useClassicWindowOrdering: true, startOnLastWindowWhenOpeningBackward: false) == .second)
    }

    @Test func newKeyEnablesSecondOrLast() {
        #expect(SwitcherInitialSelection(useClassicWindowOrdering: true, startOnLastWindowWhenOpeningBackward: true) == .secondOrLast)
    }

    @Test func newKeyWithoutClassicOrderingIsFirst() {
        #expect(SwitcherInitialSelection(useClassicWindowOrdering: false, startOnLastWindowWhenOpeningBackward: true) == .first)
    }

    @Test(arguments: SwitcherInitialSelection.allCases)
    func selectionRoundTripsThroughStoredKeys(selection: SwitcherInitialSelection) {
        let restored = SwitcherInitialSelection(
            useClassicWindowOrdering: selection.usesClassicWindowOrdering,
            startOnLastWindowWhenOpeningBackward: selection.startsOnLastWindowWhenOpeningBackward
        )
        #expect(restored == selection)
    }

    private func initialIndex(windowCount: Int, classic: Bool = true, backward: Bool = false, includesActiveWindow: Bool = true) -> Int {
        SwitcherInitialSelection.initialIndex(
            windowCount: windowCount,
            useClassicWindowOrdering: classic,
            startsOnLastWindow: backward,
            includesActiveWindow: includesActiveWindow
        )
    }

    @Test func classicOrderingSkipsTheActiveWindow() {
        #expect(initialIndex(windowCount: 4) == 1)
        #expect(initialIndex(windowCount: 4, classic: false) == 0)
    }

    @Test func listWithoutTheActiveWindowStartsOnTheFirstWindow() {
        #expect(initialIndex(windowCount: 4, includesActiveWindow: false) == 0)
        #expect(initialIndex(windowCount: 4, classic: false, includesActiveWindow: false) == 0)
    }

    @Test(arguments: [true, false])
    func openingBackwardStartsOnTheLastWindow(includesActiveWindow: Bool) {
        #expect(initialIndex(windowCount: 4, backward: true, includesActiveWindow: includesActiveWindow) == 3)
    }

    @Test func shortListsStayInBounds() {
        #expect(initialIndex(windowCount: 0) == -1)
        #expect(initialIndex(windowCount: 1) == 0)
        #expect(initialIndex(windowCount: 1, backward: true) == 0)
    }
}

struct SwitcherInvocationModeTests {
    @Test func excludeSettingAppliesOnlyToTheMainShortcut() {
        let excluding = SwitcherInvocationMode.allCases.filter { $0.excludesActiveApp(limitSetting: false, excludeSetting: true) }
        #expect(excluding == [.allWindows, .otherAppsOnly])
    }

    @Test func otherAppsModeIgnoresTheMainShortcutSettings() {
        let excluding = SwitcherInvocationMode.allCases.filter { $0.excludesActiveApp(limitSetting: true, excludeSetting: false) }
        #expect(excluding == [.otherAppsOnly])
    }

    @Test func limitSettingWinsWhenBothAreOn() {
        #expect(!SwitcherInvocationMode.allWindows.excludesActiveApp(limitSetting: true, excludeSetting: true))
    }
}
