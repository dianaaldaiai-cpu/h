import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject var browser: BrowserStore
    @Environment(\.dismiss) private var dismiss
    @Binding var addressText: String

    @State private var tab = 0

    var body: some View {
        NavigationStack {
            Picker("", selection: $tab) {
                Text("Bookmarks").tag(0)
                Text("History").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)

            if tab == 0 {
                bookmarksList
            } else {
                historyList
            }
        }
    }

    private var bookmarksList: some View {
        List {
            if browser.bookmarkStore.bookmarks.isEmpty {
                ContentUnavailableView("No Bookmarks", systemImage: "bookmark")
            }
            ForEach(browser.bookmarkStore.bookmarks) { bookmark in
                Button {
                    open(bookmark.urlString)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(bookmark.title).foregroundStyle(.primary).lineLimit(1)
                        Text(bookmark.urlString).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
            }
            .onDelete { indexSet in
                indexSet.forEach { browser.bookmarkStore.remove(browser.bookmarkStore.bookmarks[$0]) }
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    guard let tab = browser.activeTab, !tab.urlString.isEmpty else { return }
                    browser.bookmarkStore.add(title: tab.title, urlString: tab.urlString)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private var historyList: some View {
        List {
            if browser.bookmarkStore.history.isEmpty {
                ContentUnavailableView("No History", systemImage: "clock")
            }
            ForEach(browser.bookmarkStore.history) { entry in
                Button {
                    open(entry.urlString)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.title).foregroundStyle(.primary).lineLimit(1)
                        Text(entry.urlString).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Clear", role: .destructive) {
                    browser.bookmarkStore.clearHistory()
                }
            }
        }
    }

    private func open(_ urlString: String) {
        addressText = urlString
        browser.activeTab?.load(text: urlString)
        dismiss()
    }
}
