# Plotly project context

Updated: 2026-12-18. Source status below is based on repository inspection; implemented code is not automatically considered runtime-verified.

## Product overview

Plotly is a route-planning application designed to help people plan and organize multiple visits efficiently. One important use case is apartment hunting, where users may need to visit several apartments in one day. The broader problem is organizing stops and travel efficiently, with useful destination context and a route that can be saved and followed.

The product aims to offer more specialized multi-destination planning than ordinary navigation apps. That positioning is an aspiration; no comparative user research or product validation was found in the repository.

## Problem being solved

People coordinating several appointments or visits need to collect destinations, organize their order, understand the itinerary, and use navigation while traveling. Apartment hunting is a concrete example: several viewings may need to fit into one day. Plotly’s confirmed MVP requirements describe the intended support; they do not establish that each flow is already verified.

## Users and use cases

- **Target users:** Busy people coordinating multiple appointments or visits who want to save travel time.
- **Important use case:** Apartment hunters arranging several viewings in one day.
- **Potential future audience:** People planning other kinds of multi-stop days; broadening beyond apartment hunting is a possibility, not a confirmed roadmap item.

## Core requirements (confirmed product requirements)

The user-defined MVP requires:

1. Search for and add multiple destinations.
2. See all stops in one itinerary.
3. Arrange stops in a sensible travel order.
4. See stops and the route on a map.
5. Open navigation in Apple Maps or another supported navigation app.
6. Save a route for later.

These are requirements, not proof that each flow works on a device. See `docs/PROGRESS.md` for implementation and verification status.

## Implemented and verified features

### Verified

- The Debug simulator build succeeded on 2026-12-15. This verifies compilation for that build configuration only.
- The user reports that destination search functions properly on a physical device after the search-cancellation fix. Device model, iOS version, and exact cases tested were not recorded.
- The user reports that multiple destinations appear together in the itinerary and on the map on their phone. Device model, iOS version, location-permission state, and exact stops were not recorded.
- The user reports that the current straight-line Optimize Route order is right/acceptable on their phone. Device model, iOS version, route/stops, and selected optimization mode were not recorded.
- The user confirms on their phone that manual route lines are gray, optimized lines are blue, adding a stop after optimization returns the line to gray, and the map line follows the displayed stop order. Device model, iOS version, and exact route/stops were not recorded.
- The user reports that navigation opens Apple Maps correctly and that a route remains available after leaving and reopening it. Device model, iOS version, exact cases, and whether save/reopen included a full app relaunch were not recorded.

### Implemented in source; feature verification outstanding

The feature-by-feature implementation status is in the table below and `docs/PROGRESS.md`. Source presence and mocked unit-test coverage do not establish live-service or device behavior.

## Planned features

No additional user-facing feature beyond the confirmed MVP has been recorded as approved or scheduled. The current route order and map line remain straight-line based. A future release is intended to optimize by actual road distance and travel time and show the resulting road route on the map, with traffic and opening hours as future optimization factors. Plotly will never provide turn-by-turn navigation; users hand off navigation to an external navigation app. Address import remains outside the preliminary walkthrough, with its UI entry hidden.

## Product features and implementation status

Status is based on source inspection. “Present in code” does not mean tested with live services or verified on a device; see `docs/PROGRESS.md` for test evidence.

| Product feature or need | Product status | What the application currently contains |
|---|---|---|
| Enter multiple destinations | Confirmed MVP requirement | MapKit place suggestions can be selected and added repeatedly. Mocked search/add coverage exists. The user reports live search works on device; the exact cases and whether multiple additions were part of that check were not recorded. |
| Generate an efficient route connecting destinations | Confirmed MVP requirement | The current Optimize Route UI uses nearest-next and farthest-first straight-line distance heuristics with optional fixed start/end stops. The map connects stop coordinates directly; its line is gray for manual order and blue after optimization. The user reports the route-line color and order behavior works on their phone. A future release is intended to optimize using actual road distance and travel time and show the resulting road route on the map. Manual drag-and-drop reordering is temporarily disabled. |
| Consider apartment viewing opening hours | Idea; not a confirmed MVP requirement | No opening-hours or appointment-window logic was found. |
| Consider traffic conditions | Idea; not a confirmed MVP requirement | No traffic-aware logic was found. |
| Display useful destination information | Product need; details not finalized | Place names, formatted addresses, coordinates, and user-authored stop notes are represented. Apartment-specific details are not present. |
| Save routes for later | Confirmed MVP requirement | SwiftData stores local plans and stops; recent routes and bookmarks are implemented in code. The user reports that a route remains available after leaving and reopening it; whether this included a full app relaunch is unknown. |
| Organize multiple visits efficiently | Product goal | The itinerary list supports basic organization, but users currently cannot change visit order. Opening times and appointment schedules are not considered. |
| Provide a user-friendly interface | Product goal | SwiftUI map, search panel, itinerary, route editor, and navigation controls are present. Usability has not been validated with users. |

## Other ideas and future possibilities

- **Business model:** A free tier and a possible subscription around €30/year are tentative ideas. Pricing, tiers, and subscriptions are not implemented or finalized.
- **Positioning:** More specialized multi-stop planning than Apple Maps or Google Maps is an aspiration, not a validated advantage.
- **Future direction:** Broadening beyond apartment hunting is possible, not a commitment.

## Current technical facts

- **Current fact:** MapKit provides the app's map and place-search integration. No third-party SDK/package or backend was found in the project.
- **Current fact:** Route and account data are stored locally through SwiftData; cross-device sync is absent.
- **Configuration fact:** The project currently targets iOS 26.5 and iPhone/iPad. The intended supported OS floor is an open product decision.

## Technical assumptions

- Live destination search will have network access to Apple services; offline search behavior has not been tested.
- Local-only persistence is sufficient for the preliminary device test. Whether it is acceptable for release is undecided.

## Application architecture

- SwiftUI app with a map-centered home screen, login/guest flow, splash screen, route drawer, itinerary sheet, route planner, and route editor.
- `HomeMapViewModel` owns most home-screen state and user actions. `LoginViewModel` owns login flow state.
- Search, location, and navigation are behind service protocols. Route and account persistence are behind repository protocols.
- `PlanSnapshot` and `PlanStopSnapshot` value types separate much of the UI/view-model layer from SwiftData model objects.
- SwiftData models are `Plan`, `PlanStop`, and `UserAccount`; the configured model container uses a local store.
- The project is early-stage and has no separate domain/framework packages. `HomeMapScreen.swift` and `HomeMapViewModel.swift` contain large concentrations of UI and state logic.

## Technology stack and external dependencies

- Language/UI: Swift, SwiftUI; project language mode is Swift 5.
- Maps and place search: MapKit (`MKLocalSearchCompleter`, `MKLocalSearch`, SwiftUI `Map`).
- Location: Core Location, when-in-use authorization.
- Persistence: SwiftData.
- Authentication UI: AuthenticationServices / Sign in with Apple, plus guest mode.
- Project targets: iPhone and iPad; deployment target is set to iOS 26.5.
- No third-party Swift packages or external SDKs are listed in the Xcode project. MapKit search/navigation and network availability remain external service dependencies.
- No backend or cross-device route sync was found.

## Open questions

- Current ordering uses straight-line distance heuristics; map geometry is a line between stops, not a road route. A future release is intended to use road distance and travel time and show the optimized road route; provider and detailed criteria remain open.
- Navigation opens Apple Maps for one stop at a time. Whether a full multi-stop handoff is required remains open.
- Route and account data are local. Decide whether to retain local profiles/sign-in or add account-backed sync; do not imply sync until it exists.
- Address import is temporarily hidden for preliminary testing. Its implementation remains in source; see `docs/MVP_ISSUES.md`.
- Opening hours, traffic, subscription pricing, richer place data, minimum supported iOS version, and final product positioning need user decisions.
- A persistent-store migration/recovery strategy and App Store privacy configuration remain outstanding.

## Important constraints

- The current route order is a straight-line distance heuristic; no road-aware routing, traffic, opening-hours, or appointment-window calculation is present. Turn-by-turn instructions are outside Plotly's role.
- The map draws a straight line between stops, and navigation opens Apple Maps for one stop at a time.
- Route and account data are local to the device; there is no backend or cross-device sync.
- Address import is temporarily hidden during preliminary testing; its implementation remains in source.
- The project currently targets iOS 26.5. The intended supported OS floor is undecided.
