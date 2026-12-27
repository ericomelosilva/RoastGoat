import CoreLocation
import SwiftData
import SwiftUI

/// Interactive illustrated 3D Globe View powered by Natural Earth coastlines,
/// featuring sculpted spherical 3D pushpins for Cafes (Terracotta Coral), Roasters (Espresso Charcoal),
/// and Uncharted wishlist spots (Cream).
struct GlobeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Cafe.name) private var cafes: [Cafe]
    @Query(sort: \Roaster.name) private var roasters: [Roaster]
    @Query private var beans: [Bean]

    enum PinFilter: String, CaseIterable, Identifiable {
        case all = "ALL"
        case cafes = "CAFES"
        case roasters = "ROASTERS"
        case uncharted = "UNCHARTED"
        var id: String { rawValue }
    }

    enum GlobePin: Identifiable, Equatable {
        case cafe(Cafe)
        case roaster(Roaster)
        case uncharted(Cafe)

        var id: String {
            switch self {
            case .cafe(let c): "cafe-\(c.id.uuidString)"
            case .roaster(let r): "roaster-\(r.id.uuidString)"
            case .uncharted(let u): "uncharted-\(u.id.uuidString)"
            }
        }

        var title: String {
            switch self {
            case .cafe(let c), .uncharted(let c): c.name
            case .roaster(let r): r.name
            }
        }

        var subtitle: String {
            switch self {
            case .cafe(let c), .uncharted(let c): c.cityNeighborhoodDisplay
            case .roaster(let r): r.location
            }
        }

        var kind: LowPolyPinRenderer.PinKind {
            switch self {
            case .cafe: .cafe
            case .roaster: .roaster
            case .uncharted: .uncharted
            }
        }

        var kindLabel: String {
            switch self {
            case .cafe: "CAFE"
            case .roaster: "ROASTER"
            case .uncharted: "UNCHARTED"
            }
        }

        var coordinate: CLLocationCoordinate2D? {
            switch self {
            case .cafe(let c), .uncharted(let c):
                guard let lat = c.latitude, let lon = c.longitude else { return nil }
                return CLLocationCoordinate2D(latitude: lat, longitude: lon)
            case .roaster(let r):
                guard let lat = r.latitude, let lon = r.longitude else { return nil }
                return CLLocationCoordinate2D(latitude: lat, longitude: lon)
            }
        }
    }

    @State private var pinFilter: PinFilter = .all
    @State private var isAutoRotating = true
    @State private var centerLatitude: Double = 24.0
    @State private var centerLongitude: Double = -38.0
    @State private var zoomScale: Double = 1.0

    @State private var isResolvingMetadata = false
    @State private var selectedPin: GlobePin?
    @State private var openedCafe: Cafe?
    @State private var openedUncharted: Cafe?
    @State private var openedRoaster: Roaster?
    @State private var showingRouteOptions = false

    private var cafePins: [GlobePin] {
        cafes.filter { !$0.isUncharted && $0.hasCoordinates }.map { .cafe($0) }
    }

    private var unchartedPins: [GlobePin] {
        cafes.filter { $0.isUncharted && $0.hasCoordinates }.map { .uncharted($0) }
    }

    private var roasterPins: [GlobePin] {
        roasters.filter(\.hasCoordinates).map { .roaster($0) }
    }

    private var visiblePins: [GlobePin] {
        switch pinFilter {
        case .all: cafePins + roasterPins + unchartedPins
        case .cafes: cafePins
        case .roasters: roasterPins
        case .uncharted: unchartedPins
        }
    }

    private var projectedItems: [StylizedGlobeCanvas.ProjectedPinItem] {
        visiblePins.compactMap { pin in
            guard let coord = displayCoordinate(for: pin) else { return nil }
            return StylizedGlobeCanvas.ProjectedPinItem(
                id: pin.id,
                kind: pin.kind,
                title: pin.title,
                coordinate: coord,
                isSelected: selectedPin == pin
            )
        }
    }

    private var loggedOriginCodes: Set<String> {
        Set(beans.map { $0.originCountryCode.uppercased() }.filter { !$0.isEmpty })
    }

    private var unresolvedCount: Int {
        cafes.filter { !$0.hasCoordinates }.count + roasters.filter { !$0.hasCoordinates }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Coffee Globe") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    HStack(spacing: 8) {
                        Button {
                            Haptics.lightTap()
                            if !isAutoRotating {
                                selectedPin = nil
                            }
                            isAutoRotating.toggle()
                        } label: {
                            Image(systemName: isAutoRotating ? "pause.fill" : "play.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(RoastPalette.darkInk)
                                .frame(width: 28, height: 28)
                                .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isAutoRotating ? "Pause Rotation" : "Spin Globe")

                        Button {
                            Haptics.lightTap()
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                                selectedPin = nil
                                zoomScale = 1.0
                                centerLatitude = 24.0
                                isAutoRotating = true
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(RoastPalette.darkInk)
                                .frame(width: 28, height: 28)
                                .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Reset Globe View")
                    }
                }

                // Filter bar
                controlsBar
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 4)

                // Stylized 3D Natural Earth Globe
                StylizedGlobeCanvas(
                    pins: projectedItems,
                    loggedOriginCodes: loggedOriginCodes,
                    centerLatitude: $centerLatitude,
                    centerLongitude: $centerLongitude,
                    zoomScale: $zoomScale,
                    isAutoRotating: $isAutoRotating,
                    onSelectPin: { pinID in
                        if let found = visiblePins.first(where: { $0.id == pinID }) {
                            focusOnPin(found)
                        }
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Bottom selected card preview OR legend
                Group {
                    if let selectedPin {
                        selectedPinPreviewCard(selectedPin)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        bottomLegendStrip
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .task {
                await resolveAllLocationsFromMetadata()
            }
            .fullScreenCover(item: $openedCafe) { cafe in
                CafeDetailView(cafe: cafe)
            }
            .fullScreenCover(item: $openedUncharted) { cafe in
                UnchartedDetailView(cafe: cafe)
            }
            .fullScreenCover(item: $openedRoaster) { roaster in
                RoasterProfileView(roaster: roaster)
            }
            .confirmationDialog(
                "Route to \(selectedPin?.title ?? "Cafe")",
                isPresented: $showingRouteOptions,
                titleVisibility: .visible
            ) {
                if let coord = selectedPin?.coordinate, let title = selectedPin?.title {
                    Button("Open in Apple Maps") {
                        CafeMapService.routeInAppleMaps(name: title, latitude: coord.latitude, longitude: coord.longitude)
                    }
                    Button("Open in Google Maps") {
                        CafeMapService.routeInGoogleMaps(name: title, latitude: coord.latitude, longitude: coord.longitude)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    // MARK: - Filter Bar

    private var controlsBar: some View {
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
                        .font(RoastTypography.spaceMono(9, bold: isSelected))
                        .tracking(0.4)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .foregroundStyle(RoastPalette.darkInk)
                        .background(
                            isSelected ? RoastPalette.eucalyptus : Color.clear,
                            in: RoundedRectangle(cornerRadius: 6)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 9))
        .overlay(
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 1)
        )
    }

    // MARK: - Bottom Legend

    private var bottomLegendStrip: some View {
        HStack(spacing: 10) {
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
                legendPushPin(kind: .cafe, label: "\(cafePins.count) CAFES")
                Text("·").foregroundStyle(RoastPalette.darkInk.opacity(0.35))
                legendPushPin(kind: .roaster, label: "\(roasterPins.count) ROASTERS")
                if !unchartedPins.isEmpty {
                    Text("·").foregroundStyle(RoastPalette.darkInk.opacity(0.35))
                    legendPushPin(kind: .uncharted, label: "\(unchartedPins.count) UNCHARTED")
                }

                if unresolvedCount > 0 {
                    Spacer(minLength: 4)
                    Button {
                        Task { await resolveAllLocationsFromMetadata() }
                    } label: {
                        Text("LOCATE (\(unresolvedCount))")
                            .font(RoastTypography.spaceMono(8.5, bold: true))
                            .foregroundStyle(RoastPalette.milkyCoffee)
                            .underline()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .letterpressCard(swatch: .linen, cornerRadius: 14)
    }

    private func legendPushPin(kind: LowPolyPinRenderer.PinKind, label: String) -> some View {
        HStack(spacing: 4) {
            LowPolyPinLegendIcon(kind: kind)
            Text(label)
                .font(RoastTypography.spaceMono(8.5, bold: true))
                .tracking(0.4)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(RoastPalette.darkInk)
        }
    }

    // MARK: - Selected Pin Preview Card

    private func selectedPinPreviewCard(_ pin: GlobePin) -> some View {
        let swatch: RoastCardSwatch = {
            switch pin {
            case .cafe(let c): return RoastCardSwatch.forSeed(c.id)
            case .roaster(let r): return RoastCardSwatch.forSeed(r.id)
            case .uncharted: return .linen
            }
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(pin.kindLabel)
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
                    case .uncharted(let cafe): openedUncharted = cafe
                    case .roaster(let roaster): openedRoaster = roaster
                    }
                } label: {
                    Text("OPEN CARD")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoastPrimaryButtonStyle(cornerRadius: 9))

                if pin.kind == .cafe || pin.kind == .uncharted {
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
        .shadow(color: RoastPalette.darkInk.opacity(0.22), radius: 14, y: 6)
    }

    // MARK: - Helpers

    private func displayCoordinate(for pin: GlobePin) -> CLLocationCoordinate2D? {
        guard let coord = pin.coordinate else { return nil }
        if pinFilter == .all, case .roaster = pin {
            let collides = (cafePins + unchartedPins).contains { other in
                guard let c = other.coordinate else { return false }
                return abs(c.latitude - coord.latitude) < 1.2 && abs(c.longitude - coord.longitude) < 1.2
            }
            if collides {
                return CLLocationCoordinate2D(latitude: coord.latitude + 1.4, longitude: coord.longitude + 1.8)
            }
        }
        return coord
    }

    private func focusOnPin(_ pin: GlobePin) {
        Haptics.lightTap()
        isAutoRotating = false
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            selectedPin = pin
            if let coord = pin.coordinate {
                centerLatitude = min(65, max(-65, coord.latitude))
                centerLongitude = coord.longitude
                zoomScale = max(zoomScale, 1.35)
            }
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
}
