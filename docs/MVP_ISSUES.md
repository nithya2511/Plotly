# Plotly MVP follow-ups

Audit findings and release work to resolve before the first public release. Address import is temporarily deferred: its menu entry is hidden, and its implementation is retained.

## Deferred for the preliminary test

- Address import is outside the current test scope. The menu entry and sheet presentation are hidden for now; the underlying import implementation remains available for a later step.

## Future road-aware route optimization

- **Type:** MVP gap
- **Priority:** Planned future release
- **Current behavior:** Optimize Route can change stop order using straight-line heuristics; manual drag reordering is temporarily disabled due to edge cases. The map draws a straight line between stop coordinates.
- **Impact:** The current result is not necessarily the shortest or fastest driving route and does not show the road path.
- **Direction recorded (2026-12-18):** For a future release, optimize using actual road distance and travel time, consider traffic and opening hours, and show the optimized route on the map. Plotly will never provide turn-by-turn navigation; users hand off to an external navigation app. Exact criteria and routing provider are open.
- **Relevant code:** `Plotly/Services/RoutePlanner.swift`, `Plotly/Views/PlannerMapView.swift`

## Navigation progress needs physical-device verification

- **Type:** Bug
- **Priority:** High
- **Previous behavior:** Returning to Plotly marked the active navigation stop complete automatically.
- **Implementation update (2026-12-17):** Returning alone no longer completes a stop. Plotly requests a location when loaded or returned to the foreground; if the active stop is within 200 m and the fix is no older than 60 seconds with at most 100 m horizontal accuracy, the app asks the user to confirm. The user can also complete a leg manually. Trip completion is explicit and preserves unfinished leg states.
- **Remaining verification:** On a physical device, check return while far away, near-stop prompt, “Still in progress,” manual completion, denied/poor location, relaunch persistence, partial trip completion, and reopen. Tune the threshold if field results warrant it.
- **Relevant code:** `Plotly/ViewModels/HomeMapViewModel.swift`, `Plotly/Views/HomeMapScreen.swift`

## Account sign-in implies sync that does not exist

- **Type:** Product expectation / release decision
- **Priority:** High
- **Current behavior:** Routes and account profiles are stored locally with SwiftData. Sign in with Apple identifies a local profile; there is no backend or cross-device sync.
- **Impact:** The sign-in screen says routes are kept “under your account,” which can imply they are available on other devices. Local data may also be lost if the app's local store is removed or corrupted.
- **Required decision:** For the MVP, clearly describe routes as local to this device and update sign-in/onboarding copy, or defer account sign-in until account-backed sync is available.
- **Relevant code:** `Plotly/Views/LoginScreen.swift`, `Plotly/Repositories/AccountRepository.swift`, `Plotly/Repositories/PlanRepository.swift`

## Release readiness checklist

- [ ] Implement and validate future road-aware optimization by road distance and travel time, with the optimized route displayed on the map; decide provider and detailed criteria first.
- [ ] Verify navigation progress on a physical device, including return-from-Maps without arrival, proximity confirmation, explicit leg completion, partial trip completion/reopen, and persisted statuses.
- [ ] Add the required privacy manifest, an accessible privacy policy, and accurate App Store privacy details.
- [ ] Either configure and test Apple sign-in for distribution or simplify onboarding around local, guest use.
- [ ] Choose an intentional minimum iOS version and check the build settings against the intended audience.
- [ ] Run the existing unit tests and add UI coverage for the MVP paths: adding multiple places, saving and reopening a route, location denied, and handing off navigation.
- [ ] Test on a physical device and verify persistence across relaunch, network/search failures, and the release archive.

## Audit assessment

The project contains much of the MVP's user-facing functionality and the current Debug simulator build succeeds. Route order can be suggested by straight-line heuristics; manual drag reordering is temporarily unavailable. The map geometry remains a straight line rather than calculated driving directions. App Store readiness also has unresolved privacy and sign-in configuration items.
