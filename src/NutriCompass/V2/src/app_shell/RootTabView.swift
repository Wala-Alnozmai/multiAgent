import SwiftUI

struct RootTabView: View {
    @ObservedObject var environment: AppEnvironment

    var body: some View {
        TabView {
            DiscoveryView(environment: environment)
                .tabItem {
                    Label("Home", systemImage: "house")
                }

            PersonalLibraryView(environment: environment)
                .tabItem {
                    Label("Library", systemImage: "books.vertical")
                }

            AnalysisView(environment: environment)
                .tabItem {
                    Label("Analysis", systemImage: "waveform.path.ecg.text")
                }
        }
    }
}
