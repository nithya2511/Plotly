import MapKit

@MainActor
protocol RouteNavigationService {
    @discardableResult
    func openDirections(to stop: PlanStopSnapshot) -> Bool
}

@MainActor
final class AppleMapsRouteNavigationService: RouteNavigationService {
    @discardableResult
    func openDirections(to stop: PlanStopSnapshot) -> Bool {
        let location = CLLocation(latitude: stop.latitude, longitude: stop.longitude)
        let address = MKAddress(fullAddress: stop.formattedAddress, shortAddress: nil)
        let item = MKMapItem(location: location, address: address)
        item.name = stop.name
        return item.openInMaps(
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving]
        )
    }
}

enum RouteNavigationServiceFactory {
    @MainActor
    static func live() -> RouteNavigationService {
        AppleMapsRouteNavigationService()
    }
}
