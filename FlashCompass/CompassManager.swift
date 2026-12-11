//
//  CompassManager.swift
//  FlashCompass
//

import CoreLocation
import Combine

@MainActor
final class CompassManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var heading: Double?
    /// Negative when the magnetometer needs calibration; nil until first heading.
    @Published private(set) var headingAccuracy: CLLocationDirection?
    @Published private(set) var authorization: CLAuthorizationStatus?

    private let manager = CLLocationManager()
    /// Wrap-free heading accumulator so dial rotation never spins 359° backwards.
    private var continuous: Double = 0
    private var lastRaw: Double?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.headingOrientation = .portrait
    }

    func start() {
        authorization = manager.authorizationStatus
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingHeading()
        default:
            break
        }
    }

    func stop() {
        manager.stopUpdatingHeading()
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateHeading newHeading: CLHeading) {
        let h = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        let acc = newHeading.headingAccuracy
        Task { @MainActor in
            if let last = self.lastRaw {
                let delta = ((h - last).truncatingRemainder(dividingBy: 360) + 540)
                    .truncatingRemainder(dividingBy: 360) - 180
                self.continuous += delta
            } else {
                self.continuous = h
            }
            self.lastRaw = h
            self.heading = self.continuous
            self.headingAccuracy = acc
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.startUpdatingHeading()
            }
        }
    }
}
