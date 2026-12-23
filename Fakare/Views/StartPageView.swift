import SwiftUI

/// Fakare's own "new tab" screen: a favorites grid plus a one-line, honest
/// protection badge. Deliberately its own look (rounded colored tiles,
/// Fakare's accent gradient) rather than a copy of any other browser's
/// start page.
struct StartPageView: View {
    @EnvironmentObject var favorites: FavoritesStore
    var onOpen: (URL) -> Void
    var onAddFavorite: () -> Void

    private let columns = [GridItem(.adaptive(minimum: 78, maximum: 100), spacing: 18)]

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                Spacer(minLength: 24)

                VStack(spacing: 6) {
                    Text("Fakare")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.teal, .indigo], startPoint: .leading, endPoint: .trailing)
                        )
                    Label(
                        "Blocks \(ContentBlockerStore.blockedDomainCount)+ known ad & tracker domains",
                        systemImage: "shield.fill"
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
                .padding(.top, 8)

                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(favorites.sites) { site in
                        Button {
                            if let url = URL(string: site.urlString) {
                                onOpen(url)
                            }
                        } label: {
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [site.color, site.color.opacity(0.7)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 56, height: 56)
                                    .overlay(
                                        Text(site.initial)
                                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white)
                                    )
                                Text(site.title)
                                    .font(.caption)
                                    .lineLimit(1)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .contextMenu {
                            Button(role: .destructive) {
                                favorites.remove(site)
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }

                    Button(action: onAddFavorite) {
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.secondary.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                                .frame(width: 56, height: 56)
                                .overlay(
                                    Image(systemName: "plus")
                                        .foregroundStyle(.secondary)
                                )
                            Text("Add")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 24)

                Spacer(minLength: 160)
            }
        }
        .background(Color(uiColor: .systemBackground))
    }
}
