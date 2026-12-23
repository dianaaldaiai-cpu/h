import Foundation
import WebKit

/// One browser tab. Each tab owns its own WKWebView so switching tabs is instant
/// and a private tab's data never touches a normal tab's store.
final class BrowserTab: NSObject, Identifiable, ObservableObject {
    let id = UUID()
    let isPrivate: Bool

    @Published var title: String = "New Tab"
    @Published var urlString: String = ""
    @Published var isLoading: Bool = false
    @Published var estimatedProgress: Double = 0
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var favicon: Data?

    let webView: WKWebView

    init(isPrivate: Bool = false, initialURL: URL? = URL(string: "https://www.google.com")) {
        self.isPrivate = isPrivate

        let config = WKWebViewConfiguration()
        config.websiteDataStore = isPrivate ? .nonPersistent() : .default()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        if #available(iOS 15.4, *) {
            config.preferences.isElementFullscreenEnabled = true
        }
        if let ruleList = ContentBlockerStore.shared.compiledList {
            config.userContentController.add(ruleList)
        }

        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        // Some sites (YouTube included) gate features or show "unsupported browser"
        // based on the WKWebView's default user agent string, even though the
        // underlying engine can actually handle the page fine. Presenting as a
        // current Mobile Safari build avoids those false gates.
        view.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"
        self.webView = view

        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress), options: .new, context: nil)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.title), options: .new, context: nil)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.canGoBack), options: .new, context: nil)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.canGoForward), options: .new, context: nil)

        if let initialURL {
            load(url: initialURL)
        }
    }

    deinit {
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress))
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.title))
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.canGoBack))
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.canGoForward))
    }

    func load(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let looksLikeURL = trimmed.contains(".") && !trimmed.contains(" ")
        let hasScheme = trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://")

        if looksLikeURL {
            let urlStr = hasScheme ? trimmed : "https://\(trimmed)"
            if let url = URL(string: urlStr) {
                load(url: url)
                return
            }
        }

        // fall back to a search query
        var comps = URLComponents(string: "https://www.google.com/search")
        comps?.queryItems = [URLQueryItem(name: "q", value: trimmed)]
        if let url = comps?.url {
            load(url: url)
        }
    }

    func load(url: URL) {
        urlString = url.absoluteString
        webView.load(URLRequest(url: url))
    }

    func reload() { webView.reload() }
    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func stop() { webView.stopLoading() }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?,
                                change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            switch keyPath {
            case #keyPath(WKWebView.estimatedProgress):
                self.estimatedProgress = self.webView.estimatedProgress
            case #keyPath(WKWebView.title):
                if let t = self.webView.title, !t.isEmpty { self.title = t }
            case #keyPath(WKWebView.canGoBack):
                self.canGoBack = self.webView.canGoBack
            case #keyPath(WKWebView.canGoForward):
                self.canGoForward = self.webView.canGoForward
            default: break
            }
        }
    }
}

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        if let url = webView.url { urlString = url.absoluteString }
        webView.evaluateJavaScript("""
        (function() {
          var link = document.querySelector("link[rel~='icon']");
          return link ? link.href : '';
        })();
        """) { [weak self] result, _ in
            guard let self, let href = result as? String, let url = URL(string: href) else { return }
            URLSession.shared.dataTask(with: url) { data, _, _ in
                guard let data else { return }
                DispatchQueue.main.async { self.favicon = data }
            }.resume()
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        isLoading = false
    }

    // downloads: let the system handle the save/share flow
    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction,
                 didBecome download: WKDownload) {
        download.delegate = DownloadCoordinator.shared
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse,
                 didBecome download: WKDownload) {
        download.delegate = DownloadCoordinator.shared
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if navigationResponse.canShowMIMEType {
            decisionHandler(.allow)
        } else {
            decisionHandler(.download)
        }
    }
}

extension BrowserTab: WKUIDelegate {
    // target="_blank" links open in the same tab instead of silently doing nothing
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}
