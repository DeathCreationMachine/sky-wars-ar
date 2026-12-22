# Sky Wars AR : Laser Tag — Technical Design

## Stack

- iOS 18+, Swift, SwiftUI
- ARKit + RealityKit for the live camera, first-person blaster, drones, and bosses
- Apple Vision `VNDetectHumanRectanglesRequest` on throttled AR frames
- Core Motion via ARKit world tracking
- MultipeerConnectivity for nearby host/join and 4-letter squad codes
- AVAudioEngine synthesized SFX, UIKit / Core Haptics
- StoreKit 2 catalog placeholder
- XcodeGen `project.yml` — no `.sks` or `.rcproject` assets

## Modules

`SkyWarsCore` is a Swift package with no ARKit or UIKit dependency. It owns weapons, Gunsmith formulas, wave direction, match state, Tag Cards, Supply Drops, packets, and profile coding. Linux CI runs `swift test`.

The iOS target owns AR, Vision, Multipeer, audio, haptics, persistence (`UserDefaults` JSON), and UI.

All 3D content is procedural `MeshResource` geometry with PBR or unlit materials.

## Runtime flow

1. Home / Armory load the local profile.
2. Solo starts an `ARWorldTrackingConfiguration` session, or a non-AR debug arena on Simulator.
3. The blaster rig is camera-anchored. FIRE raycasts from the screen center.
4. Squad Tag hosts or joins `_skywarsar._tcp` / `_skywarsar._udp`.
5. Vision draws lock boxes. A locked FIRE sends a `HitPayload`. The host applies damage through `MatchStateMachine`.

## Debug

Launch arguments:

- `--screen=home|armory|solo|lobby|result|safety|store|supply|squad`
- `--debug-arena` forces the Simulator arena on device

Single-phone Squad Tag: host, add DEBUG OPPONENT, start, fire at the moving lock box.

## Orientation

The shipping target is landscape left and right. Portrait can be added later by expanding `UISupportedInterfaceOrientations` and rechecking Vision orientation mapping.

## Privacy

Camera frames and Vision results stay in memory on device. The privacy manifest declares UserDefaults access only. No ad or tracking SDKs.
