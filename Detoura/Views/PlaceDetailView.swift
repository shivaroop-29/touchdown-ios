import SwiftUI

struct PlaceDetailView: View {
    let day:    ItineraryDay
    let search: TripSearch

    @State private var connectivity: [ConnectivityOption] = []
    @State private var hotels:       [Hotel]              = []
    @State private var photo:         PlacePhoto?         = nil
    @State private var loadingConn:   Bool = true
    @State private var loadingStay:   Bool = true

    var body: some View {
        ZStack {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // ── Photo hero ─────────────────────────────────────────
                    photoHero
                        .frame(height: 260)

                    VStack(spacing: 24) {
                        // ── Place info ─────────────────────────────────────
                        placeInfo
                            .padding(.top, 24)

                        // ── Description ────────────────────────────────────
                        Text(day.description)
                            .font(.body(15))
                            .foregroundColor(Theme.textMuted)
                            .lineSpacing(6)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        // ── Connectivity ───────────────────────────────────
                        sectionHeader("Getting there", icon: "map")
                        if loadingConn {
                            loadingRow
                        } else {
                            VStack(spacing: 10) {
                                ForEach(connectivity) { opt in
                                    ConnectivityRow(option: opt)
                                }
                            }
                        }

                        // ── Stay ───────────────────────────────────────────
                        sectionHeader("Where to stay", icon: "bed.double")
                        if loadingStay {
                            loadingRow
                        } else {
                            VStack(spacing: 10) {
                                ForEach(hotels) { hotel in
                                    HotelRow(hotel: hotel)
                                }
                            }
                        }

                        // Photo credit
                        if let credit = photo?.credit {
                            Text("Photo: \(credit)")
                                .font(.mono(10))
                                .foregroundColor(Theme.textDim)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .padding(.top, 8)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 48)
                }
            }
        }
        .background(Theme.night)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.clear, for: .navigationBar)
        .task { await loadAll() }
    }

    // ── Photo hero ─────────────────────────────────────────────────────────────
    var photoHero: some View {
        ZStack(alignment: .bottom) {
            if let url = photo?.url {
                AsyncImage(url: URL(string: url)) { phase in
                    if let img = phase.image {
                        img.resizable().scaledToFill()
                    } else {
                        gradientFallback
                    }
                }
                .clipped()
            } else {
                gradientFallback
            }

            // Bottom fade
            LinearGradient(
                colors: [.clear, Theme.night],
                startPoint: .center,
                endPoint: .bottom
            )
        }
    }

    var gradientFallback: some View {
        LinearGradient(
            colors: [Color(hex: "0a2540"), Color(hex: "020b18")],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    // ── Place info ─────────────────────────────────────────────────────────────
    var placeInfo: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("Day \(day.day)")
                    .font(.mono(11))
                    .foregroundColor(Theme.auroraGreen.opacity(0.7))
                    .tracking(1)

                Text("·")
                    .foregroundColor(Theme.textMuted)

                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text(day.duration)
                        .font(.mono(11))
                }
                .foregroundColor(Theme.textMuted)
            }

            Text(day.place)
                .font(.display(34))
                .foregroundColor(Theme.textPrimary)

            Text(day.highlight)
                .font(.body(14))
                .foregroundColor(Theme.auroraGreen.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // ── Section header ─────────────────────────────────────────────────────────
    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(Theme.auroraGreen)
                .font(.system(size: 14))
            Text(title)
                .font(.mono(11))
                .foregroundColor(Theme.textMuted)
                .tracking(1.5)
                .textCase(.uppercase)
            Spacer()
        }
    }

    var loadingRow: some View {
        HStack(spacing: 10) {
            ProgressView().tint(Theme.auroraGreen).scaleEffect(0.7)
            Text("Loading...")
                .font(.body(13))
                .foregroundColor(Theme.textMuted)
        }
        .padding(14)
        .glassCard(padding: 0)
    }

    // ── Load data ──────────────────────────────────────────────────────────────
    private func loadAll() async {
        async let conn  = APIClient.fetchConnectivity(place: day.place, city: search.city,
                                                      checkIn: search.checkInString, checkOut: search.checkOutString)
        async let stay  = APIClient.fetchStay(place: day.place, city: search.city,
                                              checkIn: search.checkInString, checkOut: search.checkOutString)
        async let img   = APIClient.fetchPhoto(city: search.city)

        connectivity = (try? await conn) ?? []
        loadingConn  = false

        hotels      = (try? await stay) ?? []
        loadingStay = false

        photo = try? await img
    }
}

// ── Connectivity row ─────────���─────────────────────────────────────────────────
struct ConnectivityRow: View {
    let option: ConnectivityOption

    var body: some View {
        Link(destination: URL(string: option.href) ?? URL(string: "https://google.com")!) {
            HStack(spacing: 14) {
                Text(option.icon)
                    .font(.system(size: 22))
                    .frame(width: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(option.label)
                        .font(.body(14, weight: .medium))
                        .foregroundColor(Theme.textPrimary)
                    Text(option.name)
                        .font(.body(12))
                        .foregroundColor(Theme.textMuted)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .foregroundColor(Theme.auroraGreen.opacity(0.6))
                    .font(.system(size: 13))
            }
            .padding(14)
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// ── Hotel row ──────────────────────────────────────────────────────────────────
struct HotelRow: View {
    let hotel: Hotel

    var body: some View {
        Link(destination: URL(string: hotel.href) ?? URL(string: "https://booking.com")!) {
            HStack(spacing: 14) {
                Image(systemName: "building.2")
                    .foregroundColor(Theme.auroraTeal)
                    .font(.system(size: 18))
                    .frame(width: 36)

                Text(hotel.name)
                    .font(.body(14))
                    .foregroundColor(Theme.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer()

                Image(systemName: "arrow.up.right")
                    .foregroundColor(Theme.auroraTeal.opacity(0.6))
                    .font(.system(size: 13))
            }
            .padding(14)
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
