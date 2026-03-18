import Foundation
import Observation

// ── Popular trip tile ──────────────────────────────────────────────────────────
struct PopularTrip: Identifiable, Codable, Hashable {
    let id:        String
    let city:      String
    let country:   String
    let days:      Int
    let tags:      [String]
    let gradient:  String   // CSS gradient string — we parse key colors from it
    let icon:      String
    let highlight: String
}

// ── Itinerary day ──────────────────────────────────────────────────────────────
struct ItineraryDay: Identifiable, Codable, Hashable {
    let day:         Int
    let place:       String
    let description: String
    let duration:    String
    let highlight:   String

    var id: Int { day }
}

// ── Dual itinerary (Tour + Detour) ────────────────────────────────────────────
struct DualItinerary {
    var tourDays:   [ItineraryDay] = []
    var detourDays: [ItineraryDay] = []
    var tourDone:   Bool = false
    var detourDone: Bool = false

    var isComplete: Bool { tourDone && detourDone }
}

// ── Shared itinerary streamer ─────────────────────────────────────────────────
@Observable
class ItineraryStreamer {
    var dual = DualItinerary()
    var isStreaming = false
    var error: String?

    private var streamTask: Task<Void, Never>?
    private var currentCity = ""
    private var currentDays = 0

    var tourHighlights: [String] {
        dual.tourDays.prefix(3).map { $0.highlight }
    }

    var detourHighlights: [String] {
        dual.detourDays.prefix(3).map { $0.highlight }
    }

    func startIfNeeded(city: String, days: Int) {
        guard city != currentCity || days != currentDays else { return }
        currentCity = city
        currentDays = days
        restart()
    }

    func restart() {
        streamTask?.cancel()
        dual = DualItinerary()
        error = nil
        isStreaming = true

        streamTask = Task { @MainActor in
            do {
                for try await snapshot in APIClient.streamItinerary(city: currentCity, days: currentDays) {
                    guard !Task.isCancelled else { return }
                    self.dual = snapshot
                }
            } catch is CancellationError {
                return
            } catch {
                self.error = error.localizedDescription
            }
            self.isStreaming = false
        }
    }
}

// ── Connectivity option ────────────────────────────────────────────────────────
struct ConnectivityOption: Identifiable, Codable {
    let type:  String
    let icon:  String
    let label: String
    let name:  String
    let href:  String

    var id: String { type }
}

// ── Hotel ─────────────────────────────────────────────────────────────────────
struct Hotel: Identifiable, Codable {
    let name: String
    let href: String

    var id: String { name }
}

// ── Photo ─────────────────────────────────────────────────────────────────────
struct PlacePhoto: Codable {
    let url:    String
    let credit: String
}

// ── Trip search parameters ─────────────────────────────────────────────────────
struct TripSearch {
    var city:     String = ""
    var checkIn:  Date   = Date()
    var checkOut: Date   = Calendar.current.date(byAdding: .day, value: 5, to: Date()) ?? Date()

    var days: Int {
        max(1, Calendar.current.dateComponents([.day], from: checkIn, to: checkOut).day ?? 1)
    }

    var checkInString:  String { DateFormatter.apiDate.string(from: checkIn) }
    var checkOutString: String { DateFormatter.apiDate.string(from: checkOut) }
}

extension DateFormatter {
    static let apiDate: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let display: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()
}

// ── Trip mode ─────────────────────────────────────────────────────────────────
enum TripMode {
    case tour, detour

    var label:     String { self == .tour ? "Tour"   : "Detour" }
    var subtitle:  String { self == .tour ? "Classic" : "Wild"  }
    var number:    String { self == .tour ? "01"     : "02"     }
    var isTour:    Bool   { self == .tour }
}

// ── Auth user ─────────────────────────────────────────────────────────────────
struct AuthUser: Codable, Equatable {
    let email: String
    let name:  String

    var firstName: String { name.components(separatedBy: " ").first ?? name }
}
