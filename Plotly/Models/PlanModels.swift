import Foundation
import SwiftData

@Model
final class Plan {
    @Attribute(.unique) var id: UUID
    var userID: UUID?
    var title: String
    var isCurrent: Bool
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date
    var completedAt: Date?
    var activeNavigationStopID: UUID?

    init(
        id: UUID = UUID(),
        userID: UUID? = nil,
        title: String,
        isCurrent: Bool = false,
        isFavorite: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        completedAt: Date? = nil,
        activeNavigationStopID: UUID? = nil
    ) {
        self.id = id
        self.userID = userID
        self.title = title
        self.isCurrent = isCurrent
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.completedAt = completedAt
        self.activeNavigationStopID = activeNavigationStopID
    }
}

@Model
final class PlanStop {
    @Attribute(.unique) var id: UUID
    var planID: UUID
    var placeID: String
    var name: String
    var formattedAddress: String
    var latitude: Double
    var longitude: Double
    var note: String
    var sortIndex: Int
    var isCompleted: Bool = false
    var progressStateRawValue: String?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        planID: UUID,
        placeID: String,
        name: String,
        formattedAddress: String,
        latitude: Double,
        longitude: Double,
        note: String = "",
        sortIndex: Int,
        isCompleted: Bool = false,
        progressState: StopProgressState? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.planID = planID
        self.placeID = placeID
        self.name = name
        self.formattedAddress = formattedAddress
        self.latitude = latitude
        self.longitude = longitude
        self.note = note
        self.sortIndex = sortIndex
        let resolvedProgressState = progressState ?? (isCompleted ? .completed : .notStarted)
        self.isCompleted = resolvedProgressState == .completed
        self.progressStateRawValue = resolvedProgressState.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension PlanStop {
    var progressState: StopProgressState {
        get {
            if let progressStateRawValue, let state = StopProgressState(rawValue: progressStateRawValue) {
                return state
            }
            return isCompleted ? .completed : .notStarted
        }
        set {
            progressStateRawValue = newValue.rawValue
            isCompleted = newValue == .completed
        }
    }
}

extension PlanStop {
    var snapshot: PlanStopSnapshot {
        PlanStopSnapshot(
            id: id,
            placeID: placeID,
            name: name,
            formattedAddress: formattedAddress,
            latitude: latitude,
            longitude: longitude,
            note: note,
            sortIndex: sortIndex,
            progressState: progressState
        )
    }
}
