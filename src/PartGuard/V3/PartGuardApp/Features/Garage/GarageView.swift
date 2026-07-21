// Feature: My Garage — presentation-only shell
// Traces To: FR-001, FR-007, FR-008, FR-017, FR-020, UI-003, UI-012, DHP-003
// AI-SC Compliance: No vehicle persistence, no new data schemas, no mutation logic.
//   This view is intentionally read-only; no garage model or entity is introduced.

import SwiftUI

struct GarageView: View {
    var body: some View {
        ZStack {
            PGScreenBackground()
            VStack(spacing: PGTheme.Spacing.lg) {
                Spacer()
                // Decorative icon
                ZStack {
                    Circle()
                        .fill(PGTheme.Color.accent.opacity(0.12))
                        .frame(width: 100, height: 100)
                    Image(systemName: "car.2.fill")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundStyle(PGTheme.Color.accent.opacity(0.60))
                }
                // Placeholder copy
                VStack(spacing: PGTheme.Spacing.sm) {
                    Text("My Garage")
                        .font(PGTheme.Font.screenTitle)
                        .foregroundStyle(PGTheme.Color.textPrimary)
                    Text("Vehicle management coming soon.")
                        .font(PGTheme.Font.muted)
                        .foregroundStyle(PGTheme.Color.textSecondary)
                        .multilineTextAlignment(.center)
                }
                Spacer()
                Spacer()
            }
            .padding(.horizontal, PGTheme.Spacing.xl)
        }
    }
}
