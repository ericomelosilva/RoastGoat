import SwiftData
import SwiftUI
import UIKit

/// Single unified letterpress tasting-card sheet using the bean's low-saturation swatch
/// (Milky Coffee, Roasted Peach, Eucalyptus, or Cream) floating over the calm Whole Wheat canvas.
struct BeanDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var bean: Bean

    @State private var showingEditor = false
    @State private var showingDeleteConfirm = false
    @State private var showingAddNote = false
    @State private var newNoteText = ""
    @State private var renderedShareImage: Image?
    @State private var selectedRoaster: Roaster?
    @State private var selectedCafe: Cafe?

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(bean.id)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Roast Card") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    HStack(spacing: 10) {
                        if let shareImage = renderedShareImage {
                            ShareLink(
                                item: shareImage,
                                preview: SharePreview(
                                    "\(bean.name) — Roast Goat",
                                    image: shareImage
                                )
                            ) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(RoastPalette.darkInk)
                                    .frame(width: 28, height: 28)
                                    .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                    )
                            }
                            .accessibilityLabel("Share Card")
                        }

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
                        .accessibilityLabel("Delete Roast")
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        cardHeader

                        DottedRule(color: swatch.border)

                        infoSection

                        DottedRule(color: swatch.border)

                        recipeSection

                        DottedRule(color: swatch.border)

                        reviewSection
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
            .onAppear {
                refreshShareImage()
            }
            .onChange(of: showingEditor) { _, isShowing in
                if !isShowing {
                    refreshShareImage()
                }
            }
            .fullScreenCover(isPresented: $showingEditor) {
                BeanEditorView(beanToEdit: bean)
            }
            .fullScreenCover(item: $selectedRoaster) { roaster in
                RoasterProfileView(roaster: roaster)
            }
            .fullScreenCover(item: $selectedCafe) { cafe in
                CafeDetailView(cafe: cafe)
            }
            .alert("Delete this roast?", isPresented: $showingDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    modelContext.delete(bean)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently remove “\(bean.name)” and its brew notes from your journal and iCloud.")
            }
        }
    }

    // MARK: - Card Header & Bag Photo

    private var cardHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let data = bean.bagPhotoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 215)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(swatch.border, lineWidth: 1)
                    )
            } else {
                Button {
                    showingEditor = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(swatch.accentInk)
                        Text("Add photo of bag")
                            .font(RoastTypography.specLabel(11))
                            .tracking(0.8)
                            .foregroundStyle(swatch.secondaryInk)
                        Spacer()
                    }
                    .padding(14)
                    .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.1, dash: [6, 4]))
                            .foregroundStyle(swatch.border)
                    )
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if let roaster = bean.roaster, !roaster.name.isEmpty {
                        Button {
                            Haptics.lightTap()
                            selectedRoaster = roaster
                        } label: {
                            HStack(spacing: 4) {
                                Text(roaster.name.uppercased())
                                    .font(RoastTypography.sectionHeading(11))
                                    .tracking(1.2)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(swatch.accentInk)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(bean.name.isEmpty ? "Untitled Roast" : bean.name)
                        .font(RoastTypography.cardTitle(24))
                        .foregroundStyle(swatch.primaryInk)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    if !bean.originCountryCode.isEmpty {
                        OriginStampView(
                            countryCode: bean.originCountryCode,
                            ink: swatch.primaryInk,
                            size: 50
                        )
                    }
                    if let tier = bean.ratingTier {
                        RatingBadgeView(tier: tier, tilted: true, onSwatch: swatch)
                    }
                }
            }
        }
    }

    // MARK: - INFO Section

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("INFO")

            VStack(spacing: 9) {
                specRow("ORIGIN", value: bean.originDisplay)
                specRow("PROCESS", value: bean.process)
                specRow("ALTITUDE", value: bean.altitude)
                specRow("FARMER", value: bean.farmer)
                specRow("ROAST", value: bean.roastLevel)
                specRow("VARIETY", value: bean.variety)
                specRow("NOTES", value: bean.tastingNotes)

                if let cafe = bean.taggedCafe {
                    Button {
                        Haptics.lightTap()
                        selectedCafe = cafe
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("TAGGED SHOP")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(swatch.secondaryInk)
                            Spacer(minLength: 8)
                            HStack(spacing: 4) {
                                Text(cafe.name)
                                    .font(RoastTypography.specValue(14))
                                    .foregroundStyle(swatch.primaryInk)
                                Image(systemName: "arrow.up.right")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(swatch.accentInk)
                            }
                        }
                        .padding(.bottom, 4)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(swatch.innerRule)
                                .frame(height: 0.8)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - RECIPE Section

    private var recipeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionTitle("RECIPE")
                Spacer()
                if !bean.brewMethod.isEmpty {
                    Text(bean.brewMethod.uppercased())
                        .font(RoastTypography.sectionHeading(10))
                        .tracking(1.0)
                        .foregroundStyle(swatch.primaryInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(swatch.insetSurface, in: Capsule())
                        .overlay(Capsule().strokeBorder(swatch.border, lineWidth: 0.8))
                }
            }

            if hasDialInMetrics {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    if !bean.grindSize.isEmpty {
                        metricBox(label: "GRIND SIZE", value: bean.grindSize)
                    }
                    if let dose = bean.doseInGrams {
                        metricBox(label: "DOSE IN", value: "\(formatNumber(dose))g")
                    }
                    if let yield = bean.yieldGrams {
                        metricBox(label: "YIELD", value: "\(formatNumber(yield))g")
                    }
                    if let ratio = brewRatioDisplay {
                        metricBox(label: "RATIO", value: ratio)
                    }
                    if let time = bean.shotTimeSeconds {
                        metricBox(label: "SHOT TIME", value: "\(formatNumber(time))s")
                    }
                    if let pre = bean.preInfusionSeconds {
                        metricBox(label: "PRE-INFUSION", value: "\(formatNumber(pre))s")
                    }
                }
            }

            // Notes re/ Brewing (+)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("NOTES RE/ BREWING")
                        .font(RoastTypography.sectionHeading(10))
                        .tracking(1.0)
                        .foregroundStyle(swatch.accentInk)
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            showingAddNote.toggle()
                        }
                    } label: {
                        Image(systemName: showingAddNote ? "minus.circle.fill" : "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(swatch.primaryInk)
                    }
                    .accessibilityLabel("Add Brewing Note")
                }

                if showingAddNote {
                    HStack(spacing: 8) {
                        TextField("Add a brew note…", text: $newNoteText, axis: .vertical)
                            .lineLimit(1...3)
                            .font(RoastTypography.madLibsProse(14))
                            .foregroundStyle(swatch.primaryInk)
                            .tint(swatch.primaryInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(swatch.border, lineWidth: 1)
                            )

                        Button("Add") {
                            addBrewNote()
                        }
                        .buttonStyle(RoastPrimaryButtonStyle(cornerRadius: 8))
                        .disabled(newNoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                if bean.sortedBrewNotes.isEmpty {
                    Text("No brewing notes logged yet.")
                        .font(RoastTypography.workSans(13, weight: .regular, italic: true))
                        .foregroundStyle(swatch.secondaryInk)
                } else {
                    ForEach(bean.sortedBrewNotes) { note in
                        HStack(alignment: .top, spacing: 8) {
                            Text("—")
                                .font(RoastTypography.madLibsProse(14))
                                .foregroundStyle(swatch.accentInk)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(note.text)
                                    .font(RoastTypography.madLibsProse(14))
                                    .foregroundStyle(swatch.primaryInk)
                                Text(note.createdAt, style: .date)
                                    .font(RoastTypography.madLibsHint(9.5))
                                    .foregroundStyle(swatch.secondaryInk)
                            }
                            Spacer()
                        }
                    }
                }
            }
            .padding(.top, 4)
        }
    }

    private var hasDialInMetrics: Bool {
        !bean.grindSize.isEmpty
            || bean.doseInGrams != nil
            || bean.yieldGrams != nil
            || bean.shotTimeSeconds != nil
            || bean.preInfusionSeconds != nil
    }

    private var brewRatioDisplay: String? {
        guard let dose = bean.doseInGrams, let yield = bean.yieldGrams, dose > 0, yield > 0 else {
            return nil
        }
        return String(format: "1 : %.1f", yield / dose)
    }

    // MARK: - REVIEW Section

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("REVIEW")

            if bean.renderedMadLibsReview != nil {
                BeanMadLibsRenderedView(bean: bean, swatch: swatch)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(swatch.innerRule, lineWidth: 1)
                    )
            } else {
                Text("Finish the Mad Libs prompts in Edit to complete this tasting review.")
                    .font(RoastTypography.workSans(14, weight: .regular, italic: true))
                    .foregroundStyle(swatch.secondaryInk)
            }
        }
    }

    // MARK: - Helpers

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(RoastTypography.sectionHeading(11))
            .tracking(1.8)
            .foregroundStyle(swatch.accentInk)
    }

    @ViewBuilder
    private func specRow(_ label: String, value: String?) -> some View {
        if let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(label)
                    .font(RoastTypography.specLabel(10))
                    .tracking(0.9)
                    .foregroundStyle(swatch.secondaryInk)
                Spacer(minLength: 8)
                Text(value)
                    .font(RoastTypography.specValue(14))
                    .foregroundStyle(swatch.primaryInk)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.bottom, 4)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(swatch.innerRule)
                    .frame(height: 0.8)
            }
        }
    }

    private func metricBox(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(RoastTypography.specLabel(9.5))
                .tracking(0.8)
                .foregroundStyle(swatch.secondaryInk)
            Text(value)
                .font(RoastTypography.metricValue(15.5))
                .foregroundStyle(swatch.primaryInk)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(swatch.innerRule, lineWidth: 1)
        )
    }

    private func addBrewNote() {
        let trimmed = newNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let note = BrewNote(text: trimmed, bean: bean)
        modelContext.insert(note)
        bean.updatedAt = Date()
        try? modelContext.save()
        newNoteText = ""
        showingAddNote = false
        Haptics.lightTap()
    }

    private func refreshShareImage() {
        renderedShareImage = ShareableBeanCardView.renderImage(for: bean)
    }

    private func formatNumber(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(format: "%.1f", value)
    }
}
