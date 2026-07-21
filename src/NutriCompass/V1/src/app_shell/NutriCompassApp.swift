import SwiftUI

@main
struct NutriCompassApp: App {
    @StateObject private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootTabView(environment: environment)
        }
    }
}
