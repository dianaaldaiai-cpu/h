import SwiftUI

struct TabSwitcherView: View {
    @EnvironmentObject var browser: BrowserStore
    @Environment(\.dismiss) private var dismiss

    private var normalTabs: [BrowserTab] { browser.tabs.filter { !$0.isPrivate } }
    private var privateTabs: [BrowserTab] { browser.tabs.filter { $0.isPrivate } }

    var body: some View {
        // NavigationStack needs iOS 16+; NavigationView + .stack style is the
        // iOS 15-compatible equivalent for a single-column, pushed navigation.
        NavigationView {
            List {
                Section("Tabs") {
                    ForEach(normalTabs) { tab in
                        tabRow(tab)
                    }
                }
                if !privateTabs.isEmpty {
                    Section("Private") {
                        ForEach(privateTabs) { tab in
                            tabRow(tab)
                        }
                    }
                }
            }
            .navigationTitle("Tabs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("New Tab", systemImage: "plus") {
                            browser.newTab(isPrivate: false)
                            dismiss()
                        }
                        Button("New Private Tab", systemImage: "eyeglasses") {
                            browser.newTab(isPrivate: true)
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func tabRow(_ tab: BrowserTab) -> some View {
        Button {
            browser.selectTab(tab)
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tab.title.isEmpty ? "New Tab" : tab.title)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(tab.urlString)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                if tab.id == browser.activeTabID {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.tint)
                }
            }
        }
        .swipeActions {
            Button(role: .destructive) {
                browser.closeTab(tab)
            } label: {
                Label("Close", systemImage: "xmark")
            }
        }
    }
}
