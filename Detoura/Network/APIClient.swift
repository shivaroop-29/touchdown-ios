import Foundation

// ── Lambda base URL ────────────────────────────────────────────────────────────
private let BASE = "https://bwkdfr36dh4ok7dz77v675x7jy0yrpdo.lambda-url.us-east-1.on.aws"

enum APIError: LocalizedError {
    case badURL, decodingFailed(String), serverError(String)

    var errorDescription: String? {
        switch self {
        case .badURL:              return "Invalid URL."
        case .decodingFailed(let m): return "Decode error: \(m)"
        case .serverError(let m):  return m
        }
    }
}

struct APIClient {

    // Session configured for streaming — disables caching so bytes arrive incrementally
    private static let streamingSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        return URLSession(configuration: config)
    }()

    // ── Popular trips ──────────────────────────────────────────────────────────
    static func fetchPopular() async throws -> [PopularTrip] {
        let url = URL(string: "\(BASE)/popular")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([PopularTrip].self, from: data)
    }

    // ── Photo ──────────────────────────────────────────────────────────────────
    static func fetchPhoto(city: String) async throws -> PlacePhoto? {
        guard let enc = city.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "\(BASE)/photos?city=\(enc)") else { throw APIError.badURL }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try? JSONDecoder().decode(PlacePhoto.self, from: data)
    }

    // ── Connectivity ───────────────────────────────────────────────────────────
    static func fetchConnectivity(place: String, city: String, checkIn: String? = nil, checkOut: String? = nil) async throws -> [ConnectivityOption] {
        var comps = URLComponents(string: "\(BASE)/place/connectivity")!
        var items: [URLQueryItem] = [
            .init(name: "place", value: place),
            .init(name: "city",  value: city),
        ]
        if let ci = checkIn  { items.append(.init(name: "checkin",  value: ci)) }
        if let co = checkOut { items.append(.init(name: "checkout", value: co)) }
        comps.queryItems = items
        guard let url = comps.url else { throw APIError.badURL }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([ConnectivityOption].self, from: data)
    }

    // ── Stay ───────────────────────────────────────────────────────────────────
    static func fetchStay(place: String, city: String, checkIn: String? = nil, checkOut: String? = nil) async throws -> [Hotel] {
        var comps = URLComponents(string: "\(BASE)/place/stay")!
        var items: [URLQueryItem] = [
            .init(name: "place", value: place),
            .init(name: "city",  value: city),
        ]
        if let ci = checkIn  { items.append(.init(name: "checkin",  value: ci)) }
        if let co = checkOut { items.append(.init(name: "checkout", value: co)) }
        comps.queryItems = items
        guard let url = comps.url else { throw APIError.badURL }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([Hotel].self, from: data)
    }

    // ── Itinerary (NDJSON stream) ──────────────────────────────────────────────
    // Returns an AsyncStream that yields DualItinerary snapshots as chunks arrive.
    static func streamItinerary(
        city: String,
        days: Int
    ) -> AsyncThrowingStream<DualItinerary, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let enc = city.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
                          let url = URL(string: "\(BASE)/itinerary/\(enc)?days=\(days)")
                    else { throw APIError.badURL }

                    var dual = DualItinerary()
                    var tourBuffer   = ""
                    var detourBuffer = ""

                    var request = URLRequest(url: url)
                    request.setValue("application/x-ndjson", forHTTPHeaderField: "Accept")

                    let (bytes, response) = try await streamingSession.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                        throw APIError.serverError("Server returned \(httpResponse.statusCode)")
                    }

                    for try await line in bytes.lines {
                        guard !line.isEmpty,
                              let data = line.data(using: .utf8),
                              let obj  = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
                        else { continue }

                        let type = obj["type"] as? String ?? ""

                        if let done = obj["done"] as? Bool, done {
                            if type == "tour"   { dual.tourDays   = parseJSON(tourBuffer);   dual.tourDone   = true }
                            if type == "detour" { dual.detourDays = parseJSON(detourBuffer); dual.detourDone = true }
                            continuation.yield(dual)
                            continue
                        }

                        if let chunk = obj["chunk"] as? String {
                            if type == "tour"   { tourBuffer   += chunk }
                            if type == "detour" { detourBuffer += chunk }

                            if type == "tour"   { dual.tourDays   = parseJSON(tourBuffer)   }
                            if type == "detour" { dual.detourDays = parseJSON(detourBuffer) }

                            continuation.yield(dual)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    // ── JSON array parser (tolerant of incomplete trailing content) ────────────
    private static func parseJSON(_ raw: String) -> [ItineraryDay] {
        // The Lambda streams a JSON array. Try to parse whatever is complete so far.
        // Strip markdown code fences the LLM sometimes wraps around JSON
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = s.range(of: "```(?:json)?\\s*\n?", options: .regularExpression) {
            s = String(s[range.upperBound...])
        }
        if let range = s.range(of: "\n?```\\s*$", options: .regularExpression) {
            s = String(s[..<range.lowerBound])
        }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)

        if !s.hasPrefix("[") { s = "[" + s }
        // Close any open array so JSONDecoder can parse partial data
        if !s.hasSuffix("]") { s += "]" }
        // Remove trailing comma before close bracket
        s = s.replacingOccurrences(of: ",]", with: "]")

        guard let data = s.data(using: .utf8),
              let days = try? JSONDecoder().decode([ItineraryDay].self, from: data)
        else { return [] }
        return days
    }
}
