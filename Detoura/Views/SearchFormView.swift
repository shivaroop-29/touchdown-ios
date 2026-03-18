import SwiftUI

// 100+ global cities for autocomplete
private let ALL_CITIES = [
    "Tokyo","Paris","New York","Bali","Rome","London","Barcelona","Dubai",
    "Istanbul","Sydney","Amsterdam","Bangkok","Prague","Vienna","Lisbon",
    "Singapore","Seoul","Mumbai","Cairo","Cape Town","Buenos Aires","Mexico City",
    "Toronto","Chicago","Los Angeles","Miami","San Francisco","Berlin","Athens",
    "Budapest","Copenhagen","Stockholm","Oslo","Helsinki","Zurich","Geneva",
    "Brussels","Dublin","Edinburgh","Kyoto","Osaka","Taipei","Hong Kong",
    "Shanghai","Beijing","Reykjavik","Santorini","Marrakech","Casablanca",
    "Nairobi","Johannesburg","Lagos","Accra","Addis Ababa","Dar es Salaam",
    "Colombo","Kathmandu","Dhaka","Karachi","Lahore","Islamabad","Tehran",
    "Riyadh","Jeddah","Abu Dhabi","Doha","Kuwait City","Beirut","Amman",
    "Tel Aviv","Jerusalem","Ankara","Tbilisi","Yerevan","Baku","Almaty",
    "Tashkent","Ulaanbaatar","Phnom Penh","Vientiane","Yangon","Hanoi",
    "Ho Chi Minh City","Kuala Lumpur","Jakarta","Manila","Brisbane","Melbourne",
    "Auckland","Wellington","Lima","Bogotá","Santiago","Caracas","Quito",
    "La Paz","Asunción","Montevideo","Rio de Janeiro","São Paulo","Havana",
    "Kingston","Port-au-Prince","San José","Guatemala City","Panama City",
    "Guadalajara","Cancún","Medellín","Cartagena","Cusco","Machu Picchu",
]

struct SearchFormView: View {
    var prefilledCity: String = ""

    @State private var search    = TripSearch()
    @State private var cityInput = ""
    @State private var suggestions: [String] = []
    @State private var showSuggestions = false
    @State private var navigateToMode  = false

    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    // Header
                    VStack(spacing: 6) {
                        Text("Plan your trip")
                            .font(.display(32))
                            .foregroundColor(Theme.textPrimary)
                        Text("Where do you want to go?")
                            .font(.body(14))
                            .foregroundColor(Theme.textMuted)
                    }
                    .padding(.top, 16)

                    // ── City search ────────────────────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        label("Destination")

                        ZStack(alignment: .topLeading) {
                            VStack(spacing: 0) {
                                HStack {
                                    Image(systemName: "mappin.and.ellipse")
                                        .foregroundColor(Theme.auroraGreen)
                                        .frame(width: 20)

                                    TextField("", text: $cityInput, prompt:
                                        Text("City or destination")
                                            .foregroundColor(Theme.textMuted)
                                    )
                                    .foregroundColor(Theme.textPrimary)
                                    .font(.body(15))
                                    .autocorrectionDisabled()
                                    .onChange(of: cityInput) { _, newVal in
                                        search.city = newVal
                                        updateSuggestions(newVal)
                                    }

                                    if !cityInput.isEmpty {
                                        Button { cityInput = ""; search.city = ""; suggestions = [] } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(Theme.textMuted)
                                        }
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 13)
                                .background(Theme.cardBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: showSuggestions && !suggestions.isEmpty ? 0 : 12)
                                        .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
                                )
                                .clipShape(
                                    RoundedRectangle(cornerRadius: showSuggestions && !suggestions.isEmpty ? 0 : 12)
                                )

                                if showSuggestions && !suggestions.isEmpty {
                                    VStack(spacing: 0) {
                                        ForEach(suggestions, id: \.self) { city in
                                            Button {
                                                cityInput  = city
                                                search.city = city
                                                suggestions = []
                                                showSuggestions = false
                                            } label: {
                                                HStack {
                                                    Image(systemName: "location")
                                                        .foregroundColor(Theme.textMuted)
                                                        .frame(width: 16)
                                                    Text(city)
                                                        .font(.body(14))
                                                        .foregroundColor(Theme.textPrimary)
                                                    Spacer()
                                                }
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10)
                                            }
                                            if city != suggestions.last {
                                                Divider().background(Theme.glassBorderWeak)
                                            }
                                        }
                                    }
                                    .background(Color(hex: "030e20"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 0)
                                            .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
                                    )
                                    .clipShape(
                                        RoundedRectangle(cornerRadius: 12)
                                    )
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // ── Dates ──────────────────────────────────────────────
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            label("Check in")
                            DatePicker("", selection: $search.checkIn, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .accentColor(Theme.auroraGreen)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Theme.cardBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            label("Check out")
                            DatePicker("", selection: $search.checkOut,
                                       in: search.checkIn...,
                                       displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .accentColor(Theme.auroraGreen)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Theme.cardBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // ── Duration pill ──────────────────────────────────────
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(Theme.auroraGreen)
                        Text("\(search.days) \(search.days == 1 ? "day" : "days")")
                            .font(.mono(13))
                            .foregroundColor(Theme.auroraGreen)
                        Spacer()
                        Text("trip duration")
                            .font(.body(12))
                            .foregroundColor(Theme.textMuted)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Theme.auroraGreen.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Theme.auroraGreen.opacity(0.2), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    // ── CTA ────────────────────────────────────────────────
                    NavigationLink(destination: ModeSelectView(search: search)) {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                            Text("Generate itinerary")
                        }
                    }
                    .buttonStyle(AuroraButtonStyle(disabled: search.city.isEmpty))
                    .disabled(search.city.isEmpty)
                    .padding(.top, 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .background(Theme.night)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(Theme.textPrimary)
                }
            }
        }
        .toolbarBackground(.clear, for: .navigationBar)
        .onAppear {
            if !prefilledCity.isEmpty {
                cityInput   = prefilledCity
                search.city = prefilledCity
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.mono(10))
            .foregroundColor(Theme.textMuted)
            .textCase(.uppercase)
            .tracking(1.5)
    }

    private func updateSuggestions(_ input: String) {
        guard !input.isEmpty else { suggestions = []; showSuggestions = false; return }
        let q = input.lowercased()
        suggestions = ALL_CITIES.filter { $0.lowercased().hasPrefix(q) }.prefix(5).map { $0 }
        showSuggestions = !suggestions.isEmpty
    }
}
