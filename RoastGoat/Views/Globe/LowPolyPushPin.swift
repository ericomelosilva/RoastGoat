import SwiftUI
import simd

/// Higher-poly spherical 3D map ball pushpin (80-facet subdivided icosphere head + 6-sided tapered metallic needle)
/// projected radially along the Earth's 3D surface normals with smooth sculpted lighting and specular sheen.
enum LowPolyPinRenderer {
    struct Face {
        let i0: Int
        let i1: Int
        let i2: Int
    }

    enum PinKind {
        case cafe
        case roaster
        case uncharted
    }

    struct ColorRGB {
        let r: Double
        let g: Double
        let b: Double

        func shaded(intensity: Double, specular: Double = 0) -> Color {
            let sr = min(1.0, max(0.0, r * intensity + specular * 0.78))
            let sg = min(1.0, max(0.0, g * intensity + specular * 0.76))
            let sb = min(1.0, max(0.0, b * intensity + specular * 0.70))
            return Color(.sRGB, red: sr, green: sg, blue: sb, opacity: 1.0)
        }
    }

    // High-contrast pin palette:
    // - Cafes: Rich Terracotta Coral (#C85D44)
    // - Roasters: Deep Espresso Charcoal (#322C28)
    // - Uncharted: Soft Butter Cream (#F4CE92) with dark rim
    static let cafePinRGB = ColorRGB(r: 0.784, g: 0.365, b: 0.267)
    static let roasterPinRGB = ColorRGB(r: 0.215, g: 0.195, b: 0.185)
    static let unchartedPinRGB = ColorRGB(r: 0.945, g: 0.805, b: 0.565)
    static let needleRGB = ColorRGB(r: 0.76, g: 0.73, b: 0.69)

    private static let lightDir = simd_normalize(SIMD3<Double>(-0.50, 0.62, 0.78))
    private static let halfVec = simd_normalize(lightDir + SIMD3<Double>(0, 0, 1))

    // Subdivided icosphere (1 subdivision -> 42 vertices, 80 spherical facets)
    static let sphereMesh: (vertices: [SIMD3<Double>], faces: [Face]) = buildSubdividedIcosphere(subdivisions: 1)

    private static func buildSubdividedIcosphere(subdivisions: Int) -> ([SIMD3<Double>], [Face]) {
        let t = (1.0 + sqrt(5.0)) / 2.0
        var verts: [SIMD3<Double>] = [
            SIMD3(-1,  t,  0), SIMD3( 1,  t,  0), SIMD3(-1, -t,  0), SIMD3( 1, -t,  0),
            SIMD3( 0, -1,  t), SIMD3( 0,  1,  t), SIMD3( 0, -1, -t), SIMD3( 0,  1, -t),
            SIMD3( t,  0, -1), SIMD3( t,  0,  1), SIMD3(-t,  0, -1), SIMD3(-t,  0,  1),
        ].map { simd_normalize($0) }

        let baseRaw: [(Int, Int, Int)] = [
            (0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11),
            (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
            (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9),
            (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1),
        ]

        var faces: [Face] = baseRaw.map { a, b, c in
            orientOutward(a, b, c, vertices: verts)
        }

        for _ in 0..<subdivisions {
            var midpointCache: [UInt64: Int] = [:]
            var nextFaces: [Face] = []
            nextFaces.reserveCapacity(faces.count * 4)

            func midpoint(_ i: Int, _ j: Int) -> Int {
                let lo = UInt64(min(i, j))
                let hi = UInt64(max(i, j))
                let key = (lo << 32) | hi
                if let cached = midpointCache[key] { return cached }
                let mid = simd_normalize((verts[i] + verts[j]) * 0.5)
                let idx = verts.count
                verts.append(mid)
                midpointCache[key] = idx
                return idx
            }

            for f in faces {
                let a = midpoint(f.i0, f.i1)
                let b = midpoint(f.i1, f.i2)
                let c = midpoint(f.i2, f.i0)
                nextFaces.append(orientOutward(f.i0, a, c, vertices: verts))
                nextFaces.append(orientOutward(f.i1, b, a, vertices: verts))
                nextFaces.append(orientOutward(f.i2, c, b, vertices: verts))
                nextFaces.append(orientOutward(a, b, c, vertices: verts))
            }
            faces = nextFaces
        }

        return (verts, faces)
    }

    private static func orientOutward(_ a: Int, _ b: Int, _ c: Int, vertices: [SIMD3<Double>]) -> Face {
        let v0 = vertices[a]
        let v1 = vertices[b]
        let v2 = vertices[c]
        let n = simd_cross(v1 - v0, v2 - v0)
        let center = (v0 + v1 + v2) / 3.0
        return simd_dot(n, center) < 0 ? Face(i0: a, i1: c, i2: b) : Face(i0: a, i1: b, i2: c)
    }

    /// Draws a sculpted 3D spherical map pushpin sticking radially outward along surface normal `normal`.
    @discardableResult
    static func drawPinOnGlobe(
        in context: inout GraphicsContext,
        normal: SIMD3<Double>,
        globeCenter: CGPoint,
        globeRadius: CGFloat,
        pinScale: Double,
        kind: PinKind,
        isSelected: Bool
    ) -> CGPoint {
        let n = simd_normalize(normal)
        let refUp = abs(n.y) < 0.9 ? SIMD3<Double>(0, 1, 0) : SIMD3<Double>(1, 0, 0)
        let tangentX = simd_normalize(simd_cross(refUp, n))
        let tangentY = simd_cross(n, tangentX)

        let sizeBoost = isSelected ? 1.26 : 1.0
        let needleLength = 0.084 * pinScale * sizeBoost
        let ballRadius = 0.047 * pinScale * sizeBoost
        let ballCenterHeight = needleLength + ballRadius * 0.74
        let needleTopRadius = 0.0085 * pinScale * sizeBoost
        let needleTipRadius = 0.0022 * pinScale * sizeBoost

        func toWorld(_ lx: Double, _ ly: Double, _ lz: Double) -> SIMD3<Double> {
            n + tangentX * lx + tangentY * ly + n * lz
        }

        func toScreen(_ w: SIMD3<Double>) -> CGPoint {
            CGPoint(
                x: globeCenter.x + w.x * globeRadius,
                y: globeCenter.y - w.y * globeRadius
            )
        }

        // 1. Grounded pin-prick dot + subtle directional shadow on the globe surface
        let baseScreen = toScreen(n)
        let shadowOffset = toScreen(n + tangentX * (0.020 * pinScale) - tangentY * (0.016 * pinScale))
        if isSelected {
            var ringPath = Path()
            let ringR = 0.068 * pinScale
            for step in 0...24 {
                let ang = Double(step) / 24.0 * 2.0 * .pi
                let pt = toScreen(n + tangentX * (cos(ang) * ringR) + tangentY * (sin(ang) * ringR))
                if step == 0 { ringPath.move(to: pt) } else { ringPath.addLine(to: pt) }
            }
            ringPath.closeSubpath()
            context.stroke(
                ringPath,
                with: .color(RoastPalette.darkInk.opacity(0.65)),
                style: StrokeStyle(lineWidth: 1.1, dash: [3, 2.5])
            )
        }

        let shadowWidth = CGFloat(ballRadius * 1.42) * globeRadius
        let shadowRect = CGRect(
            x: shadowOffset.x - shadowWidth * 0.5,
            y: shadowOffset.y - shadowWidth * 0.28,
            width: shadowWidth,
            height: shadowWidth * 0.56
        )
        context.fill(Path(ellipseIn: shadowRect), with: .color(RoastPalette.darkInk.opacity(0.22)))

        let prickRect = CGRect(x: baseScreen.x - 1.5, y: baseScreen.y - 1.5, width: 3.0, height: 3.0)
        context.fill(Path(ellipseIn: prickRect), with: .color(RoastPalette.darkInk.opacity(0.75)))

        // 2. Collect all 3D triangles (6-sided needle + 80-facet icosphere head)
        struct RenderTri {
            let p0: CGPoint
            let p1: CGPoint
            let p2: CGPoint
            let avgZ: Double
            let fill: Color
        }

        var triangles: [RenderTri] = []
        triangles.reserveCapacity(64)

        let needleSides = 6
        let tipPts = (0..<needleSides).map { i -> SIMD3<Double> in
            let a = Double(i) / Double(needleSides) * 2.0 * .pi
            return toWorld(cos(a) * needleTipRadius, sin(a) * needleTipRadius, 0)
        }
        let topPts = (0..<needleSides).map { i -> SIMD3<Double> in
            let a = Double(i) / Double(needleSides) * 2.0 * .pi
            return toWorld(cos(a) * needleTopRadius, sin(a) * needleTopRadius, needleLength)
        }

        for i in 0..<needleSides {
            let next = (i + 1) % needleSides
            for (a, b, c) in [(tipPts[i], tipPts[next], topPts[next]), (tipPts[i], topPts[next], topPts[i])] {
                let fn = simd_normalize(simd_cross(b - a, c - a))
                let orientedN = fn.z < 0 ? -fn : fn
                let diff = max(0.0, simd_dot(orientedN, lightDir))
                let shade = 0.42 + 0.68 * diff
                triangles.append(
                    RenderTri(
                        p0: toScreen(a),
                        p1: toScreen(b),
                        p2: toScreen(c),
                        avgZ: (a.z + b.z + c.z) / 3.0,
                        fill: needleRGB.shaded(intensity: shade)
                    )
                )
            }
        }

        let baseRGB: ColorRGB = {
            switch kind {
            case .cafe: cafePinRGB
            case .roaster: roasterPinRGB
            case .uncharted: unchartedPinRGB
            }
        }()

        let worldBallVerts = sphereMesh.vertices.map { v in
            toWorld(
                v.x * ballRadius,
                v.y * ballRadius,
                ballCenterHeight + v.z * ballRadius
            )
        }

        for face in sphereMesh.faces {
            let a = worldBallVerts[face.i0]
            let b = worldBallVerts[face.i1]
            let c = worldBallVerts[face.i2]
            let fn = simd_normalize(simd_cross(b - a, c - a))
            guard fn.z > -0.04 else { continue }

            let diff = max(0.0, simd_dot(fn, lightDir))
            let spec = pow(max(0.0, simd_dot(fn, halfVec)), 14.0)
            let intensity: Double
            let specStrength: Double
            switch kind {
            case .cafe:
                intensity = 0.52 + 0.58 * diff
                specStrength = spec * 0.48
            case .roaster:
                intensity = 0.46 + 0.96 * diff
                specStrength = spec * 0.68
            case .uncharted:
                intensity = 0.62 + 0.44 * diff
                specStrength = spec * 0.35
            }

            triangles.append(
                RenderTri(
                    p0: toScreen(a),
                    p1: toScreen(b),
                    p2: toScreen(c),
                    avgZ: (a.z + b.z + c.z) / 3.0,
                    fill: baseRGB.shaded(intensity: intensity, specular: specStrength)
                )
            )
        }

        // 3. Draw back-to-front with seamless fill (subtle matching stroke eliminates hairline gaps between facets)
        triangles.sort { $0.avgZ < $1.avgZ }
        for tri in triangles {
            var path = Path()
            path.move(to: tri.p0)
            path.addLine(to: tri.p1)
            path.addLine(to: tri.p2)
            path.closeSubpath()
            context.fill(path, with: .color(tri.fill))
            context.stroke(path, with: .color(tri.fill), lineWidth: 0.35)
        }

        // Crisp subtle rim around the sphere head when Uncharted (so Cream pops cleanly over Whole Wheat)
        let headCenter = toScreen(toWorld(0, 0, ballCenterHeight))
        if kind == .uncharted {
            let r = CGFloat(ballRadius) * globeRadius
            let rimRect = CGRect(x: headCenter.x - r, y: headCenter.y - r, width: r * 2, height: r * 2)
            context.stroke(Path(ellipseIn: rimRect), with: .color(RoastPalette.darkInk.opacity(0.45)), lineWidth: 0.8)
        }

        return headCenter
    }
}

/// Matching miniature 3D spherical pushpin icon for the bottom legend bar.
struct LowPolyPinLegendIcon: View {
    let kind: LowPolyPinRenderer.PinKind

    var body: some View {
        Canvas { context, size in
            let virtualRadius = size.height * 2.4
            let virtualCenter = CGPoint(x: size.width * 0.48, y: size.height * 0.85 + virtualRadius * 0.88)
            let tiltedNormal = simd_normalize(SIMD3<Double>(0.08, 0.88, 0.46))
            LowPolyPinRenderer.drawPinOnGlobe(
                in: &context,
                normal: tiltedNormal,
                globeCenter: virtualCenter,
                globeRadius: virtualRadius,
                pinScale: 2.0,
                kind: kind,
                isSelected: false
            )
        }
        .frame(width: 22, height: 24)
    }
}
