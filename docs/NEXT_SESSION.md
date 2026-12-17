# Next session handover

Updated: 2026-12-17

## Stopping point

The repository knowledge base has been established and documentation requirements through section 7 have been checked. `PROJECT_MEMORY.md` was compared with the canonical docs, its only unique retrieval instruction was moved to `AGENTS.md`, and the redundant file was removed. The existing address-import UI deferral remains in `Plotly/Views/HomeMapScreen.swift`; preserve it. Navigation progress was implemented on 2026-12-17 and the Debug simulator build succeeded. The feature has not been tested on a device, the test suite was not run, and the migration of an existing on-device SwiftData store was not exercised. `docs/MVP_ISSUES.md` contains the device-verification cases. The root architecture review remains at `IOS_ARCHITECTURE_REVIEW.md`.

## Current task

The navigation behavior is implemented in source: progress has three persisted leg states, one-shot location checks run on load/foreground return only, a 200 m prompt asks for confirmation, and trips can be explicitly completed with partial progress preserved. The current provider factory still selects Apple Maps, but the outgoing navigation adapter and UI copy are provider-neutral. No Google Maps adapter is installed. Manual drag-reordering is disabled; Optimize Route remains available until every stop is completed, when an animated Trip complete banner replaces it. The banner has no haptic and respects Reduce Motion. The trip-actions menu includes a confirmed Restart trip action that resets stop progress while preserving itinerary content. Its bookmark and trip-actions buttons are plain blue icon controls. Recent Routes and Bookmarked Routes in the hamburger drawer are independently collapsible. Drawer icons and custom disclosure chevrons are explicitly blue, labels are dark, and only “Leave guest mode” has blue text. Starting a new route from the drawer now expands the itinerary sheet to show the empty-state prompt; new routes correctly contain no stops until the user adds destinations. Optimize Route has custom option cards and endpoint menus, opens at the large detent, and has one heading. The original system-blue palette has been restored, the itinerary sheet uses thin material with opaque stop cards, and the splash has a plain page background plus a soft map-palette blur in a slightly translucent icon tile. The Debug simulator build succeeded after the New Route empty-state visibility update. Drawer and itinerary behavior have not been tested on device; no unit tests were run.

## Accomplished in the documentation review

- Added architecture decisions, alternatives, reasons, consequences, technical findings, framework behavior, and official references to the relevant files.
- Explicitly separated verified build evidence from source-present features and unverified device behavior.
- Recorded that the current next action is testing existing destination search/add on a real device; no feature-level physical-device verification has occurred.
- Made session-start documentation/source review, prompt documentation updates, and wrap-up verification/handover requirements explicit in `AGENTS.md`.
- Added the user's preference for clear technical explanations and trade-offs, avoiding repeated investigations, and preserving product decisions; added the documentation setup verification checklist.
- Implemented the agreed navigation progress flow, route completion/reopen behavior, foreground-only proximity checks, and provider factory; compiled the Debug simulator build successfully. Test suite and physical-device verification remain outstanding.
- Temporarily disabled manual drag reordering while preserving Optimize Route; restored the original system-blue palette and made the itinerary sheet lightly translucent again.
- Made the hamburger drawer's Recent Routes and Bookmarked Routes sections independently collapsible.

## Current task state

- Destination search/add is present in source and has mocked unit-test coverage, but has not been validated with live MapKit on a physical device.
- Search cancellation was reworked: each autocomplete query now owns a completer and checked continuation, cancellation resumes the continuation once and detaches its delegate, and a view-model request ID prevents stale tasks from changing current suggestions/loading/error state. Debug simulator build succeeded; live MapKit behavior is unverified and the test suite was not run.
- Navigation progress changes compile but have not been exercised on a physical device; see the cases in `docs/MVP_ISSUES.md`.
- Address import is intentionally hidden during the preliminary walkthrough; its code remains.
- The architecture review and release follow-ups are saved in the project root.
- MVP step 1 (add multiple destinations) remains the current device walkthrough step. After the user confirms step 1 is complete and its result is recorded, remind them to proceed to step 2 (view all destinations in one itinerary).

## Recommended next action

Continue the user’s MVP walkthrough on a real iPhone with step 1: search for and add multiple destinations using the normal search field. Do not use address import in this test. Also verify the navigation-progress cases in `docs/MVP_ISSUES.md` when convenient. Record each observed result, device/iOS version, location-permission state, and any failure in `docs/PROGRESS.md` and relevant issues.

After step 1 is completed and its result is recorded, remind the user to continue to MVP step 2: view all destinations in one itinerary. Do not move to step 2 before the user confirms step 1 is complete.

## Relevant files

- Search UI: `Plotly/Views/HomeMapScreen.swift` (`SearchPanel`)
- Search orchestration: `Plotly/ViewModels/HomeMapViewModel.swift`
- Live MapKit search: `Plotly/Services/MapKitPlaceSearchService.swift`
- Search service boundary: `Plotly/Services/PlaceSearchService.swift`
- Location behavior: `Plotly/Services/LocationService.swift`
- Local itinerary persistence: `Plotly/Repositories/PlanRepository.swift`
- Mocked search coverage: `PlotlyTests/PlotlyTests.swift`
- Product/status summary: `docs/PROJECT_CONTEXT.md`, `docs/PROGRESS.md`
- Deferrals and release issues: `docs/MVP_ISSUES.md`

## Open questions

- Does multi-place search/add work reliably with live MapKit on the user’s device and network?
- Does the 200 m arrival prompt behave appropriately in the user’s environment, including location accuracy, denied permission, and repeat prompts?
- Does the new optional-field SwiftData schema migrate the existing device store while retaining all route and leg statuses?
- Should location permission be requested immediately, or when the user invokes a location-dependent feature?
- Should search remain available with location denied and how should the initial map be centered?
- Which MVP step should follow destination search after the user reports device-test results?
- Keep unresolved route semantics, account/sync, target iOS, traffic, opening-hours, privacy, and release questions in `docs/DECISIONS.md` until decided.
