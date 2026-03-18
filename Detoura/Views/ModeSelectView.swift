import SwiftUI

struct ModeSelectView: View {
    let search: TripSearch
    @State private var streamer = ItineraryStreamer()

    var body: some View {
        ZStack {
            AuroraBackground()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 8) {
                    Text(search.city)
                        .font(.display(36))
                        .foregroundColor(Theme.textPrimary)

                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .foregroundColor(Theme.textMuted)
                            .font(.system(size: 12))
                        Text("\(search.days) days  ·  \(DateFormatter.display.string(from: search.checkIn))")
                            .font(.mono(12))
                            .foregroundColor(Theme.textMuted)
                    }
                }
                .padding(.top, 24)
                .padding(.bottom, 32)

                // Split mode selector — vertical on mobile
                VStack(spacing: 0) {
                    ModePanel(mode: .tour,   search: search, streamer: streamer)
                    Rectangle().fill(Theme.glassBorder).frame(height: 1)
                    ModePanel(mode: .detour, search: search, streamer: streamer)
                }
                .frame(maxWidth: .infinity)
                .background(Color(hex: "020c1b"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(Theme.glassBorder, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal, 20)

                Spacer()
            }
        }
        .background(Theme.night)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.clear, for: .navigationBar)
        .onAppear {
            streamer.startIfNeeded(city: search.city, days: search.days)
        }
    }
}

// ── Single mode panel ──────────────────────────────────────────────────────────
struct ModePanel: View {
    let mode:    TripMode
    let search:  TripSearch
    var streamer: ItineraryStreamer

    private var streamedHighlights: [String] {
        mode.isTour ? streamer.tourHighlights : streamer.detourHighlights
    }

    private var displayHighlights: [String] {
        let fallback: [String] = mode.isTour
            ? ["Iconic landmarks", "Curated comfort", "Easy logistics"]
            : ["Hidden locals", "Unexpected routes", "Raw adventure"]
        if streamedHighlights.isEmpty { return fallback }
        return streamedHighlights
    }

    var body: some View {
        NavigationLink(destination: ItineraryView(search: search, mode: mode, streamer: streamer)) {
            VStack(alignment: .leading, spacing: 0) {
                // Number badge
                Text(mode.number)
                    .font(.mono(10))
                    .foregroundColor(accentColor.opacity(0.6))
                    .tracking(2)
                    .padding(.bottom, 12)

                // Mode name
                Text(mode.label)
                    .font(.display(32))
                    .foregroundColor(Theme.textPrimary)

                Text(mode.subtitle.uppercased())
                    .font(.mono(9))
                    .foregroundColor(accentColor)
                    .tracking(3)
                    .padding(.top, 4)

                // Divider
                Rectangle()
                    .fill(accentColor.opacity(0.2))
                    .frame(height: 1)
                    .padding(.vertical, 20)

                // Highlights — stream in from API or show fallback
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(displayHighlights.enumerated()), id: \.offset) { _, h in
                        HStack(spacing: 10) {
                            Circle()
                                .fill(accentColor)
                                .frame(width: 5, height: 5)
                            Text(h)
                                .font(.body(13))
                                .foregroundColor(Theme.textMuted)
                        }
                    }

                    if streamedHighlights.isEmpty && streamer.isStreaming {
                        HStack(spacing: 8) {
                            ProgressView()
                                .tint(accentColor)
                                .scaleEffect(0.6)
                            Text("Loading highlights…")
                                .font(.body(11))
                                .foregroundColor(Theme.textMuted)
                        }
                    }
                }
                .animation(.easeInOut(duration: 0.3), value: displayHighlights.count)

                Spacer()

                // CTA arrow
                HStack {
                    Spacer()
                    Image(systemName: "arrow.right")
                        .foregroundColor(accentColor)
                        .font(.system(size: 18, weight: .medium))
                        .padding(12)
                        .background(accentColor.opacity(0.1))
                        .clipShape(Circle())
                }
                .padding(.top, 24)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(ModePanelButtonStyle(accentColor: accentColor))
    }

    var accentColor: Color {
        mode.isTour ? Theme.tourGold : Theme.auroraGreen
    }
}

// ── Mode panel button style ─────────────────────────────────────────────────
struct ModePanelButtonStyle: ButtonStyle {
    let accentColor: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? accentColor.opacity(0.06) : Color.clear)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}
