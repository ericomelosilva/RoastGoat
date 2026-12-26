import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// Create / Edit screen for Roaster Profiles (`name`, `location`, `story`, `coffee shop yay/nay`, optional logo).
struct RoasterEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let roasterToEdit: Roaster?

    @State private var name = ""
    @State private var location = ""
    @State private var story = ""
    @State private var hasCoffeeShop = false
    @State private var logoData: Data?
    @State private var selectedLogoItem: PhotosPickerItem?

    init(roasterToEdit: Roaster? = nil) {
        self.roasterToEdit = roasterToEdit
    }

    private var isEditing: Bool { roasterToEdit != nil }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: isEditing ? "Edit Roaster" : "New Roaster") {
                    PassportToolbarButton(title: "Cancel") {
                        dismiss()
                    }
                } trailing: {
                    PassportToolbarButton(
                        title: "Save",
                        prominent: true,
                        disabled: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        saveRoaster()
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Optional logo picker
                        HStack(spacing: 14) {
                            if let data = logoData, let uiImage = UIImage(data: data) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 60, height: 60)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            } else {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(RoastPalette.inputSurface)
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(style: StrokeStyle(lineWidth: 1.1, dash: [5, 3]))
                                        .foregroundStyle(RoastPalette.milkyCoffee.opacity(0.5))
                                    Image(systemName: "photo.badge.plus")
                                        .foregroundStyle(RoastPalette.milkyCoffee)
                                }
                                .frame(width: 60, height: 60)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("ROASTER LOGO")
                                    .font(RoastTypography.specLabel(10))
                                    .tracking(0.9)
                                    .foregroundStyle(RoastPalette.milkyCoffee)
                                HStack(spacing: 8) {
                                    PhotosPicker(selection: $selectedLogoItem, matching: .images) {
                                        Text(logoData == nil ? "CHOOSE LOGO" : "CHANGE")
                                            .font(RoastTypography.spaceMono(10, bold: true))
                                            .foregroundStyle(RoastPalette.darkInk)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(RoastPalette.eucalyptus, in: RoundedRectangle(cornerRadius: 6))
                                    }

                                    if logoData != nil {
                                        Button("REMOVE") {
                                            logoData = nil
                                            selectedLogoItem = nil
                                        }
                                        .font(RoastTypography.spaceMono(10))
                                        .foregroundStyle(RoastPalette.milkyCoffee)
                                    }
                                }
                            }
                            Spacer()
                        }

                        DottedRule()

                        VStack(alignment: .leading, spacing: 4) {
                            Text("NAME")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(RoastPalette.milkyCoffee)
                            TextField("e.g. SEY Coffee", text: $name)
                                .font(RoastTypography.specValue(15))
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(.vertical, 7)
                                .overlay(alignment: .bottom) {
                                    Rectangle().fill(RoastPalette.cardBorder).frame(height: 1)
                                }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("LOCATION")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(RoastPalette.milkyCoffee)
                            TextField("e.g. Brooklyn, NY", text: $location)
                                .font(RoastTypography.specValue(15))
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(.vertical, 7)
                                .overlay(alignment: .bottom) {
                                    Rectangle().fill(RoastPalette.cardBorder).frame(height: 1)
                                }
                        }

                        // Coffee Shop Yay or Nay
                        VStack(alignment: .leading, spacing: 8) {
                            Text("COFFEE SHOP?")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(RoastPalette.milkyCoffee)

                            HStack(spacing: 8) {
                                yayNayButton(title: "YAY", selected: hasCoffeeShop) {
                                    hasCoffeeShop = true
                                }
                                yayNayButton(title: "NAY", selected: !hasCoffeeShop) {
                                    hasCoffeeShop = false
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("STORY")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.9)
                                .foregroundStyle(RoastPalette.milkyCoffee)
                            TextField("Roasting philosophy, notes, story…", text: $story, axis: .vertical)
                                .lineLimit(3...7)
                                .font(RoastTypography.madLibsProse(14.5))
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(10)
                                .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(RoastPalette.cardBorder, lineWidth: 1)
                                )
                        }
                    }
                    .padding(20)
                    .letterpressCard(swatch: .linen, cornerRadius: 24)
                    .shadow(color: RoastPalette.darkInk.opacity(0.14), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear(perform: loadInitialValues)
            .onChange(of: selectedLogoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let raw = try? await newItem.loadTransferable(type: Data.self),
                       let compressed = ImageCompressor.compress(raw, maxDimension: 512, quality: 0.85) {
                        await MainActor.run {
                            logoData = compressed
                        }
                    }
                }
            }
        }
    }

    private func yayNayButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.lightTap()
            action()
        } label: {
            Text(title)
                .font(RoastTypography.spaceMono(11.5, bold: true))
                .tracking(1.0)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(RoastPalette.darkInk)
                .background(
                    selected ? RoastPalette.eucalyptus : RoastPalette.inputSurface,
                    in: RoundedRectangle(cornerRadius: 8)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(
                            RoastPalette.darkInk.opacity(selected ? 0.42 : 0.22),
                            lineWidth: selected ? 1.3 : 0.9
                        )
                )
        }
        .buttonStyle(.plain)
    }

    private func loadInitialValues() {
        guard let roaster = roasterToEdit else { return }
        name = roaster.name
        location = roaster.location
        story = roaster.story
        hasCoffeeShop = roaster.hasCoffeeShop
        logoData = roaster.logoData
    }

    private func saveRoaster() {
        let target: Roaster
        if let existing = roasterToEdit {
            target = existing
        } else {
            target = Roaster()
            modelContext.insert(target)
        }

        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLocation = location.trimmingCharacters(in: .whitespacesAndNewlines)
        if target.location != trimmedLocation {
            target.latitude = nil
            target.longitude = nil
        }
        target.location = trimmedLocation
        target.story = story.trimmingCharacters(in: .whitespacesAndNewlines)
        target.hasCoffeeShop = hasCoffeeShop
        target.logoData = logoData
        target.updatedAt = Date()

        try? modelContext.save()
        Haptics.mediumTap()
        dismiss()
    }
}
