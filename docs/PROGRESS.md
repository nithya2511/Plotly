# Project progress

Updated: 2026-12-17. “Implemented in source” means code exists; it does not mean the user flow has been verified on a device.

## Verified

- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-15 after the address-import menu/sheet entry point was hidden. This confirms compilation for that configuration only.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after the navigation progress changes. This confirms compilation for that configuration only; the user flow and persistent-store upgrade were not exercised.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after restoring the original system-blue palette, making the itinerary sheet lightly translucent, neutralizing the splash screen background while retaining the icon colors, and setting Optimize Route to open full height with one heading. Existing MapKit placemark deprecation warnings remain. Visual appearance has not been reviewed on device.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 with the confirmed Restart trip action and progress reset implementation. This verifies app compilation only; the reset flow and persistence have not been exercised on device. No tests were run.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after updating the drawer's New Route action to expand the itinerary sheet and reveal its empty-state prompt. This verifies compilation only; the UI behavior has not been exercised on device.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after restructuring MapKit autocomplete cancellation and guarding search UI updates by request ID. This verifies app compilation only; live MapKit cancellation and search behavior have not been verified on device. The test suite was not run.

## Implemented in source; runtime verification outstanding

- **Add destinations:** MapKit place suggestions and selection are present; users can repeat searches to add more places. A unit test covers a mocked search/add flow. Live MapKit behavior and physical-device behavior have not been verified.
- **Search cancellation:** Each autocomplete query owns its continuation/completer lifecycle; cancellation is propagated to the request wrapper, and stale tasks cannot change current search UI state. Live MapKit behavior remains unverified.
- **View itinerary:** Stops are displayed in a list and as map annotations.
- **Route ordering:** Optimize Route remains available with nearest-next and farthest-first straight-line heuristics and optional fixed start/end stops. Manual drag reordering is disabled due to edge cases; new stops append to the current order.
- **Map display:** The map shows stop markers and a straight polyline through stop coordinates.
- **Navigation:** The app opens Apple Maps driving directions through a provider service/factory seam. Three stop states and trip completion are persisted. On app load/foreground return, one location fix can prompt for completion within 200 m if it is at most 60 seconds old and at most 100 m accuracy. Completing a leg selects the next stop without launching Maps; a partial trip can be explicitly completed, visually subdued, and reopened without losing stop statuses. The simulator build succeeds, but these behaviors and the data upgrade still need runtime/device verification.
- **Restart trip:** The trip-actions menu confirms and resets every stop to not started while preserving route order, notes, and itinerary content. Simulator build is successful; device persistence has not been verified.
- **All-stops-complete state:** The Optimize Route button is replaced with an animated checkmark/sparkle Trip complete banner only when every stop is complete. No haptic feedback is used; Reduce Motion is respected. Debug simulator build succeeded; visual behavior is unverified on device.
- **Route saving:** SwiftData stores local plans, stops, order, notes, favorites, and completion state. Recent and bookmarked routes are implemented.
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
- The user is reviewing the MVP one step at a time and plans to test it on a physical iOS device.
- Step 1, adding destinations, was inspected statically and found implemented. It has not yet been validated against live place search on a real device.
- No test suite has been run for this navigation change. The project contains 45 unit tests and three UI-test methods; UI tests are launch/performance scaffolding rather than MVP-flow coverage.
- The senior architecture/dependency review is saved in `IOS_ARCHITECTURE_REVIEW.md`.
- The current backlog is `docs/MVP_ISSUES.md`.

## Features under development

- No application feature is recorded as actively being implemented.
- The next planned activity is a physical-device test of the existing destination search/add flow. Testing is not implementation work, and the feature is not marked verified.

## Outstanding tasks

- Run the real-device walkthrough, starting with destination search/add; record device, iOS version, permission state, and results.
- Run the existing unit suite and add MVP-flow UI coverage before release; neither has been completed.
- Resolve the decisions and bugs listed in `docs/MVP_ISSUES.md`; do not treat an unresolved issue as completed.
- Recheck privacy, account, deployment-target, migration, and release setup before App Store submission.

## Known issues and blockers

- The old automatic-completion-on-return behavior has been removed in source. The new proximity prompt, accuracy/freshness handling, partial-trip persistence, and upgrade of an existing on-device store remain unverified on a physical device.
- Live MapKit suggestion ordering and cancellation still need physical-device/network verification; the former shared-continuation and stale-view-model-state paths were addressed in source.
- Route order and displayed geometry are not road-aware.
- Sign-in wording implies account-based storage while data remains local; no account deletion flow was found.
- SwiftData container creation calls `fatalError`; no explicit schema migration plan was found.
- No `PrivacyInfo.xcprivacy` was found; privacy policy and App Store disclosures are not configured in this repository.
- The deployment target is iOS 26.5 and should be reviewed against the intended user base.
- See `docs/MVP_ISSUES.md` for the release checklist and `IOS_ARCHITECTURE_REVIEW.md` for detailed findings.
