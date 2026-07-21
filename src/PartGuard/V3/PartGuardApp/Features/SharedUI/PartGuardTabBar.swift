// SharedUI: Custom bottom tab bar and root-tab enum
// Traces To: FR-007, FR-008, FR-017, FR-019, UI-003, UI-012, NFR-003, NFR-008, NFR-011, DHP-003

import SwiftUI

// MARK: - Root tab definition

enum RootTab: String, CaseIterable, Hashable {
    case home     = "home"
    case garage   = "garage"
    case settings = "settings"

    var label: String {
        switch self {
        case .home:     return "Home"
        case .garage:   return "My Garage"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .home:     return "house.fill"
        case .garage:   return "car.2.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

// MARK: - Custom tab bar view

/// Screenshot-matching bottom tab bar with active pill highlight.
/// Placed via .safeAreaInset on the root shell; background extends behind home indicator.
struct PGTabBar: View {
    @Binding var selectedTab: RootTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(RootTab.allCases, id: \.self) { tab in
                PGTabBarItem(tab: tab, isSelected: selectedTab == tab)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedTab = tab
                        }
                    }
                    .accessibilityLabel(tab.label)
                    .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
            }
        }
        .padding(.horizontal, PGTheme.Spacing.sm)
        .padding(.top, PGTheme.Spacing.sm)
        .padding(.bottom, PGTheme.Spacing.xs)
        .background {
            PGTheme.Color.tabBar
                .ignoresSafeArea(edges: .bottom)
                .shadow(color: .black.opacity(0.50), radius: 16, y: -3)
        }
    }
}

// MARK: - Individual tab item

private struct PGTabBarItem: View {
    let tab: RootTab
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: tab.systemImage)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(
                    isSelected ? PGTheme.Color.textPrimary : PGTheme.Color.textSecondary
                )
            Text(tab.label)
                .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(
                    isSelected ? PGTheme.Color.textPrimary : PGTheme.Color.textSecondary
                )
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: PGTheme.Radius.tabPill)
                    .fill(PGTheme.Color.accent.opacity(0.20))
            }
        }
        .frame(minWidth: PGTheme.minTapTarget, minHeight: PGTheme.minTapTarget)
    }
}
