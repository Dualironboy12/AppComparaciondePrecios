import CoreLocation
import Foundation
import Observation

@MainActor
@Observable
final class LocationProvider {
    private(set) var coordinate: GeoPoint?
    private(set) var isDenied = false

    @ObservationIgnored private var serviceSession: CLServiceSession?
    @ObservationIgnored private var updateTask: Task<Void, Never>?

    func start() {
        guard updateTask == nil else { return }
        serviceSession = CLServiceSession(authorization: .whenInUse)
        updateTask = Task {
            do {
                let updates = CLLocationUpdate.liveUpdates()
                for try await update in updates {
                    if Task.isCancelled { break }
                    if update.authorizationDenied
                        || update.authorizationDeniedGlobally
                        || update.authorizationRestricted {
                        isDenied = true
                        break
                    }
                    guard let location = update.location else { continue }
                    guard location.horizontalAccuracy >= 0, location.horizontalAccuracy < 5_000 else { continue }
                    coordinate = GeoPoint(
                        latitude: location.coordinate.latitude,
                        longitude: location.coordinate.longitude
                    )
                    isDenied = false
                }
            } catch is CancellationError {
                return
            } catch {
                isDenied = true
            }
        }
    }

    func stop() {
        updateTask?.cancel()
        updateTask = nil
        serviceSession = nil
    }
}
