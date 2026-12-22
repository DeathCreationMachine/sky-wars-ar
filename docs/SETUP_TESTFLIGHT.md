# TestFlight setup

The archive workflow is ready. It stays inert until these GitHub Actions secrets exist.

## Secrets

| Secret | Value |
| --- | --- |
| `ASC_KEY_ID` | App Store Connect API key ID |
| `ASC_ISSUER_ID` | App Store Connect issuer ID |
| `ASC_KEY_P8` | Contents of the `.p8` private key |
| `APPLE_TEAM_ID` | 10-character Apple team ID |
| `DIST_P12_B64` | Base64 of the Apple Distribution `.p12` |
| `DIST_P12_PASSWORD` | Password for that `.p12` |
| `PROFILES_TGZ_B64` | Base64 of a `.tgz` that contains the App Store `.mobileprovision` files at archive root |

Encode locally:

```bash
base64 -i dist.p12 | tr -d '\n' > dist.p12.b64
tar -czf profiles.tgz *.mobileprovision
base64 -i profiles.tgz | tr -d '\n' > profiles.tgz.b64
```

## App Store Connect

1. Create the app with bundle ID `com.khalidsaif.skywarsar`.
2. Create an App Store distribution profile for that bundle ID.
3. Create an API key with App Manager access and download the `.p8` once.

## Trigger

1. Push this repository to GitHub.
2. Add the secrets under Settings → Secrets and variables → Actions.
3. Open Actions → TestFlight → Run workflow.

The unsigned CI build on `macos-15` does not need these secrets. It generates the Xcode project with XcodeGen, runs unit tests, and builds the app.

## Device install without TestFlight

On a Mac:

```bash
brew install xcodegen
xcodegen generate
open SkyWarsAR.xcodeproj
```

Select your team, run on iPhone 17e, and allow Camera, Motion, and Local Network.

Useful launch arguments in the scheme: `--screen=home`, `--screen=armory`, `--screen=solo`, `--screen=lobby`, `--screen=result`, `--debug-arena`.
