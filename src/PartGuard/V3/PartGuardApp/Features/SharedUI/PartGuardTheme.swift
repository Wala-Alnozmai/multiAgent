// SharedUI: Central design token layer
// Traces To: FR-002, FR-003, FR-017, FR-018, FR-019, NFR-001, NFR-002, NFR-003, NFR-004

import SwiftUI

/// Single source of truth for PartGuard dark-theme visual tokens.
/// All screens and components reference these constants; no inline hex values elsewhere.
enum PGTheme {

    // MARK: - Colors (screenshot-derived dark palette)

    enum Color {
        /// Primary near-black background
        static let background    = SwiftUI.Color(red: 0.07, green: 0.07, blue: 0.09)
        /// Slightly elevated surface for cards, inputs, and grouped sections
        static let surface       = SwiftUI.Color(red: 0.13, green: 0.13, blue: 0.16)
        /// Separator and stroke color
        static let separator     = SwiftUI.Color(white: 0.22)
        /// Primary blue accent — CTA buttons and active indicators
        static let accent        = SwiftUI.Color(red: 0.22, green: 0.50, blue: 1.00)
        /// Slightly softer blue for stacked diagnostic option buttons
        static let optionBlue    = SwiftUI.Color(red: 0.20, green: 0.45, blue: 0.90)
        /// Dark gray for fallback / secondary action buttons
        static let fallbackGray  = SwiftUI.Color(red: 0.25, green: 0.25, blue: 0.28)
        /// Primary text (white)
        static let textPrimary   = SwiftUI.Color.white
        /// Muted / secondary text
        static let textSecondary = SwiftUI.Color(white: 0.58)
        /// Score badge fill (same blue family as accent)
        static let scoreBadge    = SwiftUI.Color(red: 0.22, green: 0.50, blue: 1.00)
        /// Tab bar background
        static let tabBar        = SwiftUI.Color(red: 0.10, green: 0.10, blue: 0.12)
    }

    // MARK: - Typography

    enum Font {
        static let logoTitle    = SwiftUI.Font.system(size: 28, weight: .bold, design: .rounded)
        static let screenTitle  = SwiftUI.Font.system(size: 22, weight: .bold)
        static let questionText = SwiftUI.Font.system(size: 20, weight: .semibold)
        static let ctaLabel     = SwiftUI.Font.system(size: 17, weight: .semibold)
        static let optionLabel  = SwiftUI.Font.system(size: 16, weight: .medium)
        static let codeTitle    = SwiftUI.Font.system(size: 15, weight: .semibold, design: .monospaced)
        static let codeSubtitle = SwiftUI.Font.system(size: 14)
        static let badgeLabel   = SwiftUI.Font.system(size: 11, weight: .bold)
        static let settingsBody = SwiftUI.Font.system(size: 15)
        static let muted        = SwiftUI.Font.system(size: 13)
    }

    // MARK: - Spacing

    enum Spacing {
        static let xs:  CGFloat = 4
        static let sm:  CGFloat = 8
        static let md:  CGFloat = 16
        static let lg:  CGFloat = 24
        static let xl:  CGFloat = 32
        static let xxl: CGFloat = 48
    }

    // MARK: - Corner radii

    enum Radius {
        static let button:  CGFloat = 14
        static let card:    CGFloat = 18
        static let badge:   CGFloat = 8
        static let tabPill: CGFloat = 20
    }

    /// Minimum tap target dimension per accessibility guidelines.
    static let minTapTarget: CGFloat = 44
}
