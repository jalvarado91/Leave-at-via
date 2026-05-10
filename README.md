# Leave at via

A personal iOS app showing your next available transit options — trains first — with a live widget and a smart "leave by" feature powered by on-device OCR and (optionally) Claude AI.

## Features

- **Live widget** (small + medium): next MTA subway / bus departures near you, rail prioritized
- **Dashboard**: real-time countdowns, service alert banners, today's leave-by entries
- **Leave By entries**: "Leave by 6:45 PM, via A Train → 1 Train"
- **Share extension**: share any screenshot (event invite, Maps, email) → OCR extracts destination + time → creates a leave-by entry automatically
- **AI extraction**: on-device rule-based parsing first; Claude API fallback for complex screenshots (API key optional)

## Requirements

- Xcode 16+ on macOS
- iOS 17+ device or simulator
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to generate the `.xcodeproj`

## Setup

### 1. Generate the Xcode project

```bash
brew install xcodegen
cd Leave-at-via
xcodegen generate
open LeaveAtVia.xcodeproj
```

### 2. Generate GTFS-RT protobuf Swift file

The MTA provider parses GTFS-RT binary feeds using SwiftProtobuf. You need to generate the Swift types from the official proto schema:

```bash
brew install protobuf swift-protobuf

# Download the official GTFS-RT proto
curl -O https://developers.google.com/transit/gtfs-realtime/gtfs-realtime.proto

# Generate Swift file
protoc --swift_out=. gtfs-realtime.proto

# Move to the correct location
mv gtfs-realtime.pb.swift \
  Packages/LeaveAtViaKit/Sources/LeaveAtViaKit/Transit/Resources/gtfs-realtime.pb.swift
```

### 3. Configure App Group + Team

In `project.yml`, set your `DEVELOPMENT_TEAM`. Then in Xcode, update the App Group identifier (`group.com.leaveatvia.app`) across all three targets to use your own reverse-domain prefix.

### 4. Build and run

Select the `LeaveAtVia` scheme and run on a physical device. The widget requires a device — Simulator widget testing is unreliable.

## Architecture

```
LeaveAtVia/
├── Packages/LeaveAtViaKit/       # Shared Swift Package (app + widget + share extension)
│   └── Sources/LeaveAtViaKit/
│       ├── Models/               # SwiftData models (TransitStop, Departure, LeaveByEntry, …)
│       ├── Transit/              # TransitProvider protocol, MTAProvider, OBAProvider, TransitService
│       ├── Location/             # LocationService, WalkTimeCalculator
│       ├── AI/                   # ExtractionPipeline, OCRService, RuleBasedParser, ClaudeExtractionService
│       └── Utilities/            # Keychain, AppGroupDefaults, DateParsingHelpers
├── LeaveAtVia/                   # Main app (SwiftUI)
├── LeaveAtViaWidget/             # WidgetKit extension (small + medium)
└── LeaveAtViaShare/              # Share extension (image/text → LeaveByEntry)
```

All three extension targets share data via a SwiftData store in the App Group container and lightweight settings in `UserDefaults(suiteName:)`.

## Transit Data

- **Primary (NYC)**: MTA GTFS-RT protobuf feeds — no API key required, ~15s refresh
- **Fallback (other US cities)**: OneBusAway REST API — unified JSON across dozens of agencies
- **Agency discovery**: `agencies.json` bundled in `LeaveAtViaKit`; covers NYC, BART, MBTA, CTA, King County Metro, and more

## AI Extraction Pipeline

```
Screenshot image
    └─► VisionKit OCR (on-device)
            └─► Rule-based regex parser  ─► if confidence > 0.5 → done
                    └─► Claude API (claude-haiku-4-5, optional)
                            └─► Geocoding (CLGeocoder)
                                    └─► LeaveByEntry
```

To enable Claude API extraction, add your API key in **Settings → Claude API Key**.

## Roadmap

- v1.1: Live Activities, large widget, Apple Maps routing for accurate travel time
- v2.0: iCloud sync between two users, Siri integration, watchOS complication
