// SharedUI: Dark screen background and chrome
// Traces To: FR-002, FR-003, FR-019, UI-001, UI-004, UI-005, NFR-001, DHP-002

import SwiftUI

// MARK: - Full-screen dark background

/// Renders the PartGuard dark-textured background with a subtle radial vignette.
/// Use as the lowest Z-layer inside any screen's ZStack.
struct PGScreenBackground: View {
    var body: some View {
        ZStack {
            PGTheme.Color.background
                .ignoresSafeArea()
            // Subtle radial vignette for depth (no remote assets required)
            RadialGradient(
                colors: [.clear, Color.black.opacity(0.38)],
                center: .center,
                startRadius: 160,
                endRadius: 520
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Thin ruled divider (screen-chrome variant)

/// Horizontal 0.5-pt dark separator; use between content blocks.
struct PGScreenDivider: View {
    var body: some View {
        Rectangle()
            .fill(PGTheme.Color.separator)
            .frame(maxWidth: .infinity, minHeight: 0.5, maxHeight: 0.5)
    }
}
