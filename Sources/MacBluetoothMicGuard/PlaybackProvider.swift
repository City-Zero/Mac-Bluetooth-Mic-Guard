enum PlaybackState: String {
    case playing
    case paused
    case stopped
    case notRunning
    case unknown
}

protocol PlaybackProvider {
    var id: String { get }
    var displayName: String { get }

    func currentState() -> PlaybackState
}

final class PlaybackProviderRegistry {
    let providers: [PlaybackProvider] = [
        SpotifyPlaybackProvider()
    ]

    var defaultProvider: PlaybackProvider {
        providers[0]
    }

    func provider(id: String) -> PlaybackProvider? {
        providers.first { $0.id == id }
    }
}
