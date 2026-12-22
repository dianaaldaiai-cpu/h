import SwiftUI

/// The floating glass bar at the bottom of the screen.
/// Collapsed: a pill with the current URL/search field and a search glyph.
/// Tapping the glyph expands the pill into a row of quick actions
/// (back, forward, new tab, bookmarks, share) with a spring animation.
struct GlassSearchBar: View {
    @EnvironmentObject var browser: BrowserStore
    @Binding var addressText: String
    @FocusState var isAddressFocused: Bool

    @State private var isExpanded = false
    @State private var showTabSwitcher = false
    @State private var showBookmarks = false
    @State private var showShareSheet = false

    var activeTab: BrowserTab? { browser.activeTab }

    var body: some View {
        VStack(spacing: 10) {
            if isExpanded {
                actionRow
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.85, anchor: .bottom).combined(with: .opacity),
                        removal: .scale(scale: 0.85, anchor: .bottom).combined(with: .opacity)
                    ))
            }

            pill
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .sheet(isPresented: $showTabSwitcher) {
            TabSwitcherView()
                .environmentObject(browser)
        }
        .sheet(isPresented: $showBookmarks) {
            BookmarksView(addressText: $addressText)
                .environmentObject(browser)
        }
    }

    private var pill: some View {
        HStack(spacing: 10) {
            if let tab = activeTab, tab.isPrivate {
                Image(systemName: "eyeglasses")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.purple)
            }

            TextField("Search or enter address", text: $addressText)
                .textFieldStyle(.plain)
                .font(.system(size: 16, weight: .regular))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.webSearch)
                .focused($isAddressFocused)
                .submitLabel(.go)
                .onSubmit {
                    activeTab?.load(text: addressText)
                    isAddressFocused = false
                }

            if let tab = activeTab, tab.isLoading {
                ProgressView()
                    .controlSize(.small)
            }

            Button {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                    isExpanded.toggle()
                }
            } label: {
                Image(systemName: isExpanded ? "xmark" : "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .liquidGlassPill()
    }

    private var actionRow: some View {
        HStack(spacing: 6) {
            glassButton("chevron.left", disabled: activeTab?.canGoBack != true) {
                activeTab?.goBack()
            }
            glassButton("chevron.right", disabled: activeTab?.canGoForward != true) {
                activeTab?.goForward()
            }
            glassButton("plus") {
                browser.newTab(isPrivate: browser.isPrivateModeDefault)
                addressText = ""
                isAddressFocused = true
            }
            glassButton("square.on.square") {
                showTabSwitcher = true
            }
            glassButton("bookmark") {
                showBookmarks = true
            }
            glassButton("square.and.arrow.up") {
                shareCurrentPage()
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 52)
        .liquidGlassPill()
    }

    private func glassButton(_ systemName: String, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }

    private func shareCurrentPage() {
        guard let urlString = activeTab?.urlString, let url = URL(string: urlString) else { return }
        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        UIApplication.topViewController()?.present(activityVC, animated: true)
    }
}

/// Liquid-glass pill background: a blurred, saturated backdrop with a subtle
/// white rim, matching the floating-glass aesthetic used across the app.
struct LiquidGlassPill: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.75)
            )
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 18, x: 0, y: 8)
            .compositingGroup()
            .saturation(1.4)
    }
}

extension View {
    func liquidGlassPill() -> some View {
        modifier(LiquidGlassPill())
    }
}

extension UIApplication {
    static func topViewController(base: UIViewController? = {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController
    }()) -> UIViewController? {
        if let nav = base as? UINavigationController {
            return topViewController(base: nav.visibleViewController)
        }
        if let tab = base as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(base: selected)
        }
        if let presented = base?.presentedViewController {
            return topViewController(base: presented)
        }
        return base
    }
}
