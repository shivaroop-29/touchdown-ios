import SwiftUI

struct ItineraryView: View {
    let search: TripSearch
    let mode:   TripMode
    var streamer: ItineraryStreamer

    @State private var selectedDay: ItineraryDay? = nil

    var days: [ItineraryDay] {
        mode.isTour ? streamer.dual.tourDays : streamer.dual.detourDays
    }

    var isDone: Bool {
        mode.isTour ? streamer.dual.tourDone : streamer.dual.detourDone
    }

    var accentColor: Color {
        mode.isTour ? Theme.tourGold : Theme.auroraGreen
    }

    var body: some View {
        ZStack {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // ── Header ─────────────────────────────────────────────
                    header
                        .padding(.top, 16)
                        .padding(.bottom, 28)

                    // ── Day cards ──────────────────────────────────────────
                    if days.isEmpty && streamer.isStreaming {
                        // Loading skeletons
                        VStack(spacing: 12) {
                            ForEach(0..<3, id: \.self) { _ in
                                skeletonCard
                            }
                        }
                        .padding(.horizontal, 20)
                    } else if let err = streamer.error {
                        errorView(err)
                            .padding(.horizontal, 20)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(days) { day in
                                DayCard(day: day, accentColor: accentColor)
                                    .onTapGesture { selectedDay = day }
                                    .transition(.move(edge: .bottom).combined(with: .opacity))
                            }

                            if streamer.isStreaming {
                                streamingIndicator
                                    .padding(.top, 4)
                            }
                        }
                        .padding(.horizontal, 20)
                        .animation(.spring(response: 0.4), value: days.count)
                    }

                    Spacer(minLength: 40)
                }
            }
        }
        .background(Theme.night)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.clear, for: .navigationBar)
        .navigationDestination(item: $selectedDay) { day in
            PlaceDetailView(day: day, search: search)
        }
    }

    // ── Header ─────────────────────────────────────────────────────────────────
    var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Text(mode.number)
                    .font(.mono(10))
                    .foregroundColor(accentColor.opacity(0.6))
                    .tracking(2)

                Text("—")
                    .foregroundColor(Theme.textMuted)

                Text(mode.subtitle.uppercased())
                    .font(.mono(10))
                    .foregroundColor(accentColor)
                    .tracking(2)
            }

            Text(search.city)
                .font(.display(38))
                .foregroundColor(Theme.textPrimary)

            HStack(spacing: 12) {
                pill("\(search.days) days", color: accentColor)
                pill(DateFormatter.display.string(from: search.checkIn), color: Theme.textMuted)
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 24)
    }

    private func pill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.mono(11))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .clipShape(Capsule())
    }

    // ── Streaming indicator ────────────────────────────────────────────────────
    var streamingIndicator: some View {
        HStack(spacing: 8) {
            ProgressView()
                .tint(accentColor)
                .scaleEffect(0.8)
            Text("Crafting your \(mode.label.lowercased())...")
                .font(.body(13))
                .foregroundColor(Theme.textMuted)
        }
        .padding(.vertical, 12)
    }

    // ── Skeleton card ──────────────────────────────────────────────────────────
    var skeletonCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            ShimmerView()
                .frame(height: 16)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .frame(maxWidth: 120)

            ShimmerView()
                .frame(height: 12)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            ShimmerView()
                .frame(height: 12)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(maxWidth: .infinity * 0.7)
        }
        .padding(16)
        .glassCard(padding: 0)
        .frame(height: 100)
    }

    // ── Error view ─────────────────────────────────────────────────────────────
    private func errorView(_ msg: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundColor(Color(hex: "f87171"))
                .font(.system(size: 32))
            Text(msg)
                .font(.body(14))
                .foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center)
            Button("Try again") { streamer.restart() }
                .buttonStyle(AuroraButtonStyle())
                .frame(maxWidth: 160)
        }
        .padding(24)
        .glassCard()
    }

}

// ── Day card ───────────────────────────────────────────────────────────────────
struct DayCard: View {
    let day:         ItineraryDay
    let accentColor: Color
    @State private var expanded = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.35)) { expanded.toggle() }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    // Day number
                    VStack {
                        Text("Day")
                            .font(.mono(8))
                            .foregroundColor(accentColor.opacity(0.6))
                            .tracking(1)
                        Text("\(day.day)")
                            .font(.mono(20))
                            .foregroundColor(accentColor)
                    }
                    .frame(width: 44)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(day.place)
                            .font(.body(16, weight: .semibold))
                            .foregroundColor(Theme.textPrimary)
                            .multilineTextAlignment(.leading)

                        Text(day.highlight)
                            .font(.body(12))
                            .foregroundColor(accentColor.opacity(0.8))

                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.system(size: 10))
                            Text(day.duration)
                                .font(.mono(10))
                        }
                        .foregroundColor(Theme.textMuted)
                        .padding(.top, 2)
                    }

                    Spacer()

                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textMuted)
                }
                .padding(16)

                if expanded {
                    Rectangle()
                        .fill(Theme.glassBorderWeak)
                        .frame(height: 1)
                        .padding(.horizontal, 16)

                    Text(day.description)
                        .font(.body(14))
                        .foregroundColor(Theme.textMuted)
                        .lineSpacing(5)
                        .padding(16)

                    // Tap to explore CTA
                    HStack {
                        Spacer()
                        HStack(spacing: 6) {
                            Text("Explore stay & transport")
                                .font(.body(12))
                                .foregroundColor(accentColor)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 11))
                                .foregroundColor(accentColor)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(accentColor.opacity(0.08))
                        .clipShape(Capsule())
                        .padding(.bottom, 14)
                        .padding(.trailing, 16)
                    }
                }
            }
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(expanded ? accentColor.opacity(0.2) : Theme.glassBorderWeak, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
