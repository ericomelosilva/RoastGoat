import CoreLocation
import MapKit
import SwiftData
import SwiftUI

/// Interactive 3D rotating Globe View pinning all logged Cafes and Roasters
/// resolved from their metadata via Apple MapKit.
struct GlobeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Cafe.name) private var cafes: [Cafe]
    @Query(sort: \Roaster.name) private var roasters: [Roaster]

    enum PinFilter: String, CaseIterable, Identifiable {
        case all = "ALL"
        case cafes = "CAFES"
        case roasters = "ROASTERS"
        var id: String { rawValue }
    }

    enum PinColorMode: String, CaseIterable, Identifiable {
        case twoTone = "2 COLORS"
        case unified = "1 COLOR"
        var id: String { rawValue }
    }

    enum GlobePin: Identifiable, Equatable {
        case cafe(Cafe)
        case roaster(Roaster)

        var id: String {
            switch self {
            case .cafe(let c): "cafe-\(c.id.uuidString)"
            case .roaster(let r): "roaster-\(r.id.uuidString)"
            }
        }

        var title: String {
            switch self {
            case .cafe(let c): c.name
            case .roaster(let r): r.name
            }
        }

        var subtitle: String {
            switch self {
            case .cafe(let c): c.cityNeighborhoodDisplay
            case .roaster(let r): r.location
            }
        }

        var isCafe: Bool {
            if case .cafe = self { return true }
            return false
        }

        var coordinate: CLLocationCoordinate2D? {
            switch self {
            case .cafe(let c):
                guard let lat = c.latitude, let lon = c.longitude else { return nil }
                return CLLocationCoordinate2D(latitude: lat, longitude: lon)
            case .roaster(let r):
                guard let lat = r.latitude, let lon = r.longitude else { return nil }
                return CLLocationCoordinate2D(latitude: lat, longitude: lon)
            }
        }
    }

    @State private var pinFilter: PinFilter = .all
    @State private var pinColorMode: PinColorMode = .twoTone
    @State private var useSatelliteStyle = true

    @State private var isAutoRotating = true
    @State private var currentLongitude: Double = -38.0
    @State private var cameraPosition: MapCameraPosition = .camera(
        MapCamera(
            centerCoordinate: CLLocationCoordinate2D(latitude: 26.0, longitude: -38.0),
            distance: 24_000_000,
            heading: 0,
            pitch: 0
        )
    )

    @State private var isResolvingMetadata = false
    @State private var selectedPin: GlobePin?
    @State private var openedCafe: Cafe?
    @State private var openedRoaster: Roaster?
    @State private var showingRouteOptions = false

    private var cafePins: [GlobePin] {
        cafes.filter(\.hasCoordinates).map { .cafe($0) }
    }

    private var roasterPins: [GlobePin] {
        roasters.filter(\.hasCoordinates).map { .roaster($0) }
    }

    private var visiblePins: [GlobePin] {
        switch pinFilter {
        case .all: cafePins + roasterPins
        case .cafes: cafePins
        case .roasters: roasterPins
        }
    }

    private var unresolvedCount: Int {
        cafes.filter { !$0.hasCoordinates }.count + roasters.filter { !$0.hasCoordinates }.count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Full-screen interactive 3D Apple MapKit Globe
                Map(position: $cameraPosition) {
                    ForEach(visiblePins) { pin in
                        if let coord = displayCoordinate(for: pin) {
                            Annotation(pin.title, coordinate: coord, anchor: .bottom) {
                                Button {
                                    selectPin(pin, at: coord)
                                } label: {
                                    globePinMarker(for: pin)
                                }
                                .buttonStyle(.plain)
                            }
                            .annotationTitles(.hidden)
                        }
                    }
                }
                .mapStyle(
                    useSatelliteStyle
                        ? .imagery(elevation: .realistic)
                        : .standard(elevation: .realistic, emphasis: .muted)
                )
                .mapControls {
                    MapCompass()
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 4).onChanged { _ in
                        if isAutoRotating {
                            isAutoRotating = false
                        }
                    }
                )
                .ignoresSafeArea()

                // Floating top HUD + bottom selected card preview
                VStack(spacing: 10) {
                    topOverlayBar
                    controlsOverlayBar
                    Spacer()
                    if let selectedPin {
                        selectedPinPreviewCard(selectedPin)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        bottomLegendStrip
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 14)
            }
            .toolbar(.hidden, for: .navigationBar)
            .task {
                await resolveAllLocationsFromMetadata()
            }
            .task(id: isAutoRotating) {
                guard isAutoRotating else { return }
                await runAutoRotationLoop()
            }
            .sheet(item: $openedCafe) { cafe in
                CafeDetailView(cafe: cafe)
            }
            .sheet(item: $openedRoaster) { roaster in
                RoasterProfileView(roaster: roaster)
            }
            .confirmationDialog(
                "Route to \(selectedPin?.title ?? "Cafe")",
                isPresented: $showingRouteOptions,
                titleVisibility: .visible
            ) {
                if case .cafe(let cafe) = selectedPin, let lat = cafe.latitude, let lon = cafe.longitude {
                    Button("Open in Apple Maps") {
                        CafeMapService.routeInAppleMaps(name: cafe.name, latitude: lat, longitude: lon)
                    }
                    Button("Open in Google Maps") {
                        CafeMapService.routeInGoogleMaps(name: cafe.name, latitude: lat, longitude: lon)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    // MARK: - Top Overlay Header

    private var topOverlayBar: some View {
        HStack(spacing: 10) {
            Button {
                Haptics.lightTap()
                dismiss()
            } label: {
                Text("DONE")
                    .font(RoastTypography.spaceMono(11, bold: true))
                    .tracking(0.8)
                    .foregroundStyle(RoastPalette.darkInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(RoastPalette.wholeWheat.opacity(0.95), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(RoastPalette.darkInk.opacity(0.28), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            Spacer()

            // Live filter pills (ALL | CAFES | ROASTERS)
            HStack(spacing: 3) {
                ForEach(PinFilter.allCases) { option in
                    let isSelected = pinFilter == option
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            pinFilter = option
                            selectedPin = nil
                        }
                        Haptics.lightTap()
                    } label: {
                        Text(option.rawValue)
                            .font(RoastTypography.spaceMono(9.5, bold: isSelected))
                            .tracking(0.5)
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                isSelected ? RoastPalette.eucalyptus : Color.clear,
                                in: RoundedRectangle(cornerRadius: 6)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(RoastPalette.wholeWheat.opacity(0.95), in: RoundedRectangle(cornerRadius: 9))
            .overlay(
                RoundedRectangle(cornerRadius: 9)
                    .strokeBorder(RoastPalette.darkInk.opacity(0.28), lineWidth: 1)
            )
        }
    }

    // MARK: - Secondary Controls (Spin, 1 vs 2 Pin Colors, Satellite vs Atlas, Reset Zoom)

    private var controlsOverlayBar: some View {
        HStack(spacing: 8) {
            // Spin / Pause button
            hudPillButton(
                icon: isAutoRotating ? "pause.fill" : "play.fill",
                title: isAutoRotating ? "SPINNING" : "SPIN"
            ) {
                if !isAutoRotating {
                    selectedPin = nil
                }
                isAutoRotating.toggle()
            }

            // Pin Color Mode experiment toggle (2 COLORS vs 1 COLOR)
            hudPillButton(
                icon: "paintpalette",
                title: pinColorMode.rawValue
            ) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    pinColorMode = (pinColorMode == .twoTone) ? .unified : .twoTone
                }
            }

            // Globe Style toggle
            hudPillButton(
                icon: useSatelliteStyle ? "globe.americas.fill" : "map",
                title: useSatelliteStyle ? "EARTH" : "ATLAS"
            ) {
                useSatelliteStyle.toggle()
            }

            Spacer()

            // Zoom back out to full globe
            Button {
                Haptics.lightTap()
                selectedPin = nil
                withAnimation(.easeInOut(duration: 0.65)) {
                    cameraPosition = .camera(
                        MapCamera(
                            centerCoordinate: CLLocationCoordinate2D(latitude: 26.0, longitude: currentLongitude),
                            distance: 24_000_000,
                            heading: 0,
                            pitch: 0
                        )
                    )
                }
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(RoastPalette.darkInk)
                    .frame(width: 30, height: 30)
                    .background(RoastPalette.wholeWheat.opacity(0.92), in: Circle())
                    .overlay(Circle().strokeBorder(RoastPalette.darkInk.opacity(0.26), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zoom Out to Globe")
        }
    }

    private func hudPillButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.lightTap()
            action()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9.5, weight: .bold))
                Text(title)
                    .font(RoastTypography.spaceMono(9, bold: true))
                    .tracking(0.6)
            }
            .foregroundStyle(RoastPalette.darkInk)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(RoastPalette.wholeWheat.opacity(0.92), in: RoundedRectangle(cornerRadius: 7))
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Pin Markers

    private func pinFillColor(for pin: GlobePin) -> Color {
        switch pinColorMode {
        case .twoTone:
            return pin.isCafe ? RoastPalette.roastedPeach : RoastPalette.eucalyptus
        case .unified:
            return RoastPalette.cream
        }
    }

    private func globePinMarker(for pin: GlobePin) -> some View {
        let isSelected = selectedPin == pin
        let fill = pinFillColor(for: pin)

        return VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(fill)
                    .frame(width: isSelected ? 36 : 28, height: isSelected ? 36 : 28)
                    .overlay(
                        Circle()
                            .strokeBorder(RoastPalette.darkInk, lineWidth: isSelected ? 2.0 : 1.3)
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(
                                RoastPalette.darkInk.opacity(0.35),
                                style: StrokeStyle(lineWidth: 0.7, dash: [2.5, 2])
                            )
                            .padding(3)
                    )

                Image(systemName: pin.isCafe ? "cup.and.saucer.fill" : "flame.fill")
                    .font(.system(size: isSelected ? 14 : 11, weight: .bold))
                    .foregroundStyle(RoastPalette.darkInk)
            }
            .shadow(color: .black.opacity(0.35), radius: 5, y: 2)

            // Tiny pointer stem
            TrianglePointer()
                .fill(RoastPalette.darkInk)
                .frame(width: 8, height: 5)
                .offset(y: -1)
        }
        .scaleEffect(isSelected ? 1.12 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: isSelected)
    }

    // MARK: - Bottom Legend Strip

    private var bottomLegendStrip: some View {
        HStack(spacing: 12) {
            if isResolvingMetadata {
                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.75)
                        .tint(RoastPalette.darkInk)
                    Text("LOCATING FROM METADATA…")
                        .font(RoastTypography.spaceMono(9.5, bold: true))
                        .foregroundStyle(RoastPalette.darkInk)
                }
            } else {
                legendDot(
                    color: pinColorMode == .twoTone ? RoastPalette.roastedPeach : RoastPalette.cream,
                    icon: "cup.and.saucer.fill",
                    label: "\(cafePins.count) CAFES"
                )
                Text("·")
                    .foregroundStyle(RoastPalette.darkInk.opacity(0.4))
                legendDot(
                    color: pinColorMode == .twoTone ? RoastPalette.eucalyptus : RoastPalette.cream,
                    icon: "flame.fill",
                    label: "\(roasterPins.count) ROASTERS"
                )

                if unresolvedCount > 0 {
                    Spacer()
                    Button {
                        Task { await resolveAllLocationsFromMetadata() }
                    } label: {
                        Text("LOCATE (\(unresolvedCount))")
                            .font(RoastTypography.spaceMono(9, bold: true))
                            .foregroundStyle(RoastPalette.milkyCoffee)
                            .underline()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(RoastPalette.wholeWheat.opacity(0.95), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(RoastPalette.darkInk.opacity(0.26), lineWidth: 1)
        )
    }

    private func legendDot(color: Color, icon: String, label: String) -> some View {
        HStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: 18, height: 18)
                    .overlay(Circle().strokeBorder(RoastPalette.darkInk.opacity(0.5), lineWidth: 0.8))
                Image(systemName: icon)
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(RoastPalette.darkInk)
            }
            Text(label)
                .font(RoastTypography.spaceMono(9.5, bold: true))
                .tracking(0.6)
                .foregroundStyle(RoastPalette.darkInk)
        }
    }

    // MARK: - Selected Pin Preview Card

    private func selectedPinPreviewCard(_ pin: GlobePin) -> some View {
        let swatch: RoastCardSwatch = {
            switch pin {
            case .cafe(let c): return RoastCardSwatch.forSeed(c.id)
            case .roaster(let r): return RoastCardSwatch.forSeed(r.id)
            }
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(pin.isCafe ? "CAFE" : "ROASTER")
                        .font(RoastTypography.sectionHeading(9.5))
                        .tracking(1.2)
                        .foregroundStyle(swatch.accentInk)

                    Text(pin.title)
                        .font(RoastTypography.cardTitle(18))
                        .foregroundStyle(swatch.primaryInk)
                        .lineLimit(1)

                    if !pin.subtitle.isEmpty {
                        Text(pin.subtitle)
                            .font(RoastTypography.workSans(13, weight: .medium))
                            .foregroundStyle(swatch.secondaryInk)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                            selectedPin = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(swatch.primaryInk)
                            .frame(width: 24, height: 24)
                            .background(swatch.insetSurface, in: Circle())
                    }
                    .buttonStyle(.plain)

                    if case .cafe(let cafe) = pin, let tier = cafe.ratingTier {
                        RatingBadgeView(tier: tier, compact: true, tilted: true, onSwatch: swatch)
                    }
                }
            }

            HStack(spacing: 10) {
                Button {
                    Haptics.lightTap()
                    switch pin {
                    case .cafe(let cafe): openedCafe = cafe
                    case .roaster(let roaster): openedRoaster = roaster
                    }
                } label: {
                    Text("OPEN CARD")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoastPrimaryButtonStyle(cornerRadius: 9))

                if case .cafe = pin {
                    Button {
                        Haptics.lightTap()
                        showingRouteOptions = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                .font(.caption2)
                            Text("ROUTE")
                                .font(RoastTypography.spaceMono(11, bold: true))
                                .tracking(0.8)
                        }
                        .foregroundStyle(swatch.primaryInk)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 9))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9)
                                .strokeBorder(swatch.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .letterpressCard(swatch: swatch, cornerRadius: 20)
        .shadow(color: .black.opacity(0.32), radius: 14, y: 6)
    }

    // MARK: - Helpers

    /// Slightly nudges a Roaster pin when it shares identical coordinates with a Cafe pin
    /// in `ALL` mode so both pins stay visible and individually tappable.
    private func displayCoordinate(for pin: GlobePin) -> CLLocationCoordinate2D? {
        guard let coord = pin.coordinate else { return nil }
        if pinFilter == .all, case .roaster = pin {
            let collidesWithCafe = cafePins.contains { cafePin in
                guard let c = cafePin.coordinate else { return false }
                return abs(c.latitude - coord.latitude) < 0.001 && abs(c.longitude - coord.longitude) < 0.001
            }
            if collidesWithCafe {
                return CLLocationCoordinate2D(latitude: coord.latitude + 0.0025, longitude: coord.longitude + 0.003)
            }
        }
        return coord
    }

    private func selectPin(_ pin: GlobePin, at coordinate: CLLocationCoordinate2D) {
        Haptics.lightTap()
        isAutoRotating = false
        currentLongitude = coordinate.longitude
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            selectedPin = pin
        }
        withAnimation(.easeInOut(duration: 0.7)) {
            cameraPosition = .camera(
                MapCamera(
                    centerCoordinate: coordinate,
                    distance: 850_000,
                    heading: 0,
                    pitch: 20
                )
            )
        }
    }

    private func resolveAllLocationsFromMetadata() async {
        guard unresolvedCount > 0 else { return }
        isResolvingMetadata = true
        _ = await LocationResolver.resolveMissingCoordinates(
            cafes: cafes,
            roasters: roasters,
            context: modelContext
        )
        isResolvingMetadata = false
    }

    private func runAutoRotationLoop() async {
        while !Task.isCancelled && isAutoRotating {
            try? await Task.sleep(for: .milliseconds(45))
            guard !Task.isCancelled && isAutoRotating else { break }
            currentLongitude += 0.38
            if currentLongitude > 180 { currentLongitude -= 360 }
            cameraPosition = .camera(
                MapCamera(
                    centerCoordinate: CLLocationCoordinate2D(latitude: 24.0, longitude: currentLongitude),
                    distance: 24_000_000,
                    heading: 0,
                    pitch: 0
                )
            )
        }
    }
}

private struct TrianglePointer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
