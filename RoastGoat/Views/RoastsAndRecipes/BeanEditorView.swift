import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// Create / Edit screen for `Roasts + Recipes`:
/// Calm linen tasting-card stationery over Whole Wheat (`#E9D7C0`) background with
/// Milky Coffee, Roasted Peach, Eucalyptus, and Cream accents and custom `OriginStampView`.
struct BeanEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Roaster.name) private var roasters: [Roaster]
    @Query(sort: \Cafe.name) private var cafes: [Cafe]

    let beanToEdit: Bean?

    // Photo & Automatic Bag Label OCR
    @State private var bagPhotoData: Data?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var isScanningBag = false

    // Info
    @State private var name = ""
    @State private var selectedRoasterID: UUID?
    @State private var selectedCafeID: UUID?
    @State private var newRoasterName = ""
    @State private var showingNewRoasterField = false
    @State private var originCountryCode = ""
    @State private var showingOriginPicker = false
    @State private var originRegion = ""
    @State private var process = ""
    @State private var altitude = ""
    @State private var farmer = ""
    @State private var roastLevel = ""
    @State private var variety = ""
    @State private var tastingNotes = ""
    @State private var showMoreInfo = false

    // Recipe
    @State private var brewMethod = "espresso"
    @State private var grindSize = ""
    @State private var doseInText = ""
    @State private var yieldText = ""
    @State private var shotTimeText = ""
    @State private var preInfusionText = ""
    @State private var draftNotes: [String] = []
    @State private var pendingNoteText = ""

    // Mad Libs Review
    @State private var ratingTier: RatingTier?
    @State private var reviewExperienceAdj = ""
    @State private var reviewFlavor1 = ""
    @State private var reviewFlavor2Sweetness = ""
    @State private var reviewFlavor3 = ""
    @State private var reviewOverallAdj = ""

    private let brewMethodSuggestions = ["espresso", "pour over", "aeropress", "french press", "cold brew"]

    init(beanToEdit: Bean? = nil) {
        self.beanToEdit = beanToEdit
    }

    private var isEditing: Bool { beanToEdit != nil }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: isEditing ? "Edit Roast" : "New Roast") {
                    PassportToolbarButton(title: "Cancel") {
                        dismiss()
                    }
                } trailing: {
                    PassportToolbarButton(
                        title: "Save",
                        prominent: true,
                        disabled: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        saveBean()
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        bagPhotoSection

                        DottedRule()

                        infoSection

                        DottedRule()

                        recipeSection

                        DottedRule()

                        reviewSection
                    }
                    .padding(20)
                    .letterpressCard(swatch: .linen, cornerRadius: 24)
                    .shadow(color: RoastPalette.darkInk.opacity(0.14), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 40)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear(perform: loadInitialValues)
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let rawData = try? await newItem.loadTransferable(type: Data.self),
                       let compressed = ImageCompressor.compress(rawData) {
                        await MainActor.run {
                            bagPhotoData = compressed
                        }
                        await scanBagPhotoAndFill(compressed)
                    }
                }
            }
            .sheet(isPresented: $showingOriginPicker) {
                OriginCountryPickerSheet(selectedCountryCode: $originCountryCode)
            }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPickerView { image in
                    if let compressed = ImageCompressor.compress(image) {
                        bagPhotoData = compressed
                        Task {
                            await scanBagPhotoAndFill(compressed)
                        }
                    }
                }
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Bag Photo Section

    private var bagPhotoSection: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                if let data = bagPhotoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 205)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(RoastPalette.cardBorder, lineWidth: 1)
                        )
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.system(size: 30, weight: .light))
                            .foregroundStyle(RoastPalette.milkyCoffee)
                        Text("(photo of bag)")
                            .font(RoastTypography.workSans(14, weight: .regular, italic: true))
                            .foregroundStyle(RoastPalette.secondaryText)
                    }
                    .frame(height: 156)
                    .frame(maxWidth: .infinity)
                    .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.3, dash: [7, 5]))
                            .foregroundStyle(RoastPalette.milkyCoffee.opacity(0.55))
                    )
                }

                if isScanningBag {
                    ProgressView()
                        .scaleEffect(0.75)
                        .tint(RoastPalette.darkInk)
                        .padding(8)
                        .background(RoastPalette.wholeWheat.opacity(0.9), in: Circle())
                        .padding(10)
                }
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(bagPhotoData == nil ? "Choose Photo" : "Change Photo", systemImage: "photo.on.rectangle")
                        .font(RoastTypography.workSans(13, weight: .semibold))
                        .foregroundStyle(RoastPalette.darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoastPalette.eucalyptus, in: RoundedRectangle(cornerRadius: 10))
                }

                if CameraPickerView.isCameraAvailable {
                    Button {
                        showingCamera = true
                    } label: {
                        Label("Camera", systemImage: "camera")
                            .font(RoastTypography.workSans(13, weight: .semibold))
                            .foregroundStyle(RoastPalette.darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoastPalette.cream, in: RoundedRectangle(cornerRadius: 10))
                    }
                }

                if bagPhotoData != nil {
                    Button(role: .destructive) {
                        bagPhotoData = nil
                        selectedPhotoItem = nil
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(9)
                            .background(RoastPalette.roastedPeach.opacity(0.7), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityLabel("Remove Bag Photo")
                }
            }
        }
    }

    // MARK: - INFO Section

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("INFO")

            underlinedField("NAME", placeholder: "e.g. Worka Sakaro", text: $name)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("ROASTER")
                        .font(RoastTypography.specLabel(10))
                        .tracking(0.9)
                        .foregroundStyle(RoastPalette.milkyCoffee)
                    Spacer()
                    Button(showingNewRoasterField ? "Pick Existing" : "+ New Roaster") {
                        withAnimation {
                            showingNewRoasterField.toggle()
                            if showingNewRoasterField {
                                selectedRoasterID = nil
                            } else {
                                newRoasterName = ""
                            }
                        }
                    }
                    .font(RoastTypography.specLabel(10))
                    .foregroundStyle(RoastPalette.eucalyptus)
                }

                if showingNewRoasterField || roasters.isEmpty {
                    TextField("e.g. SEY Coffee", text: $newRoasterName)
                        .notebookLineStyle()
                } else {
                    Picker("Roaster", selection: $selectedRoasterID) {
                        Text("Select roaster…").tag(Optional<UUID>.none)
                        ForEach(roasters) { roaster in
                            Text(roaster.name).tag(Optional(roaster.id))
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(RoastPalette.darkInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(RoastPalette.cardBorder).frame(height: 1)
                    }
                }
            }

            // Searchable Top Coffee Origin picker with custom OriginStampView + Region
            VStack(alignment: .leading, spacing: 8) {
                Text("ORIGIN – REGION")
                    .font(RoastTypography.specLabel(10))
                    .tracking(0.9)
                    .foregroundStyle(RoastPalette.milkyCoffee)

                Button {
                    showingOriginPicker = true
                    Haptics.lightTap()
                } label: {
                    HStack(spacing: 10) {
                        if originCountryCode.isEmpty {
                            Text("Search top coffee origins…")
                                .font(RoastTypography.specValue(15))
                                .foregroundStyle(RoastPalette.placeholderText)
                        } else {
                            OriginStampView(
                                countryCode: originCountryCode,
                                ink: RoastPalette.milkyCoffee,
                                size: 36
                            )
                            Text(CountryFlag.countryName(for: originCountryCode))
                                .font(RoastTypography.specValue(15))
                                .foregroundStyle(RoastPalette.darkInk)
                        }
                        Spacer()
                        Image(systemName: "magnifyingglass")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(RoastPalette.milkyCoffee)
                    }
                    .padding(.vertical, 6)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(RoastPalette.cardBorder).frame(height: 1)
                    }
                }
                .buttonStyle(.plain)

                TextField("Region (e.g. Gedeb, Huila)", text: $originRegion)
                    .notebookLineStyle()
            }

            underlinedField("PROCESS", placeholder: "e.g. Washed, Natural, Honey", text: $process)

            HStack(spacing: 14) {
                underlinedField("ALTITUDE", placeholder: "e.g. 2,100m", text: $altitude)
                underlinedField("FARMER", placeholder: "Producer / coop", text: $farmer)
            }

            DisclosureGroup("More Bean Details (Roast, Variety, Tasting Notes, Shop)", isExpanded: $showMoreInfo) {
                VStack(spacing: 14) {
                    underlinedField("ROAST LEVEL", placeholder: "e.g. Light, Medium", text: $roastLevel)
                    underlinedField("VARIETY", placeholder: "e.g. Pink Bourbon, Heirloom", text: $variety)
                    underlinedField("TASTING NOTES", placeholder: "e.g. White peach, jasmine", text: $tastingNotes)

                    if !cafes.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TAG TO SHOP")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(RoastPalette.milkyCoffee)
                            Picker("Tag to Shop", selection: $selectedCafeID) {
                                Text("None").tag(Optional<UUID>.none)
                                ForEach(cafes) { cafe in
                                    Text(cafe.name).tag(Optional(cafe.id))
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(RoastPalette.darkInk)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 6)
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(RoastPalette.cardBorder).frame(height: 1)
                            }
                        }
                    }
                }
                .padding(.top, 10)
            }
            .font(RoastTypography.specLabel(10.5))
            .foregroundStyle(RoastPalette.milkyCoffee)
            .tint(RoastPalette.eucalyptus)
        }
    }

    // MARK: - RECIPE Section

    private var recipeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("RECIPE")

            VStack(alignment: .leading, spacing: 8) {
                Text("BREW METHOD")
                    .font(RoastTypography.specLabel(10))
                    .tracking(0.9)
                    .foregroundStyle(RoastPalette.milkyCoffee)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(brewMethodSuggestions, id: \.self) { method in
                            let selected = brewMethod.lowercased() == method
                            Button {
                                brewMethod = method
                                Haptics.lightTap()
                            } label: {
                                Text(method.uppercased())
                                    .font(RoastTypography.specLabel(10))
                                    .tracking(0.6)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .foregroundStyle(RoastPalette.darkInk)
                                    .background(
                                        selected ? RoastPalette.eucalyptus : RoastPalette.inputSurface,
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().strokeBorder(
                                            selected ? RoastPalette.eucalyptus : RoastPalette.cardBorder,
                                            lineWidth: 1
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                TextField("Or type custom brew method…", text: $brewMethod)
                    .textInputAutocapitalization(.never)
                    .notebookLineStyle()
            }

            underlinedField("GRIND SIZE", placeholder: "e.g. 2.4 or 18 clicks", text: $grindSize)

            HStack(spacing: 14) {
                numericLineField("DOSE IN (G)", placeholder: "18.0", text: $doseInText)
                numericLineField("YIELD (G)", placeholder: "45.0", text: $yieldText)
            }

            HStack(spacing: 14) {
                numericLineField("SHOT TIME (S)", placeholder: "30", text: $shotTimeText)
                numericLineField("PRE-INFUSION (S)", placeholder: "6", text: $preInfusionText)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("NOTES RE/ BREWING")
                    .font(RoastTypography.specLabel(10))
                    .tracking(0.9)
                    .foregroundStyle(RoastPalette.milkyCoffee)

                ForEach(Array(draftNotes.enumerated()), id: \.offset) { index, note in
                    HStack(spacing: 8) {
                        Text("— \(note)")
                            .font(RoastTypography.madLibsProse(14))
                            .foregroundStyle(RoastPalette.darkInk)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            draftNotes.remove(at: index)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(RoastPalette.milkyCoffee)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }

                HStack(spacing: 8) {
                    TextField("Add a brew note…", text: $pendingNoteText)
                        .notebookLineStyle()

                    Button {
                        appendPendingNote()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(RoastPalette.eucalyptus)
                    }
                    .disabled(pendingNoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Add Brewing Note")
                }
            }
        }
    }

    // MARK: - REVIEW Section

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("REVIEW")

            BeanMadLibsEditor(
                experienceAdj: $reviewExperienceAdj,
                flavor1: $reviewFlavor1,
                flavor2Sweetness: $reviewFlavor2Sweetness,
                flavor3: $reviewFlavor3,
                brewMethod: $brewMethod,
                overallAdj: $reviewOverallAdj,
                ratingTier: $ratingTier
            )
        }
    }

    // MARK: - Reusable Builders

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(RoastTypography.sectionHeading(11))
            .tracking(1.8)
            .foregroundStyle(RoastPalette.milkyCoffee)
    }

    private func underlinedField(_ label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(RoastTypography.specLabel(10))
                .tracking(0.9)
                .foregroundStyle(RoastPalette.milkyCoffee)
            TextField(placeholder, text: text)
                .notebookLineStyle()
        }
    }

    private func numericLineField(_ label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(RoastTypography.specLabel(10))
                .tracking(0.9)
                .foregroundStyle(RoastPalette.milkyCoffee)
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .notebookLineStyle()
        }
    }

    // MARK: - Persistence & Bag OCR Logic

    private func scanBagPhotoAndFill(_ imageData: Data) async {
        await MainActor.run {
            isScanningBag = true
        }

        let knownNames = roasters.map(\.name)
        let extracted = await BeanBagScanner.scan(imageData: imageData, knownRoasterNames: knownNames)

        await MainActor.run {
            var filledAny = false

            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.name {
                name = v
                filledAny = true
            }

            if selectedRoasterID == nil && newRoasterName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let roasterName = extracted.roasterName {
                if let match = roasters.first(where: { $0.name.localizedCaseInsensitiveCompare(roasterName) == .orderedSame }) {
                    selectedRoasterID = match.id
                } else {
                    showingNewRoasterField = true
                    newRoasterName = roasterName
                }
                filledAny = true
            }

            if originCountryCode.isEmpty, let code = extracted.originCountryCode {
                originCountryCode = code
                filledAny = true
            }

            if originRegion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.originRegion {
                originRegion = v
                filledAny = true
            }

            if process.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.process {
                process = v
                filledAny = true
            }

            if altitude.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.altitude {
                altitude = v
                filledAny = true
            }

            if farmer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.farmer {
                farmer = v
                filledAny = true
            }

            if roastLevel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.roastLevel {
                roastLevel = v
                showMoreInfo = true
                filledAny = true
            }

            if variety.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.variety {
                variety = v
                showMoreInfo = true
                filledAny = true
            }

            if tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let v = extracted.tastingNotes {
                tastingNotes = v
                showMoreInfo = true
                filledAny = true
            }

            if let method = extracted.brewMethod, !method.isEmpty {
                brewMethod = method
            }

            isScanningBag = false
            if filledAny {
                Haptics.lightTap()
            }
        }
    }

    private func loadInitialValues() {
        guard let bean = beanToEdit else { return }
        bagPhotoData = bean.bagPhotoData
        name = bean.name
        selectedRoasterID = bean.roaster?.id
        selectedCafeID = bean.taggedCafe?.id
        originCountryCode = bean.originCountryCode
        originRegion = bean.originRegion
        process = bean.process
        altitude = bean.altitude
        farmer = bean.farmer
        roastLevel = bean.roastLevel
        variety = bean.variety
        tastingNotes = bean.tastingNotes
        showMoreInfo = !roastLevel.isEmpty || !variety.isEmpty || !tastingNotes.isEmpty || selectedCafeID != nil

        brewMethod = bean.brewMethod
        grindSize = bean.grindSize
        doseInText = bean.doseInGrams.map(formatInputNumber) ?? ""
        yieldText = bean.yieldGrams.map(formatInputNumber) ?? ""
        shotTimeText = bean.shotTimeSeconds.map(formatInputNumber) ?? ""
        preInfusionText = bean.preInfusionSeconds.map(formatInputNumber) ?? ""
        draftNotes = bean.sortedBrewNotes.map(\.text)

        ratingTier = bean.ratingTier
        reviewExperienceAdj = bean.reviewExperienceAdj
        reviewFlavor1 = bean.reviewFlavor1
        reviewFlavor2Sweetness = bean.reviewFlavor2Sweetness
        reviewFlavor3 = bean.reviewFlavor3
        reviewOverallAdj = bean.reviewOverallAdj
    }

    private func appendPendingNote() {
        let trimmed = pendingNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        draftNotes.insert(trimmed, at: 0)
        pendingNoteText = ""
        Haptics.lightTap()
    }

    private func resolveRoaster() -> Roaster? {
        let trimmedNew = newRoasterName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNew.isEmpty {
            if let existing = roasters.first(where: { $0.name.localizedCaseInsensitiveCompare(trimmedNew) == .orderedSame }) {
                return existing
            }
            let created = Roaster(name: trimmedNew)
            modelContext.insert(created)
            return created
        }
        if let id = selectedRoasterID {
            return roasters.first(where: { $0.id == id })
        }
        return nil
    }

    private func saveBean() {
        appendPendingNote()
        let roaster = resolveRoaster()
        let target: Bean

        if let existing = beanToEdit {
            target = existing
        } else {
            target = Bean()
            modelContext.insert(target)
        }

        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.roaster = roaster
        target.taggedCafe = selectedCafeID.flatMap { id in cafes.first(where: { $0.id == id }) }
        target.originCountryCode = originCountryCode.uppercased()
        target.originRegion = originRegion.trimmingCharacters(in: .whitespacesAndNewlines)
        target.process = process.trimmingCharacters(in: .whitespacesAndNewlines)
        target.altitude = altitude.trimmingCharacters(in: .whitespacesAndNewlines)
        target.farmer = farmer.trimmingCharacters(in: .whitespacesAndNewlines)
        target.roastLevel = roastLevel.trimmingCharacters(in: .whitespacesAndNewlines)
        target.variety = variety.trimmingCharacters(in: .whitespacesAndNewlines)
        target.tastingNotes = tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.bagPhotoData = bagPhotoData

        target.brewMethod = brewMethod.trimmingCharacters(in: .whitespacesAndNewlines)
        target.grindSize = grindSize.trimmingCharacters(in: .whitespacesAndNewlines)
        target.doseInGrams = parseDouble(doseInText)
        target.yieldGrams = parseDouble(yieldText)
        target.shotTimeSeconds = parseDouble(shotTimeText)
        target.preInfusionSeconds = parseDouble(preInfusionText)

        target.ratingTier = ratingTier
        target.reviewExperienceAdj = reviewExperienceAdj.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewFlavor1 = reviewFlavor1.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewFlavor2Sweetness = reviewFlavor2Sweetness.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewFlavor3 = reviewFlavor3.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewOverallAdj = reviewOverallAdj.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = Date()

        for existingNote in target.brewNotes ?? [] {
            modelContext.delete(existingNote)
        }
        for noteText in draftNotes.reversed() {
            let note = BrewNote(text: noteText, bean: target)
            modelContext.insert(note)
        }

        try? modelContext.save()
        Haptics.mediumTap()
        dismiss()
    }

    private func parseDouble(_ text: String) -> Double? {
        let normalized = text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(normalized)
    }

    private func formatInputNumber(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(format: "%.1f", value)
    }
}

private extension View {
    func notebookLineStyle() -> some View {
        self
            .font(RoastTypography.specValue(15))
            .foregroundStyle(RoastPalette.darkInk)
            .tint(RoastPalette.eucalyptus)
            .padding(.vertical, 7)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(RoastPalette.cardBorder)
                    .frame(height: 1)
            }
    }
}
