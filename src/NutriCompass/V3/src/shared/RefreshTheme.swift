import SwiftUI

enum RefreshTheme {
    static let backgroundTop = Color(red: 0.02, green: 0.06, blue: 0.16)
    static let backgroundBottom = Color(red: 0.01, green: 0.01, blue: 0.07)
    static let panel = Color.white.opacity(0.09)
    static let panelStrong = Color(red: 0.10, green: 0.16, blue: 0.30).opacity(0.72)
    static let stroke = Color(red: 0.30, green: 0.69, blue: 1.00).opacity(0.32)
    static let glow = Color(red: 0.22, green: 0.72, blue: 1.00)
    static let accent = Color(red: 0.37, green: 0.84, blue: 1.00)
    static let accentSecondary = Color(red: 0.45, green: 0.52, blue: 1.00)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.72)
    static let textMuted = Color.white.opacity(0.55)
    static let success = Color(red: 0.48, green: 0.94, blue: 0.78)
    static let warning = Color(red: 1.00, green: 0.76, blue: 0.41)

    static let screenPadding: CGFloat = 20
    static let cardRadius: CGFloat = 24
    static let controlRadius: CGFloat = 18
}

struct RefreshScreen<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let title: String
    let subtitle: String?
    let content: Content

    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [RefreshTheme.backgroundTop, RefreshTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(RefreshTheme.glow.opacity(0.15))
                .frame(width: 260, height: 260)
                .blur(radius: 22)
                .offset(x: 130, y: -240)

            Circle()
                .fill(RefreshTheme.accentSecondary.opacity(0.10))
                .frame(width: 320, height: 320)
                .blur(radius: 28)
                .offset(x: -160, y: 220)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(RefreshTheme.textPrimary)

                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(RefreshTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.top, 8)

                    content
                }
                .padding(.horizontal, RefreshTheme.screenPadding)
                .padding(.vertical, 20)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: reduceMotion)
    }
}

struct RefreshCard<Content: View>: View {
    let padding: CGFloat
    let content: Content

    init(padding: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: RefreshTheme.cardRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: RefreshTheme.cardRadius, style: .continuous)
                        .fill(RefreshTheme.panel)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: RefreshTheme.cardRadius, style: .continuous)
                        .stroke(RefreshTheme.stroke, lineWidth: 1)
                )
        )
        .shadow(color: RefreshTheme.glow.opacity(0.12), radius: 18, x: 0, y: 8)
    }
}

struct RefreshSectionHeader: View {
    let title: String
    let caption: String?
    let actionTitle: String?
    let action: (() -> Void)?

    init(title: String, caption: String? = nil, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.caption = caption
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(RefreshTheme.textPrimary)

                if let caption, !caption.isEmpty {
                    Text(caption)
                        .font(.footnote)
                        .foregroundStyle(RefreshTheme.textMuted)
                }
            }

            Spacer(minLength: 12)

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(RefreshSecondaryButtonStyle())
            }
        }
    }
}

struct RefreshPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.black.opacity(0.82))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: RefreshTheme.controlRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [RefreshTheme.accent, RefreshTheme.accentSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: RefreshTheme.controlRadius, style: .continuous)
                    .stroke(Color.white.opacity(configuration.isPressed ? 0.65 : 0.25), lineWidth: 1)
            )
            .shadow(color: RefreshTheme.glow.opacity(configuration.isPressed ? 0.16 : 0.26), radius: configuration.isPressed ? 10 : 18, x: 0, y: 8)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
    }
}

struct RefreshSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(RefreshTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: RefreshTheme.controlRadius, style: .continuous)
                    .fill(RefreshTheme.panelStrong.opacity(configuration.isPressed ? 0.82 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: RefreshTheme.controlRadius, style: .continuous)
                    .stroke(RefreshTheme.stroke.opacity(configuration.isPressed ? 0.72 : 1), lineWidth: 1)
            )
    }
}

struct RefreshChip: View {
    let title: String
    let isSelected: Bool
    let isInteractive: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.caption)
            Text(title)
                .font(.footnote.weight(.semibold))
        }
        .foregroundStyle(isSelected ? RefreshTheme.textPrimary : RefreshTheme.textSecondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(isSelected ? RefreshTheme.accent.opacity(0.22) : RefreshTheme.panel)
        )
        .overlay(
            Capsule()
                .stroke(isSelected ? RefreshTheme.accent.opacity(0.72) : RefreshTheme.stroke, lineWidth: 1)
        )
        .opacity(isInteractive ? 1 : 0.7)
    }
}

struct RefreshSearchField: View {
    let title: String
    @Binding var text: String
    let onSubmit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(RefreshTheme.accent)

            TextField(title, text: $text)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit(onSubmit)
                .foregroundStyle(RefreshTheme.textPrimary)

            if !text.isEmpty {
                Button {
                    text = ""
                    onSubmit()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(RefreshTheme.textMuted)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: RefreshTheme.controlRadius, style: .continuous)
                .fill(RefreshTheme.panelStrong)
        )
        .overlay(
            RoundedRectangle(cornerRadius: RefreshTheme.controlRadius, style: .continuous)
                .stroke(RefreshTheme.stroke, lineWidth: 1)
        )
    }
}

struct RefreshDisclaimerCard: View {
    let title: String
    let message: String

    var body: some View {
        RefreshCard {
            Label(title, systemImage: "info.circle.fill")
                .font(.headline)
                .foregroundStyle(RefreshTheme.warning)

            Text(message)
                .font(.footnote)
                .foregroundStyle(RefreshTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

struct RefreshStatCard: View {
    let label: String
    let value: String
    let caption: String?

    var body: some View {
        RefreshCard(padding: 16) {
            Text(label.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(RefreshTheme.textMuted)

            Text(value)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(RefreshTheme.textPrimary)

            if let caption, !caption.isEmpty {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(RefreshTheme.textSecondary)
            }
        }
    }
}

struct RefreshEmptyStateCard: View {
    let title: String
    let message: String
    let systemImage: String

    var body: some View {
        RefreshCard {
            Image(systemName: systemImage)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(RefreshTheme.accent)
            Text(title)
                .font(.headline)
                .foregroundStyle(RefreshTheme.textPrimary)
            Text(message)
                .font(.footnote)
                .foregroundStyle(RefreshTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct RefreshMetricRow: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .foregroundStyle(RefreshTheme.textPrimary)
                Spacer()
                Text(value)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(RefreshTheme.textSecondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(geometry.size.width * 0.66, 44))
                }
            }
            .frame(height: 10)
        }
    }
}