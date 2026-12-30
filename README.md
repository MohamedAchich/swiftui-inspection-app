# Field inspection app – SwiftUI (iOS)

An offline-first iOS app for field technicians: a list of site inspections, a checklist screen to mark each item
Pass / Fail / N/A, a live score, and a **Sync** button that pushes the edits made without a connection.

## Structure (Swift package)

| Target | Contents |
|---|---|
| `InspectionCore` | `Codable` models, an `async/await` REST client behind an `HTTPTransport` protocol, an **actor**-based offline `SyncQueue` saved to disk, and the `@Observable` `InspectionStore` view model |
| `InspectionUI` | SwiftUI screens: `NavigationStack`, `List`, `ProgressView`, `Picker`, pull to refresh, toolbar sync button |
| `InspectionCoreTests` | XCTest suite with a mocked transport (scoring, decoding, error status, queue retry, persistence, view model) |

## Run

```bash
swift test                    # Linux or macOS (InspectionUI is skipped where SwiftUI is not available)
open Package.swift            # Xcode: pick the InspectionUI scheme and an iOS 17 simulator
```

To use it in an app target, create an iOS app in Xcode, add this package, and show
`InspectionListView(store: InspectionStore(api: InspectionAPI(baseURL: …), queue: SyncQueue(api: …)))`.

CI runs `swift test` in the `swift:6.0` container and builds the package for the iOS Simulator with `xcodebuild` on macOS.
