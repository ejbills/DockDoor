import Defaults
import SwiftUI

final class SettingsSearchEngine: ObservableObject {
    @Published var query: String = "" {
        didSet { recompute() }
    }

    private(set) var results: [SettingsSearchResult] = []

    var isSearching: Bool { !query.isEmpty }

    private let items: [SettingsSearchItem]

    private static let tabDisplayOrder = SettingsTab.allCases.map(\.rawValue)

    static let tabDisplayNames: [String: String] = Dictionary(
        uniqueKeysWithValues: SettingsTab.allCases.map { ($0.rawValue, $0.localizedTitle) }
    )

    init(items: [SettingsSearchItem] = SettingsSearchCatalog.items) {
        self.items = items
    }

    var resultsByTab: [(tab: String, displayName: String, items: [SettingsSearchResult])] {
        let grouped = Dictionary(grouping: results) { $0.item.tab }
        return Self.tabDisplayOrder.compactMap { tab in
            guard let items = grouped[tab], !items.isEmpty else { return nil }
            let displayName = Self.tabDisplayNames[tab] ?? tab
            return (tab: tab, displayName: displayName, items: items)
        }
    }

    private func recompute() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { results = []; return }

        let tokens = trimmed.lowercased().split(separator: " ").map(String.init)
        var scored: [SettingsSearchResult] = []

        for item in items where isAvailable(item) {
            let titleLower = item.searchTitle
            let descLower = item.searchDescription
            let keywordsLower = item.searchKeywords

            var totalScore = 0
            var allTokensMatch = true

            for token in tokens {
                var tokenScore = 0

                if titleLower.hasPrefix(token) {
                    tokenScore = max(tokenScore, 10)
                } else if titleLower.contains(token) {
                    tokenScore = max(tokenScore, 6)
                }

                for kw in keywordsLower where kw.contains(token) {
                    tokenScore = max(tokenScore, 4)
                }

                if descLower.contains(token) {
                    tokenScore = max(tokenScore, 3)
                }

                if tokenScore == 0 { allTokensMatch = false; break }
                totalScore += tokenScore
            }

            if allTokensMatch, totalScore > 0 {
                scored.append(SettingsSearchResult(item: item, score: totalScore))
            }
        }

        scored.sort { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.item.title.localizedCaseInsensitiveCompare(rhs.item.title) == .orderedAscending
        }

        results = scored
    }

    private var clickOpensPreviews: Bool {
        Defaults[.enableDockPreviews] && Defaults[.dockPreviewActivationMode] == .click
    }

    private func isAvailable(_ item: SettingsSearchItem) -> Bool {
        switch item.id {
        case "dockPreviews.hideOnClick":
            !clickOpensPreviews
        case "dockPreviews.restoreAllMinimizedOnClick":
            Defaults[.dockClickAction] == .minimize && !clickOpensPreviews
        case "widgets.folderSort", "widgets.folderSortDirection", "widgets.folderRememberSort", "widgets.folderHiddenFiles":
            Defaults[.enableFolderWidget]
        default:
            true
        }
    }
}
