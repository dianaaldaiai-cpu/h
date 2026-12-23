import Foundation
import SwiftUI
import WebKit

@MainActor
final class BrowserStore: ObservableObject {
    @Published var tabs: [BrowserTab] = []
    @Published var activeTabID: UUID?
    @Published var isPrivateModeDefault: Bool = false

    let bookmarkStore = BookmarkStore()
    let favoritesStore = FavoritesStore()

    var activeTab: BrowserTab? {
        tabs.first { $0.id == activeTabID }
    }

    init() {
        newTab(isPrivate: false)
    }

    /// New tabs open on Fakare's own start page (no URL yet) rather than
    /// jumping straight to a search engine.
    @discardableResult
    func newTab(isPrivate: Bool, url: URL? = nil) -> BrowserTab {
        let tab = BrowserTab(isPrivate: isPrivate, initialURL: url)
        tabs.append(tab)
        activeTabID = tab.id
        return tab
    }

    func closeTab(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        tabs.remove(at: index)

        if activeTabID == tab.id {
            if tabs.isEmpty {
                newTab(isPrivate: isPrivateModeDefault)
            } else {
                activeTabID = tabs[max(0, index - 1)].id
            }
        }
    }

    func selectTab(_ tab: BrowserTab) {
        activeTabID = tab.id
    }

    func recordVisitIfNeeded(for tab: BrowserTab) {
        guard !tab.isPrivate, !tab.urlString.isEmpty else { return }
        bookmarkStore.recordVisit(title: tab.title, urlString: tab.urlString)
    }
}
