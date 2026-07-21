// SharedUI: Reusable list row components
// Traces To: FR-013, FR-015, UI-008, UI-009, UI-010, UI-013, UI-015

import SwiftUI

// MARK: - Code list row (Possible Codes list)

/// Screenshot-matching row: code title, optional blue score badge, subtitle, right chevron.
/// Bind to an existing deterministic code/score value; never invent a new scoring algorithm.
struct PGCodeRow: View {
    let code: String
    let subtitle: String
    /// Optional badge text (e.g. existing numeric match score). Pass nil to omit the badge.
    let scoreBadge: String?

    init(code: String, subtitle: String, scoreBadge: String? = nil) {
        self.code = code
        self.subtitle = subtitle
        self.scoreBadge = scoreBadge
    }

    var body: some View {
        HStack(spacing: PGTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: PGTheme.Spacing.sm) {
                    Text(code)
                        .font(PGTheme.Font.codeTitle)
                        .foregroundStyle(PGTheme.Color.textPrimary)
                    if let badge = scoreBadge {
                        Text(badge)
                            .font(PGTheme.Font.badgeLabel)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: PGTheme.Radius.badge)
                                    .fill(PGTheme.Color.scoreBadge)
                            )
                    }
                }
                Text(subtitle)
                    .font(PGTheme.Font.codeSubtitle)
                    .foregroundStyle(PGTheme.Color.textSecondary)
                    .lineLimit(2)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(PGTheme.Color.textSecondary)
        }
        .padding(.horizontal, PGTheme.Spacing.md)
        .padding(.vertical, PGTheme.Spacing.sm + 2)
        .frame(minHeight: PGTheme.minTapTarget)
    }
}

// MARK: - Settings row

/// Screenshot-matching settings row: title, optional trailing value, optional disclosure chevron.
struct PGSettingsRow: View {
    let title: String
    let value: String?
    let hasDisclosure: Bool

    init(title: String, value: String? = nil, hasDisclosure: Bool = false) {
        self.title = title
        self.value = value
        self.hasDisclosure = hasDisclosure
    }

    var body: some View {
        HStack(spacing: PGTheme.Spacing.sm) {
            Text(title)
                .font(PGTheme.Font.settingsBody)
                .foregroundStyle(PGTheme.Color.textPrimary)
            Spacer()
            if let val = value {
                Text(val)
                    .font(PGTheme.Font.settingsBody)
                    .foregroundStyle(PGTheme.Color.textSecondary)
            }
            if hasDisclosure {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PGTheme.Color.textSecondary)
            }
        }
        .padding(.horizontal, PGTheme.Spacing.md)
        .padding(.vertical, PGTheme.Spacing.sm + 2)
        .frame(minHeight: PGTheme.minTapTarget)
    }
}

// MARK: - Thin separator

/// 0.5-pt dark separator with standard leading inset; use between list rows.
struct PGDivider: View {
    var body: some View {
        Rectangle()
            .fill(PGTheme.Color.separator)
            .frame(maxWidth: .infinity, minHeight: 0.5, maxHeight: 0.5)
            .padding(.leading, PGTheme.Spacing.md)
    }
}
