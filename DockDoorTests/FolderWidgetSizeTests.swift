@testable import DockDoor
import Foundation
import Testing

struct FolderWidgetSizeTests {
    @Test(arguments: ["/", "/Users", "/Users/me", "/Users/me/Library", "/Users/me/Library/Containers/app", "/Users/me/Music", "/Users/me/Movies"])
    func skipsFoldersThatHoldSeparatelyProtectedData(path: String) {
        #expect(FolderWidgetLoader.sizingWouldPromptForAccess(path: path, home: "/Users/me"))
    }

    @Test(arguments: ["/Applications", "/Users/me/Downloads", "/Users/me/Documents/Work", "/Users/me/Movies/Clips", "/Users/me2", "/Volumes/Backup"])
    func measuresOrdinaryFolders(path: String) {
        #expect(!FolderWidgetLoader.sizingWouldPromptForAccess(path: path, home: "/Users/me"))
    }

    @Test func addsUpNestedAndHiddenFilesWithoutFollowingSymlinks() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let outside = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: outside)
        }
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Nested.app/Contents"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)

        let data = Data((0 ..< 65536).map { _ in UInt8.random(in: 0 ... 255) })
        try data.write(to: root.appendingPathComponent(".hidden"))
        try data.write(to: root.appendingPathComponent("Nested.app/Contents/file"))
        try data.write(to: outside.appendingPathComponent("file"))
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("link"), withDestinationURL: outside)

        #expect(await FolderWidgetLoader.totalSize(of: root) == 131_072)
    }

    @Test func missingFolderHasNoSize() async {
        #expect(await FolderWidgetLoader.totalSize(of: URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")) == nil)
    }
}
