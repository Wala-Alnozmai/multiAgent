// SharedUI: Reusable button components
// Traces To: FR-004, FR-005, FR-010, FR-011, UI-002, UI-006, UI-007, UI-014, NFR-008

import SwiftUI

// MARK: - Scale press animation (shared ButtonStyle)

/// Applies a subtle scale effect on press without altering colors or backgrounds.
struct PGScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Primary CTA button (Home screen, 56pt tall)

/// Screenshot-matching full-width CTA with accent background, leading icon, and trailing chevron.
struct PGCTAButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: PGTheme.Spacing.md) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 26)
                Text(title)
                    .font(PGTheme.Font.ctaLabel)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .opacity(0.55)
            }
            .foregroundStyle(PGTheme.Color.textPrimary)
            .padding(.horizontal, PGTheme.Spacing.md)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                    .fill(PGTheme.Color.accent)
            )
        }
        .buttonStyle(PGScaleButtonStyle())
    }
}

// MARK: - Diagnostic option button (stacked blue answer)

/// Screenshot-matching rounded blue button for symptom/option selection in diagnostic flows.
struct PGOptionButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    init(title: String, isSelected: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(PGTheme.Font.optionLabel)
                .foregroundStyle(PGTheme.Color.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, PGTheme.Spacing.md)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .background(
                    RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                        .fill(isSelected ? PGTheme.Color.accent : PGTheme.Color.optionBlue)
                )
        }
        .buttonStyle(PGScaleButtonStyle())
    }
}

// MARK: - Fallback / secondary button (gray, outlined)

/// Screenshot-matching gray button for "not sure" / fallback paths in diagnostic flows.
struct PGFallbackButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(PGTheme.Font.optionLabel)
                .foregroundStyle(PGTheme.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, PGTheme.Spacing.md)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .background(
                    RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                        .fill(PGTheme.Color.fallbackGray)
                        .overlay(
                            RoundedRectangle(cornerRadius: PGTheme.Radius.button)
                                .strokeBorder(PGTheme.Color.separator, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(PGScaleButtonStyle())
    }
}
