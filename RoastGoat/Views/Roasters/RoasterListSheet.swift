import SwiftData
import SwiftUI

/// Directory sheet listing all Roaster Profiles with counts of linked Roasts and Cafes.
struct RoasterListSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Roaster.name) private var roasters: [Roaster]

    @State private var selectedRoaster: Roaster?
    @State private var showingNewRoaster = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Roasters") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    PassportToolbarButton(title: "+ New", prominent: true) {
                        showingNewRoaster = true
                    }
                }

                ScrollView {
                    if roasters.isEmpty {
                        VStack(spacing: 12) {
                            Text("NO ROASTERS YET")
                                .font(RoastTypography.cardTitle(16))
                                .foregroundStyle(RoastPalette.darkInk)
                            Text("Roasters are created automatically when you log beans or cafes, or you can add one here.")
                                .font(RoastTypography.body(14))
                                .foregroundStyle(RoastPalette.secondaryText)
                                .multilineTextAlignment(.center)
                        }
                        .padding(24)
                        .letterpressCard(swatch: .linen, cornerRadius: 18)
                        .padding(16)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(roasters) { roaster in
                                Button {
                                    Haptics.lightTap()
                                    selectedRoaster = roaster
                                } label: {
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(roaster.name)
                                                .font(RoastTypography.cardTitle(16))
                                                .foregroundStyle(RoastPalette.darkInk)
                                            if !roaster.location.isEmpty {
                                                Text(roaster.location)
                                                    .font(RoastTypography.workSans(13))
                                                    .foregroundStyle(RoastPalette.secondaryText)
                                            }
                                            HStack(spacing: 8) {
                                                Text("\(roaster.sortedBeans.count) ROASTS")
                                                Text("·")
                                                Text("\(roaster.sortedCafes.count) CAFES")
                                                if roaster.hasCoffeeShop {
                                                    Text("· CAFE YAY")
                                                }
                                            }
                                            .font(RoastTypography.specLabel(9.5))
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                            .padding(.top, 2)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                    }
                                    .padding(15)
                                    .letterpressCard(swatch: .linen, cornerRadius: 16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(item: $selectedRoaster) { roaster in
                RoasterProfileView(roaster: roaster)
            }
            .fullScreenCover(isPresented: $showingNewRoaster) {
                RoasterEditorView()
            }
        }
    }
}
