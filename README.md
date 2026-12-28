# EmotionPlay

An iOS app that reads the mood in a photo of your face and turns it into a Spotify playlist.

## How it works

1. **Pick a photo.** The app first checks that it contains a face.
2. **Detect the mood on the device.** A bundled Core ML model (`EmotiPlayFinal.mlmodel`) classifies the expression. Results under 25% confidence are rejected with tips for a better photo.
3. **Build the playlist.** Seed tracks for the mood go to the ReccoBeats API, and the recommended tracks are added to a new private playlist in the user's Spotify account.
4. **Keep a history.** Each result is saved in the app, and the latest mood is shared with a Home Screen widget.

## Built with

- Swift, SwiftUI, WidgetKit
- Core ML for on-device mood detection
- Spotify Web API, with OAuth 2.0 and PKCE so no client secret ships in the app
- ReccoBeats API for recommendations

## Project structure

| Folder | What's in it |
|---|---|
| `EmotionPlay/Views`, `ViewModels` | SwiftUI screens and MVVM view models |
| `EmotionPlay/Services` | Core ML inference, Spotify and ReccoBeats clients |
| `EmotionPlay/Protocols` | Interfaces for inference, auth and playlists, so tests can use mocks |
| `EmotiPlay`, `EmotiPlayWidget` | Widget code |
| `EmotionPlayShareExtension` | Share extension |
| `EmotionPlayTests`, `EmotionPlayUITests` | Unit and UI tests |

## Running it

1. Open `EmotionPlay.xcodeproj` in Xcode. The project targets iOS 18.5, and some targets need iOS 26.
2. Create an app in the Spotify developer dashboard with the redirect URI `emotionplay://callback`.
3. Put your client ID in `EmotionPlay/Services/SpotifyAuthManager.swift`.
4. Run the app, connect Spotify in the Profile tab, then choose a photo.

## Known limitation

Playlists are set up for happy, sad, angry and energetic. The model can also return calm and anxious, which don't have seed tracks yet.

## Team

Built by Kartikay Singh and Wilson Wong.
