import CoreLocation
import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdUI

/// The last place stands until a new one comes, at the next launch too.
@MainActor
struct LocationTests {
    private let settings = UserDefaults.ownForPreview()

    @Test func aPlaceThatCameIsThereAtTheNextLaunch() {
        let location = LocationProvider(settings: settings, manager: nil)
        #expect(location.coordinate == nil)

        location.locationManager(CLLocationManager(), didUpdateLocations: [
            CLLocation(latitude: 1, longitude: 2), CLLocation(latitude: 21.4, longitude: 39.8),
        ])
        #expect(location.coordinate == Coordinate(latitude: 21.4, longitude: 39.8))
        #expect(LocationProvider(settings: settings, manager: nil).coordinate == location.coordinate)
    }

    @Test func noPlaceComingLeavesTheLastOne() {
        settings.set(21.4, forKey: SettingKey.latitude)
        settings.set(39.8, forKey: SettingKey.longitude)
        let location = LocationProvider(settings: settings, manager: nil)

        location.locationManager(CLLocationManager(), didFailWithError: CLError(.locationUnknown))
        location.locationManager(CLLocationManager(), didUpdateLocations: [])
        #expect(location.coordinate == Coordinate(latitude: 21.4, longitude: 39.8))
    }
}
