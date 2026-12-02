import CoreLocation
import MapKit
import SwiftData
import SwiftUI

struct StoresView: View {
    @Environment(LocationProvider.self) private var location
    @Environment(EstimateOrigin.self) private var origin
    @Query(sort: \Store.name) private var stores: [Store]
    @Query private var items: [ShoppingListItem]
    @Query private var observations: [PriceObservation]

    @State private var position: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: GeoPoint.reforma.latitude, longitude: GeoPoint.reforma.longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
        )
    )

    var body: some View {
        VStack(spacing: 0) {
            Map(position: $position) {
                ForEach(stores) { store in
                    Marker(
                        store.name,
                        systemImage: "cart",
                        coordinate: CLLocationCoordinate2D(latitude: store.latitude, longitude: store.longitude)
                    )
                    .tint(origin.manualStoreName == store.name ? Color.accentColor : Color.secondary)
                }
                if let gps = location.coordinate {
                    Marker(
                        "Tú",
                        systemImage: "location.fill",
                        coordinate: CLLocationCoordinate2D(latitude: gps.latitude, longitude: gps.longitude)
                    )
                    .tint(.blue)
                }
            }
            .mapStyle(.standard)
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .frame(height: 280)
            .accessibilityLabel("Mapa de tiendas")

            List {
                Section {
                    Text(originLabel)
                    if location.isDenied && origin.manualStoreName == nil {
                        Text("Sin acceso a tu ubicación. Elige una tienda como referencia o usa el punto aproximado de Reforma.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if origin.manualStoreName != nil {
                        Button("Volver a mi ubicación") {
                            origin.manualStoreName = nil
                        }
                    }
                    if let recommended = recommendedStoreName {
                        Text("Para tu lista, la tienda más cercana con cobertura es \(recommended).")
                            .font(.subheadline)
                    }
                }

                Section("Tiendas") {
                    ForEach(stores) { store in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(store.name)
                                .font(.headline)
                            Text(store.address)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button("Usar como referencia") {
                                origin.manualStoreName = store.name
                            }
                            .accessibilityLabel("Usar \(store.name) como referencia de ubicación")
                        }
                        .accessibilityElement(children: .contain)
                    }
                }
            }
        }
        .navigationTitle("Tiendas")
    }

    private var originLabel: String {
        switch origin.resolve(gps: location.coordinate, stores: stores).kind {
        case .store(let name):
            String(localized: "Referencia: \(name)")
        case .gps:
            String(localized: "Tu ubicación")
        case .approximate:
            String(localized: "Ubicación aproximada en Reforma")
        }
    }

    private var recommendedStoreName: String? {
        let resolved = origin.resolve(gps: location.coordinate, stores: stores)
        let estimate = BasketSnapshot.estimate(
            items: items,
            stores: stores,
            observations: observations,
            origin: resolved.point
        )
        return estimate.nearestComplete?.storeName ?? estimate.bestPartial?.storeName
    }
}
