# Senior iOS code review

I reviewed the current workspace, including the recent change that hides address import from the menu. This is a static code review; I made no changes and did not run tests.

**Overall:** Plotly has a sensible starting architecture for a prototype. Its service and repository protocols, dependency injection, and value snapshots make core behavior testable. It is **not yet easy to extend safely**: several correctness risks sit in asynchronous flows, and most of the UI and view-model logic is concentrated in two very large files.

**Follow-up status (2026-12-17):** The navigation-on-return finding below has been addressed: returning from Apple Maps alone no longer completes a stop. The search cancellation finding has also been addressed in source with per-query completer/continuation ownership and request-ID guards. Both fixes compile in a Debug simulator build; neither has been verified against live MapKit on a physical device. The review findings below preserve the original audit snapshot and should be read with this status note.

## High-priority findings

1. **Returning from Apple Maps marks a stop visited automatically.** `HomeMapScreen` calls `completeActiveNavigationStopOnReturn()` when the app becomes active, and that method saves the stop as complete. Returning can mean the user canceled or switched apps, so this can corrupt route progress. See `Plotly/Views/HomeMapScreen.swift:274` and `Plotly/ViewModels/HomeMapViewModel.swift:562`.

2. **Search state can go stale during typing.** A new query of two or more characters leaves the old suggestions visible while the next request runs. A canceled older task can also set `isSearching` to `false` after a newer search has started. The search service stores one checked continuation and doesn’t connect task cancellation to it, so clearing search or backgrounding can leave work pending. See `Plotly/ViewModels/HomeMapViewModel.swift:630` and `Plotly/Services/MapKitPlaceSearchService.swift:8`.

3. **Account behavior and data ownership need a clear product decision.** Apple sign-in creates a local `UserAccount`; routes are stored on device, with no cross-device sync. The UI promises routes “under your account,” and the account menu provides sign-out but no delete-account action. Apple’s current review guidelines require in-app account deletion for apps that support account creation, and require an accessible privacy-policy link. Confirm how the local profile flow is treated, then either provide deletion and accurate local-storage wording or remove account creation for this release. [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)

4. **There is no recovery path for SwiftData startup failure.** `PlotlyApp` calls `fatalError` if the model container cannot be created, which crashes at launch instead of presenting a recoverable error. The models also have no explicit schema migration plan. See `Plotly/PlotlyApp.swift:60` and `Plotly/Models/PlanModels.swift:1`. Plan how schema changes will be migrated before users have valuable saved routes.

5. **The privacy manifest is missing.** The app uses `@AppStorage`, which accesses `UserDefaults`; Apple documents `UserDefaults` as a required-reason API. There is no `PrivacyInfo.xcprivacy` in the project. Add the correct declaration and make sure the app’s privacy disclosures cover local account information, location, and MapKit use. [Apple’s UserDefaults documentation](https://developer.apple.com/documentation/foundation/userdefaults?changes=_8)

## Maintainability and platform behavior

- **The main UI is difficult to change safely.** `Plotly/Views/HomeMapScreen.swift` is about 2,500 lines and contains the screen composition, route drawer, search panel, custom itinerary sheet, navigation controls, and multiple editors. `Plotly/ViewModels/HomeMapViewModel.swift` is about 900 lines and owns search, import, route changes, map pinning, deletion, and navigation progress. Split by responsibility as new work is done; a broad rewrite is not needed.

- **The custom sheet and keyboard behavior need device coverage.** The app calculates its own sheet heights and map insets, observes keyboard frame notifications, and combines a long-press gesture with map dragging. These choices can be valid, but they add edge cases across iPhone, iPad, rotation, and accessibility text sizes. The project targets both device families, while there are no meaningful UI tests for these layouts.

- **Location permission is requested immediately on screen load.** `load()` requests location as soon as the home screen appears. If permission is denied, the map falls back to San Francisco, even when the user is elsewhere. Consider requesting location when the user first needs a location-based feature and make the no-permission map state useful. See `Plotly/Services/LocationService.swift:21` and `Plotly/Views/PlannerMapView.swift:97`.

- **The map currently presents conceptual route geometry.** It draws `MapPolyline` directly through stop coordinates, while ordering uses straight-line distance. The display can look like a driving route even though no road geometry was calculated. This is already tracked in the MVP follow-ups; the code and labels should consistently describe whichever routing behavior you choose.

- **The search service uses a fragile place identity.** Autocomplete IDs are built from title and subtitle, then used for duplicate detection in storage. Different result wording can produce different IDs for the same place. If duplicate prevention matters, use a stable place identifier where MapKit provides one, and test the fallback behavior.

- **The hidden import flow is still compiled.** Its UI entry point is gone, but the sheet, view-model parser, and Apple Maps link handling remain. That is fine while deliberately deferred; remove or re-enable the whole path together so dormant code does not become an accidental maintenance burden. In particular, the link handler fetches Apple Maps HTML and extracts URLs with a regular expression. It is brittle, and Apple’s Maps terms restrict scraping or extracting Map Data; check the terms before bringing this flow back. [Apple Developer Program License Agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/)

- **Comments and architecture documentation are sparse.** Most comments are generated file headers or test-template comments. The route ordering assumptions, navigation completion rules, persistence ownership, and location fallback behavior deserve short documentation. Comments should explain those decisions rather than narrate obvious code.

## Dependencies, tests, and current Apple direction

The project has no third-party packages or external SDKs, which keeps the dependency and supply-chain surface small. It relies on Apple frameworks: MapKit for search and maps, Core Location for location, SwiftData for persistence, and AuthenticationServices for Apple sign-in.

There are **45 unit tests**, including repository, route-planning, search, and navigation tests, but they are all in one large test file. Some asynchronous tests use fixed `Task.sleep` delays, which can be flaky. The UI test targets contain launch scaffolding rather than assertions for actual user flows. The test seams are a strength; the next improvement is deterministic async tests and focused UI coverage.

Two modernization opportunities stand out:

- The project compiles in Swift 5 language mode, with main-actor default isolation. Plan a gradual move to complete concurrency checking and Swift 6 mode; Apple describes strict concurrency as a way to catch data races at compile time. [Swift 6 adoption guidance](https://developer.apple.com/documentation/swift/adoptingswift6?changes=_1)
- The view models use `ObservableObject` and `@Published`. That remains supported. Since the app targets iOS 26.5, it can also use SwiftUI’s Observation system, which Apple supports from iOS 17 and describes as enabling more precise view updates. Treat migration as a focused improvement, not a prerequisite for correctness. [Observation in SwiftUI](https://developer.apple.com/documentation/SwiftUI/Managing-model-data-in-your-app)

The configured deployment target is **iOS 26.5**, which is a product choice rather than the current App Store SDK requirement. It excludes users on earlier iOS versions. Recent Xcode releases support lower deployment targets, and Apple’s submission page lists a separate future SDK requirement beginning April 2027. Choose the supported iOS floor based on your users, then compile and test against it; don’t confuse the SDK used to build with the minimum iOS version users must run. [Xcode system requirements](https://developer.apple.com/xcode/system-requirements), [App Store submission requirements](https://developer.apple.com/app-store/submitting/)

## Recommended review order

1. Fix navigation completion and search cancellation/stale-result behavior.
2. Decide whether local profiles and Apple sign-in belong in this release; address deletion and privacy wording if they stay.
3. Add privacy-manifest coverage and a recovery plan for persistence failures and schema changes.
4. Revisit the minimum iOS target and test custom layouts, denied location, and search behavior on actual devices.
5. Break up the large UI and view-model files incrementally; strengthen deterministic tests as each area changes.

**Maintainability assessment:** The core separation is promising, and the lack of third-party packages is an advantage. The app should remain manageable for a small MVP, but ongoing feature work will get harder until search/navigation correctness is tightened and the two large files are divided along clear responsibilities.
