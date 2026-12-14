import CoreLocation

@MainActor
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    static let shared = LocationProvider()
    nonisolated static let fallback = CLLocationCoordinate2D(latitude: 43.2389, longitude: 76.8897)

    private let manager = CLLocationManager()
    private var waiting: [CheckedContinuation<CLLocationCoordinate2D, Never>] = []
    private var round = 0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func coordinate() async -> CLLocationCoordinate2D {
        switch manager.authorizationStatus {
        case .denied, .restricted:
            return Self.fallback
        default:
            break
        }
        if let last = manager.location, -last.timestamp.timeIntervalSinceNow < 1800 {
            return last.coordinate
        }
        return await withCheckedContinuation { cont in
            waiting.append(cont)
            if waiting.count == 1 {
                let round = self.round
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(5))
                    if self.round == round { self.finish(Self.fallback) }
                }
                if manager.authorizationStatus == .notDetermined {
                    manager.requestWhenInUseAuthorization()
                } else {
                    manager.requestLocation()
                }
            }
        }
    }

    private func finish(_ coordinate: CLLocationCoordinate2D) {
        round += 1
        let all = waiting
        waiting.removeAll()
        all.forEach { $0.resume(returning: coordinate) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard !self.waiting.isEmpty else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
            case .denied, .restricted: self.finish(Self.fallback)
            default: break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let coordinate = locations.last?.coordinate ?? LocationProvider.fallback
        Task { @MainActor in self.finish(coordinate) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(Self.fallback) }
    }
}
