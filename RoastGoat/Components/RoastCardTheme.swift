import Observation
import SwiftUI
import UIKit

/// Named color palettes that can be previewed side-by-side and switched live in Settings.
struct RoastColorScheme: Identifiable, Equatable {
    let id: String
    let name: String
    let subtitle: String

    // Core 5 semantic slots (preserved across all palettes)
    let milkyCoffee: Color      // Card 1 & secondary accent
    let milkyCoffeeDeep: Color
    let milkyCoffeeInset: Color
    let milkyCoffeeUsesLightInk: Bool

    let roastedPeach: Color     // Card 2
    let roastedPeachDeep: Color
    let roastedPeachInset: Color
    let roastedPeachAccentInk: Color
    let roastedPeachUsesLightInk: Bool

    let wholeWheat: Color       // Primary app canvas
    let wholeWheatDeep: Color
    let softLinen: Color        // Form / editor / settings card surface
    let softLinenDeep: Color
    let softLinenInset: Color
    let inputSurface: Color

    let eucalyptus: Color       // Card 3 & primary CTA accent
    let eucalyptusDeep: Color
    let eucalyptusInset: Color
    let eucalyptusPressed: Color
    let eucalyptusPrimaryInk: Color
    let eucalyptusAccentInk: Color
    let eucalyptusUsesLightInk: Bool

    let cream: Color            // Card 4 & warm accent
    let creamDeep: Color
    let creamInset: Color
    let creamAccentInk: Color

    // Softened, low-saturation tab pill fills so dark ink stays crisp & calm on every palette
    let tabFill: Color
    let unchartedTabFill: Color

    // Editorial Inks
    let darkInk: Color
    let lightInk: Color

    // Globe Ocean Shading
    let globeOceanLight: Color
    let globeOceanMid: Color
    let globeOceanDeep: Color

    /// Five core swatch chips for side-by-side preview in Settings.
    var previewSwatches: [Color] {
        [wholeWheat, milkyCoffee, roastedPeach, eucalyptus, cream]
    }

    /// Four deck card colors in rotation order.
    var deckPreviewColors: [Color] {
        [milkyCoffee, roastedPeach, eucalyptus, cream]
    }

    /// Whether each of the 4 deck preview cards uses light ink.
    var deckPreviewUsesLightInk: [Bool] {
        [milkyCoffeeUsesLightInk, roastedPeachUsesLightInk, eucalyptusUsesLightInk, false]
    }

    /// Contrasting foreground ink for surfaces colored with `milkyCoffee`.
    var onMilkyCoffeeInk: Color {
        milkyCoffeeUsesLightInk ? lightInk : darkInk
    }

    /// Contrasting foreground ink for primary CTA buttons colored with `eucalyptus`.
    var onEucalyptusInk: Color {
        eucalyptusUsesLightInk ? lightInk : darkInk
    }

    // MARK: - Curated Palette Collection

    static let wholeWheatOriginal = RoastColorScheme(
        id: "whole_wheat",
        name: "Whole Wheat",
        subtitle: "Soft peach, eucalyptus & cream on warm wheat",
        milkyCoffee: Color(hex: 0x9B7D61),
        milkyCoffeeDeep: Color(hex: 0x8C7055),
        milkyCoffeeInset: Color(hex: 0x846950),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xDAA38F),
        roastedPeachDeep: Color(hex: 0xCE9580),
        roastedPeachInset: Color(hex: 0xCE9784),
        roastedPeachAccentInk: Color(hex: 0x5C4034),
        roastedPeachUsesLightInk: false,
        wholeWheat: Color(hex: 0xE9D7C0),
        wholeWheatDeep: Color(hex: 0xE2CEB4),
        softLinen: Color(hex: 0xF4EAE0),
        softLinenDeep: Color(hex: 0xEDE0CE),
        softLinenInset: Color(hex: 0xEAE0D1),
        inputSurface: Color(hex: 0xEDE0CE),
        eucalyptus: Color(hex: 0x92ADA4),
        eucalyptusDeep: Color(hex: 0x839F96),
        eucalyptusInset: Color(hex: 0x829D94),
        eucalyptusPressed: Color(hex: 0x7E9A91),
        eucalyptusPrimaryInk: Color(hex: 0x2C3734),
        eucalyptusAccentInk: Color(hex: 0x24302D),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xFED8A6),
        creamDeep: Color(hex: 0xF5CC96),
        creamInset: Color(hex: 0xF2C994),
        creamAccentInk: Color(hex: 0x7A5C43),
        tabFill: Color(hex: 0xB8CCC5),
        unchartedTabFill: Color(hex: 0xF7DFBE),
        darkInk: Color(hex: 0x3F3832),
        lightInk: Color(hex: 0xF7EFE4),
        globeOceanLight: Color(hex: 0xA4BFB6),
        globeOceanMid: Color(hex: 0x92ADA4),
        globeOceanDeep: Color(hex: 0x769289)
    )

    static let kyotoKissaten = RoastColorScheme(
        id: "kyoto_kissaten",
        name: "Kyoto Kissaten",
        subtitle: "Washi cream, smoked walnut, matcha olive & warm stone",
        milkyCoffee: Color(hex: 0x5B4B3E),
        milkyCoffeeDeep: Color(hex: 0x4E4034),
        milkyCoffeeInset: Color(hex: 0x483B30),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xD4BA98),
        roastedPeachDeep: Color(hex: 0xC8AC88),
        roastedPeachInset: Color(hex: 0xC3A784),
        roastedPeachAccentInk: Color(hex: 0x52402C),
        roastedPeachUsesLightInk: false,
        wholeWheat: Color(hex: 0xF1ECE2),
        wholeWheatDeep: Color(hex: 0xE7DFD2),
        softLinen: Color(hex: 0xF8F4EC),
        softLinenDeep: Color(hex: 0xEFE9DC),
        softLinenInset: Color(hex: 0xEAE3D6),
        inputSurface: Color(hex: 0xEAE3D6),
        eucalyptus: Color(hex: 0x8D9777),
        eucalyptusDeep: Color(hex: 0x7F8969),
        eucalyptusInset: Color(hex: 0x7C8667),
        eucalyptusPressed: Color(hex: 0x768061),
        eucalyptusPrimaryInk: Color(hex: 0x272B1F),
        eucalyptusAccentInk: Color(hex: 0x20241A),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xDDD4C5),
        creamDeep: Color(hex: 0xD1C7B6),
        creamInset: Color(hex: 0xCCC2B0),
        creamAccentInk: Color(hex: 0x5B5144),
        tabFill: Color(hex: 0xC2C9B2),
        unchartedTabFill: Color(hex: 0xE4D8C4),
        darkInk: Color(hex: 0x2C2722),
        lightInk: Color(hex: 0xF6F1E8),
        globeOceanLight: Color(hex: 0xA0AA8C),
        globeOceanMid: Color(hex: 0x8B9677),
        globeOceanDeep: Color(hex: 0x707B5E)
    )

    static let meadowPeche = RoastColorScheme(
        id: "meadow_peche",
        name: "Meadow & Pêche",
        subtitle: "Cappuccino foam, meadow mist, crème de pêche & lemon icing",
        milkyCoffee: Color(hex: 0xF6C2B0),
        milkyCoffeeDeep: Color(hex: 0xEEB5A1),
        milkyCoffeeInset: Color(hex: 0xE8AE99),
        milkyCoffeeUsesLightInk: false,
        roastedPeach: Color(hex: 0xF5D5C6),
        roastedPeachDeep: Color(hex: 0xECC8B8),
        roastedPeachInset: Color(hex: 0xE7C2B1),
        roastedPeachAccentInk: Color(hex: 0x6E4C3E),
        roastedPeachUsesLightInk: false,
        wholeWheat: Color(hex: 0xF6F4E8),
        wholeWheatDeep: Color(hex: 0xEEEAD9),
        softLinen: Color(hex: 0xFBF9F2),
        softLinenDeep: Color(hex: 0xF3EFE3),
        softLinenInset: Color(hex: 0xEFEAD9),
        inputSurface: Color(hex: 0xEFEBD9),
        eucalyptus: Color(hex: 0xD4DEC5),
        eucalyptusDeep: Color(hex: 0xC6D2B5),
        eucalyptusInset: Color(hex: 0xC1CEAF),
        eucalyptusPressed: Color(hex: 0xBBC9A8),
        eucalyptusPrimaryInk: Color(hex: 0x2F382B),
        eucalyptusAccentInk: Color(hex: 0x262E23),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xF6EDCE),
        creamDeep: Color(hex: 0xEDE1BC),
        creamInset: Color(hex: 0xE9DCB5),
        creamAccentInk: Color(hex: 0x6E6040),
        tabFill: Color(hex: 0xD4DEC5),
        unchartedTabFill: Color(hex: 0xF6EDCE),
        darkInk: Color(hex: 0x3A322C),
        lightInk: Color(hex: 0xFAF8F1),
        globeOceanLight: Color(hex: 0xCCD8BA),
        globeOceanMid: Color(hex: 0xB8C7A5),
        globeOceanDeep: Color(hex: 0x9EB08A)
    )

    static let pastelPatisserie = RoastColorScheme(
        id: "pastel_patisserie",
        name: "Pastel Patisserie",
        subtitle: "Almond cream, chocolate mousse, kiwi, blueberry & banana",
        milkyCoffee: Color(hex: 0xC8B8B1),
        milkyCoffeeDeep: Color(hex: 0xBCABA3),
        milkyCoffeeInset: Color(hex: 0xB5A39B),
        milkyCoffeeUsesLightInk: false,
        roastedPeach: Color(hex: 0xF0D9BA),
        roastedPeachDeep: Color(hex: 0xE6CCA9),
        roastedPeachInset: Color(hex: 0xE1C6A1),
        roastedPeachAccentInk: Color(hex: 0x695439),
        roastedPeachUsesLightInk: false,
        wholeWheat: Color(hex: 0xF3ECE3),
        wholeWheatDeep: Color(hex: 0xEAE0D3),
        softLinen: Color(hex: 0xFAF6F0),
        softLinenDeep: Color(hex: 0xF1EAE0),
        softLinenInset: Color(hex: 0xECE3D7),
        inputSurface: Color(hex: 0xEDE5DA),
        eucalyptus: Color(hex: 0xE5E6D8),
        eucalyptusDeep: Color(hex: 0xD8DAC9),
        eucalyptusInset: Color(hex: 0xD2D4C2),
        eucalyptusPressed: Color(hex: 0xCCCEBC),
        eucalyptusPrimaryInk: Color(hex: 0x33352D),
        eucalyptusAccentInk: Color(hex: 0x2A2C25),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xE6E4F1),
        creamDeep: Color(hex: 0xD9D6E8),
        creamInset: Color(hex: 0xD3CFE3),
        creamAccentInk: Color(hex: 0x4E4B66),
        tabFill: Color(hex: 0xE5E6D8),
        unchartedTabFill: Color(hex: 0xE6E4F1),
        darkInk: Color(hex: 0x342D2A),
        lightInk: Color(hex: 0xFAF7F3),
        globeOceanLight: Color(hex: 0xD4D4E6),
        globeOceanMid: Color(hex: 0xC1C3D9),
        globeOceanDeep: Color(hex: 0xA6AAC4)
    )

    static let morningMatcha = RoastColorScheme(
        id: "morning_matcha",
        name: "Morning Matcha",
        subtitle: "Oat milk paper, soft matcha, peach blossom & lavender fog",
        milkyCoffee: Color(hex: 0xB8C7B0),
        milkyCoffeeDeep: Color(hex: 0xA9BA9F),
        milkyCoffeeInset: Color(hex: 0xA3B499),
        milkyCoffeeUsesLightInk: false,
        roastedPeach: Color(hex: 0xF2CDC0),
        roastedPeachDeep: Color(hex: 0xE8BFB0),
        roastedPeachInset: Color(hex: 0xE3B9AA),
        roastedPeachAccentInk: Color(hex: 0x6B473C),
        roastedPeachUsesLightInk: false,
        wholeWheat: Color(hex: 0xF5F2EA),
        wholeWheatDeep: Color(hex: 0xECE7DB),
        softLinen: Color(hex: 0xFBF9F4),
        softLinenDeep: Color(hex: 0xF2EFE6),
        softLinenInset: Color(hex: 0xEDE9DE),
        inputSurface: Color(hex: 0xEFEBE0),
        eucalyptus: Color(hex: 0xD7DCE8),
        eucalyptusDeep: Color(hex: 0xC8CEDE),
        eucalyptusInset: Color(hex: 0xC1C8D9),
        eucalyptusPressed: Color(hex: 0xBBC2D4),
        eucalyptusPrimaryInk: Color(hex: 0x2C313D),
        eucalyptusAccentInk: Color(hex: 0x222733),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xF4E6C9),
        creamDeep: Color(hex: 0xEBD9B5),
        creamInset: Color(hex: 0xE6D3AD),
        creamAccentInk: Color(hex: 0x6B5A3C),
        tabFill: Color(hex: 0xD7DCE8),
        unchartedTabFill: Color(hex: 0xF4E6C9),
        darkInk: Color(hex: 0x33302B),
        lightInk: Color(hex: 0xFAF8F3),
        globeOceanLight: Color(hex: 0xC5D2DF),
        globeOceanMid: Color(hex: 0xB0C1D1),
        globeOceanDeep: Color(hex: 0x95A9BD)
    )

    static let oldLacePeach = RoastColorScheme(
        id: "old_lace_peach",
        name: "Old Lace & Peach",
        subtitle: "Old lace, uranian blue, peach fuzz, coral red & banana",
        milkyCoffee: Color(hex: 0xE97876),
        milkyCoffeeDeep: Color(hex: 0xDB6967),
        milkyCoffeeInset: Color(hex: 0xD2605E),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xFFBE98),
        roastedPeachDeep: Color(hex: 0xF4B088),
        roastedPeachInset: Color(hex: 0xEDA87F),
        roastedPeachAccentInk: Color(hex: 0x6D3B22),
        roastedPeachUsesLightInk: false,
        wholeWheat: Color(hex: 0xFDF5E8),
        wholeWheatDeep: Color(hex: 0xF5E9D6),
        softLinen: Color(hex: 0xFFFBF3),
        softLinenDeep: Color(hex: 0xF8F0E2),
        softLinenInset: Color(hex: 0xF3E9D8),
        inputSurface: Color(hex: 0xF5ECDC),
        eucalyptus: Color(hex: 0xC3DBFF),
        eucalyptusDeep: Color(hex: 0xB1CCF5),
        eucalyptusInset: Color(hex: 0xA8C5F0),
        eucalyptusPressed: Color(hex: 0x9FBEEC),
        eucalyptusPrimaryInk: Color(hex: 0x223045),
        eucalyptusAccentInk: Color(hex: 0x1A2638),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xFEE7B3),
        creamDeep: Color(hex: 0xF4DA9F),
        creamInset: Color(hex: 0xEED296),
        creamAccentInk: Color(hex: 0x6A5323),
        tabFill: Color(hex: 0xD4E5FF),
        unchartedTabFill: Color(hex: 0xFDECC6),
        darkInk: Color(hex: 0x332A26),
        lightInk: Color(hex: 0xFFF9F2),
        globeOceanLight: Color(hex: 0xC6DCFC),
        globeOceanMid: Color(hex: 0xAECAF4),
        globeOceanDeep: Color(hex: 0x90B2E3)
    )

    static let cafeDeLaVie = RoastColorScheme(
        id: "cafe_de_la_vie",
        name: "Café de la Vie",
        subtitle: "Deep teal, dusty lilac, sage green, peach cream & butter yellow",
        milkyCoffee: Color(hex: 0x436D6D),
        milkyCoffeeDeep: Color(hex: 0x385E5E),
        milkyCoffeeInset: Color(hex: 0x325555),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xB48EAD),
        roastedPeachDeep: Color(hex: 0xA47E9D),
        roastedPeachInset: Color(hex: 0x9B7694),
        roastedPeachAccentInk: Color(hex: 0xFAF3F8),
        roastedPeachUsesLightInk: true,
        wholeWheat: Color(hex: 0xF6F0DF),
        wholeWheatDeep: Color(hex: 0xECE3CC),
        softLinen: Color(hex: 0xFBF8EE),
        softLinenDeep: Color(hex: 0xF2ECDC),
        softLinenInset: Color(hex: 0xECE5D3),
        inputSurface: Color(hex: 0xEFE8D7),
        eucalyptus: Color(hex: 0xA7B48A),
        eucalyptusDeep: Color(hex: 0x98A67B),
        eucalyptusInset: Color(hex: 0x919F74),
        eucalyptusPressed: Color(hex: 0x8A986E),
        eucalyptusPrimaryInk: Color(hex: 0x262D1D),
        eucalyptusAccentInk: Color(hex: 0x1E2417),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xFFD9B3),
        creamDeep: Color(hex: 0xF3CB9F),
        creamInset: Color(hex: 0xECC395),
        creamAccentInk: Color(hex: 0x6A4728),
        tabFill: Color(hex: 0xCBD5B8),
        unchartedTabFill: Color(hex: 0xF4E7AD),
        darkInk: Color(hex: 0x2C312D),
        lightInk: Color(hex: 0xFBF7EE),
        globeOceanLight: Color(hex: 0x618A8A),
        globeOceanMid: Color(hex: 0x4A7474),
        globeOceanDeep: Color(hex: 0x365B5B)
    )

    static let tapenadeSpice = RoastColorScheme(
        id: "tapenade_spice",
        name: "Tapenade & Spice",
        subtitle: "Tapenade olive, tomato cream, pigeon stone & warm coral",
        milkyCoffee: Color(hex: 0x76601F),
        milkyCoffeeDeep: Color(hex: 0x665219),
        milkyCoffeeInset: Color(hex: 0x5D4B16),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xC3774C),
        roastedPeachDeep: Color(hex: 0xB36A40),
        roastedPeachInset: Color(hex: 0xAA633A),
        roastedPeachAccentInk: Color(hex: 0xFDEEE2),
        roastedPeachUsesLightInk: true,
        wholeWheat: Color(hex: 0xF7F3EA),
        wholeWheatDeep: Color(hex: 0xEDE6D8),
        softLinen: Color(hex: 0xFCF9F4),
        softLinenDeep: Color(hex: 0xF3EDE3),
        softLinenInset: Color(hex: 0xEDE6D9),
        inputSurface: Color(hex: 0xEFE9DD),
        eucalyptus: Color(hex: 0xA8ACA6),
        eucalyptusDeep: Color(hex: 0x999E97),
        eucalyptusInset: Color(hex: 0x929790),
        eucalyptusPressed: Color(hex: 0x8B9089),
        eucalyptusPrimaryInk: Color(hex: 0x282B27),
        eucalyptusAccentInk: Color(hex: 0x1F221E),
        eucalyptusUsesLightInk: false,
        cream: Color(hex: 0xE69B89),
        creamDeep: Color(hex: 0xDA8D7A),
        creamInset: Color(hex: 0xD38572),
        creamAccentInk: Color(hex: 0x55291F),
        tabFill: Color(hex: 0xCED1CC),
        unchartedTabFill: Color(hex: 0xDFCBB0),
        darkInk: Color(hex: 0x2F2921),
        lightInk: Color(hex: 0xFAF6EE),
        globeOceanLight: Color(hex: 0xB6BAB4),
        globeOceanMid: Color(hex: 0x9DA29B),
        globeOceanDeep: Color(hex: 0x838981)
    )

    static let copenhagenRoaster = RoastColorScheme(
        id: "copenhagen_roaster",
        name: "Copenhagen Roaster",
        subtitle: "Bone paper with stamp cobalt, vermilion clay, olive & marigold",
        milkyCoffee: Color(hex: 0x2E4D7B),
        milkyCoffeeDeep: Color(hex: 0x253F67),
        milkyCoffeeInset: Color(hex: 0x1F375B),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xD46244),
        roastedPeachDeep: Color(hex: 0xC25438),
        roastedPeachInset: Color(hex: 0xB84E32),
        roastedPeachAccentInk: Color(hex: 0xFDE9DD),
        roastedPeachUsesLightInk: true,
        wholeWheat: Color(hex: 0xF3EFE7),
        wholeWheatDeep: Color(hex: 0xE8E1D4),
        softLinen: Color(hex: 0xFAF7F2),
        softLinenDeep: Color(hex: 0xF0EBE2),
        softLinenInset: Color(hex: 0xEAE4D8),
        inputSurface: Color(hex: 0xECE6DA),
        eucalyptus: Color(hex: 0x56734D),
        eucalyptusDeep: Color(hex: 0x496341),
        eucalyptusInset: Color(hex: 0x425B3B),
        eucalyptusPressed: Color(hex: 0x3C5435),
        eucalyptusPrimaryInk: Color(hex: 0xF7F3EA),
        eucalyptusAccentInk: Color(hex: 0xF1DC9E),
        eucalyptusUsesLightInk: true,
        cream: Color(hex: 0xE7B85B),
        creamDeep: Color(hex: 0xDCAA4A),
        creamInset: Color(hex: 0xD5A243),
        creamAccentInk: Color(hex: 0x4A3510),
        tabFill: Color(hex: 0xC6D2C1),
        unchartedTabFill: Color(hex: 0xEFE0B9),
        darkInk: Color(hex: 0x242830),
        lightInk: Color(hex: 0xF8F5EE),
        globeOceanLight: Color(hex: 0x4E73A6),
        globeOceanMid: Color(hex: 0x3B5F91),
        globeOceanDeep: Color(hex: 0x2A4975)
    )

    static let saffronMatcha = RoastColorScheme(
        id: "saffron_matcha",
        name: "Saffron & Matcha",
        subtitle: "Toasted oat with dark fig, persimmon, ceremonial matcha & honey",
        milkyCoffee: Color(hex: 0x5A343B),
        milkyCoffeeDeep: Color(hex: 0x4B2A30),
        milkyCoffeeInset: Color(hex: 0x43242A),
        milkyCoffeeUsesLightInk: true,
        roastedPeach: Color(hex: 0xD86D42),
        roastedPeachDeep: Color(hex: 0xC65F35),
        roastedPeachInset: Color(hex: 0xBC582F),
        roastedPeachAccentInk: Color(hex: 0xFDEBD9),
        roastedPeachUsesLightInk: true,
        wholeWheat: Color(hex: 0xF2E8D5),
        wholeWheatDeep: Color(hex: 0xE6D7BC),
        softLinen: Color(hex: 0xF9F3E7),
        softLinenDeep: Color(hex: 0xEFE5D3),
        softLinenInset: Color(hex: 0xE9DEC9),
        inputSurface: Color(hex: 0xECE1CC),
        eucalyptus: Color(hex: 0x5A7E4D),
        eucalyptusDeep: Color(hex: 0x4C6D40),
        eucalyptusInset: Color(hex: 0x45653A),
        eucalyptusPressed: Color(hex: 0x3F5D34),
        eucalyptusPrimaryInk: Color(hex: 0xF8F3E8),
        eucalyptusAccentInk: Color(hex: 0xF4DA97),
        eucalyptusUsesLightInk: true,
        cream: Color(hex: 0xECB750),
        creamDeep: Color(hex: 0xE0A940),
        creamInset: Color(hex: 0xD9A138),
        creamAccentInk: Color(hex: 0x4C320B),
        tabFill: Color(hex: 0xC8D6C0),
        unchartedTabFill: Color(hex: 0xF0DFB6),
        darkInk: Color(hex: 0x2E241E),
        lightInk: Color(hex: 0xF9F3E8),
        globeOceanLight: Color(hex: 0x628A78),
        globeOceanMid: Color(hex: 0x4E7664),
        globeOceanDeep: Color(hex: 0x3B5E4E)
    )

    static let allPalettes: [RoastColorScheme] = [
        .wholeWheatOriginal,
        .kyotoKissaten,
        .meadowPeche,
        .pastelPatisserie,
        .morningMatcha,
        .oldLacePeach,
        .cafeDeLaVie,
        .tapenadeSpice,
        .copenhagenRoaster,
        .saffronMatcha,
    ]

    static func palette(forID id: String) -> RoastColorScheme {
        allPalettes.first { $0.id == id } ?? .wholeWheatOriginal
    }
}

/// Live observable theme store persisted to `UserDefaults` so switching palettes in Settings
/// immediately updates every card, header, stamp, sheet, and the 3D globe across the app.
@Observable
final class RoastThemeStore {
    static let shared = RoastThemeStore()

    private static let defaultsKey = "roastgoat.selectedPaletteID"

    var activePalette: RoastColorScheme {
        didSet {
            UserDefaults.standard.set(activePalette.id, forKey: Self.defaultsKey)
        }
    }

    private init() {
        let savedID = UserDefaults.standard.string(forKey: Self.defaultsKey) ?? RoastColorScheme.wholeWheatOriginal.id
        self.activePalette = RoastColorScheme.palette(forID: savedID)
    }

    func select(_ palette: RoastColorScheme) {
        guard palette.id != activePalette.id else { return }
        activePalette = palette
    }
}

/// Dynamic palette facade that delegates to the currently active `RoastColorScheme`.
enum RoastPalette {
    private static var current: RoastColorScheme { RoastThemeStore.shared.activePalette }

    // MARK: - Core 5 Swatches
    static var milkyCoffee: Color { current.milkyCoffee }
    static var roastedPeach: Color { current.roastedPeach }
    static var wholeWheat: Color { current.wholeWheat }
    static var eucalyptus: Color { current.eucalyptus }
    static var cream: Color { current.cream }

    // MARK: - Editorial Inks
    static var darkInk: Color { current.darkInk }
    static var lightInk: Color { current.lightInk }
    static var softLinen: Color { current.softLinen }
    static var wholeWheatDeep: Color { current.wholeWheatDeep }
    static var eucalyptusPressed: Color { current.eucalyptusPressed }
    static var onMilkyCoffeeInk: Color { current.onMilkyCoffeeInk }
    static var onEucalyptusInk: Color { current.onEucalyptusInk }
    static var tabFill: Color { current.tabFill }
    static var unchartedTabFill: Color { current.unchartedTabFill }

    // MARK: - Globe Ocean
    static var globeOceanLight: Color { current.globeOceanLight }
    static var globeOceanMid: Color { current.globeOceanMid }
    static var globeOceanDeep: Color { current.globeOceanDeep }

    // MARK: - Semantic Mapping
    static var primaryAccent: Color { eucalyptus }
    static var primaryAccentPressed: Color { eucalyptusPressed }
    static var onPrimaryAccent: Color { current.onEucalyptusInk }

    static var cardsBackground: Color { wholeWheat }
    static var homeBackground: Color { wholeWheat }
    static var onCardsCanvas: Color { darkInk }

    static var cardSurface: Color { softLinen }
    static var inputSurface: Color { current.inputSurface }

    static var primaryText: Color { darkInk }
    static var secondaryText: Color { darkInk.opacity(0.76) }
    static var placeholderText: Color { darkInk.opacity(0.46) }

    static var cardBorder: Color { darkInk.opacity(0.18) }
    static var innerFrameRule: Color { darkInk.opacity(0.11) }
    static var hairlineSeparator: Color { darkInk.opacity(0.16) }

    static var cardsCanvasGradient: LinearGradient {
        LinearGradient(
            colors: [wholeWheat, wholeWheatDeep],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var homeCanvasGradient: LinearGradient {
        LinearGradient(
            colors: [wholeWheat, wholeWheatDeep],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// Adaptive card swatch that pairs each of the 4 deck card colors
/// with its ideal ink & subtle border tones for the active color palette.
struct RoastCardSwatch {
    enum Kind: Equatable {
        case milkyCoffee
        case roastedPeach
        case eucalyptus
        case cream
        case linen
    }

    let kind: Kind
    let background: Color
    let backgroundDeep: Color
    let insetSurface: Color
    let primaryInk: Color
    let secondaryInk: Color
    let accentInk: Color
    let border: Color
    let innerRule: Color
    let usesLightInk: Bool

    static var milkyCoffee: RoastCardSwatch {
        let p = RoastThemeStore.shared.activePalette
        let ink = p.milkyCoffeeUsesLightInk ? p.lightInk : p.darkInk
        return RoastCardSwatch(
            kind: .milkyCoffee,
            background: p.milkyCoffee,
            backgroundDeep: p.milkyCoffeeDeep,
            insetSurface: p.milkyCoffeeInset,
            primaryInk: ink,
            secondaryInk: ink.opacity(0.76),
            accentInk: p.milkyCoffeeUsesLightInk ? p.cream : p.darkInk.opacity(0.72),
            border: ink.opacity(p.milkyCoffeeUsesLightInk ? 0.28 : 0.20),
            innerRule: ink.opacity(p.milkyCoffeeUsesLightInk ? 0.16 : 0.12),
            usesLightInk: p.milkyCoffeeUsesLightInk
        )
    }

    static var roastedPeach: RoastCardSwatch {
        let p = RoastThemeStore.shared.activePalette
        let ink = p.roastedPeachUsesLightInk ? p.lightInk : p.darkInk
        return RoastCardSwatch(
            kind: .roastedPeach,
            background: p.roastedPeach,
            backgroundDeep: p.roastedPeachDeep,
            insetSurface: p.roastedPeachInset,
            primaryInk: ink,
            secondaryInk: ink.opacity(p.roastedPeachUsesLightInk ? 0.80 : 0.72),
            accentInk: p.roastedPeachAccentInk,
            border: ink.opacity(p.roastedPeachUsesLightInk ? 0.28 : 0.20),
            innerRule: ink.opacity(p.roastedPeachUsesLightInk ? 0.16 : 0.12),
            usesLightInk: p.roastedPeachUsesLightInk
        )
    }

    static var eucalyptus: RoastCardSwatch {
        let p = RoastThemeStore.shared.activePalette
        let ink = p.eucalyptusPrimaryInk
        return RoastCardSwatch(
            kind: .eucalyptus,
            background: p.eucalyptus,
            backgroundDeep: p.eucalyptusDeep,
            insetSurface: p.eucalyptusInset,
            primaryInk: ink,
            secondaryInk: ink.opacity(p.eucalyptusUsesLightInk ? 0.80 : 0.74),
            accentInk: p.eucalyptusAccentInk,
            border: ink.opacity(p.eucalyptusUsesLightInk ? 0.28 : 0.20),
            innerRule: ink.opacity(p.eucalyptusUsesLightInk ? 0.16 : 0.12),
            usesLightInk: p.eucalyptusUsesLightInk
        )
    }

    static var cream: RoastCardSwatch {
        let p = RoastThemeStore.shared.activePalette
        return RoastCardSwatch(
            kind: .cream,
            background: p.cream,
            backgroundDeep: p.creamDeep,
            insetSurface: p.creamInset,
            primaryInk: p.darkInk,
            secondaryInk: p.darkInk.opacity(0.72),
            accentInk: p.creamAccentInk,
            border: p.darkInk.opacity(0.18),
            innerRule: p.darkInk.opacity(0.11),
            usesLightInk: false
        )
    }

    static var linen: RoastCardSwatch {
        let p = RoastThemeStore.shared.activePalette
        return RoastCardSwatch(
            kind: .linen,
            background: p.softLinen,
            backgroundDeep: p.softLinenDeep,
            insetSurface: p.softLinenInset,
            primaryInk: p.darkInk,
            secondaryInk: p.darkInk.opacity(0.72),
            accentInk: p.milkyCoffeeUsesLightInk ? p.milkyCoffee : p.darkInk.opacity(0.62),
            border: p.darkInk.opacity(0.18),
            innerRule: p.darkInk.opacity(0.11),
            usesLightInk: false
        )
    }

    static var deckSwatches: [RoastCardSwatch] {
        [
            .milkyCoffee,
            .roastedPeach,
            .eucalyptus,
            .cream,
        ]
    }

    static func forSeed(_ seed: UUID) -> RoastCardSwatch {
        let bytes = withUnsafeBytes(of: seed.uuid) { Array($0) }
        let hash = bytes.reduce(0) { ($0 &* 31) &+ Int($1) }
        return deckSwatches[abs(hash) % deckSwatches.count]
    }
}

/// Space Mono + Work Sans typography pairing.
enum RoastTypography {
    static func spaceMono(_ size: CGFloat, bold: Bool = false, italic: Bool = false) -> Font {
        let name: String
        switch (bold, italic) {
        case (false, false): name = "SpaceMono-Regular"
        case (true, false): name = "SpaceMono-Bold"
        case (false, true): name = "SpaceMono-Italic"
        case (true, true): name = "SpaceMono-BoldItalic"
        }
        return .custom(name, size: size)
    }

    static func workSans(_ size: CGFloat, weight: Font.Weight = .regular, italic: Bool = false) -> Font {
        if italic {
            return .custom("WorkSans-Italic", size: size).weight(weight)
        }
        return .custom("Work Sans", size: size).weight(weight)
    }

    static func cardTitle(_ size: CGFloat = 20) -> Font {
        spaceMono(size, bold: true)
    }

    static func sectionHeading(_ size: CGFloat = 11) -> Font {
        spaceMono(size, bold: true)
    }

    static func specLabel(_ size: CGFloat = 10.5) -> Font {
        spaceMono(size, bold: false)
    }

    static func specValue(_ size: CGFloat = 14.5) -> Font {
        workSans(size, weight: .medium)
    }

    static func body(_ size: CGFloat = 15, weight: Font.Weight = .regular) -> Font {
        workSans(size, weight: weight)
    }

    static func metricValue(_ size: CGFloat = 15) -> Font {
        spaceMono(size, bold: true)
    }

    static func madLibsProse(_ size: CGFloat = 15.5) -> Font {
        workSans(size, weight: .regular)
    }

    static func madLibsFill(_ size: CGFloat = 15) -> Font {
        spaceMono(size, bold: true, italic: true)
    }

    static func madLibsHint(_ size: CGFloat = 9) -> Font {
        spaceMono(size, italic: true)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

/// Subtle deterministic grain overlay drawn via SwiftUI `Canvas`
/// (clean, understated, never noisy).
struct PaperGrainOverlay: View {
    var intensity: Double = 0.055
    var seed: UInt64 = 42

    var body: some View {
        let ink = RoastPalette.darkInk
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let area = size.width * size.height
            let speckCount = min(max(Int(area / 320), 160), 1100)
            var state = seed &+ 0x9E3779B97F4A7C15

            for i in 0..<speckCount {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let rx = Double((state >> 33) & 0xFFFF) / 65535.0
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let ry = Double((state >> 33) & 0xFFFF) / 65535.0

                let x = rx * size.width
                let y = ry * size.height
                let isLight = (i % 3 == 0)
                let radius: CGFloat = (i % 5 == 0) ? 1.25 : 0.85

                if i % 17 == 0 {
                    var fiber = Path()
                    fiber.move(to: CGPoint(x: x, y: y))
                    fiber.addLine(to: CGPoint(x: x + (isLight ? 4.5 : -3.5), y: y + 1.8))
                    context.stroke(
                        fiber,
                        with: .color((isLight ? Color.white : ink).opacity(intensity * 0.85)),
                        lineWidth: 0.6
                    )
                } else {
                    let rect = CGRect(x: x, y: y, width: radius, height: radius)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color((isLight ? Color.white : ink).opacity(intensity))
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .drawingGroup()
    }
}

/// Full-screen textured Whole Wheat background canvas.
struct PassportPaperBackground: View {
    var body: some View {
        ZStack {
            RoastPalette.cardsCanvasGradient
            PaperGrainOverlay(intensity: 0.06, seed: 109)
        }
        .ignoresSafeArea()
    }
}

/// Subtle perforated ticket divider reminiscent of specialty coffee bag tasting cards.
struct DottedRule: View {
    var color: Color = RoastPalette.hairlineSeparator

    var body: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: geo.size.width, y: 0.5))
            }
            .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
            .foregroundStyle(color)
        }
        .frame(height: 1)
    }
}

/// Clean letterpress tasting card container with subtle paper grain + stitched inner border.
struct LetterpressCardModifier: ViewModifier {
    var swatch: RoastCardSwatch = .linen
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    LinearGradient(
                        colors: [swatch.background, swatch.backgroundDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    PaperGrainOverlay(intensity: swatch.usesLightInk ? 0.075 : 0.055, seed: 317)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(swatch.border, lineWidth: 1.1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: max(cornerRadius - 5, 8), style: .continuous)
                    .strokeBorder(
                        swatch.innerRule,
                        style: StrokeStyle(lineWidth: 0.85, dash: [5, 3])
                    )
                    .padding(5)
            )
    }
}

extension View {
    func letterpressCard(swatch: RoastCardSwatch = .linen, cornerRadius: CGFloat = 18) -> some View {
        modifier(LetterpressCardModifier(swatch: swatch, cornerRadius: cornerRadius))
    }
}

/// Custom stationery header bar rendered without iOS Liquid Glass toolbar bubbles.
/// Set `showDrawerHandle: true` for compact half-height drawers (Filters, Options, Origin Picker).
struct PassportSheetHeader<Leading: View, Trailing: View>: View {
    let title: String
    var showDrawerHandle: Bool = false
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        VStack(spacing: 0) {
            if showDrawerHandle {
                RoundedRectangle(cornerRadius: 2)
                    .fill(RoastPalette.darkInk.opacity(0.28))
                    .frame(width: 34, height: 3.5)
                    .padding(.top, 9)
                    .padding(.bottom, 2)
            }

            ZStack {
                PassportNavTitle(title: title)

                HStack {
                    leading
                    Spacer()
                    trailing
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            DottedRule(color: RoastPalette.darkInk.opacity(0.20))
                .padding(.horizontal, 16)
        }
    }
}

extension View {
    /// Replaces default Apple bubbly sheet corners with crisp 12pt stationery drawer chrome.
    func roastDrawerPresentation(detents: Set<PresentationDetent>) -> some View {
        self
            .presentationDetents(detents)
            .presentationCornerRadius(12)
            .presentationDragIndicator(.hidden)
            .presentationBackground(RoastPalette.wholeWheat)
    }
}

/// Tactile stamped navigation title view in Space Mono (replaces default SF Pro `navigationTitle`).
struct PassportNavTitle: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(RoastTypography.spaceMono(13, bold: true))
            .tracking(1.6)
            .foregroundStyle(RoastPalette.darkInk)
    }
}

/// Tactile stamped toolbar text button in Space Mono (replaces default SF Pro toolbar labels).
struct PassportToolbarButton: View {
    let title: String
    var prominent: Bool = false
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        let prominentInk = RoastPalette.onEucalyptusInk
        Button(action: action) {
            Text(title.uppercased())
                .font(RoastTypography.spaceMono(11.5, bold: prominent))
                .tracking(0.9)
                .foregroundStyle(
                    disabled
                        ? RoastPalette.placeholderText
                        : (prominent ? prominentInk : RoastPalette.darkInk)
                )
                .padding(.horizontal, prominent ? 10 : 4)
                .padding(.vertical, prominent ? 5 : 4)
                .background {
                    if prominent {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(disabled ? RoastPalette.darkInk.opacity(0.08) : RoastPalette.eucalyptus)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(prominentInk.opacity(0.28), lineWidth: 0.9)
                            )
                    }
                }
        }
        .disabled(disabled)
        .buttonStyle(.plain)
    }
}

/// Primary CTA button style (adaptive stitched stamp button + Space Mono Bold label).
struct RoastPrimaryButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 10

    func makeBody(configuration: Configuration) -> some View {
        let fg = RoastPalette.onEucalyptusInk
        configuration.label
            .font(RoastTypography.spaceMono(12.5, bold: true))
            .tracking(0.8)
            .foregroundStyle(fg)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(configuration.isPressed ? RoastPalette.primaryAccentPressed : RoastPalette.eucalyptus)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(fg.opacity(0.32), lineWidth: 1.0)
            )
            .overlay(
                RoundedRectangle(cornerRadius: max(cornerRadius - 3, 4), style: .continuous)
                    .strokeBorder(
                        fg.opacity(0.22),
                        style: StrokeStyle(lineWidth: 0.75, dash: [3, 2.5])
                    )
                    .padding(3)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Circular ink-stamp CTA button (`Milky Coffee` slot with adaptive contrasting ink & inner postmark ring).
struct RoastCircleAccentButtonStyle: ButtonStyle {
    var size: CGFloat = 38

    func makeBody(configuration: Configuration) -> some View {
        let fg = RoastPalette.onMilkyCoffeeInk
        configuration.label
            .foregroundStyle(fg)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(configuration.isPressed ? RoastPalette.milkyCoffee.opacity(0.82) : RoastPalette.milkyCoffee)
            )
            .overlay(
                Circle()
                    .strokeBorder(
                        fg.opacity(0.42),
                        style: StrokeStyle(lineWidth: 0.9, dash: [3, 2.2])
                    )
                    .padding(3)
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Rating stamp colors guaranteed to ALWAYS contrast against the underlying card swatch
/// across every pastel, natural, and saturated color palette.
enum RoastCardTheme {
    static func ratingColors(for tier: RatingTier, on swatch: RoastCardSwatch? = nil) -> (background: Color, foreground: Color) {
        let p = RoastThemeStore.shared.activePalette
        let cardKind = swatch?.kind ?? .linen
        switch tier {
        case .woat:
            return (p.darkInk, p.lightInk)
        case .nope:
            if cardKind == .roastedPeach {
                return (p.milkyCoffee, p.onMilkyCoffeeInk)
            }
            return (p.roastedPeach, p.roastedPeachUsesLightInk ? p.lightInk : p.darkInk)
        case .mid:
            if cardKind == .cream {
                return (p.milkyCoffee, p.onMilkyCoffeeInk)
            }
            return (p.cream, p.darkInk)
        case .dope:
            if cardKind == .eucalyptus {
                return (p.milkyCoffee, p.onMilkyCoffeeInk)
            }
            return (p.eucalyptus, p.eucalyptusUsesLightInk ? p.lightInk : p.eucalyptusAccentInk)
        case .goat:
            if cardKind == .milkyCoffee && p.milkyCoffeeUsesLightInk {
                return (p.lightInk, p.darkInk)
            }
            return (p.darkInk, p.cream)
        }
    }

    static func ratingBackground(for tier: RatingTier, on swatch: RoastCardSwatch? = nil) -> Color {
        ratingColors(for: tier, on: swatch).background
    }

    static func ratingForeground(for tier: RatingTier, on swatch: RoastCardSwatch? = nil) -> Color {
        ratingColors(for: tier, on: swatch).foreground
    }
}
