import Foundation
import Observation
import SwiftData

enum EstimateOriginKind: Equatable {
    case store(String)
    case gps
    case approximate
}

@MainActor
@Observable
final class EstimateOrigin {
    var manualStoreName: String?

    func resolve(gps: GeoPoint?, stores: [Store]) -> (point: GeoPoint, kind: EstimateOriginKind) {
        if let manualStoreName,
           let store = stores.first(where: { $0.name == manualStoreName }) {
            return (
                GeoPoint(latitude: store.latitude, longitude: store.longitude),
                .store(store.name)
            )
        }
        if let gps {
            return (gps, .gps)
        }
        return (GeoPoint.reforma, .approximate)
    }
}
