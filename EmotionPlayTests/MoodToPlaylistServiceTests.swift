import Testing
import Foundation
@testable import EmotionPlay

@Suite("Mood to playlist")
struct MoodToPlaylistServiceTests {

    @Test("Every mood has seed tracks", arguments: Mood.allCases)
    func testEveryMoodHasSeeds(mood: Mood) {
        let seeds = MoodToPlaylistService.recommendationInput(for: mood).seeds
        #expect((1...5).contains(seeds.count))   // ReccoBeats accepts 1 to 5
        #expect(seeds.allSatisfy { $0.count == 22 })
    }

    @Test("Calm and anxious send audio feature targets", arguments: [Mood.calm, .anxious])
    func testTargetsAreSent(mood: Mood) throws {
        let input = MoodToPlaylistService.recommendationInput(for: mood)
        let url = ReccoBeatsClient().recommendationURL(seeds: input.seeds, size: 20, targets: input.targets)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let names = Set(items.map(\.name))
        #expect(names.isSuperset(of: ["valence", "energy", "danceability", "tempo", "featureWeight"]))
    }

    @Test("No targets are sent when none are given")
    func testNoTargets() {
        let url = ReccoBeatsClient().recommendationURL(seeds: ["abc"], size: 20)
        #expect(url.query == "size=20&seeds=abc")
    }
}
