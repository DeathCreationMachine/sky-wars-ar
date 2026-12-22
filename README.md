# Sky Wars AR : Laser Tag

Home-screen name: Sky Wars AR. Original privacy-first AR laser tag and drone shooter for iOS 18+. Solo waves and bosses run in the player's room. Squad Tag is local multiplayer over MultipeerConnectivity. Camera frames and person detection stay on device.

## Layout

- `Sources/SkyWarsCore` — pure Swift rules, no ARKit or UIKit
- `Tests/SkyWarsCoreTests` — core unit tests (`swift test`)
- `App` — SwiftUI, ARKit, RealityKit, Vision, MultipeerConnectivity
- `project.yml` — XcodeGen spec
- `docs` — GDD, TDD, TestFlight setup
- `.github/workflows` — Linux core tests, macOS iOS build, TestFlight archive

## Core tests

```bash
swift test
```

## iOS project

```bash
brew install xcodegen
xcodegen generate
open SkyWarsAR.xcodeproj
```

Bundle ID: `com.khalidsaif.skywarsar`

See `docs/SETUP_TESTFLIGHT.md` for signing secrets and the TestFlight workflow.
