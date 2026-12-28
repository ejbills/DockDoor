import CoreGraphics
@testable import DockDoor
import Testing

struct WindowCaptureTests {
    private let window = CGRect(x: 260, y: 298, width: 600, height: 452)

    @Test func detectsStripThumbnails() {
        #expect(WindowUtil.isTransformedByStageManager(listedFrame: CGRect(x: 15, y: 290, width: 86, height: 102), realFrame: window))
    }

    @Test func detectsWindowsStillAnimatingOntoTheStage() {
        #expect(WindowUtil.isTransformedByStageManager(listedFrame: CGRect(x: 252, y: 311, width: 573, height: 437), realFrame: window))
        #expect(WindowUtil.isTransformedByStageManager(listedFrame: CGRect(x: 259, y: 297, width: 601, height: 453), realFrame: window))
        #expect(WindowUtil.isTransformedByStageManager(listedFrame: CGRect(x: 259, y: 298, width: 600, height: 452), realFrame: window))
    }

    @Test func ignoresWindowsAtTheirRealFrame() {
        #expect(!WindowUtil.isTransformedByStageManager(listedFrame: window, realFrame: window))
        #expect(!WindowUtil.isTransformedByStageManager(listedFrame: window, realFrame: CGRect(x: 260.5, y: 298.5, width: 599, height: 451)))
    }
}
