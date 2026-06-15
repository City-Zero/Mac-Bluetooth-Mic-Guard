import AppKit

final class SpotifyPlaybackProvider: PlaybackProvider {
    let id = "spotify"
    let displayName = "Spotify"

    private let script = NSAppleScript(source: """
    tell application "Spotify"
        if player state is playing then return "playing"
        if player state is paused then return "paused"
        return "stopped"
    end tell
    """)

    func currentState() -> PlaybackState {
        guard NSWorkspace.shared.runningApplications.contains(where: { $0.bundleIdentifier == "com.spotify.client" }) else {
            return .notRunning
        }

        var error: NSDictionary?
        guard let output = script?.executeAndReturnError(&error).stringValue else {
            return .unknown
        }
        return PlaybackState(rawValue: output) ?? .unknown
    }
}
