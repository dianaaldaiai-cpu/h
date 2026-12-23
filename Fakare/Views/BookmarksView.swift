import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject var browser: BrowserStore
    @Environment(\.dismiss) private var dismiss
    @Binding var addressText: String

    @State private var selectedTab = 0

    var body: some View {
        // NavigationStack needs iOS 16+; NavigationView + .stack style is the
        // iOS 15-compatible equivalent here.
        NavigationView {
            VStack(spacing: 0) {
                Picker("", selection: $selectedTab) {
                    Text("Bookmarks").tag(0)
                    Text("History").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)

                if selectedTab == 0 {
                    bookmarksList
                } else {
                    historyList
                }
            }
            .toolbar { toolbarContent }
        }
        .navigationViewStyle(.stack)
    }

    private var bookmarksList: some View {
        List {
            if browser.bookmarkStore.bookmarks.isEmpty {
                EmptyStateView(systemImage: "bookmark", title: "No Bookmarks")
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
                for index in indexSet {
                    browser.bookmarkStore.remove(browser.bookmarkStore.bookmarks[index])
                }
            }
        }
    }

    private var historyList: some View {
        List {
            if browser.bookmarkStore.history.isEmpty {
                EmptyStateView(systemImage: "clock", title: "No History")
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
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Done") { dismiss() }
        }
        ToolbarItem(placement: .primaryAction) {
            if selectedTab == 0 {
                Button {
                    addCurrentPageBookmark()
                } label: {
                    Image(systemName: "plus")
                }
            } else {
                Button("Clear", role: .destructive) {
                    browser.bookmarkStore.clearHistory()
                }
            }
        }
    }

    private func addCurrentPageBookmark() {
        guard let tab = browser.activeTab, !tab.urlString.isEmpty else { return }
        browser.bookmarkStore.add(title: tab.title, urlString: tab.urlString)
    }

    private func open(_ urlString: String) {
        addressText = urlString
        browser.activeTab?.load(text: urlString)
        dismiss()
    }
}

/// Minimal stand-in for `ContentUnavailableView` (iOS 17+), since this app's
/// deployment target is iOS 15.
private struct EmptyStateView: View {
    let systemImage: String
    let title: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .regular))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}
