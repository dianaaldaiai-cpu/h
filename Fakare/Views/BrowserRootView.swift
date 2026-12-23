import SwiftUI

struct BrowserRootView: View {
    @EnvironmentObject var browser: BrowserStore
    @State private var addressText = ""
    @State private var showingAddFavorite = false
    @State private var newFavoriteTitle = ""
    @State private var newFavoriteURL = ""
    @FocusState private var isAddressFocused: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            if let tab = browser.activeTab {
                if tab.urlString.isEmpty {
                    StartPageView(
                        onOpen: { url in tab.load(url: url) },
                        onAddFavorite: { showingAddFavorite = true }
                    )
                    .environmentObject(browser.favoritesStore)
                    .ignoresSafeArea(edges: .top)
                    .id(tab.id)
                } else {
                    WebViewContainer(tab: tab)
                        .ignoresSafeArea(edges: .top)
                        .id(tab.id)
                }

                VStack(spacing: 0) {
                    progressBar(for: tab)
                    Spacer()
                }

                VStack {
                    Spacer()
                    GlassSearchBar(addressText: $addressText, isAddressFocused: _isAddressFocused)
                }
                .onChange(of: tab.urlString) { newValue in
                    if !isAddressFocused { addressText = newValue }
                }
                .onChange(of: tab.isLoading) { isLoading in
                    if !isLoading {
                        browser.recordVisitIfNeeded(for: tab)
                    }
                }
                .onAppear { addressText = tab.urlString }
            } else {
                ProgressView()
            }
        }
        .background(Color(uiColor: .systemBackground))
        .sheet(isPresented: $showingAddFavorite) {
            NavigationView {
                Form {
                    TextField("Name", text: $newFavoriteTitle)
                    TextField("https://example.com", text: $newFavoriteURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .navigationTitle("Add Favorite")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showingAddFavorite = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            var urlString = newFavoriteURL.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !urlString.isEmpty, !urlString.hasPrefix("http") {
                                urlString = "https://\(urlString)"
                            }
                            let title = newFavoriteTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !title.isEmpty, !urlString.isEmpty else { return }
                            browser.favoritesStore.add(title: title, urlString: urlString)
                            newFavoriteTitle = ""
                            newFavoriteURL = ""
                            showingAddFavorite = false
                        }
                    }
                }
            }
            .navigationViewStyle(.stack)
        }
    }

    @ViewBuilder
    private func progressBar(for tab: BrowserTab) -> some View {
        if tab.isLoading {
            GeometryReader { geo in
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: geo.size.width * tab.estimatedProgress, height: 2)
                    .animation(.easeOut(duration: 0.2), value: tab.estimatedProgress)
            }
            .frame(height: 2)
        }
    }
}
