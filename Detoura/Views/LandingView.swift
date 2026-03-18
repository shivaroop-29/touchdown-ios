import SwiftUI

struct LandingView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var popularTrips: [PopularTrip] = []
    @State private var loading       = true
    @State private var showAuth      = false
    @State private var showSearch    = false
    @State private var selectedTrip: PopularTrip?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // Aurora animated background
                AuroraBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        // ── Nav bar ──────────────────────────────────────────
                        navBar

                        // ── Hero ─────────────────────────────────────────────
                        hero
                            .padding(.top, 24)
                            .padding(.bottom, 40)

                        // ── Popular trips grid ────────────────────────────────
                        popularSection

                        // ── Footer note ───────────────────────────────────────
                        footerNote
                            .padding(.top, 48)
                            .padding(.bottom, 60)
                    }
                }
            }
            .background(Theme.night)
            .navigationDestination(item: $selectedTrip) { trip in
                SearchFormView(prefilledCity: trip.city)
            }
            .navigationDestination(isPresented: $showSearch) {
                SearchFormView()
            }
            .sheet(isPresented: $showAuth) {
                AuthView()
            }
        }
        .task { await loadPopular() }
    }

    // ── Nav bar ────────────────────────────────────────────────────────────────
    var navBar: some View {
        HStack {
            // Logo wordmark
            Text("Detoura")
                .font(.display(22))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.auroraGreen, Theme.auroraTeal],
                        startPoint: .leading, endPoint: .trailing
                    )
                )

            Spacer()

            if let user = authManager.currentUser {
                HStack(spacing: 10) {
                    Text("Hi, \(user.firstName)")
                        .font(.body(13))
                        .foregroundColor(Theme.textMuted)

                    Button("Sign out") { authManager.signOut() }
                        .font(.body(13))
                        .foregroundColor(Theme.textMuted)
                }
            } else {
                Button("Sign in") { showAuth = true }
                    .font(.body(14))
                    .foregroundColor(Theme.textPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Theme.cardBg)
                    .overlay(
                        Capsule().strokeBorder(Theme.glassBorder, lineWidth: 1)
                    )
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // ── Hero ───────────────────────────────────────────────────────────────────
    var hero: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Text("Your Journey,")
                    .font(.display(42))
                    .foregroundColor(Theme.textPrimary)

                Text("Two Paths.")
                    .font(.display(42))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.auroraGreen, Theme.auroraTeal],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
            }

            Text("AI-crafted itineraries — classic Tour or wild Detour.")
                .font(.body(15))
                .foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            // CTA
            Button {
                showSearch = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                    Text("Plan a trip")
                }
            }
            .buttonStyle(AuroraButtonStyle())
            .frame(maxWidth: 220)
            .padding(.top, 4)
        }
        .padding(.horizontal, 24)
    }

    // ── Popular section ────────────────────────────────────────────────────────
    var popularSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Popular journeys")
                    .font(.mono(11))
                    .foregroundColor(Theme.textMuted)
                    .textCase(.uppercase)
                    .tracking(2)
                Spacer()
            }
            .padding(.horizontal, 20)

            if loading {
                // Shimmer placeholders
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(0..<4, id: \.self) { _ in
                            ShimmerView()
                                .frame(width: 200, height: 260)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                    }
                    .padding(.horizontal, 20)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(popularTrips) { trip in
                            Button {
                                selectedTrip = trip
                            } label: {
                                TripTileView(trip: trip)
                            }
                            .buttonStyle(TripTileButtonStyle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // ── Footer note ────────────────────────────────────────────────────────────
    var footerNote: some View {
        Text("The aurora that inspired Detoura")
            .font(.display(15))
            .foregroundStyle(
                LinearGradient(
                    colors: [Theme.auroraGreen, Theme.auroraTeal, Theme.auroraGreen],
                    startPoint: .leading, endPoint: .trailing
                )
            )
            .shadow(color: Theme.auroraGreen.opacity(0.5), radius: 12)
            .shadow(color: Theme.auroraTeal.opacity(0.3), radius: 24)
            .multilineTextAlignment(.center)
    }

    // ── Load data ──────────────────────���───────────────────────────────────────
    private func loadPopular() async {
        loading = true
        popularTrips = (try? await APIClient.fetchPopular()) ?? []
        loading = false
    }
}

// ── Trip tile ──────────────────────────────────────────────────────────────────
struct TripTileView: View {
    let trip: PopularTrip
    @State private var photo: String? = nil
    

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background — photo or gradient fallback
            Group {
                if let url = photo {
                    AsyncImage(url: URL(string: url)) { phase in
                        if let img = phase.image {
                            img.resizable().scaledToFill()
                        } else {
                            gradientFill
                        }
                    }
                } else {
                    gradientFill
                }
            }
            .frame(width: 200, height: 260)
            .clipped()

            // Overlay gradient
            LinearGradient(
                colors: [.clear, Theme.night.opacity(0.85)],
                startPoint: .center, endPoint: .bottom
            )

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(trip.icon)
                    .font(.system(size: 28))

                Text(trip.city)
                    .font(.body(17, weight: .semibold))
                    .foregroundColor(Theme.textPrimary)

                Text(trip.country)
                    .font(.body(12))
                    .foregroundColor(Theme.textMuted)

                HStack(spacing: 6) {
                    Text("\(trip.days) days")
                        .font(.mono(10))
                        .foregroundColor(Theme.auroraGreen)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.auroraGreen.opacity(0.12))
                        .clipShape(Capsule())

                    if let tag = trip.tags.first {
                        Text(tag)
                            .font(.mono(10))
                            .foregroundColor(Theme.textMuted)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Theme.cardBg)
                            .clipShape(Capsule())
                    }
                }
                .padding(.top, 2)
            }
            .padding(14)
        }
        .frame(width: 200, height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Theme.glassBorder, lineWidth: 1)
        )
        .task { photo = try? await APIClient.fetchPhoto(city: trip.city)?.url }
    }

    var gradientFill: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color(hex: "0a2540"), Color(hex: "020b18")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}
// ── Tile button style ───────────────────────────────────────────────────────
struct TripTileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

