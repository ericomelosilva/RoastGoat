import Foundation
import simd

/// Precomputed 3D unit-sphere geometry loaded once from the bundled Public Domain
/// Natural Earth `world-110m.json` dataset for buttery-smooth 3D orthographic rendering.
struct WorldAtlasData {
    struct CountryPolygon: Identifiable {
        let id: Int
        let isoCode: String
        /// Each ring is an array of unit vectors on the sphere (x = east, y = north, z = prime meridian).
        let rings: [[SIMD3<Double>]]
    }

    let countries: [CountryPolygon]

    static let shared: WorldAtlasData = loadBundledAtlas()

    private struct RawCountry: Decodable {
        let c: String
        let p: [[[Double]]]
    }

    static func unitVector(latitude: Double, longitude: Double) -> SIMD3<Double> {
        let latRad = latitude * .pi / 180.0
        let lonRad = longitude * .pi / 180.0
        let cosLat = cos(latRad)
        return SIMD3<Double>(
            cosLat * sin(lonRad),
            sin(latRad),
            cosLat * cos(lonRad)
        )
    }

    /// Rotates a 3D unit vector on the Earth into view space for a globe centered at `(centerLat, centerLon)`.
    /// Result: `x` right, `y` up, `z` toward viewer (`z > 0` is visible front hemisphere).
    static func rotate(
        _ v: SIMD3<Double>,
        cosLon: Double,
        sinLon: Double,
        cosLat: Double,
        sinLat: Double
    ) -> SIMD3<Double> {
        // Rotate around Y by -centerLon
        let x1 = v.x * cosLon - v.z * sinLon
        let y1 = v.y
        let z1 = v.x * sinLon + v.z * cosLon

        // Rotate around X by +centerLat
        let y2 = y1 * cosLat - z1 * sinLat
        let z2 = y1 * sinLat + z1 * cosLat
        return SIMD3<Double>(x1, y2, z2)
    }

    private static func loadBundledAtlas() -> WorldAtlasData {
        guard
            let url = Bundle.main.url(forResource: "world-110m", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode([RawCountry].self, from: data)
        else {
            return WorldAtlasData(countries: [])
        }

        let countries = decoded.enumerated().map { idx, raw in
            let rings: [[SIMD3<Double>]] = raw.p.compactMap { ring in
                guard ring.count >= 3 else { return nil }
                return ring.compactMap { pair in
                    guard pair.count >= 2 else { return nil }
                    return unitVector(latitude: pair[1], longitude: pair[0])
                }
            }
            return CountryPolygon(id: idx, isoCode: raw.c.uppercased(), rings: rings)
        }
        return WorldAtlasData(countries: countries)
    }
}
