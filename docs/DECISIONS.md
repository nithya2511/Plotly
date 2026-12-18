# Product and technical decisions

Append new entries in date order. Preserve history; mark an entry superseded when a later decision replaces it. Dates below are when a decision was recorded in the project conversation unless explicitly noted.

## 2026-12-16 — Establish repository documentation as project memory

- **Decision:** Use root `AGENTS.md` for durable Codex workflow instructions and `docs/` as the maintained project knowledge base. Keep `docs/MVP_ISSUES.md` and root `IOS_ARCHITECTURE_REVIEW.md` as detailed supporting records.
- **Alternatives considered:** Continue relying on chat memory or duplicate all audit content into each new document.
- **Reason:** The user wants requirements, decisions, technical findings, and stopping points to survive across sessions while keeping documentation concise.
- **Consequences:** Update the relevant canonical document when facts change; reference detailed audit/backlog files instead of copying them.

## 2026-12-16 — Defer address import during preliminary testing

- **Decision:** Hide the address-import menu entry and sheet presentation while testing the MVP step-by-step on a real device. Keep the implementation for possible later use.
- **Alternatives considered:** Use address import in the initial destination test or remove the feature implementation.
- **Reason:** The immediate test is the basic search-and-add flow; import would mix a separate flow into that test.
- **Consequences:** The importer is not reachable through the current UI, but related parser/service/sheet code remains. Revisit together before re-enabling it.

## Confirmed MVP scope — recorded 2026-12-16; original decision date not recorded

- **Decision:** MVP must support adding multiple destinations, viewing all stops in one itinerary, arranging them sensibly, viewing stops and route on a map, opening navigation, and saving routes.
- **Alternatives considered:** No alternative MVP scope was recorded.
- **Reason:** These are the user's stated essential requirements.
- **Consequences:** Opening-hours scheduling, traffic-aware optimization, subscriptions, and broader positioning were ideas at the time. The opening-hours and traffic part is superseded by the 2026-12-18 future direction for road-aware optimization; subscriptions and broader positioning remain ideas.

## 2026-12-17 — Navigation progress requires user confirmation

- **Agreed direction:** A stop/leg has distinct not-started, in-progress, and completed states. Starting navigation makes the leg in progress. Returning from Apple Maps alone must never complete it. When location indicates the user is near the active destination (roughly 200 m is the current proposal), Plotly should ask whether the leg is complete and whether to continue to the next leg. Confirming completes it; saying it is not complete leaves it in progress, not not-started. The user can explicitly mark the overall trip/route complete, and completed routes should be visually de-emphasized.
- **Alternatives considered:** Complete automatically on app foreground; use only manual completion; continuously monitor arrival in the background; or ask for confirmation based on proximity.
- **Reason:** Avoid corrupting progress when the user merely switches back from Maps while still making progression convenient near a destination.
- **Consequences:** Location is a prompt signal, never proof of arrival. Manual completion must remain possible when location is denied, stale, or unavailable.
- **Implementation status at decision time:** Product direction was recorded before implementation; see the follow-up decision below for confirmed behavior and current code status.

## 2026-12-17 — Confirm foreground arrival checks and partial trip completion

- **Decision:** Do not monitor location while Plotly is in the background. Request a one-shot location when Plotly loads or returns to the foreground. If the persisted active leg is within the arrival radius, ask whether it is complete. “Complete leg” marks it completed and makes the next leg ready; it does not automatically launch navigation. “Still in progress” preserves that state. Returning from Apple Maps alone never marks a stop complete.
- **Decision:** A user may explicitly mark a trip complete even if some legs are unfinished. Preserve every leg’s status when closing and reopening a trip. Completed trips are visually subdued and can be reopened without resetting leg progress.
- **Implementation defaults:** Use a 200 m radius, accept only a location no older than 60 seconds with horizontal accuracy at most 100 m, and prompt again on a later foreground return if the same active leg is still nearby. These thresholds should be reviewed after device testing.
- **Reason:** This uses location to reduce manual work without treating GPS as proof of arrival or requiring continuous background tracking. Trip completion is a separate user decision from completing every leg.
- **Consequences:** If location is denied, stale, or too imprecise, no proximity prompt appears; explicit leg actions remain available. Adding an unvisited stop to a completed trip reopens it while preserving existing leg states.
- **Implementation status:** Implemented in source on 2026-12-17. Debug simulator build succeeded; location behavior, persistence upgrade, and navigation UX remain unverified on a physical device.

## 2026-12-17 — Temporarily disable manual waypoint drag reordering

- **Decision:** Remove manual drag-and-drop reordering from the stop list. Keep the Optimize Route button and its nearest/farthest heuristic and fixed-start/fixed-end options available.
- **Alternatives considered:** Disable all stop-order changes, including optimization, or retain manual drag alongside route optimization.
- **Reason:** Manual drag has unresolved edge cases; the route optimizer remains a core MVP action.
- **Consequences:** Users can still change visit order through Optimize Route, but cannot drag individual stops. Newly added destinations append to the current order.
- **Implementation status:** Drag/drop handlers were removed; optimizer controls remain available.

## 2026-12-17 — Add Restart trip to itinerary actions

- **Decision:** Add “Restart trip” to the three-dot menu beside the bookmark control. Require confirmation, then reset every stop to not started and clear whole-trip completion and active navigation state.
- **Preserve:** Keep the route, stop order, notes, and bookmark so the same itinerary can be taken again.
- **Reason:** The user wants a direct way to revisit an itinerary without rebuilding it.
- **Implementation status:** Added to source; Debug simulator build succeeded. Runtime behavior and persisted reset have not been tested on device.

## 2026-12-18 — Defer road-aware route optimization

- **Decision:** Keep the current straight-line stop ordering and point-to-point map line for now. In a future release, optimize using actual road travel distance and travel time, and show that optimized road route on the map. Opening hours, traffic, and other factors may also be considered in that future optimization.
- **Navigation boundary:** Plotly will never provide turn-by-turn navigation. Users hand off navigation to an external navigation app; route optimization and route display are Plotly responsibilities.
- **Reason:** The current release can retain its existing route-planning behavior while road-aware optimization is future work.
- **Consequences:** The current map line does not follow roads, and the current optimizer does not use road distance or travel time. The future routing provider, optimization criteria, and treatment of opening hours and traffic remain to be decided.

## 2026-12-18 — Distinguish manual and optimized route lines

- **Decision:** Show manual/unoptimized routes in neutral gray and optimized routes in blue on the map.
- **State meaning:** The color reflects whether Optimize Route was applied. It does not claim that a manually ordered route is mathematically inefficient. Adding a stop returns the route to manual state, so its line uses gray until optimization is applied again.
- **Reason:** Users should be able to tell at a glance whether the displayed order is the one produced by the optimizer.
- **Implementation status:** Added to source; the user reports that the colors and route order work on their phone. Device details were not recorded.

## Open decisions

### Route semantics

- **Decision recorded 2026-12-18:** Keep straight-line ordering and point-to-point map geometry for now; plan future optimization by actual road distance and travel time, with the optimized road route shown on the map. Plotly will never provide turn-by-turn navigation.
- **Still open:** Routing provider, exact future optimization criteria, and whether/how opening hours, traffic, and other factors are incorporated.
- **Current limitation:** The implementation uses straight-line distances and a nearest-neighbor heuristic; map drawing connects stop coordinates directly.

### Account and storage model

- **Options:** Keep local-only profiles and clearly communicate on-device storage, remove account creation for the MVP, or build account-backed synchronization.
- **Reason still open:** No backend or sync requirement/decision is recorded.
- **Current limitation:** SwiftData persists locally; Apple sign-in maps to a local profile. No cross-device sync is implemented.

### Minimum iOS version

- **Options:** Keep iOS 26.5 or select a lower version based on intended audience and API availability.
- **Reason still open:** No audience/device-support decision was recorded.

### Business model and extended product scope

- A free tier plus a possible subscription near €30/year, richer destination information, and expansion beyond apartment hunting are ideas only. No pricing or monetization decision has been made. Opening hours and traffic are possible factors for the future road-aware optimization described above; their exact role remains open.
