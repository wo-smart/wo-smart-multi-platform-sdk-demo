import SwiftUI

@main
struct WSBleDemoApp: App {
    @StateObject private var controller = DemoController()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(controller)
        }
    }
}
