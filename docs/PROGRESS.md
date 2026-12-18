# Project progress

Updated: 2026-12-18. “Implemented in source” means code exists; it does not mean the user flow has been verified on a device.

## Verified

- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-15 after the address-import menu/sheet entry point was hidden. This confirms compilation for that configuration only.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after the navigation progress changes. This confirms compilation for that configuration only; the user flow and persistent-store upgrade were not exercised.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after restoring the original system-blue palette, making the itinerary sheet lightly translucent, neutralizing the splash screen background while retaining the icon colors, and setting Optimize Route to open full height with one heading. Existing MapKit placemark deprecation warnings remain. Visual appearance has not been reviewed on device.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 with the confirmed Restart trip action and progress reset implementation. This verifies app compilation only; the reset flow and persistence have not been exercised on device. No tests were run.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after updating the drawer's New Route action to expand the itinerary sheet and reveal its empty-state prompt. This verifies compilation only; the UI behavior has not been exercised on device.
- **Device search check (user-reported, 2026-12-17):** The user reports that search is verified and functions properly. Device model, iOS version, network conditions, and exact cancellation cases were not recorded.
- **Device itinerary check (user-reported, 2026-12-18):** The user reports that the itinerary check works on their phone: multiple destinations are visible together in the itinerary and represented on the map. Device model, iOS version, location-permission state, and the exact route/stops were not recorded.
- **Device route-order check (user-reported, 2026-12-18):** The user reports that the current Optimize Route ordering is right/acceptable on their phone. It uses straight-line distance heuristics. Device model, iOS version, route/stops, and selected optimization mode were not recorded.
- **Device route-map check (user-reported, 2026-12-18):** The user confirms on their phone that the manual route line is gray, optimizing changes it to blue, adding a stop after optimization returns it to gray, and the line follows the displayed stop order. Device model, iOS version, and exact route/stops were not recorded.
- **Device navigation handoff (user-reported, 2026-12-18):** The user confirms that opening navigation hands off correctly to Apple Maps. Device model, iOS version, and exact navigation case were not recorded.
- **Device route save/reopen check (user-reported, 2026-12-18):** The user confirms a route remains available after leaving and reopening it. Device model, iOS version, route details, and whether this included a full app relaunch were not recorded.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after restructuring MapKit autocomplete cancellation and guarding search UI updates by request ID. This verifies app compilation only; it does not independently verify live MapKit behavior. The test suite was not run.

## Implemented in source; runtime verification outstanding

- **Add destinations:** MapKit place suggestions and selection are present; users can repeat searches to add more places. A unit test covers a mocked search/add flow. The user reports that search works on device; whether that check included adding multiple destinations was not specified.
- **Search cancellation:** Each autocomplete query owns its continuation/completer lifecycle; cancellation is propagated to the request wrapper, and stale tasks cannot change current search UI state. The user reports search works properly; the specific cancellation cases tested were not recorded.
- **View itinerary:** Stops are displayed in a list and as map annotations. The user reports this flow works on their phone for multiple destinations; device details and exact cases were not recorded.
- **Route ordering:** Optimize Route remains available with nearest-next and farthest-first straight-line heuristics and optional fixed start/end stops. The user reports the resulting order is acceptable on their phone; exact route, mode, and device details were not recorded. Manual drag reordering is disabled due to edge cases; new stops append to the current order.
- **Route line state color and order:** The map line is gray for manual routes and blue after Optimize Route is applied. Adding a stop returns the route to manual/gray. The user confirms the colors and displayed stop order work on their phone; device details were not recorded.
- **Map display:** The map shows stop markers and a straight polyline through stop coordinates.
- **Navigation handoff:** The user reports that the Apple Maps handoff works on their phone. Arrival prompts, leg progress, and trip completion still need physical-device verification.
- **Navigation:** The app opens Apple Maps driving directions through a provider service/factory seam. Three stop states and trip completion are persisted. On app load/foreground return, one location fix can prompt for completion within 200 m if it is at most 60 seconds old and at most 100 m accuracy. Completing a leg selects the next stop without launching Maps; a partial trip can be explicitly completed, visually subdued, and reopened without losing stop statuses. The simulator build succeeds, but these behaviors and the data upgrade still need runtime/device verification.
- **Restart trip:** The trip-actions menu confirms and resets every stop to not started while preserving route order, notes, and itinerary content. Simulator build is successful; device persistence has not been verified.
- **All-stops-complete state:** The Optimize Route button is replaced with an animated checkmark/sparkle Trip complete banner only when every stop is complete. No haptic feedback is used; Reduce Motion is respected. Debug simulator build succeeded; visual behavior is unverified on device.
- **Route saving:** SwiftData stores local plans, stops, order, notes, favorites, and completion state. Recent and bookmarked routes are implemented. The user reports that a route remains available after leaving and reopening it; device details and whether a full relaunch was tested were not recorded.
- **Other code-present features:** Map pin addition, stop notes, delete undo, guest mode, local account profiles, and appearance selection. Manual waypoint drag reordering is disabled; the route optimizer remains available.
- **Address import:** Code remains, but its menu entry/sheet presentation is hidden for preliminary testing.

## Current development status

- **Project documentation:** `AGENTS.md` and the requested `docs/` knowledge files were created on 2026-12-16. Session-start, in-work, wrap-up, working-preference, and documentation-verification rules were clarified during review. The redundant `PROJECT_MEMORY.md` content was consolidated into the canonical docs and its saved-review retrieval instruction into `AGENTS.md`; the file was then removed. The issue list and architecture review remain linked supporting documents.
- **Navigation implementation:** Replaced automatic completion on return with a foreground proximity prompt, persisted leg/trip state, added explicit route completion/reopen controls, and kept the external navigation adapter provider-swappable. Existing navigation test expectations and service doubles were updated, but no tests were run.
- **Waypoint ordering UI:** Removed only drag-and-drop reordering; the Optimize Route button and planner sheet remain available. The original system-blue accent palette has been restored across the app.
- **Hamburger drawer:** Recent Routes and Bookmarked Routes are independently collapsible sections to reduce clutter.
- **New route empty state:** Starting a new route from the drawer now expands the itinerary sheet so the existing place-search prompt is visible. A new route intentionally starts with no stops; simulator/device behavior is not yet verified.
- **Hamburger drawer styling:** Icons and custom disclosure arrows are explicitly blue; labels are dark, and only “Leave guest mode” has blue text. Completed route icons remain blue while their titles are subdued.
- **Itinerary header controls:** Bookmark and trip-actions icons use the same plain blue foreground with no button background.
- **Splash icon tile:** Darkened the neutral square behind the colored route mark slightly without changing its hue. Debug simulator build succeeded; appearance remains unreviewed on device.
- **Splash icon tile:** Added a soft, clipped map-like blue/green/yellow blur inside the square only to help the route mark stand out. Debug simulator build succeeded; appearance remains unreviewed on device.
- **Plan Route sheet:** Replaced the default Form layout with selectable optimization cards and endpoint menus; route-planning behavior remains unchanged. The itinerary sheet uses a lightly translucent material surface with opaque stop cards. Visual review on a device remains outstanding.
- The user is reviewing the MVP one step at a time on a physical iOS device.
- The user reports that destination search, itinerary/map display, current Optimize Route ordering, route-line colors/order, Apple Maps handoff, and route save/reopen work on their phone. Device details and exact test cases were not recorded. Continue with the remaining navigation-progress checks in `docs/MVP_ISSUES.md`.
- No test suite has been run for this navigation change. The project contains 45 unit tests and three UI-test methods; UI tests are launch/performance scaffolding rather than MVP-flow coverage.
- The senior architecture/dependency review is saved in `IOS_ARCHITECTURE_REVIEW.md`.
- The current backlog is `docs/MVP_ISSUES.md`.

## Features under development

- No application feature is recorded as actively being implemented.
- Road-aware optimization is planned for a future release; no implementation work has started. The current optimizer uses straight-line distances, and the map connects stop coordinates directly.

## Outstanding tasks

- Continue physical-device verification of navigation progress: return from Apple Maps while far from a stop, confirm near-stop prompt and “Still in progress” behavior, test manual completion and denied/poor location, then check partial-trip completion, reopen, and persisted statuses. See `docs/MVP_ISSUES.md`. Plotly does not provide turn-by-turn navigation. Future road-aware optimization remains planned; decide provider and detailed criteria when that work is scoped.
- Run the existing unit suite and add MVP-flow UI coverage before release; neither has been completed.
- Resolve the decisions and bugs listed in `docs/MVP_ISSUES.md`; do not treat an unresolved issue as completed.
- Recheck privacy, account, deployment-target, migration, and release setup before App Store submission.

## Known issues and blockers

- The old automatic-completion-on-return behavior has been removed in source. The new proximity prompt, accuracy/freshness handling, partial-trip persistence, and upgrade of an existing on-device store remain unverified on a physical device.
- The user reports that search works properly on device. Exact device details and cancellation scenarios were not recorded; the former shared-continuation and stale-view-model-state paths were addressed in source.
- Route order and displayed geometry are currently straight-line based; road-aware optimization and map display are future work.
- Sign-in wording implies account-based storage while data remains local; no account deletion flow was found.
- SwiftData container creation calls `fatalError`; no explicit schema migration plan was found.
- No `PrivacyInfo.xcprivacy` was found; privacy policy and App Store disclosures are not configured in this repository.
- The deployment target is iOS 26.5 and should be reviewed against the intended user base.
- See `docs/MVP_ISSUES.md` for the release checklist and `IOS_ARCHITECTURE_REVIEW.md` for detailed findings.
