// Feature: Root App Shell + Home Screen
// Traces To: FR-001, FR-007, FR-008, UI-001, UI-002, UI-003, NFR-001, NFR-002, NFR-004
// AI-SC Compliance:
//   AI-SC-001: Renders only existing local environment state and static bundled UI.
//   AI-SC-003: CTA mappings route to existing deterministic destinations; no new workflows.

import SwiftUI

// MARK: - Root App Shell (replaces the old two-tab generic TabView)

/// Custom 3-tab root shell: Home, My Garage, Settings.
/// Owns tab selection state and a NavigationPath for the home tab stack.
/// All existing feature destinations remain reachable; only the presentation shell changed.
struct RootNavigationView: View {
    @State private var selectedTab: RootTab = .home
    @State private var homePath = NavigationPath()

    var body: some View {
        tabContent
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PGTabBar(selectedTab: $selectedTab)
            }
            .preferredColorScheme(.dark)
            .ignoresSafeArea(.keyboard)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .home:
            NavigationStack(path: $homePath) {
                HomeView(path: $homePath)
                    .navigationDestination(for: HomeDestination.self) { dest in
                        switch dest {
                        case .ingestion(let workflow):
                            IngestionView(workflow: workflow)
                        case .diagnostic(let mode):
                            DiagnosticLookupView(entryMode: mode)
                        }
                    }
            }
        case .garage:
            GarageView()
        case .settings:
            SettingsView()
        }
    }
}

// MARK: - Navigation destination types (internal to home tab stack)

/// Maps each Home CTA to an existing feature destination.
private enum HomeDestination: Hashable {
    case ingestion(WorkflowType)
    case diagnostic(DiagnosticEntryMode)
}

// MARK: - Home View

/// Screenshot-matching dark home screen: logo card + four vertically stacked CTA buttons.
/// Each CTA routes to an existing feature without introducing new workflows.
struct HomeView: View {
    @Binding var path: NavigationPath

    var body: some View {
        ZStack {
            PGScreenBackground()
            VStack(spacing: 0) {
                Spacer()
                PGLogoCard()
                    .padding(.bottom, PGTheme.Spacing.xl)
                ctaStack
                    .padding(.horizontal, PGTheme.Spacing.md)
                Spacer()
                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    // Four CTA buttons in screenshot-required order (FR-002, UI-001)
    // Routing: 2 WorkflowType + 2 DiagnosticEntryMode = exactly 4 destinations (FR-005)
    private var ctaStack: some View {
        VStack(spacing: 10) {
            PGCTAButton(
                title: "Scan Receipt",
                systemImage: "doc.viewfinder"
            ) {
                path.append(HomeDestination.ingestion(.receiptVerification))
            }
            PGCTAButton(
                title: "Import Photo",
                systemImage: "photo.on.rectangle"
            ) {
                path.append(HomeDestination.ingestion(.estimateSupport))
            }
            PGCTAButton(
                title: "Import Repair PDF",
                systemImage: "doc.fill"
            ) {
                path.append(HomeDestination.diagnostic(.code))
            }
            PGCTAButton(
                title: "Estimate Repair",
                systemImage: "wrench.and.screwdriver.fill"
            ) {
                path.append(HomeDestination.diagnostic(.symptom))
            }
        }
    }
}

// MARK: - Logo card

private struct PGLogoCard: View {
    var body: some View {
        VStack(spacing: PGTheme.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(PGTheme.Color.accent.opacity(0.14))
                    .frame(width: 86, height: 86)
                Image(systemName: "shield.checkered")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(PGTheme.Color.accent)
            }
            Text("PartGuard")
                .font(PGTheme.Font.logoTitle)
                .foregroundStyle(PGTheme.Color.textPrimary)
            Text("Vehicle Parts & Diagnostic Reference")
                .font(PGTheme.Font.muted)
                .foregroundStyle(PGTheme.Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(PGTheme.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                .fill(PGTheme.Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: PGTheme.Radius.card)
                        .strokeBorder(PGTheme.Color.separator, lineWidth: 1)
                )
        )
        .padding(.horizontal, PGTheme.Spacing.xl)
    }
}
