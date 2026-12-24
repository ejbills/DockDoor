import AppKit
import Defaults
import Foundation

struct FolderWidgetItem: Identifiable, Hashable {
    let url: URL
    let name: String
    let isDirectory: Bool
    let modifiedDate: Date
    let addedDate: Date
    let size: Int64
    let localizedKind: String

    var id: String { url.path }
}

enum FolderWidgetAccessState: Equatable {
    case loading
    case accessible([FolderWidgetItem])
    case permissionDenied
    case missing
    case failed
}

enum FolderWidgetLoader {
    static func loadItems(from url: URL, showHiddenFiles: Bool) async -> FolderWidgetAccessState {
        await Task.detached(priority: .userInitiated) {
            let fileManager = FileManager.default

            guard fileManager.fileExists(atPath: url.path) else {
                return .missing
            }

            let options: FileManager.DirectoryEnumerationOptions = showHiddenFiles ? [] : [.skipsHiddenFiles]

            do {
                let urls = try fileManager.contentsOfDirectory(
                    at: url,
                    includingPropertiesForKeys: [
                        .isDirectoryKey,
                        .contentModificationDateKey,
                        .addedToDirectoryDateKey,
                        .fileSizeKey,
                        .totalFileAllocatedSizeKey,
                        .localizedTypeDescriptionKey,
                    ],
                    options: options
                )

                let items = urls.compactMap { itemURL -> FolderWidgetItem? in
                    let values = try? itemURL.resourceValues(forKeys: [
                        .isDirectoryKey,
                        .contentModificationDateKey,
                        .addedToDirectoryDateKey,
                        .fileSizeKey,
                        .totalFileAllocatedSizeKey,
                        .localizedTypeDescriptionKey,
                    ])

                    return FolderWidgetItem(
                        url: itemURL,
                        name: itemURL.lastPathComponent,
                        isDirectory: values?.isDirectory ?? false,
                        modifiedDate: values?.contentModificationDate ?? .distantPast,
                        addedDate: values?.addedToDirectoryDate ?? .distantPast,
                        size: Int64(values?.totalFileAllocatedSize ?? values?.fileSize ?? 0),
                        localizedKind: values?.localizedTypeDescription ?? ""
                    )
                }

                return .accessible(items)
            } catch let error as NSError where error.code == NSFileReadNoPermissionError {
                return .permissionDenied
            } catch {
                return .failed
            }
        }.value
    }

    static func totalSize(of url: URL) async -> Int64? {
        guard let accessibleURL = FolderWidgetAuthorization.accessibleURL(for: url) else { return nil }
        let didStartAccessing = accessibleURL.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                accessibleURL.stopAccessingSecurityScopedResource()
            }
        }

        let root = accessibleURL.resolvingSymlinksInPath()
        let home = FileManager.default.homeDirectoryForCurrentUser.resolvingSymlinksInPath()
        guard !sizingWouldPromptForAccess(path: root.path, home: home.path) else { return nil }

        let previousPolicy = getiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD)
        setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD, IOPOL_MATERIALIZE_DATALESS_FILES_OFF)
        defer { setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD, previousPolicy) }

        let keys: Set<URLResourceKey> = [.isVolumeKey, .fileSizeKey, .totalFileAllocatedSizeKey]
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: Array(keys),
            errorHandler: { _, _ in true }
        ) else { return nil }

        let deadline = ContinuousClock.now + .seconds(10)
        var total: Int64 = 0
        var isFinished = false

        while !isFinished {
            guard !Task.isCancelled, ContinuousClock.now < deadline else { return nil }

            let canContinue = autoreleasepool {
                guard let itemURL = enumerator.nextObject() as? URL else {
                    isFinished = true
                    return true
                }
                let values = try? itemURL.resourceValues(forKeys: keys)
                total += Int64(values?.totalFileAllocatedSize ?? values?.fileSize ?? 0)
                return values?.isVolume != true && !protectedLibraryExtensions.contains(itemURL.pathExtension)
            }
            guard canContinue else { return nil }
        }

        return total
    }

    private static let protectedLibraryExtensions: Set<String> = ["photoslibrary", "musiclibrary", "tvlibrary"]

    static func sizingWouldPromptForAccess(path: String, home: String) -> Bool {
        let library = home + "/Library"
        if path == library || path.hasPrefix(library + "/") { return true }

        let prefix = path.hasSuffix("/") ? path : path + "/"
        return ["Library", "Desktop", "Documents", "Downloads", "Music/Music", "Music/iTunes", "Movies/TV"]
            .contains { "\(home)/\($0)".hasPrefix(prefix) }
    }
}

enum FolderWidgetAuthorization {
    static func accessibleURL(for url: URL) -> URL? {
        if let bookmarkedURL = resolvedAuthorizedURL(for: url), canRead(bookmarkedURL) {
            return bookmarkedURL
        }

        if canRead(url) {
            return url
        }

        return nil
    }

    @MainActor
    static func requestAccess(to url: URL) -> URL? {
        let panel = NSOpenPanel()
        panel.message = String(localized: "Choose this folder to let DockDoor show its contents.")
        panel.prompt = String(localized: "Allow Access")
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = url.deletingLastPathComponent()

        guard panel.runModal() == .OK, let selectedURL = panel.url else { return nil }
        guard selectedURL.standardizedFileURL == url.standardizedFileURL else { return nil }

        if let bookmark = try? selectedURL.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        ) {
            var bookmarks = Defaults[.folderWidgetAuthorizedBookmarks]
            bookmarks[url.path] = bookmark.base64EncodedString()
            Defaults[.folderWidgetAuthorizedBookmarks] = bookmarks
        }

        return selectedURL
    }

    static func resolvedAuthorizedURL(for url: URL) -> URL? {
        guard let encoded = Defaults[.folderWidgetAuthorizedBookmarks][url.path],
              let data = Data(base64Encoded: encoded)
        else { return nil }

        var isStale = false
        return try? URL(
            resolvingBookmarkData: data,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
    }

    private static func canRead(_ url: URL) -> Bool {
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let dir = opendir(url.path) else { return false }
        closedir(dir)
        return true
    }
}
