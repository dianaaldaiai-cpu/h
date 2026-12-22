import SwiftUI
import WebKit

/// Thin SwiftUI wrapper that just hosts the tab's existing WKWebView,
/// so the web view instance (and its navigation state) survives tab switches.
struct WebViewContainer: UIViewRepresentable {
    let tab: BrowserTab

    func makeUIView(context: Context) -> WKWebView {
        tab.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // no-op: the tab owns and updates its own web view
    }
}
