import CoreLocation
import SwiftUI
import simd

/// Stylized, palette-matched interactive 3D orthographic globe powered by Public Domain Natural Earth coastlines.
/// Renders Eucalyptus oceans, Whole Wheat continents with Milky Coffee borders, dotted Coffee Belt tropics,
/// subtle Cream highlights for logged bean origins, and true 3D low-poly faceted pushpins sticking radially
/// outward from the Earth's surface.
struct StylizedGlobeCanvas: View {
    struct ProjectedPinItem: Identifiable {
        let id: String
        let kind: LowPolyPinRenderer.PinKind
        let title: String
        let coordinate: CLLocationCoordinate2D
        let isSelected: Bool
    }

    let pins: [ProjectedPinItem]
    let loggedOriginCodes: Set<String>
    @Binding var centerLatitude: Double
    @Binding var centerLongitude: Double
    @Binding var zoomScale: Double
    @Binding var isAutoRotating: Bool
    let onSelectPin: (String) -> Void

    @State private var dragStartLat: Double?
    @State private var dragStartLon: Double?
    @State private var pinchStartZoom: Double?
    @State private var lastFrameDate: Date?

    private let atlas = WorldAtlasData.shared

    var body: some View {
        let _ = RoastThemeStore.shared.activePalette.id
        TimelineView(.animation(paused: !isAutoRotating)) { timeline in
            GeometryReader { geo in
                let minSide = min(geo.size.width, geo.size.height)
                let baseRadius = minSide * 0.43
                let radius = baseRadius * zoomScale
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

                let lonRad = centerLongitude * .pi / 180.0
                let latRad = centerLatitude * .pi / 180.0
                let cosLon = cos(lonRad)
                let sinLon = sin(lonRad)
                let cosLat = cos(latRad)
                let sinLat = sin(latRad)

                // Compute visible pins sorted back-to-front for true 3D overlap & tap hit-testing
                let visiblePins: [(pin: ProjectedPinItem, normal: SIMD3<Double>, headPoint: CGPoint)] = {
                    let pinScale = 1.0 / sqrt(max(zoomScale, 0.9))
                    var items: [(ProjectedPinItem, SIMD3<Double>, CGPoint)] = []
                    for pin in pins {
                        let unit = WorldAtlasData.unitVector(
                            latitude: pin.coordinate.latitude,
                            longitude: pin.coordinate.longitude
                        )
                        let rotated = WorldAtlasData.rotate(
                            unit,
                            cosLon: cosLon,
                            sinLon: sinLon,
                            cosLat: cosLat,
                            sinLat: sinLat
                        )
                        guard rotated.z > 0.04 else { continue }
                        let boost = pin.isSelected ? 1.28 : 1.0
                        let headHeight = (0.088 + 0.048 * 0.72) * pinScale * boost
                        let headWorld = rotated * (1.0 + headHeight)
                        let headPt = CGPoint(
                            x: center.x + headWorld.x * radius,
                            y: center.y - headWorld.y * radius
                        )
                        items.append((pin, rotated, headPt))
                    }
                    return items.sorted { lhs, rhs in
                        if lhs.0.isSelected != rhs.0.isSelected {
                            return !lhs.0.isSelected
                        }
                        return lhs.1.z < rhs.1.z
                    }
                }()

                ZStack {
                    // Decorative outer compass ring (fades smoothly when zoomed in)
                    if zoomScale <= 1.25 {
                        orbitalCompassRing(radius: radius + 16)
                            .position(center)
                            .opacity(max(0, 1.0 - (zoomScale - 1.0) * 4.0))
                    }

                    // 3D Orthographic Globe + True 3D Low-Poly Pushpins
                    Canvas { context, _ in
                        drawGlobe(
                            in: &context,
                            center: center,
                            radius: radius,
                            cosLon: cosLon,
                            sinLon: sinLon,
                            cosLat: cosLat,
                            sinLat: sinLat
                        )

                        let pinScale = 1.0 / sqrt(max(zoomScale, 0.9))
                        for entry in visiblePins {
                            LowPolyPinRenderer.drawPinOnGlobe(
                                in: &context,
                                normal: entry.normal,
                                globeCenter: center,
                                globeRadius: radius,
                                pinScale: pinScale,
                                kind: entry.pin.kind,
                                isSelected: entry.pin.isSelected
                            )
                        }
                    }

                    // Transparent accessible tap targets aligned precisely over each 3D pushpin head
                    ForEach(visiblePins, id: \.pin.id) { entry in
                        Button {
                            onSelectPin(entry.pin.id)
                        } label: {
                            Color.clear
                                .frame(width: 40, height: 40)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .position(entry.headPoint)
                        .accessibilityLabel("\(entry.pin.title)")
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            if isAutoRotating {
                                isAutoRotating = false
                            }
                            if dragStartLat == nil {
                                dragStartLat = centerLatitude
                                dragStartLon = centerLongitude
                            }
                            let sensitivity = 0.42 / max(zoomScale, 0.9)
                            let nextLon = (dragStartLon ?? 0) - Double(value.translation.width) * sensitivity
                            let nextLat = (dragStartLat ?? 0) + Double(value.translation.height) * sensitivity
                            centerLongitude = normalizeLongitude(nextLon)
                            centerLatitude = min(68, max(-68, nextLat))
                        }
                        .onEnded { _ in
                            dragStartLat = nil
                            dragStartLon = nil
                        }
                )
                .simultaneousGesture(
                    MagnifyGesture()
                        .onChanged { value in
                            if isAutoRotating {
                                isAutoRotating = false
                            }
                            if pinchStartZoom == nil {
                                pinchStartZoom = zoomScale
                            }
                            let proposed = (pinchStartZoom ?? 1.0) * value.magnification
                            zoomScale = min(2.8, max(0.95, proposed))
                        }
                        .onEnded { _ in
                            pinchStartZoom = nil
                        }
                )
                .onChange(of: timeline.date) { _, now in
                    guard isAutoRotating else {
                        lastFrameDate = nil
                        return
                    }
                    if let prev = lastFrameDate {
                        let dt = min(now.timeIntervalSince(prev), 0.1)
                        centerLongitude = normalizeLongitude(centerLongitude + dt * 9.5)
                    }
                    lastFrameDate = now
                }
            }
        }
    }

    // MARK: - Globe Drawing (Eucalyptus Ocean + Whole Wheat Continents + Coffee Belt)

    private func drawGlobe(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        cosLon: Double,
        sinLon: Double,
        cosLat: Double,
        sinLat: Double
    ) {
        let sphereRect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let spherePath = Path(ellipseIn: sphereRect)

        // 1. Calm palette-matched ocean sphere with warm directional daylight shading
        let oceanLight = CGPoint(x: center.x - radius * 0.34, y: center.y - radius * 0.36)
        let oceanGradient = Gradient(colors: [
            RoastPalette.globeOceanLight,
            RoastPalette.globeOceanMid,
            RoastPalette.globeOceanDeep,
        ])
        context.fill(
            spherePath,
            with: .radialGradient(
                oceanGradient,
                center: oceanLight,
                startRadius: radius * 0.08,
                endRadius: radius * 1.48
            )
        )

        context.drawLayer { layer in
            layer.clip(to: spherePath)

            // 2. Delicate lat/lon graticule grid
            drawGraticule(
                in: &layer,
                center: center,
                radius: radius,
                cosLon: cosLon,
                sinLon: sinLon,
                cosLat: cosLat,
                sinLat: sinLat
            )

            // 3. Natural Earth country polygons
            for country in atlas.countries {
                let isLoggedOrigin = !country.isoCode.isEmpty && loggedOriginCodes.contains(country.isoCode)
                let fillColor = isLoggedOrigin ? RoastPalette.cream : RoastPalette.wholeWheat
                let strokeColor = isLoggedOrigin
                    ? RoastPalette.milkyCoffee.opacity(0.65)
                    : RoastPalette.milkyCoffee.opacity(0.42)

                for ring in country.rings {
                    if let path = projectedClippedRingPath(
                        ring,
                        center: center,
                        radius: radius,
                        cosLon: cosLon,
                        sinLon: sinLon,
                        cosLat: cosLat,
                        sinLat: sinLat
                    ) {
                        layer.fill(path, with: .color(fillColor))
                        layer.stroke(path, with: .color(strokeColor), lineWidth: 0.75)
                    }
                }
            }

            // 4. Dotted Coffee Belt tropics (±23.5°) + Equator
            drawLatitudeArc(
                latitude: 23.5,
                in: &layer,
                center: center,
                radius: radius,
                cosLon: cosLon,
                sinLon: sinLon,
                cosLat: cosLat,
                sinLat: sinLat,
                color: RoastPalette.darkInk.opacity(0.28),
                dash: [3, 4],
                lineWidth: 0.9
            )
            drawLatitudeArc(
                latitude: -23.5,
                in: &layer,
                center: center,
                radius: radius,
                cosLon: cosLon,
                sinLon: sinLon,
                cosLat: cosLat,
                sinLat: sinLat,
                color: RoastPalette.darkInk.opacity(0.28),
                dash: [3, 4],
                lineWidth: 0.9
            )
            drawLatitudeArc(
                latitude: 0,
                in: &layer,
                center: center,
                radius: radius,
                cosLon: cosLon,
                sinLon: sinLon,
                cosLat: cosLat,
                sinLat: sinLat,
                color: RoastPalette.darkInk.opacity(0.18),
                dash: [1.5, 4],
                lineWidth: 0.7
            )

            // 5. Soft spherical atmospheric limb vignette
            let limbShading = Gradient(stops: [
                .init(color: .clear, location: 0.68),
                .init(color: RoastPalette.darkInk.opacity(0.14), location: 1.0),
            ])
            layer.fill(
                spherePath,
                with: .radialGradient(
                    limbShading,
                    center: center,
                    startRadius: radius * 0.55,
                    endRadius: radius
                )
            )
        }

        // 6. Crisp editorial ink border around the sphere
        context.stroke(spherePath, with: .color(RoastPalette.darkInk.opacity(0.45)), lineWidth: 1.3)
    }

    private func drawGraticule(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        cosLon: Double,
        sinLon: Double,
        cosLat: Double,
        sinLat: Double
    ) {
        let gridColor = RoastPalette.darkInk.opacity(0.11)
        for lat in stride(from: -60.0, through: 60.0, by: 30.0) where lat != 0 {
            drawLatitudeArc(
                latitude: lat,
                in: &context,
                center: center,
                radius: radius,
                cosLon: cosLon,
                sinLon: sinLon,
                cosLat: cosLat,
                sinLat: sinLat,
                color: gridColor,
                dash: [],
                lineWidth: 0.6
            )
        }
        for lon in stride(from: -180.0, to: 180.0, by: 30.0) {
            var path = Path()
            var drawing = false
            for lat in stride(from: -84.0, through: 84.0, by: 6.0) {
                let v = WorldAtlasData.rotate(
                    WorldAtlasData.unitVector(latitude: lat, longitude: lon),
                    cosLon: cosLon,
                    sinLon: sinLon,
                    cosLat: cosLat,
                    sinLat: sinLat
                )
                if v.z > 0 {
                    let pt = CGPoint(x: center.x + v.x * radius, y: center.y - v.y * radius)
                    if !drawing {
                        path.move(to: pt)
                        drawing = true
                    } else {
                        path.addLine(to: pt)
                    }
                } else {
                    drawing = false
                }
            }
            context.stroke(path, with: .color(gridColor), lineWidth: 0.6)
        }
    }

    private func drawLatitudeArc(
        latitude: Double,
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        cosLon: Double,
        sinLon: Double,
        cosLat: Double,
        sinLat: Double,
        color: Color,
        dash: [CGFloat],
        lineWidth: CGFloat
    ) {
        var path = Path()
        var drawing = false
        for lon in stride(from: -180.0, through: 180.0, by: 5.0) {
            let v = WorldAtlasData.rotate(
                WorldAtlasData.unitVector(latitude: latitude, longitude: lon),
                cosLon: cosLon,
                sinLon: sinLon,
                cosLat: cosLat,
                sinLat: sinLat
            )
            if v.z > 0 {
                let pt = CGPoint(x: center.x + v.x * radius, y: center.y - v.y * radius)
                if !drawing {
                    path.move(to: pt)
                    drawing = true
                } else {
                    path.addLine(to: pt)
                }
            } else {
                drawing = false
            }
        }
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: lineWidth, dash: dash)
        )
    }

    private func projectedClippedRingPath(
        _ ring: [SIMD3<Double>],
        center: CGPoint,
        radius: CGFloat,
        cosLon: Double,
        sinLon: Double,
        cosLat: Double,
        sinLat: Double
    ) -> Path? {
        var rotated: [SIMD3<Double>] = []
        rotated.reserveCapacity(ring.count)
        var anyVisible = false
        var allVisible = true

        for v in ring {
            let r = WorldAtlasData.rotate(v, cosLon: cosLon, sinLon: sinLon, cosLat: cosLat, sinLat: sinLat)
            if r.z >= 0 { anyVisible = true } else { allVisible = false }
            rotated.append(r)
        }

        guard anyVisible else { return nil }

        if allVisible {
            var path = Path()
            for (idx, p) in rotated.enumerated() {
                let pt = CGPoint(x: center.x + p.x * radius, y: center.y - p.y * radius)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            return path
        }

        var clippedPoints: [CGPoint] = []
        let count = rotated.count
        var lastExitAngle: Double?

        func horizonPoint(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> (point: CGPoint, angle: Double) {
            let denom = a.z - b.z
            let t = abs(denom) > 1e-9 ? (a.z / denom) : 0.5
            let hx = a.x + (b.x - a.x) * t
            let hy = a.y + (b.y - a.y) * t
            let len = max(hypot(hx, hy), 1e-9)
            let nx = hx / len
            let ny = hy / len
            return (
                CGPoint(x: center.x + nx * radius, y: center.y - ny * radius),
                atan2(ny, nx)
            )
        }

        func appendHorizonArc(from a1: Double, to a2: Double) {
            var delta = a2 - a1
            while delta > .pi { delta -= 2 * .pi }
            while delta < -.pi { delta += 2 * .pi }
            let steps = max(2, Int(abs(delta) / 0.12))
            for s in 1...steps {
                let ang = a1 + delta * (Double(s) / Double(steps))
                clippedPoints.append(
                    CGPoint(x: center.x + cos(ang) * radius, y: center.y - sin(ang) * radius)
                )
            }
        }

        for i in 0..<count {
            let a = rotated[i]
            let b = rotated[(i + 1) % count]
            let aVis = a.z >= 0
            let bVis = b.z >= 0

            if aVis && bVis {
                if clippedPoints.isEmpty {
                    clippedPoints.append(CGPoint(x: center.x + a.x * radius, y: center.y - a.y * radius))
                }
                clippedPoints.append(CGPoint(x: center.x + b.x * radius, y: center.y - b.y * radius))
            } else if aVis && !bVis {
                if clippedPoints.isEmpty {
                    clippedPoints.append(CGPoint(x: center.x + a.x * radius, y: center.y - a.y * radius))
                }
                let exit = horizonPoint(a, b)
                clippedPoints.append(exit.point)
                lastExitAngle = exit.angle
            } else if !aVis && bVis {
                let entry = horizonPoint(a, b)
                if let exitAngle = lastExitAngle {
                    appendHorizonArc(from: exitAngle, to: entry.angle)
                    lastExitAngle = nil
                } else {
                    clippedPoints.append(entry.point)
                }
                clippedPoints.append(CGPoint(x: center.x + b.x * radius, y: center.y - b.y * radius))
            }
        }

        guard clippedPoints.count >= 3 else { return nil }
        var path = Path()
        path.move(to: clippedPoints[0])
        for pt in clippedPoints.dropFirst() {
            path.addLine(to: pt)
        }
        path.closeSubpath()
        return path
    }

    private func orbitalCompassRing(radius: CGFloat) -> some View {
        ZStack {
            Circle()
                .strokeBorder(
                    RoastPalette.darkInk.opacity(0.22),
                    style: StrokeStyle(lineWidth: 0.9, dash: [3, 5])
                )
                .frame(width: radius * 2, height: radius * 2)

            ForEach([(0.0, "N"), (90.0, "E"), (180.0, "S"), (270.0, "W")], id: \.1) { deg, label in
                let rad = (deg - 90.0) * .pi / 180.0
                Text(label)
                    .font(RoastTypography.spaceMono(9, bold: true))
                    .foregroundStyle(RoastPalette.milkyCoffee)
                    .padding(.horizontal, 4)
                    .background(RoastPalette.wholeWheat)
                    .offset(x: cos(rad) * radius, y: sin(rad) * radius)
            }
        }
        .allowsHitTesting(false)
    }

    private func normalizeLongitude(_ lon: Double) -> Double {
        var result = lon
        while result > 180 { result -= 360 }
        while result < -180 { result += 360 }
        return result
    }
}
