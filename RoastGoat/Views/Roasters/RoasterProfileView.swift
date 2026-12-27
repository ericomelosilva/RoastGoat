import SwiftData
import SwiftUI
import UIKit

/// Roaster Profile card linking both Roasts + Recipes and Cafes
/// (`location`, `story`, `coffee shop yay or nay`, plus all linked beans and cafes).
struct RoasterProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var roaster: Roaster

    @State private var showingEditor = false
    @State private var showingDeleteConfirm = false
    @State private var showingShareGuide = false
    @State private var selectedBean: Bean?
    @State private var selectedCafe: Cafe?

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(roaster.id)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Roaster Profile") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    HStack(spacing: 8) {
                        Button {
                            Haptics.lightTap()
                            showingShareGuide = true
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(RoastPalette.darkInk)
                                .frame(width: 28, height: 28)
                                .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Share Roaster Guide")

                        PassportToolbarButton(title: "Edit", prominent: true) {
                            showingEditor = true
                        }
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(RoastPalette.darkInk.opacity(0.75))
                                .frame(width: 28, height: 28)
                                .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete Roaster")
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header
                        HStack(alignment: .top, spacing: 14) {
                            roasterBadge

                            VStack(alignment: .leading, spacing: 4) {
                                Text("ROASTER")
                                    .font(RoastTypography.sectionHeading(10))
                                    .tracking(1.3)
                                    .foregroundStyle(swatch.accentInk)

                                Text(roaster.name.isEmpty ? "Untitled Roaster" : roaster.name)
                                    .font(RoastTypography.cardTitle(22))
                                    .foregroundStyle(swatch.primaryInk)

                                if !roaster.location.isEmpty {
                                    Text(roaster.location)
                                        .font(RoastTypography.workSans(14, weight: .medium))
                                        .foregroundStyle(swatch.secondaryInk)
                                }
                            }

                            Spacer()
                        }

                        // Coffee Shop Yay or Nay stamp
                        HStack {
                            Text("COFFEE SHOP?")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(swatch.secondaryInk)
                            Spacer()
                            Text(roaster.hasCoffeeShop ? "YAY · HAS CAFE" : "NAY · ROASTER ONLY")
                                .font(RoastTypography.spaceMono(10, bold: true))
                                .tracking(0.8)
                                .foregroundStyle(swatch.primaryInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(swatch.border, lineWidth: 0.9)
                                )
                        }

                        if !roaster.story.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            DottedRule(color: swatch.border)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("STORY")
                                    .font(RoastTypography.sectionHeading(10.5))
                                    .tracking(1.4)
                                    .foregroundStyle(swatch.accentInk)

                                Text(roaster.story)
                                    .font(RoastTypography.madLibsProse(14.5))
                                    .foregroundStyle(swatch.primaryInk)
                                    .lineSpacing(3)
                            }
                        }

                        // Linked Roasts
                        DottedRule(color: swatch.border)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("ROASTS (\(roaster.sortedBeans.count))")
                                .font(RoastTypography.sectionHeading(10.5))
                                .tracking(1.4)
                                .foregroundStyle(swatch.accentInk)

                            if roaster.sortedBeans.isEmpty {
                                Text("No bags logged for this roaster yet.")
                                    .font(RoastTypography.workSans(13.5, weight: .regular, italic: true))
                                    .foregroundStyle(swatch.secondaryInk)
                            } else {
                                ForEach(roaster.sortedBeans) { bean in
                                    Button {
                                        Haptics.lightTap()
                                        selectedBean = bean
                                    } label: {
                                        HStack(spacing: 10) {
                                            if !bean.originCountryCode.isEmpty {
                                                OriginCodePill(countryCode: bean.originCountryCode, ink: swatch.primaryInk)
                                            }
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(bean.name)
                                                    .font(RoastTypography.workSans(14.5, weight: .semibold))
                                                    .foregroundStyle(swatch.primaryInk)
                                                if !bean.originDisplay.isEmpty {
                                                    Text(bean.originDisplay)
                                                        .font(RoastTypography.workSans(12))
                                                        .foregroundStyle(swatch.secondaryInk)
                                                }
                                            }
                                            Spacer()
                                            if let tier = bean.ratingTier {
                                                RatingBadgeView(tier: tier, compact: true, onSwatch: swatch)
                                            }
                                        }
                                        .padding(11)
                                        .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 10))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .strokeBorder(swatch.innerRule, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Linked Cafes
                        if !roaster.sortedCafes.isEmpty || roaster.hasCoffeeShop {
                            DottedRule(color: swatch.border)

                            VStack(alignment: .leading, spacing: 10) {
                                Text("CAFES (\(roaster.sortedCafes.count))")
                                    .font(RoastTypography.sectionHeading(10.5))
                                    .tracking(1.4)
                                    .foregroundStyle(swatch.accentInk)

                                if roaster.sortedCafes.isEmpty {
                                    Text("No cafe cards linked to this roaster yet.")
                                        .font(RoastTypography.workSans(13.5, weight: .regular, italic: true))
                                        .foregroundStyle(swatch.secondaryInk)
                                } else {
                                    ForEach(roaster.sortedCafes) { cafe in
                                        Button {
                                            Haptics.lightTap()
                                            selectedCafe = cafe
                                        } label: {
                                            HStack(spacing: 10) {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(cafe.name)
                                                        .font(RoastTypography.workSans(14.5, weight: .semibold))
                                                        .foregroundStyle(swatch.primaryInk)
                                                    if !cafe.cityNeighborhoodDisplay.isEmpty {
                                                        Text(cafe.cityNeighborhoodDisplay)
                                                            .font(RoastTypography.workSans(12))
                                                            .foregroundStyle(swatch.secondaryInk)
                                                    }
                                                }
                                                Spacer()
                                                if let tier = cafe.ratingTier {
                                                    RatingBadgeView(tier: tier, compact: true, onSwatch: swatch)
                                                }
                                            }
                                            .padding(11)
                                            .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 10))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .strokeBorder(swatch.innerRule, lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(22)
                    .letterpressCard(swatch: swatch, cornerRadius: 24)
                    .shadow(color: RoastPalette.darkInk.opacity(0.16), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(isPresented: $showingEditor) {
                RoasterEditorView(roasterToEdit: roaster)
            }
            .fullScreenCover(item: $selectedBean) { bean in
                BeanDetailView(bean: bean)
            }
            .fullScreenCover(item: $selectedCafe) { cafe in
                CafeDetailView(cafe: cafe)
            }
            .fullScreenCover(isPresented: $showingShareGuide) {
                ShareSubDeckSheet(fixedCollection: .forRoaster(roaster))
            }
            .alert("Delete this roaster?", isPresented: $showingDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    modelContext.delete(roaster)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes “\(roaster.name)” from your roasters list. Linked beans and cafes will remain in your journal.")
            }
        }
    }

    @ViewBuilder
    private var roasterBadge: some View {
        if let data = roaster.logoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 54, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(swatch.border, lineWidth: 1))
        } else {
            let initials = roaster.name
                .split(separator: " ")
                .prefix(2)
                .compactMap(\.first)
                .map { String($0).uppercased() }
                .joined()
            ZStack {
                Circle()
                    .strokeBorder(
                        swatch.primaryInk.opacity(0.55),
                        style: StrokeStyle(lineWidth: 1.1, dash: [3, 2.5])
                    )
                Text(initials.isEmpty ? "RG" : initials)
                    .font(RoastTypography.spaceMono(15, bold: true))
                    .foregroundStyle(swatch.primaryInk)
            }
            .frame(width: 52, height: 52)
            .rotationEffect(.degrees(-5))
        }
    }
}
