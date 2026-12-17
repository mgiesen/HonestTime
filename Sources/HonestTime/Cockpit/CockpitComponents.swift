import SwiftUI

/// Key figure with a caption, used in overview and day summary.
struct StatTile: View {
    let title: String
    let systemImage: String
    let value: String
    var details: [String] = []
    /// Share of a target reached (1 = 100 %), shown as a bar; values above 1 fill the bar in green.
    var progress: Double?
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .labelStyle(TintedIconLabelStyle(tint: tint))
            Text(value)
                .font(.title.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            if let progress {
                ProgressView(value: min(max(progress, 0), 1))
                    .tint(progress >= 1 ? .green : tint)
                    .padding(.vertical, 2)
            }
            ForEach(details, id: \.self) { detail in
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// Label whose icon carries a tint color while the title keeps the surrounding style.
private struct TintedIconLabelStyle: LabelStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(tint)
            configuration.title
        }
    }
}

/// Grid for `StatTile`s that wraps into further rows when the window gets narrow.
struct TileGrid<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 12)], spacing: 12) {
            content
        }
    }
}

/// Section heading inside a card.
struct CardHeading: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.headline)
    }
}

extension View {
    /// Content container. Liquid Glass is reserved for the navigation layer (sidebar, toolbar), so content uses a plain fill.
    func card() -> some View {
        padding(16)
            .background(.fill.quinary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
