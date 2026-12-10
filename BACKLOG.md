# Backlog

Prioritized list of work for CarPlayVideo. Items move down as they ship.
Felipe owns the "Ideas" section at the bottom — add freely.

## In progress

_None._

## Next up

### P1 — Phase 0 verification in the actual car

Before deeper investment, confirm the AirPlay video gate behaves as expected
on Felipe's car.

- [ ] Update iPhone to iOS 26.4 (or later).
- [ ] Connect to CarPlay; open the Apple TV app and start a video.
- [ ] Confirm whether a "Play on CarPlay display" or AirPlay route appears.
      Result determines whether Phase 3+ delivers full video routing today
      or only audio routing until automaker firmware catches up.
- [ ] Note the car make/model + head-unit firmware version in this file.

### P1 — Apple Developer Program signup + CarPlay entitlement

- [ ] Enroll at <https://developer.apple.com/programs/> ($99/yr).
- [ ] In Xcode → Signing & Capabilities, set the team. Update
      `DEVELOPMENT_TEAM` in `project.yml` (or rely on Automatic).
- [ ] Submit the CarPlay audio entitlement request at
      <https://developer.apple.com/contact/carplay/>. Mention "personal-use,
      not for App Store distribution." Approval typically takes 1–4 weeks.
- [ ] Once approved, the entitlement key in `Resources/CarPlayVideo.entitlements`
      activates and the CarPlay scene appears in the in-car launcher.

### P2 — Polish on the playback path

- [ ] Resume positions: persist `(itemID → seconds)` in UserDefaults and
      restore on next play.
- [ ] Now Playing artwork: download `MediaItem.artworkURL` and feed it to
      `MPNowPlayingInfoCenter` via `MPMediaItemPropertyArtwork`.
- [ ] Background buffering: keep `AVPlayer` rate observation honoring waiting
      state; show a spinner during loading.
- [ ] Error toasts in `PlayerScreen` when `.failed(msg)` fires.

### P2 — Local library improvements

- [ ] Subdirectory browsing inside the Documents/Videos folder.
- [ ] Auto-extract video thumbnails (`AVAssetImageGenerator`) and cache them.
- [ ] Sort options: name, date added, duration.
- [ ] iCloud Drive sync surface for the Documents folder (via `NSUbiquitous*`).

### P2 — Plex polish

- [ ] Search bar at the section level.
- [ ] On-deck / Continue Watching surfacing.
- [ ] Switch server picker in the UI (currently first-found).
- [ ] Handle 2026 Plex Pass remote-streaming gating with a clear error.
- [ ] JWT-aware refresh when the access token rotates (Plex 2026 auth update).

### P2 — Hub polish

- [ ] Per-service "open in" override (Safari sheet vs. WKWebView) — already
      a global setting; make it per-service.
- [ ] Recents across services (which service was opened when).
- [ ] Custom service: let Felipe paste a URL + name + icon and add it to the
      grid.
- [ ] Cookie-clearing button per service in Settings.
- [ ] "Open in mobile Safari" fallback button for stubborn services.

### P2 — CarPlay scene polish

- [ ] Refresh `CPListItem` lists when `LocalLibrary` / `PlexClient` data
      changes (currently snapshotted at connect time).
- [ ] CarPlay search template (CPSearchTemplate) wired to Plex search.
- [ ] Custom Now Playing buttons: route picker, AirPlay toggle.
- [ ] Validate against Xcode's CarPlay Simulator early in each change.

### P3 — Share extension

- [ ] iOS app extension target that accepts video URLs from Safari and files
      from other apps, then imports into `LocalLibrary` or queues for
      playback.

### P3 — Picture-in-Picture for passenger-while-moving

- [ ] Auto-enter PiP when the iPhone-screen player is active and the car
      reports moving state (so the passenger can continue watching while
      driving).
- [ ] Verify `canStartPictureInPictureAutomaticallyFromInline` is honored.

### P3 — Tests

- [ ] Mock-AVPlayer state-transition tests for `PlayerEngine`.
- [ ] Plex client: snapshot tests against fixture JSON responses.
- [ ] Hub: tests for `WebServiceCatalog` URL validity.

## Done

- [x] Project scaffolding (XcodeGen, entitlements, asset stubs).
- [x] `PlayerEngine` (AVPlayer + AirPlay + PiP + AudioSession).
- [x] `NowPlayingCenter` (remote commands, Now Playing info).
- [x] Local library (Photos + Files import, persistent Documents directory).
- [x] Plex auth (PIN OAuth) + client (resource discovery, library browse,
      direct-play URLs).
- [x] YouTube IFrame Player integration.
- [x] CarPlay scene with tab bar + Now Playing.
- [x] App shell (TabView, Settings, dark theme).
- [x] Web hub with all eight streaming services (Safari sheet + WKWebView).

## Ideas (Felipe — append freely)

Format: `- one-line idea`. Move to "Next up" when committed to building.

- Cross-source "Up Next" queue that mixes local, Plex, and YouTube items.
- Voice-trigger via Siri Shortcuts (CarPlay-friendly).
- HomeKit hook: pause playback when the garage door opens.
- Auto-route preference (e.g. always AirPlay when CarPlay is connected and
  parked).
- Sleep timer / "stop at end of episode" for Plex shows.
- Background download manager for local files imported via Share.
