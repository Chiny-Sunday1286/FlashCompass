# FlashCompass

A one-screen iOS utility: live compass dial + flashlight with brightness
control. Built with SwiftUI, no third-party dependencies.

![iOS 16+](https://img.shields.io/badge/iOS-16.0%2B-blue)

## Features

- **Compass** — canvas-drawn dial with 5° ticks, cardinal letters, and a
  fixed red north pointer. Heading is unwrapped so the dial never spins
  359° the wrong way across north, and eases smoothly between readings.
- **Flashlight** — torch toggle with a 5–100% brightness slider
  (`setTorchModeOn(level:)`, works from iOS 6 up). Gracefully disables
  itself on devices without a torch.
- **Honest calibration** — figure-8 prompt whenever the magnetometer
  reports negative accuracy; location-permission guidance in-UI.
- Dark-first UI with a matching launch screen and single-size app icon.

## Requirements

- iOS 16.0+ (camera torch + CoreLocation heading; When-In-Use location)
- Xcode 16 (`FlashCompass.xcodeproj`, scheme `FlashCompass`)

## Build

```sh
xcodebuild -project FlashCompass.xcodeproj -scheme FlashCompass \
  -sdk iphoneos -configuration Release build
```

> On build hosts without the full iOS platform component installed,
> sources can be validated with:
> `xcrun swiftc -typecheck -sdk "$(xcrun --sdk iphoneos --show-sdk-path)" -target arm64-apple-ios16.0 -parse-as-library FlashCompass/*.swift`

## Structure

| File                | Role                                        |
|---------------------|---------------------------------------------|
| `FlashCompassApp`   | App entry, forced dark scheme               |
| `ContentView`       | Layout + `CompassDial` canvas               |
| `CompassManager`    | CLLocationManager heading + authorization   |
| `TorchManager`      | AVCaptureDevice torch state + level         |

## License

MIT
