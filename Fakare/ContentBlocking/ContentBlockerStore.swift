import WebKit

/// Compiles a small, built-in WKContentRuleList that blocks common ad and
/// tracker request patterns. This is a basic, static list (no network fetch),
/// good enough to cut a lot of ad noise without claiming to be a full
/// ad-blocker extension.
final class ContentBlockerStore {
    static let shared = ContentBlockerStore()

    private(set) var compiledList: WKContentRuleList?

    private init() {
        compile()
    }

    private func compile() {
        let rules = Self.jsonRules
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "FakareBasicBlockList",
            encodedContentRuleList: rules
        ) { [weak self] list, error in
            if let error {
                print("Fakare content blocker compile error: \(error)")
                return
            }
            self?.compiledList = list
        }
    }

    private static let domains: [String] = [
        "doubleclick.net", "googlesyndication.com", "googleadservices.com",
        "google-analytics.com", "googletagmanager.com", "googletagservices.com",
        "adservice.google.com", "scorecardresearch.com", "adnxs.com",
        "taboola.com", "outbrain.com", "criteo.com", "pubmatic.com",
        "rubiconproject.com", "moatads.com", "adsrvr.org", "bidswitch.net",
        "quantserve.com", "mmstat.com", "facebook.net", "connect.facebook.net",
        "amazon-adsystem.com", "advertising.com", "media.net"
    ]

    private static var jsonRules: String {
        let triggers = domains.map { domain in
            """
            {"trigger":{"url-filter":".*","if-domain":["*\(domain)"]},"action":{"type":"block"}}
            """
        }.joined(separator: ",")
        return "[\(triggers)]"
    }
}
