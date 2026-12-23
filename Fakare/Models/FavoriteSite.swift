import Foundation
import SwiftUI

/// A tile on Fakare's own start page. Deliberately plain data (no favicon
/// fetching required) so the grid renders instantly.
struct FavoriteSite: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var urlString: String
    /// Hex color used for the tile background, e.g. "4F7CFF".
    var colorHex: String

    init(id: UUID = UUID(), title: String, urlString: String, colorHex: String) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.colorHex = colorHex
    }

    var initial: String {
        String(title.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
    }

    var color: Color {
        Color(hex: colorHex)
    }
}

final class FavoritesStore: ObservableObject {
    @Published var sites: [FavoriteSite] {
        didSet { save() }
    }

    private let fileURL: URL

    static let defaults: [FavoriteSite] = [
        FavoriteSite(title: "Google", urlString: "https://www.google.com", colorHex: "4285F4"),
        FavoriteSite(title: "YouTube", urlString: "https://m.youtube.com", colorHex: "FF3B30"),
        FavoriteSite(title: "Wikipedia", urlString: "https://www.wikipedia.org", colorHex: "6B6B6B"),
        FavoriteSite(title: "Reddit", urlString: "https://www.reddit.com", colorHex: "FF4500")
    ]

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("favorites.json")

        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([FavoriteSite].self, from: data) {
            sites = decoded
        } else {
            sites = Self.defaults
        }
    }

    func add(title: String, urlString: String) {
        let palette = ["4F7CFF", "34C759", "FF9500", "AF52DE", "FF3B30", "5AC8FA"]
        let color = palette.randomElement() ?? "4F7CFF"
        sites.append(FavoriteSite(title: title, urlString: urlString, colorHex: color))
    }

    func remove(_ site: FavoriteSite) {
        sites.removeAll { $0.id == site.id }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sites) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}

extension Color {
    init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        let r = Double((rgb & 0xFF0000) >> 16) / 255
        let g = Double((rgb & 0x00FF00) >> 8) / 255
        let b = Double(rgb & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
