import SwiftUI

/// Custom wrapping flow layout that places Mad Libs prose fragments and underlined inline blanks
/// on natural reading lines, just like a real printed Mad Libs page.
struct MadLibsFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 5
    var lineSpacing: CGFloat = 12

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let lines = computeLines(maxWidth: maxWidth, subviews: subviews)
        let totalHeight = lines.reduce(0) { $0 + $1.height } + max(CGFloat(lines.count - 1), 0) * lineSpacing
        let measuredWidth = proposal.width ?? (lines.map(\.width).max() ?? 0)
        return CGSize(width: measuredWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let lines = computeLines(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY

        for line in lines {
            var x = bounds.minX
            for item in line.items {
                item.subview.place(
                    at: CGPoint(x: x, y: y),
                    proposal: ProposedViewSize(width: item.size.width, height: item.size.height)
                )
                x += item.size.width + horizontalSpacing
            }
            y += line.height + lineSpacing
        }
    }

    private struct PlacedItem {
        let subview: LayoutSubview
        let size: CGSize
    }

    private struct Line {
        var items: [PlacedItem] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func computeLines(maxWidth: CGFloat, subviews: Subviews) -> [Line] {
        var lines: [Line] = []
        var current = Line()

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            let clampedWidth = min(size.width, maxWidth)
            let itemSize = CGSize(width: clampedWidth, height: size.height)

            let proposedWidth = current.items.isEmpty ? clampedWidth : (current.width + horizontalSpacing + clampedWidth)
            if !current.items.isEmpty && proposedWidth > maxWidth {
                lines.append(current)
                current = Line(items: [PlacedItem(subview: subview, size: itemSize)], width: clampedWidth, height: itemSize.height)
            } else {
                current.items.append(PlacedItem(subview: subview, size: itemSize))
                current.width = proposedWidth
                current.height = max(current.height, itemSize.height)
            }
        }

        if !current.items.isEmpty {
            lines.append(current)
        }
        return lines
    }
}

/// Authentic underlined Mad Libs fill-in-the-blank on calm linen stationery:
/// Work Sans prose, Space Mono BoldItalic fills, and tiny italic Space Mono hints beneath the underline.
struct MadLibsBlankField: View {
    let prompt: String
    @Binding var text: String
    var minWidth: CGFloat = 112
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 2) {
            TextField("", text: $text)
                .font(RoastTypography.madLibsFill(15))
                .foregroundStyle(RoastPalette.milkyCoffee)
                .tint(RoastPalette.eucalyptus)
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(false)
                .focused($isFocused)
                .frame(minWidth: minWidth)
                .fixedSize(horizontal: text.count > 10 ? false : true, vertical: true)
                .padding(.horizontal, 4)
                .padding(.bottom, 1)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(isFocused ? RoastPalette.eucalyptus : RoastPalette.darkInk.opacity(0.42))
                        .frame(height: isFocused ? 1.8 : 1.1)
                }

            Text(prompt)
                .font(RoastTypography.madLibsHint(8.5))
                .foregroundStyle(RoastPalette.placeholderText)
                .lineLimit(1)
        }
    }
}

/// Authentic printed-page Mad Libs review editor for Roasts + Recipes.
struct BeanMadLibsEditor: View {
    @Binding var experienceAdj: String
    @Binding var flavor1: String
    @Binding var flavor2Sweetness: String
    @Binding var flavor3: String
    @Binding var brewMethod: String
    @Binding var overallAdj: String
    @Binding var ratingTier: RatingTier?

    private var experienceArticle: String {
        experienceAdj.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "a(n)"
            : Bean.indefiniteArticle(for: experienceAdj)
    }

    private var methodArticle: String {
        brewMethod.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "a(n)"
            : Bean.indefiniteArticle(for: brewMethod)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            MadLibsFlowLayout(horizontalSpacing: 5, lineSpacing: 12) {
                proseTokens("With this bag of beans, you will have \(experienceArticle)")
                MadLibsBlankField(prompt: "adj (+ or −)", text: $experienceAdj, minWidth: 108)
                proseTokens("drinking experience! The flavors are")
                MadLibsBlankField(prompt: "adj w/ tasting note", text: $flavor1, minWidth: 126)
                proseToken(",")
                MadLibsBlankField(prompt: "sweetness / tasting note", text: $flavor2Sweetness, minWidth: 140)
                proseTokens(", and")
                MadLibsBlankField(prompt: "adj w/ tasting note", text: $flavor3, minWidth: 126)
                proseTokens(". If you're searching for \(methodArticle)")
                MadLibsBlankField(prompt: "brew method", text: $brewMethod, minWidth: 104)
                proseTokens("that is")
                MadLibsBlankField(prompt: "overall impression adj", text: $overallAdj, minWidth: 136)
                proseTokens(", look no further! This was a")
            }

            VStack(alignment: .leading, spacing: 8) {
                RatingTierPicker(selection: $ratingTier)
                HStack {
                    Spacer()
                    Text("…coffee.")
                        .font(RoastTypography.workSans(15.5, weight: .regular, italic: true))
                        .foregroundStyle(RoastPalette.darkInk)
                }
            }
        }
        .padding(14)
        .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(RoastPalette.innerFrameRule, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func proseTokens(_ sentence: String) -> some View {
        ForEach(Array(sentence.split(separator: " ").enumerated()), id: \.offset) { _, word in
            proseToken(String(word))
        }
    }

    private func proseToken(_ word: String) -> some View {
        Text(word)
            .font(RoastTypography.madLibsProse(15.5))
            .foregroundStyle(RoastPalette.darkInk)
            .padding(.top, 2)
    }
}

/// Read-only rendered Mad Libs review adapting cleanly to any `RoastCardSwatch`.
struct BeanMadLibsRenderedView: View {
    let bean: Bean
    var swatch: RoastCardSwatch = .linen

    var body: some View {
        if let rating = bean.ratingTier, bean.renderedMadLibsReview != nil {
            MadLibsFlowLayout(horizontalSpacing: 5, lineSpacing: 10) {
                proseTokens("With this bag of beans, you will have \(Bean.indefiniteArticle(for: bean.reviewExperienceAdj))")
                filledWord(bean.reviewExperienceAdj)
                proseTokens("drinking experience! The flavors are")
                filledWord(bean.reviewFlavor1)
                proseToken(",")
                filledWord(bean.reviewFlavor2Sweetness)
                proseTokens(", and")
                filledWord(bean.reviewFlavor3)
                proseTokens(". If you're searching for \(Bean.indefiniteArticle(for: bean.brewMethod))")
                filledWord(bean.brewMethod)
                proseTokens("that is")
                filledWord(bean.reviewOverallAdj)
                proseTokens(", look no further! This was a")
                RatingBadgeView(tier: rating, compact: true, onSwatch: swatch)
                proseToken("coffee.")
            }
        }
    }

    @ViewBuilder
    private func proseTokens(_ sentence: String) -> some View {
        ForEach(Array(sentence.split(separator: " ").enumerated()), id: \.offset) { _, word in
            proseToken(String(word))
        }
    }

    private func proseToken(_ word: String) -> some View {
        Text(word)
            .font(RoastTypography.madLibsProse(15.5))
            .foregroundStyle(swatch.primaryInk)
    }

    private func filledWord(_ word: String) -> some View {
        Text(word.trimmingCharacters(in: .whitespacesAndNewlines))
            .font(RoastTypography.madLibsFill(15))
            .foregroundStyle(swatch.accentInk)
            .padding(.horizontal, 4)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(swatch.accentInk.opacity(0.65))
                    .frame(height: 1.2)
            }
    }
}
