import Foundation

final class MoodToPlaylistService {
    private let recco: ReccoBeatsClient
    private let spotify: SpotifyPlaylistService

    private static let happySeeds = ["3AJwUDP919kvQ9QcozQPxg", "6habFhsOp2NvshLv26DqMb"]
    private static let sadSeeds = ["4iJyoBOLtHqaGxP12qzhQI", "3ZCTVFBt2Brf31RLEnCkWJ"]
    private static let angrySeeds = ["0eGsygTp906u18L0Oimnem", "2EqlS6tkEnglzr7tkKAAYD"]
    private static let energeticSeeds = ["0VjIjW4GlUZAMYd2vXMi3b", "7ytR5pFWmSjzHJIeQkgog4"]

    /// Seed tracks for a mood. Moods without their own seeds borrow from nearby moods
    /// and use audio feature targets to steer the results. The switch has no default,
    /// so adding a mood without seeds is a compile error.
    static func recommendationInput(for mood: Mood) -> (seeds: [String], targets: RecFeatures?) {
        switch mood {
        case .happy:       return (happySeeds, nil)
        case .sad:         return (sadSeeds, nil)
        case .angry:       return (angrySeeds, nil)
        case .energetic:   return (energeticSeeds, nil)
        case .calm:        return ([sadSeeds[0], happySeeds[0]], features(for: mood))
        case .anxious:     return ([energeticSeeds[0], angrySeeds[1]], features(for: mood))
        case .melancholic: return (sadSeeds, features(for: mood))
        case .focused:     return ([sadSeeds[0], happySeeds[0]], features(for: mood))
        case .nostalgic:   return ([sadSeeds[1], happySeeds[1]], features(for: mood))
        }
    }

    init(recco: ReccoBeatsClient, spotify: SpotifyPlaylistService) {
        self.recco = recco
        self.spotify = spotify
    }

    func createPlaylist(for mood: Mood) async throws -> String {
        // 1) Get recs (includes href in each item)
        let input = Self.recommendationInput(for: mood)
        let recs = try await recco.getRecommendations(seeds: input.seeds, size: 20, targets: input.targets)

        // 2) Build Spotify URIs, using href when present; fetch detail only if needed
        var uris: [String] = []
        uris.reserveCapacity(recs.count)

        for item in recs {
            if let uri = recco.spotifyURI(fromHref: item.href) {
                uris.append(uri)
            } else {
                // Fallback: get detail → href
                let detail = try await recco.getTrackDetail(id: item.id)
                if let uri = recco.spotifyURI(fromHref: detail.href) {
                    uris.append(uri)
                }
            }
        }

        // 3) Create playlist and add tracks
        let playlistName = "EmotiPlay – \(mood.rawValue.capitalized)"
        let playlistId = try await spotify.createPlaylist(named: playlistName, isPublic: false)
        try await spotify.addTracks(uris, to: playlistId)
        return playlistId
    }
}
