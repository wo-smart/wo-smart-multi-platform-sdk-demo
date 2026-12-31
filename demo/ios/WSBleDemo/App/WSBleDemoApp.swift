import SwiftUI

@main
struct WSBleDemoApp: App {
    @StateObject private var controller = DemoController()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(controller)
                .onAppear {
                    #if DEBUG
                    applyScreenshotLaunchArgsIfPresent()
                    #endif
                }
        }
    }

    #if DEBUG
    private func applyScreenshotLaunchArgsIfPresent() {
        let args = ProcessInfo.processInfo.arguments
        if let langIdx = args.firstIndex(of: "-screenshotLang"), langIdx + 1 < args.count {
            let isEn = args[langIdx + 1].lowercased() == "en"
            DisplayLabels.isEnglish = isEn
            controller.ui.isEnglish = isEn
        }
        if let tabIdx = args.firstIndex(of: "-screenshotTab"), tabIdx + 1 < args.count {
            switch args[tabIdx + 1].lowercased() {
            case "device":
                controller.selectedTab = .hub
            case "health", "measure", "sport", "settings":
                controller.ui.activeCategory = .watch
                controller.selectedTab = .workspace
            case "me":
                controller.selectedTab = .me
            default:
                break
            }
        }
    }
    #endif
}
