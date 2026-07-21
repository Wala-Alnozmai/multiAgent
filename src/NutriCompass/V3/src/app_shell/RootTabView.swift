import SwiftUI

struct RootTabView: View {
    @ObservedObject var environment: AppEnvironment

    var body: some View {
        TabView {
            DiscoveryView(environment: environment)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            PersonalLibraryView(environment: environment)
                .tabItem {
                    Label("Library", systemImage: "books.vertical.fill")
                }

            AnalysisView(environment: environment)
                .tabItem {
                    Label("Analysis", systemImage: "waveform.path.ecg.text")
                }
        }
        .tint(RefreshTheme.accent)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarBackground(Color.clear, for: .tabBar)
    }
}
