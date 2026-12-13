import CoreLocation
import Foundation
import Observation
import os
import WirdDomain
import WirdUI

enum LocationAuthorization {
    case notDetermined, denied, authorized
}

/// Where the phone is, coarsely, and the last place it was: the one kept in the settings stands until a new one comes.
@Observable
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private(set) var coordinate: Coordinate?
    private(set) var authorization: LocationAuthorization = .notDetermined

    @ObservationIgnored private let manager: CLLocationManager?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var hasAskedThisForeground = false

    /// Without a manager it stays at the place kept in the settings.
    init(settings: UserDefaults, manager: CLLocationManager? = CLLocationManager()) {
        self.manager = manager
        defaults = settings
        super.init()

        restoreCachedFix()
        guard let manager else { return }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyReduced
        authorization = Self.reading(manager.authorizationStatus)
    }

    /// One that stays where it is put, for a preview or a test.
    static func pinned(
        _ coordinate: Coordinate?, _ authorization: LocationAuthorization = .authorized
    ) -> LocationProvider {
        let provider = LocationProvider(settings: .standard, manager: nil)
        provider.coordinate = coordinate
        provider.authorization = authorization
        return provider
    }

    /// «Allow Once» given before is asked again at the next opening.
    func foregroundBegan() {
        hasAskedThisForeground = false
        if authorization == .notDetermined, coordinate != nil {
            manager?.requestWhenInUseAuthorization()
        }
        refreshFix()
    }

    func refreshFix() {
        guard let manager, authorization == .authorized, !hasAskedThisForeground else { return }
        hasAskedThisForeground = true
        manager.requestLocation()
    }

    func requestAccess() {
        guard let manager else { return }
        switch authorization {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorized: manager.requestLocation()
        case .denied: break
        }
    }

    private func restoreCachedFix() {
        guard let latitude = defaults.object(forKey: SettingKey.latitude) as? Double,
              let longitude = defaults.object(forKey: SettingKey.longitude) as? Double
        else { return }

        coordinate = Coordinate(latitude: latitude, longitude: longitude)
    }

    private func record(_ fix: Coordinate) {
        coordinate = fix
        defaults.set(fix.latitude, forKey: SettingKey.latitude)
        defaults.set(fix.longitude, forKey: SettingKey.longitude)
    }

    private func adopt(_ status: CLAuthorizationStatus) {
        authorization = Self.reading(status)
        if authorization == .authorized {
            manager?.requestLocation()
        }
    }

    private static func reading(_ status: CLAuthorizationStatus) -> LocationAuthorization {
        switch status {
        case .notDetermined: .notDetermined
        case .restricted, .denied: .denied
        case .authorizedAlways, .authorizedWhenInUse: .authorized
        @unknown default: .notDetermined
        }
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let fix = locations.last?.coordinate else { return }
        record(Coordinate(latitude: fix.latitude, longitude: fix.longitude))
    }

    /// The last place stands, and is asked for again the next time the app comes forward.
    func locationManager(_: CLLocationManager, didFailWithError error: any Error) {
        Logger.app.warning("No place came: \(error.kind, privacy: .public)")
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        adopt(manager.authorizationStatus)
    }
}
