import SwiftData
import SwiftUI

enum HomeTab: String, CaseIterable, Identifiable {
    case roastsAndRecipes = "ROASTS + RECIPES"
    case cafes = "CAFES"

    var id: String { rawValue }
}

/// Main Home Screen supporting both live decks (`Roasts + Recipes` & `Cafes`),
/// stackable filters with spring deck-reshuffle animations, Roaster Profiles,
/// and the 3D Globe button.
struct HomeView: View {
    let isCloudSyncActive: Bool

    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Bean.createdAt, order: .reverse) private var beans: [Bean]
    @Query(sort: \Cafe.createdAt, order: .reverse) private var cafes: [Cafe]
    @Query(sort: \Roaster.name) private var roasters: [Roaster]

    @State private var selectedTab: HomeTab = .roastsAndRecipes
    @State private var beanFilter = BeanFilter()
    @State private var cafeFilter = CafeFilter()
    @State private var beanShuffleTrigger = 0
    @State private var cafeShuffleTrigger = 0

    @State private var selectedBean: Bean?
    @State private var selectedCafe: Cafe?
    @State private var showingNewBean = false
    @State private var showingNewCafe = false
    @State private var showingBeanFilterSheet = false
    @State private var showingCafeFilterSheet = false
    @State private var showingRoasters = false
    @State private var showingSettings = false
    @State private var showingOptionsMenu = false
    @State private var showingGlobeView = false

    private var filteredBeans: [Bean] {
        beanFilter.apply(to: beans)
    }

    private var filteredCafes: [Cafe] {
        cafeFilter.apply(to: cafes)
    }

    private var activeFilterIsActive: Bool {
        selectedTab == .roastsAndRecipes ? beanFilter.isActive : cafeFilter.isActive
    }

    private var activeFilterCount: Int {
        selectedTab == .roastsAndRecipes ? beanFilter.activeCount : cafeFilter.activeCount
    }

    private var canShuffleCurrentDeck: Bool {
        selectedTab == .roastsAndRecipes ? filteredBeans.count > 1 : filteredCafes.count > 1
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 8)

            ledgerIndexStrip
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

            if selectedTab == .roastsAndRecipes && beanFilter.isActive {
                activeBeanFilterChips
                    .padding(.bottom, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if selectedTab == .cafes && cafeFilter.isActive {
                activeCafeFilterChips
                    .padding(.bottom, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            DottedRule(color: RoastPalette.darkInk.opacity(0.22))
                .padding(.horizontal, 16)

            contentArea
        }
        .background(PassportPaperBackground())
        .preferredColorScheme(.light)
        .sheet(item: $selectedBean) { bean in
            BeanDetailView(bean: bean)
        }
        .sheet(item: $selectedCafe) { cafe in
            CafeDetailView(cafe: cafe)
        }
        .sheet(isPresented: $showingNewBean) {
            BeanEditorView()
        }
        .sheet(isPresented: $showingNewCafe) {
            CafeEditorView()
        }
        .sheet(isPresented: $showingBeanFilterSheet) {
            BeanFilterSheet(
                filter: $beanFilter,
                allBeans: beans,
                allRoasters: roasters,
                onFilterChanged: { triggerCurrentDeckReshuffle() }
            )
        }
        .sheet(isPresented: $showingCafeFilterSheet) {
            CafeFilterSheet(
                filter: $cafeFilter,
                allCafes: cafes,
                allRoasters: roasters,
                onFilterChanged: { triggerCurrentDeckReshuffle() }
            )
        }
        .sheet(isPresented: $showingRoasters) {
            RoasterListSheet()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(isCloudSyncActive: isCloudSyncActive)
        }
        .sheet(isPresented: $showingOptionsMenu) {
            optionsMenuSheet
        }
        .sheet(isPresented: $showingGlobeView) {
            globePlaceholderSheet
        }
    }

    // MARK: - Top Navigation Bar (Page 1 Wireframe)

    private var topBar: some View {
        HStack(spacing: 8) {
            // Far-left circular Globe stamp button
            Button {
                Haptics.lightTap()
                showingGlobeView = true
            } label: {
                ZStack {
                    Circle()
                        .fill(RoastPalette.softLinen)
                    Circle()
                        .strokeBorder(
                            RoastPalette.darkInk.opacity(0.50),
                            style: StrokeStyle(lineWidth: 1.0, dash: [3, 2.2])
                        )
                    Circle()
                        .strokeBorder(RoastPalette.darkInk.opacity(0.22), lineWidth: 0.7)
                        .padding(3)
                    Image(systemName: "globe.americas")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(RoastPalette.darkInk)
                }
                .frame(width: 38, height: 38)
                .rotationEffect(.degrees(-5))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Globe View")

            // Center stitched tabs (`ROASTS + RECIPES` | `CAFES`)
            HStack(spacing: 3) {
                tabButton(.roastsAndRecipes)
                tabButton(.cafes)
            }
            .padding(3)
            .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 1)
            )

            Spacer(minLength: 2)

            // (+) Log New Bean or Cafe depending on active tab
            Button {
                Haptics.mediumTap()
                if selectedTab == .roastsAndRecipes {
                    showingNewBean = true
                } else {
                    showingNewCafe = true
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .bold))
            }
            .buttonStyle(RoastCircleAccentButtonStyle(size: 38))
            .accessibilityLabel(selectedTab == .roastsAndRecipes ? "Log New Roast" : "Log New Cafe")

            // (...) Options drawer trigger
            Button {
                Haptics.lightTap()
                showingOptionsMenu = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(RoastPalette.softLinen)
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(RoastPalette.darkInk.opacity(0.26), lineWidth: 1)
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(
                                RoastPalette.darkInk.opacity(0.16),
                                style: StrokeStyle(lineWidth: 0.7, dash: [3, 2])
                            )
                            .padding(3)
                        Image(systemName: "ellipsis")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(RoastPalette.darkInk)
                    }
                    .frame(width: 38, height: 38)

                    if activeFilterIsActive {
                        Circle()
                            .fill(RoastPalette.milkyCoffee)
                            .frame(width: 9, height: 9)
                            .overlay(Circle().strokeBorder(RoastPalette.wholeWheat, lineWidth: 1.5))
                            .offset(x: 2, y: -2)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Options")
        }
    }

    private func tabButton(_ tab: HomeTab) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedTab = tab
            }
            Haptics.lightTap()
        } label: {
            Text(tab.rawValue)
                .font(RoastTypography.spaceMono(9.5, bold: isSelected))
                .tracking(0.5)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .foregroundStyle(isSelected ? RoastPalette.darkInk : RoastPalette.secondaryText)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(RoastPalette.eucalyptus)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(
                                        RoastPalette.darkInk.opacity(0.25),
                                        style: StrokeStyle(lineWidth: 0.8, dash: [3, 2])
                                    )
                                    .padding(1.5)
                            )
                    }
                }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Inline Index & Filter Strip

    private var ledgerIndexStrip: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Text("ROAST GOAT")
                    .font(RoastTypography.spaceMono(9.5, bold: true))
                    .tracking(1.3)
                    .foregroundStyle(RoastPalette.milkyCoffee)
                Text("·")
                    .foregroundStyle(RoastPalette.darkInk.opacity(0.35))
                Text(ledgerCountLabel)
                    .font(RoastTypography.spaceMono(9.5))
                    .tracking(0.8)
                    .foregroundStyle(RoastPalette.secondaryText)
            }

            Spacer()

            if canShuffleCurrentDeck {
                Button {
                    triggerCurrentDeckReshuffle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text("SHUFFLE")
                            .font(RoastTypography.spaceMono(9.5, bold: true))
                            .tracking(0.7)
                    }
                    .foregroundStyle(RoastPalette.darkInk)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(RoastPalette.softLinen.opacity(0.85), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(RoastPalette.darkInk.opacity(0.26), lineWidth: 0.9)
                    )
                }
                .buttonStyle(.plain)
            }

            Button {
                Haptics.lightTap()
                if selectedTab == .roastsAndRecipes {
                    showingBeanFilterSheet = true
                } else {
                    showingCafeFilterSheet = true
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 9.5, weight: .bold))
                    Text(activeFilterIsActive ? "FILTER (\(activeFilterCount))" : "FILTER")
                        .font(RoastTypography.spaceMono(9.5, bold: true))
                        .tracking(0.7)
                }
                .foregroundStyle(activeFilterIsActive ? RoastPalette.lightInk : RoastPalette.darkInk)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(activeFilterIsActive ? RoastPalette.milkyCoffee : RoastPalette.softLinen.opacity(0.85))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(
                            activeFilterIsActive ? RoastPalette.lightInk.opacity(0.35) : RoastPalette.darkInk.opacity(0.28),
                            style: StrokeStyle(lineWidth: 0.9, dash: activeFilterIsActive ? [3, 2] : [])
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var ledgerCountLabel: String {
        switch selectedTab {
        case .roastsAndRecipes:
            if beanFilter.isActive {
                return "\(filteredBeans.count)/\(beans.count) ROASTS"
            }
            return String(format: "%02d ROASTS", beans.count)
        case .cafes:
            if cafeFilter.isActive {
                return "\(filteredCafes.count)/\(cafes.count) CAFES"
            }
            return String(format: "%02d CAFES", cafes.count)
        }
    }

    // MARK: - Active Stackable Filter Chips

    private var activeBeanFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(beanFilter.originCountryCodes).sorted(), id: \.self) { code in
                    stampFilterChip(
                        badge: CountryFlag.exportCode(for: code),
                        title: CountryFlag.countryName(for: code)
                    ) {
                        beanFilter.originCountryCodes.remove(code)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(roasters.filter { beanFilter.roasterIDs.contains($0.id) }) { roaster in
                    stampFilterChip(badge: "RST", title: roaster.name) {
                        beanFilter.roasterIDs.remove(roaster.id)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(RatingTier.allCases.filter { beanFilter.ratings.contains($0) }) { tier in
                    stampFilterChip(badge: tier.label, title: nil) {
                        beanFilter.ratings.remove(tier)
                        triggerCurrentDeckReshuffle()
                    }
                }

                clearFiltersButton {
                    beanFilter.clearAll()
                    triggerCurrentDeckReshuffle()
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var activeCafeFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(cafeFilter.cities).sorted(), id: \.self) { city in
                    stampFilterChip(badge: CityStampView.code(for: city), title: city) {
                        cafeFilter.cities.remove(city)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(Array(cafeFilter.vibes).sorted(), id: \.self) { vibe in
                    stampFilterChip(badge: "VIBE", title: vibe) {
                        cafeFilter.vibes.remove(vibe)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(roasters.filter { cafeFilter.roasterIDs.contains($0.id) }) { roaster in
                    stampFilterChip(badge: "RST", title: roaster.name) {
                        cafeFilter.roasterIDs.remove(roaster.id)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(RatingTier.allCases.filter { cafeFilter.ratings.contains($0) }) { tier in
                    stampFilterChip(badge: tier.label, title: nil) {
                        cafeFilter.ratings.remove(tier)
                        triggerCurrentDeckReshuffle()
                    }
                }

                clearFiltersButton {
                    cafeFilter.clearAll()
                    triggerCurrentDeckReshuffle()
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func clearFiltersButton(action: @escaping () -> Void) -> some View {
        Button {
            withAnimation { action() }
        } label: {
            Text("CLEAR")
                .font(RoastTypography.spaceMono(9.5, bold: true))
                .tracking(0.8)
                .foregroundStyle(RoastPalette.milkyCoffee)
                .underline()
        }
        .buttonStyle(.plain)
        .padding(.leading, 4)
    }

    private func stampFilterChip(badge: String, title: String?, onRemove: @escaping () -> Void) -> some View {
        Button(action: onRemove) {
            HStack(spacing: 6) {
                Text(badge)
                    .font(RoastTypography.spaceMono(9.5, bold: true))
                    .tracking(0.6)
                    .foregroundStyle(RoastPalette.lightInk)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(RoastPalette.darkInk.opacity(0.28), in: RoundedRectangle(cornerRadius: 4))

                if let title {
                    Text(title)
                        .font(RoastTypography.workSans(12, weight: .medium))
                        .foregroundStyle(RoastPalette.lightInk)
                }

                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(RoastPalette.lightInk.opacity(0.8))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(RoastPalette.milkyCoffee, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        RoastPalette.lightInk.opacity(0.32),
                        style: StrokeStyle(lineWidth: 0.8, dash: [3, 2])
                    )
                    .padding(1.5)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Main Content Area

    @ViewBuilder
    private var contentArea: some View {
        switch selectedTab {
        case .roastsAndRecipes:
            if beans.isEmpty {
                emptyRoastsState
            } else if filteredBeans.isEmpty {
                noFilterMatchesState {
                    beanFilter.clearAll()
                    triggerCurrentDeckReshuffle()
                }
            } else {
                WalletBeanDeckView(
                    beans: filteredBeans,
                    shuffleTrigger: beanShuffleTrigger,
                    onSelect: { bean in
                        selectedBean = bean
                    }
                )
            }

        case .cafes:
            if cafes.isEmpty {
                emptyCafesState
            } else if filteredCafes.isEmpty {
                noFilterMatchesState {
                    cafeFilter.clearAll()
                    triggerCurrentDeckReshuffle()
                }
            } else {
                WalletCafeDeckView(
                    cafes: filteredCafes,
                    shuffleTrigger: cafeShuffleTrigger,
                    onSelect: { cafe in
                        selectedCafe = cafe
                    }
                )
            }
        }
    }

    private var emptyRoastsState: some View {
        VStack(spacing: 18) {
            Spacer()

            VStack(spacing: 16) {
                OriginStampView(countryCode: "ET", ink: RoastPalette.milkyCoffee, size: 58)

                Text("YOUR ROAST DECK")
                    .font(RoastTypography.cardTitle(18))
                    .tracking(0.8)
                    .foregroundStyle(RoastPalette.darkInk)

                Text("Catalog your favorite bags, dial in brew recipes, and write Mad Libs reviews.")
                    .font(RoastTypography.madLibsProse(14.5))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    Button {
                        showingNewBean = true
                    } label: {
                        Label("LOG FIRST BAG", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RoastPrimaryButtonStyle())

                    Button {
                        SampleDataSeeder.seedSampleRoasts(into: modelContext)
                        try? modelContext.save()
                        triggerCurrentDeckReshuffle()
                    } label: {
                        Text("LOAD STARTER ROASTS & CAFES")
                            .font(RoastTypography.spaceMono(10.5, bold: true))
                            .tracking(0.7)
                            .foregroundStyle(RoastPalette.milkyCoffee)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(24)
            .letterpressCard(swatch: .linen, cornerRadius: 22)
            .padding(.horizontal, 24)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyCafesState: some View {
        VStack(spacing: 18) {
            Spacer()

            VStack(spacing: 16) {
                CityStampView(city: "New York", countryCode: "US", ink: RoastPalette.milkyCoffee)

                Text("YOUR CAFE DECK")
                    .font(RoastTypography.cardTitle(18))
                    .tracking(0.8)
                    .foregroundStyle(RoastPalette.darkInk)

                Text("Track favorite coffee shops by city, tag vibes & drinks, link multiple locations, and write Mad Libs reviews.")
                    .font(RoastTypography.madLibsProse(14.5))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    Button {
                        showingNewCafe = true
                    } label: {
                        Label("LOG FIRST CAFE", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RoastPrimaryButtonStyle())

                    if beans.isEmpty {
                        Button {
                            SampleDataSeeder.seedSampleRoasts(into: modelContext)
                            try? modelContext.save()
                            triggerCurrentDeckReshuffle()
                        } label: {
                            Text("LOAD STARTER ROASTS & CAFES")
                                .font(RoastTypography.spaceMono(10.5, bold: true))
                                .tracking(0.7)
                                .foregroundStyle(RoastPalette.milkyCoffee)
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .padding(24)
            .letterpressCard(swatch: .linen, cornerRadius: 22)
            .padding(.horizontal, 24)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func noFilterMatchesState(onClear: @escaping () -> Void) -> some View {
        VStack(spacing: 14) {
            Spacer()
            VStack(spacing: 14) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 36))
                    .foregroundStyle(RoastPalette.milkyCoffee)
                Text("NO MATCHING CARDS")
                    .font(RoastTypography.cardTitle(16))
                    .foregroundStyle(RoastPalette.darkInk)
                Button("CLEAR FILTERS") {
                    onClear()
                }
                .buttonStyle(RoastPrimaryButtonStyle())
            }
            .padding(24)
            .letterpressCard(swatch: .linen, cornerRadius: 22)
            .padding(.horizontal, 28)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Options Drawer Sheet

    private var optionsMenuSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Options") {
                    EmptyView()
                } trailing: {
                    PassportToolbarButton(title: "Done", prominent: true) {
                        showingOptionsMenu = false
                    }
                }

                VStack(spacing: 12) {
                    optionRow(
                        icon: "line.3.horizontal.decrease",
                        title: activeFilterIsActive ? "FILTER DECK (\(activeFilterCount))" : "FILTER DECK",
                        subtitle: selectedTab == .roastsAndRecipes
                            ? "Stack origin, roaster, and rating filters"
                            : "Stack city, vibe, roaster, and rating filters"
                    ) {
                        showingOptionsMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            if selectedTab == .roastsAndRecipes {
                                showingBeanFilterSheet = true
                            } else {
                                showingCafeFilterSheet = true
                            }
                        }
                    }

                    optionRow(
                        icon: "flame",
                        title: "ROASTER PROFILES (\(roasters.count))",
                        subtitle: "Browse roaster stories, linked bags & cafes"
                    ) {
                        showingOptionsMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingRoasters = true
                        }
                    }

                    if canShuffleCurrentDeck {
                        optionRow(
                            icon: "rectangle.stack",
                            title: "RESHUFFLE DECK",
                            subtitle: "Riffle and restack your current cards"
                        ) {
                            showingOptionsMenu = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                triggerCurrentDeckReshuffle()
                            }
                        }
                    }

                    optionRow(
                        icon: "gearshape",
                        title: "SETTINGS",
                        subtitle: "iCloud private sync status & starter deck"
                    ) {
                        showingOptionsMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingSettings = true
                        }
                    }

                    Spacer()
                }
                .padding(16)
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents([.height(390)])
    }

    private func optionRow(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.lightTap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(RoastPalette.darkInk)
                    .frame(width: 36, height: 36)
                    .background(RoastPalette.inputSurface, in: Circle())
                    .overlay(
                        Circle()
                            .strokeBorder(
                                RoastPalette.darkInk.opacity(0.32),
                                style: StrokeStyle(lineWidth: 0.9, dash: [3, 2])
                            )
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(RoastTypography.spaceMono(12, bold: true))
                        .tracking(0.8)
                        .foregroundStyle(RoastPalette.darkInk)
                    Text(subtitle)
                        .font(RoastTypography.workSans(13))
                        .foregroundStyle(RoastPalette.secondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(RoastPalette.milkyCoffee)
            }
            .padding(14)
            .letterpressCard(swatch: .linen, cornerRadius: 14)
        }
        .buttonStyle(.plain)
    }

    private var globePlaceholderSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Globe View") {
                    EmptyView()
                } trailing: {
                    PassportToolbarButton(title: "Done", prominent: true) {
                        showingGlobeView = false
                    }
                }

                Spacer()

                VStack(spacing: 16) {
                    Image(systemName: "globe.americas")
                        .font(.system(size: 48))
                        .foregroundStyle(RoastPalette.darkInk)
                    Text("3D GLOBE VIEW")
                        .font(RoastTypography.cardTitle(20))
                        .foregroundStyle(RoastPalette.darkInk)
                    Text("Coming in Phase 4 with native Apple MapKit 3D globe pins for your \(cafes.count) cafes and coffee origins.")
                        .font(RoastTypography.madLibsProse(14))
                        .foregroundStyle(RoastPalette.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(26)
                .letterpressCard(swatch: .eucalyptus, cornerRadius: 22)
                .padding(.horizontal, 24)

                Spacer()
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents([.medium])
    }

    private func triggerCurrentDeckReshuffle() {
        if selectedTab == .roastsAndRecipes {
            beanShuffleTrigger += 1
        } else {
            cafeShuffleTrigger += 1
        }
    }
}

#Preview {
    if let container = try? PersistenceController.makeInMemoryContainer() {
        let context = container.mainContext
        SampleDataSeeder.seedSampleRoasts(into: context)
        return HomeView(isCloudSyncActive: true)
            .modelContainer(container)
    } else {
        return EmptyView()
    }
}
