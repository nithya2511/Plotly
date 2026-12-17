# Project progress

Updated: 2026-12-17. “Implemented in source” means code exists; it does not mean the user flow has been verified on a device.

## Verified

- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-15 after the address-import menu/sheet entry point was hidden. This confirms compilation for that configuration only.
- **Debug simulator build:** Xcode reported `BUILD SUCCEEDED` on 2026-12-17 after the navigation progress changes. This confirms compilation for that configuration only; the user flow and persistent-store upgrade were not exercised.

## Implemented in source; runtime verification outstanding

- **Add destinations:** MapKit place suggestions and selection are present; users can repeat searches to add more places. A unit test covers a mocked search/add flow. Live MapKit behavior and physical-device behavior have not been verified.
- **View itinerary:** Stops are displayed in a list and as map annotations.
- **Route ordering:** Manual order, nearest-next (“Shortest”), and “Farthest First” modes are implemented with straight-line distance heuristics.
- **Map display:** The map shows stop markers and a straight polyline through stop coordinates.
- **Navigation:** The app opens Apple Maps driving directions through a provider service/factory seam. Three stop states and trip completion are persisted. On app load/foreground return, one location fix can prompt for completion within 200 m if it is at most 60 seconds old and at most 100 m accuracy. Completing a leg selects the next stop without launching Maps; a partial trip can be explicitly completed, visually subdued, and reopened without losing stop statuses. The simulator build succeeds, but these behaviors and the data upgrade still need runtime/device verification.
- **Route saving:** SwiftData stores local plans, stops, order, notes, favorites, and completion state. Recent and bookmarked routes are implemented.
- **Other code-present features:** Map pin addition, manual stop reordering, stop notes, delete undo, guest mode, local account profiles, and appearance selection.
- **Address import:** Code remains, but its menu entry/sheet presentation is hidden for preliminary testing.

## Current development status

- **Project documentation:** `AGENTS.md` and the requested `docs/` knowledge files were created on 2026-12-16. Session-start, in-work, wrap-up, working-preference, and documentation-verification rules were clarified during review. The redundant `PROJECT_MEMORY.md` content was consolidated into the canonical docs and its saved-review retrieval instruction into `AGENTS.md`; the file was then removed. The issue list and architecture review remain linked supporting documents.
- **Navigation implementation:** Replaced automatic completion on return with a foreground proximity prompt, persisted leg/trip state, added explicit route completion/reopen controls, and kept the external navigation adapter provider-swappable. Existing navigation test expectations and service doubles were updated, but no tests were run.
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
- Search suggestions and cancellation have stale-state/continuation risks.
- Route order and displayed geometry are not road-aware.
- Sign-in wording implies account-based storage while data remains local; no account deletion flow was found.
- SwiftData container creation calls `fatalError`; no explicit schema migration plan was found.
- No `PrivacyInfo.xcprivacy` was found; privacy policy and App Store disclosures are not configured in this repository.
- The deployment target is iOS 26.5 and should be reviewed against the intended user base.
- See `docs/MVP_ISSUES.md` for the release checklist and `IOS_ARCHITECTURE_REVIEW.md` for detailed findings.
