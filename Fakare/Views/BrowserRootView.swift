import SwiftUI

struct BrowserRootView: View {
    @EnvironmentObject var browser: BrowserStore
    @State private var addressText = ""
    @FocusState private var isAddressFocused: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            if let tab = browser.activeTab {
                WebViewContainer(tab: tab)
                    .ignoresSafeArea(edges: .top)
                    .id(tab.id)

                VStack(spacing: 0) {
                    progressBar(for: tab)
                    Spacer()
                }

                VStack {
                    Spacer()
                    GlassSearchBar(addressText: $addressText, isAddressFocused: _isAddressFocused)
                }
                .onChange(of: tab.urlString) { _, newValue in
                    if !isAddressFocused { addressText = newValue }
                }
                .onChange(of: tab.isLoading) { wasLoading, isLoading in
                    if wasLoading && !isLoading {
                        browser.recordVisitIfNeeded(for: tab)
                    }
                }
                .onAppear { addressText = tab.urlString }
            } else {
                ProgressView()
            }
        }
        .background(Color(uiColor: .systemBackground))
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
