import Foundation
import SwiftData

@Model
final class Store {
    var name: String
    var address: String
    var latitude: Double
    var longitude: Double

    @Relationship(deleteRule: .cascade, inverse: \PriceObservation.store)
    var observations: [PriceObservation] = []

    @Relationship(deleteRule: .nullify, inverse: \Receipt.store)
    var receipts: [Receipt] = []

    init(name: String, address: String, latitude: Double, longitude: Double) {
        self.name = name
        self.address = address
        self.latitude = latitude
        self.longitude = longitude
    }
}
