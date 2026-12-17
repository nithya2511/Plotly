import Foundation
import SwiftData

@MainActor
protocol PlanRepository {
    func loadCurrentPlan() throws -> PlanSnapshot
    func loadBookmarkedPlans() throws -> [PlanSnapshot]
    func loadRecentPlans() throws -> [PlanSnapshot]
    func selectPlan(id: UUID) throws -> PlanSnapshot
    func createNewPlan() throws -> PlanSnapshot
    func discardCurrentPlanAndCreateNew() throws -> PlanSnapshot
    func addStop(_ place: PlaceDetails) throws -> PlanSnapshot
    func updatePlanDetails(title: String, isFavorite: Bool) throws -> PlanSnapshot
    func updatePlanCompletion(isCompleted: Bool) throws -> PlanSnapshot
    func restartCurrentPlanProgress() throws -> PlanSnapshot
    func updateActiveNavigationStop(id: UUID?) throws -> PlanSnapshot
    func updateStopNote(id: UUID, note: String) throws -> PlanSnapshot
    func updateStopProgress(id: UUID, state: StopProgressState) throws -> PlanSnapshot
    func updateStopCompletion(id: UUID, isCompleted: Bool) throws -> PlanSnapshot
    func removeStop(id: UUID) throws -> PlanSnapshot
    func restoreStop(_ stop: PlanStopSnapshot) throws -> PlanSnapshot
    func moveStops(from source: IndexSet, to destination: Int) throws -> PlanSnapshot
    func reorderStops(_ orderedStopIDs: [UUID]) throws -> PlanSnapshot
}

@MainActor
final class SwiftDataPlanRepository: PlanRepository {
    private let modelContext: ModelContext
    private let userID: UUID
    private let currentPlanTitle = "Today's Route"

    init(modelContext: ModelContext, userID: UUID) {
        self.modelContext = modelContext
        self.userID = userID
    }

    func loadCurrentPlan() throws -> PlanSnapshot {
        let plan = try currentPlan()
        return try snapshot(for: plan)
    }

    func loadBookmarkedPlans() throws -> [PlanSnapshot] {
        let userID = userID
        let descriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == userID && $0.isFavorite == true },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { try snapshot(for: $0) }
    }

    func loadRecentPlans() throws -> [PlanSnapshot] {
        let userID = userID
        let descriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == userID },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let plans = try modelContext.fetch(descriptor)
        var recentPlans: [PlanSnapshot] = []
        for plan in plans {
            let stops = try stops(for: plan.id)
            if plan.isCurrent || !stops.isEmpty {
                recentPlans.append(
                    PlanSnapshot(
                        id: plan.id,
                        title: plan.title,
                        isFavorite: plan.isFavorite,
                        stops: stops.map(\.snapshot),
                        isCurrent: plan.isCurrent,
                        updatedAt: plan.updatedAt,
                        completedAt: plan.completedAt,
                        activeNavigationStopID: plan.activeNavigationStopID
                    )
                )
            }
        }
        return recentPlans.sorted { lhs, rhs in
            if lhs.isCurrent != rhs.isCurrent {
                return lhs.isCurrent
            }
            return lhs.updatedAt > rhs.updatedAt
        }
    }

    func selectPlan(id: UUID) throws -> PlanSnapshot {
        let userID = userID
        let descriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == userID }
        )
        let plans = try modelContext.fetch(descriptor)
        guard let selectedPlan = plans.first(where: { $0.id == id }) else {
            return try loadCurrentPlan()
        }

        for plan in plans {
            plan.isCurrent = plan.id == id
            if plan.id == id {
                plan.updatedAt = Date()
            }
        }

        try modelContext.save()
        return try snapshot(for: selectedPlan)
    }

    func createNewPlan() throws -> PlanSnapshot {
        let userID = userID
        let descriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == userID }
        )
        let plans = try modelContext.fetch(descriptor)
        for plan in plans {
            plan.isCurrent = false
        }

        let newPlan = Plan(userID: userID, title: nextNewPlanTitle(existingPlans: plans), isCurrent: true)
        modelContext.insert(newPlan)
        try modelContext.save()
        return try snapshot(for: newPlan)
    }

    func discardCurrentPlanAndCreateNew() throws -> PlanSnapshot {
        let plan = try currentPlan()
        for stop in try stops(for: plan.id) {
            modelContext.delete(stop)
        }
        modelContext.delete(plan)
        try modelContext.save()
        return try createNewPlan()
    }

    func addStop(_ place: PlaceDetails) throws -> PlanSnapshot {
        let plan = try currentPlan()
        let stops = try stops(for: plan.id)

        if let existing = stops.first(where: { $0.placeID == place.placeID }) {
            existing.updatedAt = Date()
            try modelContext.save()
            return try snapshot(for: plan)
        }

        plan.completedAt = nil
        let nextIndex = (stops.map(\.sortIndex).max() ?? -1) + 1
        let stop = PlanStop(
            planID: plan.id,
            placeID: place.placeID,
            name: place.name,
            formattedAddress: place.formattedAddress,
            latitude: place.latitude,
            longitude: place.longitude,
            sortIndex: nextIndex
        )
        plan.updatedAt = Date()
        modelContext.insert(stop)
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func updatePlanDetails(title: String, isFavorite: Bool) throws -> PlanSnapshot {
        let plan = try currentPlan()
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        plan.title = trimmedTitle.isEmpty ? currentPlanTitle : trimmedTitle
        plan.isFavorite = isFavorite
        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func updatePlanCompletion(isCompleted: Bool) throws -> PlanSnapshot {
        let plan = try currentPlan()
        plan.completedAt = isCompleted ? Date() : nil
        if isCompleted {
            plan.activeNavigationStopID = nil
        }
        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func restartCurrentPlanProgress() throws -> PlanSnapshot {
        let plan = try currentPlan()
        let now = Date()
        plan.completedAt = nil
        plan.activeNavigationStopID = nil
        plan.updatedAt = now

        for stop in try stops(for: plan.id) {
            stop.progressState = .notStarted
            stop.updatedAt = now
        }

        try modelContext.save()
        return try snapshot(for: plan)
    }

    func updateActiveNavigationStop(id: UUID?) throws -> PlanSnapshot {
        let plan = try currentPlan()
        if let id {
            guard
                let activeStop = try stops(for: plan.id).first(where: { $0.id == id }),
                activeStop.progressState == .inProgress
            else {
                return try snapshot(for: plan)
            }
        }
        plan.activeNavigationStopID = id
        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func updateStopNote(id: UUID, note: String) throws -> PlanSnapshot {
        let plan = try currentPlan()
        guard let stop = try stops(for: plan.id).first(where: { $0.id == id }) else {
            return try snapshot(for: plan)
        }

        stop.note = note
        stop.updatedAt = Date()
        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func updateStopCompletion(id: UUID, isCompleted: Bool) throws -> PlanSnapshot {
        try updateStopProgress(id: id, state: isCompleted ? .completed : .notStarted)
    }

    func updateStopProgress(id: UUID, state: StopProgressState) throws -> PlanSnapshot {
        let plan = try currentPlan()
        guard let stop = try stops(for: plan.id).first(where: { $0.id == id }) else {
            return try snapshot(for: plan)
        }

        stop.progressState = state
        if state == .completed, plan.activeNavigationStopID == id {
            plan.activeNavigationStopID = nil
        }
        stop.updatedAt = Date()
        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func removeStop(id: UUID) throws -> PlanSnapshot {
        let plan = try currentPlan()
        let stops = try stops(for: plan.id)
        guard let stop = stops.first(where: { $0.id == id }) else {
            return try snapshot(for: plan)
        }

        if plan.activeNavigationStopID == id {
            plan.activeNavigationStopID = nil
        }
        modelContext.delete(stop)
        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    func restoreStop(_ stop: PlanStopSnapshot) throws -> PlanSnapshot {
        let plan = try currentPlan()
        var orderedStops = try stops(for: plan.id)

        if orderedStops.contains(where: { $0.id == stop.id }) {
            return try snapshot(for: plan)
        }

        let restoredStop = PlanStop(
            id: stop.id,
            planID: plan.id,
            placeID: stop.placeID,
            name: stop.name,
            formattedAddress: stop.formattedAddress,
            latitude: stop.latitude,
            longitude: stop.longitude,
            note: stop.note,
            sortIndex: stop.sortIndex,
            progressState: stop.progressState
        )
        modelContext.insert(restoredStop)

        let insertionIndex = min(max(stop.sortIndex, 0), orderedStops.count)
        orderedStops.insert(restoredStop, at: insertionIndex)
        return try saveOrder(orderedStops, in: plan)
    }

    func moveStops(from source: IndexSet, to destination: Int) throws -> PlanSnapshot {
        let plan = try currentPlan()
        let orderedStops = reorderedStops(try stops(for: plan.id), from: source, to: destination)
        return try saveOrder(orderedStops, in: plan)
    }

    func reorderStops(_ orderedStopIDs: [UUID]) throws -> PlanSnapshot {
        let plan = try currentPlan()
        let stops = try stops(for: plan.id)
        let stopsByID = Dictionary(uniqueKeysWithValues: stops.map { ($0.id, $0) })
        var seenIDs = Set<UUID>()
        var orderedStops = orderedStopIDs.compactMap { id -> PlanStop? in
            guard let stop = stopsByID[id], seenIDs.insert(id).inserted else { return nil }
            return stop
        }

        orderedStops.append(contentsOf: stops.filter { !seenIDs.contains($0.id) })
        return try saveOrder(orderedStops, in: plan)
    }

    private func saveOrder(_ orderedStops: [PlanStop], in plan: Plan) throws -> PlanSnapshot {
        guard !orderedStops.isEmpty else {
            return try snapshot(for: plan)
        }

        for (index, stop) in orderedStops.enumerated() {
            stop.sortIndex = index
            stop.updatedAt = Date()
        }

        plan.updatedAt = Date()
        try modelContext.save()
        return try snapshot(for: plan)
    }

    private func reorderedStops(_ stops: [PlanStop], from source: IndexSet, to destination: Int) -> [PlanStop] {
        let movingStops = source.sorted().map { stops[$0] }
        var remainingStops = stops.enumerated()
            .filter { !source.contains($0.offset) }
            .map(\.element)
        let adjustedDestination = destination - source.filter { $0 < destination }.count
        remainingStops.insert(contentsOf: movingStops, at: adjustedDestination)
        return remainingStops
    }

    private func nextNewPlanTitle(existingPlans: [Plan]) -> String {
        let baseTitle = currentPlanTitle
        let existingTitles = Set(existingPlans.map(\.title))

        guard existingTitles.contains(baseTitle) else {
            return baseTitle
        }

        var suffix = 2
        while existingTitles.contains("\(baseTitle) \(suffix)") {
            suffix += 1
        }
        return "\(baseTitle) \(suffix)"
    }

    private func currentPlan() throws -> Plan {
        let userID = userID
        var descriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == userID && $0.isCurrent == true },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        descriptor.fetchLimit = 1

        if let plan = try modelContext.fetch(descriptor).first {
            if plan.title == "Current Plan" {
                plan.title = currentPlanTitle
                plan.updatedAt = Date()
                try modelContext.save()
            }
            return plan
        }

        if let legacyPlan = try claimLegacyCurrentPlan() {
            return legacyPlan
        }

        let plan = Plan(userID: userID, title: currentPlanTitle, isCurrent: true)
        modelContext.insert(plan)
        try modelContext.save()
        return plan
    }

    private func claimLegacyCurrentPlan() throws -> Plan? {
        var descriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == nil && $0.isCurrent == true },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        descriptor.fetchLimit = 1

        guard let plan = try modelContext.fetch(descriptor).first else {
            return nil
        }

        let userID = userID
        let userPlansDescriptor = FetchDescriptor<Plan>(
            predicate: #Predicate { $0.userID == userID }
        )
        for userPlan in try modelContext.fetch(userPlansDescriptor) {
            userPlan.isCurrent = false
        }

        plan.userID = userID
        plan.isCurrent = true
        if plan.title == "Current Plan" {
            plan.title = currentPlanTitle
        }
        plan.updatedAt = Date()
        try modelContext.save()
        return plan
    }

    private func stops(for planID: UUID) throws -> [PlanStop] {
        let descriptor = FetchDescriptor<PlanStop>(
            predicate: #Predicate { $0.planID == planID },
            sortBy: [SortDescriptor(\.sortIndex), SortDescriptor(\.createdAt)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func snapshot(for plan: Plan) throws -> PlanSnapshot {
        PlanSnapshot(
            id: plan.id,
            title: plan.title,
            isFavorite: plan.isFavorite,
            stops: try stops(for: plan.id).map(\.snapshot),
            isCurrent: plan.isCurrent,
            updatedAt: plan.updatedAt,
            completedAt: plan.completedAt,
            activeNavigationStopID: plan.activeNavigationStopID
        )
    }
}
