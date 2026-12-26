import SwiftUI

/// Authentic inline fill-in-the-blank Mad Libs review editor for Cafes,
/// matching the Page 2 handwritten template word-for-word:
/// "Walking into [cafe], you feel a sense of [noun for feeling]. The atmosphere is [adj.].
/// Baristas are [adj.] and [adj.]. Drinks are [frequency word] [adj.].
/// Come here to [verb phrase]. This cafe is a [WOAT | NOPE | MID | DOPE | GOAT] spot!"
struct CafeMadLibsEditor: View {
    let cafeName: String
    @Binding var feelingNoun: String
    @Binding var atmosphereAdj: String
    @Binding var baristaAdj1: String
    @Binding var baristaAdj2: String
    @Binding var drinkFreq: String
    @Binding var drinkAdj: String
    @Binding var comeHereVerbPhrase: String
    @Binding var ratingTier: RatingTier?

    private var displayCafeName: String {
        let trimmed = cafeName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "this cafe" : trimmed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            MadLibsFlowLayout(horizontalSpacing: 5, lineSpacing: 12) {
                proseTokens("Walking into")
                cafeNameInlineTag
                proseTokens(", you feel a sense of")
                MadLibsBlankField(prompt: "noun for feeling", text: $feelingNoun, minWidth: 124)
                proseTokens(". The atmosphere is")
                MadLibsBlankField(prompt: "adj.", text: $atmosphereAdj, minWidth: 112)
                proseTokens(". Baristas are")
                MadLibsBlankField(prompt: "adj.", text: $baristaAdj1, minWidth: 100)
                proseToken("and")
                MadLibsBlankField(prompt: "adj.", text: $baristaAdj2, minWidth: 100)
                proseTokens(". Drinks are")
                MadLibsBlankField(prompt: "frequency word", text: $drinkFreq, minWidth: 114)
                MadLibsBlankField(prompt: "adj.", text: $drinkAdj, minWidth: 100)
                proseTokens(". Come here to")
                MadLibsBlankField(prompt: "verb phrase", text: $comeHereVerbPhrase, minWidth: 164)
                proseTokens(". This cafe is a")
            }

            VStack(alignment: .leading, spacing: 8) {
                RatingTierPicker(selection: $ratingTier)
                HStack {
                    Spacer()
                    Text("…spot!")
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

    private var cafeNameInlineTag: some View {
        VStack(spacing: 2) {
            Text(displayCafeName)
                .font(RoastTypography.madLibsFill(15))
                .foregroundStyle(RoastPalette.darkInk)
                .padding(.horizontal, 4)
                .padding(.bottom, 1)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(RoastPalette.darkInk.opacity(0.32))
                        .frame(height: 1.0)
                }
            Text("cafe")
                .font(RoastTypography.madLibsHint(8.5))
                .foregroundStyle(RoastPalette.placeholderText)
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
            .foregroundStyle(RoastPalette.darkInk)
            .padding(.top, 2)
    }
}

/// Read-only rendered Cafe Mad Libs review adapting cleanly to any `RoastCardSwatch`.
struct CafeMadLibsRenderedView: View {
    let cafe: Cafe
    var swatch: RoastCardSwatch = .linen

    var body: some View {
        if let rating = cafe.ratingTier, cafe.renderedMadLibsReview != nil {
            MadLibsFlowLayout(horizontalSpacing: 5, lineSpacing: 10) {
                proseTokens("Walking into")
                filledWord(cafe.name)
                proseTokens(", you feel a sense of")
                filledWord(cafe.reviewFeelingNoun)
                proseTokens(". The atmosphere is")
                filledWord(cafe.reviewAtmosphereAdj)
                proseTokens(". Baristas are")
                filledWord(cafe.reviewBaristaAdj1)
                proseToken("and")
                filledWord(cafe.reviewBaristaAdj2)
                proseTokens(". Drinks are")
                filledWord(cafe.reviewDrinkFreq)
                filledWord(cafe.reviewDrinkAdj)
                proseTokens(". Come here to")
                filledWord(cafe.reviewComeHereVerbPhrase)
                proseTokens(". This cafe is a")
                RatingBadgeView(tier: rating, compact: true, onSwatch: swatch)
                proseToken("spot!")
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
