import Foundation

// Shapes
struct ReccoRecsEnvelope: Decodable {
    let content: [ReccoShortTrack]
}
struct ReccoShortTrack: Decodable {
    let id: String
    let trackTitle: String?
    let href: String?                 // Spotify track URL (optional)
    let artists: [Artist]?
    struct Artist: Decodable { let name: String }
}

struct ReccoTrackDetail: Decodable {
    let id: String
    let trackTitle: String
    let artists: [Artist]
    let href: String?                 // Spotify link if available
    struct Artist: Decodable { let name: String }
}

final class ReccoBeatsClient {
    private let base = URL(string: "https://api.reccobeats.com/v1")!

    /// Builds the request URL. When `targets` is set, results are steered towards
    /// the middle of each audio feature range.
    func recommendationURL(seeds: [String], size: Int, targets: RecFeatures? = nil) -> URL {
        var comps = URLComponents(url: base.appendingPathComponent("track/recommendation"),
                                  resolvingAgainstBaseURL: false)!
        var items = [
            URLQueryItem(name: "size", value: String(size)),
            URLQueryItem(name: "seeds", value: seeds.joined(separator: ",")),
        ]
        if let targets {
            items += [
                URLQueryItem(name: "valence", value: midpoint(targets.valence)),
                URLQueryItem(name: "energy", value: midpoint(targets.energy)),
                URLQueryItem(name: "danceability", value: midpoint(targets.danceability)),
                URLQueryItem(name: "tempo", value: midpoint(targets.tempo)),
                URLQueryItem(name: "featureWeight", value: "5"),   // API maximum
            ]
        }
        comps.queryItems = items
        return comps.url!
    }

    private func midpoint(_ range: ClosedRange<Double>) -> String {
        let middle = (range.lowerBound + range.upperBound) / 2
        return String((middle * 1000).rounded() / 1000)
    }

    /// Returns BOTH: Recco IDs and any inline Spotify hrefs (to avoid extra round trips)
    func getRecommendations(
        seeds: [String],
        size: Int = 25,
        targets: RecFeatures? = nil
    ) async throws -> [ReccoShortTrack] {
        let url = recommendationURL(seeds: seeds, size: size, targets: targets)
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard http.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? "<no body>"
            throw NSError(domain: "ReccoBeats", code: http.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: "recommendation \(http.statusCode): \(body)"])
        }

        // Real shape: { content: [ ...track objects... ] }
        do {
            return try JSONDecoder().decode(ReccoRecsEnvelope.self, from: data).content
        } catch {
            let body = String(data: data, encoding: .utf8) ?? "<non-utf8 body>"
            throw NSError(domain: "ReccoBeats", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "recommendation decode failed: \(error). Body: \(body)"])
        }
    }

    func getTrackDetail(id: String) async throws -> ReccoTrackDetail {
        let url = base.appendingPathComponent("track/\(id)")
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard http.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? "<no body>"
            throw NSError(domain: "ReccoBeats", code: http.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: "track \(http.statusCode): \(body)"])
        }

        do {
            return try JSONDecoder().decode(ReccoTrackDetail.self, from: data)
        } catch {
            let body = String(data: data, encoding: .utf8) ?? "<non-utf8 body>"
            throw NSError(domain: "ReccoBeats", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "track decode failed for \(id): \(error). Body: \(body)"])
        }
    }

    /// href → spotify:track:ID
    func spotifyURI(fromHref href: String?) -> String? {
        guard let href, let id = href.split(separator: "/").last else { return nil }
        return "spotify:track:\(id)"
    }
}

