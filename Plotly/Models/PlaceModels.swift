import CoreLocation
import Foundation

struct PlaceSuggestion: Identifiable, Equatable {
    let id: String
    let placeID: String
    let primaryText: String
    let secondaryText: String

    init(placeID: String, primaryText: String, secondaryText: String) {
        self.id = placeID
        self.placeID = placeID
        self.primaryText = primaryText
        self.secondaryText = secondaryText
    }
}

struct PlaceDetails: Equatable {
    let placeID: String
    let name: String
    let formattedAddress: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct PlanSnapshot: Identifiable, Equatable {
    let id: UUID
    let title: String
    let isFavorite: Bool
    let stops: [PlanStopSnapshot]
    let isCurrent: Bool
    let updatedAt: Date
    let completedAt: Date?
    let activeNavigationStopID: UUID?

    var isCompleted: Bool { completedAt != nil }

    init(
        id: UUID,
        title: String,
        isFavorite: Bool,
        stops: [PlanStopSnapshot],
        isCurrent: Bool = false,
        updatedAt: Date = Date(),
        completedAt: Date? = nil,
        activeNavigationStopID: UUID? = nil
    ) {
        self.id = id
        self.title = title
        self.isFavorite = isFavorite
        self.stops = stops
        self.isCurrent = isCurrent
        self.updatedAt = updatedAt
        self.completedAt = completedAt
        self.activeNavigationStopID = activeNavigationStopID
    }
}

enum StopProgressState: String, CaseIterable {
    case notStarted
    case inProgress
    case completed

    var title: String {
        switch self {
        case .notStarted: return "Not started"
        case .inProgress: return "In progress"
        case .completed: return "Completed"
        }
    }
}

struct PlanStopSnapshot: Identifiable, Equatable {
    let id: UUID
    let placeID: String
    let name: String
    let formattedAddress: String
    let latitude: Double
    let longitude: Double
    let note: String
    let sortIndex: Int
    let progressState: StopProgressState

    var isCompleted: Bool { progressState == .completed }

    init(
        id: UUID,
        placeID: String,
        name: String,
        formattedAddress: String,
        latitude: Double,
        longitude: Double,
        note: String,
        sortIndex: Int,
        isCompleted: Bool = false,
        progressState: StopProgressState? = nil
    ) {
        self.id = id
        self.placeID = placeID
        self.name = name
        self.formattedAddress = formattedAddress
        self.latitude = latitude
        self.longitude = longitude
        self.note = note
        self.sortIndex = sortIndex
        self.progressState = progressState ?? (isCompleted ? .completed : .notStarted)
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
