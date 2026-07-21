// App Entry Point
// Traces To: FR-001, NFR-001, UI-001, DD-001

import SwiftUI

@main
struct PartGuardApp: App {

    @State private var env = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            if env.isReady {
                RootNavigationView()
                    .environment(env)
                    .environment(env.sessionCoordinator)
                    .environment(env.directLookupCoordinator)
            } else if let error = env.startupError {
                StartupErrorView(message: error)
            } else {
                BootstrapView()
                    .task { await env.bootstrap() }
            }
        }
    }
}

// MARK: - Bootstrap / Error views

private struct BootstrapView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading PartGuard…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct StartupErrorView: View {
    let message: String
    var body: some View {
        ContentUnavailableView(
            "Startup Failed",
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
    }
}
