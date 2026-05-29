import SwiftUI

@main
struct PicSplitApp: App {
    var body: some Scene {
        Window("PicSplit", id: "main") {
            ContentView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1200, height: 800)
    }
}
