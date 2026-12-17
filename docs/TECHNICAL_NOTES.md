# Technical notes

## Architecture and dependencies

- The app uses protocols for `PlaceSearchService`, `LocationService`, `RouteNavigationService`, `PlanRepository`, and `AccountRepository`. `HomeMapViewModel` accepts injectable service/repository implementations, which makes the core logic unit-testable.
- The UI mostly consumes snapshot value types while SwiftData models remain in repositories. This is a useful boundary to preserve.
- No external package dependencies are declared. MapKit/Apple Maps, Core Location, SwiftData, and AuthenticationServices are the platform dependencies.
- Most home flow/state is concentrated in `Plotly/Views/HomeMapScreen.swift` (about 2,500 lines) and `Plotly/ViewModels/HomeMapViewModel.swift` (about 900 lines). Extract cohesive features incrementally as they change.

## Search and place identity

- `MapKitPlaceSearchService` wraps `MKLocalSearchCompleter` with a single stored checked continuation. Cancellation is not propagated to that continuation, and the completer callback has no request token. `HomeMapViewModel.scheduleSearch()` cancels prior tasks but retains old suggestions while a new query is pending; a canceled task can also write `isSearching = false` after a newer task starts.
- Autocomplete IDs are built from `title|subtitle`; repository duplicate prevention compares exact `placeID` strings. Similar places returned with different completion text may not deduplicate consistently.
- Search depends on Apple’s MapKit service and network access. The current unit tests use mocks and do not verify live service behavior.

## Location and maps

- `CoreLocationService` requests when-in-use permission and requests a one-shot location. The home view model starts this on load. Denial returns `nil`; the map then uses a hard-coded San Francisco region if there are no stops.
- The map draws `MapPolyline(coordinates: stops.map(\.coordinate))`. This connects points directly; it does not request road geometry or travel-time estimates.
- `RoutePlanner` uses `CLLocation.distance(from:)` for nearest/farthest heuristics. It does not account for roads, traffic, opening hours, or appointment windows.
- The route overview bounds use min/max latitude and longitude; this simple bounding approach does not handle routes crossing the antimeridian.

## Navigation progress

- `AppleMapsRouteNavigationService` opens driving directions for one `PlanStopSnapshot` at a time.
- **Provider boundary:** Outbound directions use `RouteNavigationService`, injected into `HomeMapViewModel` through `RouteNavigationServiceFactory`. The view model passes one stop and receives a success Boolean. The factory currently returns the Apple Maps adapter; navigation UI copy is provider-neutral. A Google Maps adapter is not implemented. Replacing only the external handoff remains a contained adapter/factory change; replacing the in-app map or search is broader because those use MapKit types, including `MapFeature`.
- The Apple adapter uses `MKMapItem(location:address:)`, the current MapKit initializer, rather than deprecated `MKPlacemark` construction.
- This seam covers only opening external directions to one stop. It does not abstract multi-stop navigation, road routing, ETA, traffic, or in-app map rendering. The in-app map is SwiftUI MapKit, and `PlaceSearchService` exposes MapKit's `MapFeature`; replacing Apple map/search integration with Google Maps would affect more than the navigation adapter and would need a broader provider-neutral map/search design.
- Legs persist `notStarted`, `inProgress`, or `completed`. `PlanStop.progressStateRawValue` is optional and the legacy `isCompleted` field remains as a compatibility fallback, so old completed flags map to completed and old incomplete stops map to not-started. `Plan.completedAt` stores trip completion independently, and `Plan.activeNavigationStopID` persists which in-progress leg is being navigated.
- On app load and each foreground return, the view model requests one location fix. Backgrounding cancels any in-flight request; Plotly does not continuously track location in the background. The proximity prompt requires distance at most 200 m, horizontal accuracy at most 100 m, and a sample no older than 60 seconds. Those are implementation defaults, not user-tuned settings.
- If near the persisted active leg, the app asks whether it is complete. Confirming marks that leg complete and highlights the next leg without opening Maps automatically. “Still in progress” leaves the leg in progress. Returning to Plotly alone never completes a stop. If location is denied or fails the age/accuracy checks, the prompt is skipped and manual progress actions remain available.
- Trip completion is separate from leg completion. A user can close a trip with unfinished legs; reopening it preserves each leg’s state. Adding a new stop to a closed trip reopens it.
- Core Location's `horizontalAccuracy` is the radius of uncertainty around the reported coordinate ([CLLocation documentation](https://developer.apple.com/documentation/corelocation/cllocation?changes=l_7&language=objc)). Proximity asks for confirmation; it never completes a leg automatically.
- SwiftData performs automatic migrations for compatible model changes; these new model fields are additive optionals. Persistence upgrade behavior still needs a real-device test. See [SwiftData model container migration behavior](https://developer.apple.com/documentation/swiftdata/modelcontainer).
- The protocol boundary and state transitions have not been verified on a physical device. No test suite was run for this change.

## Persistence and account data

- The app creates a local SwiftData `ModelContainer` for `UserAccount`, `Plan`, and `PlanStop` using the default local configuration.
- Repositories save changes through `ModelContext`; no cloud container/backend was found. A successful Sign in with Apple flow creates/selects a local profile; it does not synchronize routes across devices.
- Container initialization uses `fatalError`. No explicit `SchemaMigrationPlan` or recovery UI was found. Introduce a migration/recovery strategy before shipping user data across schema updates.
- Account UI offers sign-out but no delete-account flow. If account creation remains, review current App Store account-deletion guidance.

## Deferred address import

- The menu entry and sheet presentation are hidden for preliminary testing; importer code remains in `HomeMapScreen.swift`, `HomeMapViewModel.swift`, and `MapKitPlaceSearchService.swift`.
- The Apple Maps short-link path uses `URLSession` to retrieve HTML and regex-scans it for URLs. This is brittle. Apple Maps terms restrict scraping/extracting Map Data; recheck current terms and prefer documented APIs before re-enabling this flow.

## Privacy and platform configuration

- `@AppStorage` is used for appearance and active-account state. Apple documents `UserDefaults` as a required-reason API. No `PrivacyInfo.xcprivacy` is present in the inspected tree; add the appropriate manifest entry and verify the archived app.
- `Plotly/Plotly.entitlements` is empty while `LoginScreen` presents Sign in with Apple. Verify the capability, App ID, and release provisioning setup if this flow remains.
- `NSLocationWhenInUseUsageDescription` is set in both app build configurations.
- The project currently uses Swift 5 language mode and main-actor default isolation. Consider complete strict-concurrency checking and a staged Swift 6 migration.
- `ObservableObject`/`@Published` is used for view models. SwiftUI Observation is available from iOS 17 and is an optional modernization path for this app’s current deployment target.

## Tests and verification

- The unit suite contains repository, route-planner, search, import, and navigation-state tests, with mock service implementations. It is concentrated in `PlotlyTests/PlotlyTests.swift`; several asynchronous tests use fixed sleeps.
- UI tests are launch/performance/screenshot scaffolding and do not assert the main user flows.
- A Debug simulator build succeeded on 2026-12-15 after the import entry point was hidden. No real-device test or test-suite run is recorded.

## References to recheck before release

Checked during the review on 2026-12-16; requirements can change:

- [Codex repository instructions and AGENTS.md](https://developers.openai.com/cookbook/examples/codex/iterating-development-workflows-with-codex)
- [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Apple UserDefaults / required-reason API documentation](https://developer.apple.com/documentation/foundation/userdefaults?changes=_8)
- [Apple Swift 6 strict concurrency guidance](https://developer.apple.com/documentation/swift/adoptingswift6?changes=_1)
- [Apple SwiftUI model data and Observation](https://developer.apple.com/documentation/SwiftUI/Managing-model-data-in-your-app)
- [Xcode system requirements](https://developer.apple.com/xcode/system-requirements)
- [App Store submission requirements](https://developer.apple.com/app-store/submitting/)
