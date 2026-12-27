import SwiftData
import SwiftUI

enum HomeTab: String, CaseIterable, Identifiable {
    case roastsAndRecipes = "ROASTS + RECIPES"
    case cafes = "CAFES"
    case uncharted = "UNCHARTED"

    var id: String { rawValue }
}

/// Main Home Screen supporting all three decks (`Roasts + Recipes`, `Cafes`, and `Uncharted`),
/// with clean two-row top chrome so all 3 tabs fit effortlessly, filter reshuffle animations,
/// Roaster Profiles, and the interactive 3D Natural Earth Globe.
struct HomeView: View {
    let isCloudSyncActive: Bool

    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Bean.createdAt, order: .reverse) private var beans: [Bean]
    @Query(sort: \Cafe.createdAt, order: .reverse) private var allCafes: [Cafe]
    @Query(sort: \Roaster.name) private var roasters: [Roaster]

    @State private var selectedTab: HomeTab = .roastsAndRecipes
    @State private var beanFilter = BeanFilter()
    @State private var cafeFilter = CafeFilter()
    @State private var unchartedFilter = CafeFilter()
    @State private var beanShuffleTrigger = 0
    @State private var cafeShuffleTrigger = 0
    @State private var unchartedShuffleTrigger = 0

    @State private var selectedBean: Bean?
    @State private var selectedCafe: Cafe?
    @State private var selectedUncharted: Cafe?

    @State private var showingNewBean = false
    @State private var showingNewCafe = false
    @State private var showingNewUncharted = false

    @State private var showingBeanFilterSheet = false
    @State private var showingCafeFilterSheet = false
    @State private var showingUnchartedFilterSheet = false

    @State private var showingRoasters = false
    @State private var showingSettings = false
    @State private var showingOptionsMenu = false
    @State private var showingGlobeView = false
    @State private var showingShareSubDeck = false

    private var visitedCafes: [Cafe] {
        allCafes.filter { !$0.isUncharted }
    }

    private var unchartedCafes: [Cafe] {
        allCafes.filter { $0.isUncharted }
    }

    private var filteredBeans: [Bean] {
        beanFilter.apply(to: beans)
    }

    private var filteredVisitedCafes: [Cafe] {
        cafeFilter.apply(to: visitedCafes)
    }

    private var filteredUnchartedCafes: [Cafe] {
        unchartedFilter.apply(to: unchartedCafes)
    }

    private var activeFilterIsActive: Bool {
        switch selectedTab {
        case .roastsAndRecipes: beanFilter.isActive
        case .cafes: cafeFilter.isActive
        case .uncharted: unchartedFilter.isActive
        }
    }

    private var activeFilterCount: Int {
        switch selectedTab {
        case .roastsAndRecipes: beanFilter.activeCount
        case .cafes: cafeFilter.activeCount
        case .uncharted: unchartedFilter.activeCount
        }
    }

    private var canShuffleCurrentDeck: Bool {
        switch selectedTab {
        case .roastsAndRecipes: filteredBeans.count > 1
        case .cafes: filteredVisitedCafes.count > 1
        case .uncharted: filteredUnchartedCafes.count > 1
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            topActionRow
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)

            tabStrip
                .padding(.horizontal, 16)
                .padding(.bottom, 9)

            ledgerIndexStrip
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

            if selectedTab == .roastsAndRecipes && beanFilter.isActive {
                activeBeanFilterChips
                    .padding(.bottom, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if selectedTab == .cafes && cafeFilter.isActive {
                activeCafeFilterChips(filter: $cafeFilter)
                    .padding(.bottom, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if selectedTab == .uncharted && unchartedFilter.isActive {
                activeCafeFilterChips(filter: $unchartedFilter)
                    .padding(.bottom, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            DottedRule(color: RoastPalette.darkInk.opacity(0.22))
                .padding(.horizontal, 16)

            contentArea
        }
        .background(PassportPaperBackground())
        .preferredColorScheme(.light)
        .fullScreenCover(item: $selectedBean) { bean in
            BeanDetailView(bean: bean)
        }
        .fullScreenCover(item: $selectedCafe) { cafe in
            CafeDetailView(cafe: cafe)
        }
        .fullScreenCover(item: $selectedUncharted) { cafe in
            UnchartedDetailView(cafe: cafe)
        }
        .fullScreenCover(isPresented: $showingNewBean) {
            BeanEditorView()
        }
        .fullScreenCover(isPresented: $showingNewCafe) {
            CafeEditorView()
        }
        .fullScreenCover(isPresented: $showingNewUncharted) {
            UnchartedEditorView()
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
                allCafes: visitedCafes,
                allRoasters: roasters,
                onFilterChanged: { triggerCurrentDeckReshuffle() }
            )
        }
        .sheet(isPresented: $showingUnchartedFilterSheet) {
            CafeFilterSheet(
                filter: $unchartedFilter,
                allCafes: unchartedCafes,
                allRoasters: roasters,
                onFilterChanged: { triggerCurrentDeckReshuffle() }
            )
        }
        .fullScreenCover(isPresented: $showingRoasters) {
            RoasterListSheet()
        }
        .fullScreenCover(isPresented: $showingSettings) {
            SettingsView(isCloudSyncActive: isCloudSyncActive)
        }
        .sheet(isPresented: $showingOptionsMenu) {
            optionsMenuSheet
        }
        .fullScreenCover(isPresented: $showingGlobeView) {
            GlobeView()
        }
        .fullScreenCover(isPresented: $showingShareSubDeck) {
            ShareSubDeckSheet(
                currentDeckCollection: currentTabSubDeck,
                allBeans: beans,
                allCafes: allCafes,
                allRoasters: roasters
            )
        }
    }

    // MARK: - Top Row: [Globe]   ROAST GOAT   (+) (...)

    private var topActionRow: some View {
        ZStack {
            Text("ROAST GOAT")
                .font(RoastTypography.spaceMono(14, bold: true))
                .tracking(2.0)
                .foregroundStyle(RoastPalette.darkInk)

            HStack(spacing: 8) {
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

                Spacer()

                // (+) Log New Bean, Cafe, or Uncharted spot
                Button {
                    Haptics.mediumTap()
                    switch selectedTab {
                    case .roastsAndRecipes: showingNewBean = true
                    case .cafes: showingNewCafe = true
                    case .uncharted: showingNewUncharted = true
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .bold))
                }
                .buttonStyle(RoastCircleAccentButtonStyle(size: 38))
                .accessibilityLabel("Log New Entry")

                // (...) Options drawer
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
    }

    // MARK: - Full-Width 3-Tab Strip (ROASTS + RECIPES | CAFES | UNCHARTED)

    private var tabStrip: some View {
        HStack(spacing: 4) {
            ForEach(HomeTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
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
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(isSelected ? RoastPalette.darkInk : RoastPalette.secondaryText)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(tab == .uncharted ? RoastPalette.unchartedTabFill : RoastPalette.tabFill)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .strokeBorder(
                                                RoastPalette.darkInk.opacity(0.24),
                                                style: StrokeStyle(lineWidth: 0.8, dash: [3, 2])
                                            )
                                            .padding(1.5)
                                    )
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 1)
        )
    }

    // MARK: - Inline Index & Filter Strip

    private var ledgerIndexStrip: some View {
        HStack(spacing: 8) {
            Text(ledgerCountLabel)
                .font(RoastTypography.spaceMono(9.5, bold: true))
                .tracking(1.0)
                .foregroundStyle(RoastCardSwatch.linen.accentInk)

            Spacer()

            if hasEntriesToShare {
                Button {
                    Haptics.lightTap()
                    showingShareSubDeck = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 10.5, weight: .semibold))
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
                .accessibilityLabel("Share Sub-Deck")
            }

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
                switch selectedTab {
                case .roastsAndRecipes: showingBeanFilterSheet = true
                case .cafes: showingCafeFilterSheet = true
                case .uncharted: showingUnchartedFilterSheet = true
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 9.5, weight: .bold))
                    Text(activeFilterIsActive ? "FILTER (\(activeFilterCount))" : "FILTER")
                        .font(RoastTypography.spaceMono(9.5, bold: true))
                        .tracking(0.7)
                }
                .foregroundStyle(activeFilterIsActive ? RoastPalette.onMilkyCoffeeInk : RoastPalette.darkInk)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(activeFilterIsActive ? RoastPalette.milkyCoffee : RoastPalette.softLinen.opacity(0.85))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(
                            activeFilterIsActive ? RoastPalette.onMilkyCoffeeInk.opacity(0.35) : RoastPalette.darkInk.opacity(0.28),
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
            return beanFilter.isActive
                ? "\(filteredBeans.count)/\(beans.count) ROASTS"
                : String(format: "%02d ROASTS", beans.count)
        case .cafes:
            return cafeFilter.isActive
                ? "\(filteredVisitedCafes.count)/\(visitedCafes.count) CAFES"
                : String(format: "%02d CAFES", visitedCafes.count)
        case .uncharted:
            return unchartedFilter.isActive
                ? "\(filteredUnchartedCafes.count)/\(unchartedCafes.count) UNCHARTED"
                : String(format: "%02d UNCHARTED", unchartedCafes.count)
        }
    }

    // MARK: - Active Filter Chips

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

    private func activeCafeFilterChips(filter: Binding<CafeFilter>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(filter.wrappedValue.cities).sorted(), id: \.self) { city in
                    stampFilterChip(badge: CityStampView.code(for: city), title: city) {
                        filter.wrappedValue.cities.remove(city)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(Array(filter.wrappedValue.vibes).sorted(), id: \.self) { vibe in
                    stampFilterChip(badge: "VIBE", title: vibe) {
                        filter.wrappedValue.vibes.remove(vibe)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(roasters.filter { filter.wrappedValue.roasterIDs.contains($0.id) }) { roaster in
                    stampFilterChip(badge: "RST", title: roaster.name) {
                        filter.wrappedValue.roasterIDs.remove(roaster.id)
                        triggerCurrentDeckReshuffle()
                    }
                }

                ForEach(RatingTier.allCases.filter { filter.wrappedValue.ratings.contains($0) }) { tier in
                    stampFilterChip(badge: tier.label, title: nil) {
                        filter.wrappedValue.ratings.remove(tier)
                        triggerCurrentDeckReshuffle()
                    }
                }

                clearFiltersButton {
                    filter.wrappedValue.clearAll()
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
                .foregroundStyle(RoastCardSwatch.linen.accentInk)
                .underline()
        }
        .buttonStyle(.plain)
        .padding(.leading, 4)
    }

    private func stampFilterChip(badge: String, title: String?, onRemove: @escaping () -> Void) -> some View {
        let fg = RoastPalette.onMilkyCoffeeInk
        return Button(action: onRemove) {
            HStack(spacing: 6) {
                Text(badge)
                    .font(RoastTypography.spaceMono(9.5, bold: true))
                    .tracking(0.6)
                    .foregroundStyle(fg)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(fg.opacity(0.16), in: RoundedRectangle(cornerRadius: 4))

                if let title {
                    Text(title)
                        .font(RoastTypography.workSans(12, weight: .medium))
                        .foregroundStyle(fg)
                }

                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(fg.opacity(0.8))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(RoastPalette.milkyCoffee, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        fg.opacity(0.32),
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
            if visitedCafes.isEmpty {
                emptyCafesState
            } else if filteredVisitedCafes.isEmpty {
                noFilterMatchesState {
                    cafeFilter.clearAll()
                    triggerCurrentDeckReshuffle()
                }
            } else {
                WalletCafeDeckView(
                    cafes: filteredVisitedCafes,
                    shuffleTrigger: cafeShuffleTrigger,
                    onSelect: { cafe in
                        selectedCafe = cafe
                    }
                )
            }

        case .uncharted:
            if unchartedCafes.isEmpty {
                emptyUnchartedState
            } else if filteredUnchartedCafes.isEmpty {
                noFilterMatchesState {
                    unchartedFilter.clearAll()
                    triggerCurrentDeckReshuffle()
                }
            } else {
                WalletUnchartedDeckView(
                    cafes: filteredUnchartedCafes,
                    shuffleTrigger: unchartedShuffleTrigger,
                    onSelect: { cafe in
                        selectedUncharted = cafe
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
                    .foregroundStyle(RoastPalette.darkInk)
                Text("Track favorite coffee shops by city, tag vibes & drinks, link multiple locations, and write Mad Libs reviews.")
                    .font(RoastTypography.madLibsProse(14.5))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .multilineTextAlignment(.center)
                Button {
                    showingNewCafe = true
                } label: {
                    Label("LOG FIRST CAFE", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoastPrimaryButtonStyle())
            }
            .padding(24)
            .letterpressCard(swatch: .linen, cornerRadius: 22)
            .padding(.horizontal, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyUnchartedState: some View {
        VStack(spacing: 18) {
            Spacer()
            VStack(spacing: 16) {
                CityStampView(city: "Tokyo", countryCode: "JP", ink: RoastPalette.milkyCoffee)
                Text("UNCHARTED SPOTS")
                    .font(RoastTypography.cardTitle(18))
                    .foregroundStyle(RoastPalette.darkInk)
                Text("Save cafes you want to visit with just the basics—then upgrade them into full Cafe cards once you go.")
                    .font(RoastTypography.madLibsProse(14.5))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .multilineTextAlignment(.center)
                Button {
                    showingNewUncharted = true
                } label: {
                    Label("ADD UNCHARTED SPOT", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoastPrimaryButtonStyle())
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
                PassportSheetHeader(title: "Options", showDrawerHandle: true) {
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
                            ? "Filter by origin, roaster, and rating"
                            : "Filter by city, vibe, and roaster"
                    ) {
                        showingOptionsMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            switch selectedTab {
                            case .roastsAndRecipes: showingBeanFilterSheet = true
                            case .cafes: showingCafeFilterSheet = true
                            case .uncharted: showingUnchartedFilterSheet = true
                            }
                        }
                    }

                    optionRow(
                        icon: "square.and.arrow.up",
                        title: "SHARE SUB-DECK",
                        subtitle: "Share a city, origin, region, roaster, or filtered guide"
                    ) {
                        showingOptionsMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingShareSubDeck = true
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
                        subtitle: "Palettes, iCloud private sync & starter deck"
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
        .roastDrawerPresentation(detents: [.height(472)])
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

    private var hasEntriesToShare: Bool {
        !beans.isEmpty || !allCafes.isEmpty
    }

    private var currentTabSubDeck: SubDeckCollection? {
        switch selectedTab {
        case .roastsAndRecipes:
            guard !filteredBeans.isEmpty else { return nil }
            return SubDeckCollection.forFilteredBeans(filteredBeans, filter: beanFilter, roasters: roasters)
        case .cafes:
            guard !filteredVisitedCafes.isEmpty else { return nil }
            return SubDeckCollection.forFilteredCafes(
                filteredVisitedCafes,
                filter: cafeFilter,
                roasters: roasters,
                isUncharted: false
            )
        case .uncharted:
            guard !filteredUnchartedCafes.isEmpty else { return nil }
            return SubDeckCollection.forFilteredCafes(
                filteredUnchartedCafes,
                filter: unchartedFilter,
                roasters: roasters,
                isUncharted: true
            )
        }
    }

    private func triggerCurrentDeckReshuffle() {
        switch selectedTab {
        case .roastsAndRecipes: beanShuffleTrigger += 1
        case .cafes: cafeShuffleTrigger += 1
        case .uncharted: unchartedShuffleTrigger += 1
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
