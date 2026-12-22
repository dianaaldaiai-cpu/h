import Foundation

struct Bookmark: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var urlString: String
    var dateAdded: Date

    init(id: UUID = UUID(), title: String, urlString: String, dateAdded: Date = Date()) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.dateAdded = dateAdded
    }
}

struct HistoryEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var urlString: String
    var visitedAt: Date

    init(id: UUID = UUID(), title: String, urlString: String, visitedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.visitedAt = visitedAt
    }
}

/// Simple JSON-file-backed store; no third-party dependency needed for a personal browser.
final class BookmarkStore: ObservableObject {
    @Published var bookmarks: [Bookmark] = []
    @Published var history: [HistoryEntry] = []

    private let bookmarksURL: URL
    private let historyURL: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        bookmarksURL = dir.appendingPathComponent("bookmarks.json")
        historyURL = dir.appendingPathComponent("history.json")
        load()
    }

    func add(title: String, urlString: String) {
        guard !bookmarks.contains(where: { $0.urlString == urlString }) else { return }
        bookmarks.insert(Bookmark(title: title, urlString: urlString), at: 0)
        save()
    }

    func remove(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        save()
    }

    func recordVisit(title: String, urlString: String) {
        history.insert(HistoryEntry(title: title, urlString: urlString), at: 0)
        if history.count > 500 { history.removeLast(history.count - 500) }
        save()
    }

    func clearHistory() {
        history.removeAll()
        save()
    }

    private func load() {
        if let data = try? Data(contentsOf: bookmarksURL),
           let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) {
            bookmarks = decoded
        }
        if let data = try? Data(contentsOf: historyURL),
           let decoded = try? JSONDecoder().decode([HistoryEntry].self, from: data) {
            history = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(bookmarks) {
            try? data.write(to: bookmarksURL, options: .atomic)
        }
        if let data = try? JSONEncoder().encode(history) {
            try? data.write(to: historyURL, options: .atomic)
        }
    }
}
