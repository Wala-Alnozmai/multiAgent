// Feature: Root Navigation + Home Screen
// Traces To: FR-001, FR-030, UI-001, UI-008, UX-001, UX-006

import SwiftUI

// MARK: - Root Navigation

struct RootNavigationView: View {
    var body: some View {
        TabView {
            NavigationStack {
                HomeView()
            }
            .tabItem {
                Label("Workflows", systemImage: "doc.text.magnifyingglass")
            }
            NavigationStack {
                DiagnosticLookupView()
            }
            .tabItem {
                Label("Diagnostic Lookup", systemImage: "stethoscope")
            }
        }
    }
}

// MARK: - Home View (UI-001, UX-001)

struct HomeView: View {
    @Environment(SessionCoordinator.self) private var coordinator

    var body: some View {
        List {
            Section {
                WorkflowCardView(
                    title: "Receipt Verification",
                    subtitle: "Verify parts and prices on a repair receipt against market data.",
                    systemImage: "checkmark.seal",
                    accentColor: .blue,
                    workflow: .receiptVerification
                )
                WorkflowCardView(
                    title: "Estimate Support",
                    subtitle: "Review an estimate alongside diagnostic references. Not a diagnosis.",
                    systemImage: "doc.questionmark",
                    accentColor: .orange,
                    workflow: .estimateSupport
                )
            } header: {
                Text("Choose a Workflow")
                    .textCase(nil)
                    .font(.headline)
            }
        }
        .navigationTitle("PartGuard")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Workflow Card

private struct WorkflowCardView: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let accentColor: Color
    let workflow: WorkflowType

    @Environment(SessionCoordinator.self) private var coordinator
    @State private var navigateToIngestion = false

    var body: some View {
        NavigationLink(destination: IngestionView(workflow: workflow)) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundStyle(accentColor)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 4)
        }
    }
}
