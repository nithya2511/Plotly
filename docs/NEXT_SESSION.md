# Next session handover

Updated: 2026-12-18

## Stopping point

The repository knowledge base has been established and documentation requirements through section 7 have been checked. `PROJECT_MEMORY.md` was compared with the canonical docs, its only unique retrieval instruction was moved to `AGENTS.md`, and the redundant file was removed. The existing address-import UI deferral remains in `Plotly/Views/HomeMapScreen.swift`; preserve it. Navigation progress was implemented on 2026-12-17 and the Debug simulator build succeeded. The user reports that the core route-planning walkthrough works on their phone: search, multiple stops in the itinerary/map, acceptable current optimization, route-line colors/order, Apple Maps handoff, and route save/reopen. Device model, iOS version, exact scenarios, and whether save/reopen included a full app relaunch were not recorded. Navigation-progress behavior and full relaunch persistence remain to be checked. `docs/MVP_ISSUES.md` contains the navigation cases. The root architecture review remains at `IOS_ARCHITECTURE_REVIEW.md`.

## Current task

The navigation behavior is implemented in source: progress has three persisted leg states, one-shot location checks run on load/foreground return only, a 200 m prompt asks for confirmation, and trips can be explicitly completed with partial progress preserved. The current provider factory still selects Apple Maps, but the outgoing navigation adapter and UI copy are provider-neutral. No Google Maps adapter is installed. Manual drag-reordering is disabled; Optimize Route remains available until every stop is completed, when an animated Trip complete banner replaces it. The banner has no haptic and respects Reduce Motion. The trip-actions menu includes a confirmed Restart trip action that resets stop progress while preserving itinerary content. Its bookmark and trip-actions buttons are plain blue icon controls. Recent Routes and Bookmarked Routes in the hamburger drawer are independently collapsible. Drawer icons and custom disclosure chevrons are explicitly blue, labels are dark, and only “Leave guest mode” has blue text. Starting a new route from the drawer now expands the itinerary sheet to show the empty-state prompt; new routes correctly contain no stops until the user adds destinations. Optimize Route has custom option cards and endpoint menus, opens at the large detent, and has one heading. The original system-blue palette has been restored, the itinerary sheet uses thin material with opaque stop cards, and the splash has a plain page background plus a soft map-palette blur in a slightly translucent icon tile. The Debug simulator build succeeded after the New Route empty-state visibility update. Drawer and itinerary behavior have not been tested on device; no unit tests were run.

## Accomplished in the documentation review

- Added architecture decisions, alternatives, reasons, consequences, technical findings, framework behavior, and official references to the relevant files.
- Explicitly separated verified build evidence from source-present features and unverified device behavior.
- Recorded the user's device report that destination search works and that multiple destinations appear together in the itinerary and on the map. Device model, iOS version, and exact cases were not supplied.
- Recorded the future routing direction: retain straight-line optimization for now; later optimize by road distance and travel time, consider traffic and opening hours, and show the resulting route on the map. Plotly will never provide turn-by-turn navigation; users hand off navigation to an external navigation app.
- Made session-start documentation/source review, prompt documentation updates, and wrap-up verification/handover requirements explicit in `AGENTS.md`.
- Added the user's preference for clear technical explanations and trade-offs, avoiding repeated investigations, and preserving product decisions; added the documentation setup verification checklist.
- Implemented the agreed navigation progress flow, route completion/reopen behavior, foreground-only proximity checks, and provider factory; compiled the Debug simulator build successfully. Test suite and physical-device verification remain outstanding.
- Temporarily disabled manual drag reordering while preserving Optimize Route; restored the original system-blue palette and made the itinerary sheet lightly translucent again.
- Made the hamburger drawer's Recent Routes and Bookmarked Routes sections independently collapsible.

## Current task state

- Search cancellation was reworked: each autocomplete query owns a completer and checked continuation, cancellation resumes the continuation once and detaches its delegate, and a view-model request ID prevents stale tasks from changing current suggestions/loading/error state. Debug simulator build succeeded. The user reports search works properly on device; whether the initial search check included adding several destinations was not recorded. The test suite was not run.
- Navigation progress changes compile but have not been exercised on a physical device; see the cases in `docs/MVP_ISSUES.md`.
- Address import is intentionally hidden during the preliminary walkthrough; its code remains.
- The architecture review and release follow-ups are saved in the project root.
- **MVP step 2 passed (user-reported, 2026-12-18):** Multiple destinations appear together in the itinerary and on the map on the user's phone. Device model, iOS version, location-permission state, and exact stops were not recorded.
- **MVP step 3 passed (user-reported, 2026-12-18):** The user says the existing Optimize Route order is right/acceptable on their phone. This is the current straight-line optimizer; route/stops, selected mode, and device details were not recorded.
- **MVP step 4 passed (user-reported, 2026-12-18):** On the user's phone, manual routes are gray, optimized routes are blue, adding a stop after optimization returns the line to gray, and the map line follows the displayed stop order. Device model, iOS version, and exact route/stops were not recorded.
- **MVP step 5 passed (user-reported, 2026-12-18):** Opening navigation hands off correctly to Apple Maps on the user's phone. Exact case and device details were not recorded.
- **MVP step 6 passed (user-reported, 2026-12-18):** A route remains available after leaving and reopening it on the user's phone. Route details and whether a full app relaunch was tested were not recorded.
- **MVP walkthrough status:** Steps 2–6 have positive user-reported phone results. Search works (step 1), but whether multiple destinations were added in that specific search check is unclear; the multiple-stop itinerary itself is confirmed. Full app relaunch persistence is also unspecified.
- **Routing direction agreed (2026-12-18):** Keep current straight-line order and map line for now. In a future release, optimize by actual road distance and travel time, consider traffic and opening hours, and show the optimized route on the map. Plotly will never provide turn-by-turn navigation; users hand off to an external navigation app. Routing provider and detailed criteria remain open.

## Recommended next action

Continue physical-device verification of navigation progress: return from Apple Maps while far from a stop, confirm near-stop prompt and “Still in progress” behavior, test manual completion and denied/poor location, then check partial-trip completion, reopen, and persisted statuses. See `docs/MVP_ISSUES.md`. Plotly does not provide turn-by-turn navigation. When future road-aware optimization is ready to be scoped, decide the routing provider and detailed criteria first.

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

- Did the user also add multiple destinations during the step 1 search check? Step 2's itinerary display is confirmed, but the exact search/add cases remain unspecified.
- Does the 200 m arrival prompt behave appropriately in the user’s environment, including location accuracy, denied permission, and repeat prompts?
- Does the new optional-field SwiftData schema migrate the existing device store while retaining all route and leg statuses?
- Should location permission be requested immediately, or when the user invokes a location-dependent feature?
- Should search remain available with location denied and how should the initial map be centered?
- Does the navigation-progress flow work in the remaining physical-device cases listed in `docs/MVP_ISSUES.md`?
- Which routing provider and detailed optimization criteria should be used when future road-aware optimization is scoped?
- Keep unresolved routing provider/criteria, account/sync, target iOS, opening-hours/traffic details, privacy, and release questions in `docs/DECISIONS.md` until decided.
