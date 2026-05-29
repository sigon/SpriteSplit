import SwiftUI
import AppKit

@main
struct SpriteSplitApp: App {
    @State private var model = AppViewModel()

    var body: some Scene {
        Window(L10n.windowTitle, id: "main") {
            ContentView()
                .environment(model)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandGroup(after: .newItem) {
                Button(L10n.openImage) { openImageFile() }
                    .keyboardShortcut("o", modifiers: .command)

                Divider()

                Button(L10n.openProject) { openProjectFile() }
                Button(L10n.save) { model.saveProject() }
                    .keyboardShortcut("s", modifiers: .command)
                Button(L10n.saveAs) { model.saveProjectAs() }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
            }

            CommandGroup(after: .saveItem) {
                Button(L10n.exportSelections) {
                    Task { await model.exportSelections() }
                }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(model.selections.isEmpty)
            }

            CommandMenu(L10n.viewMenu) {
                Button(L10n.toggleGrid) { model.showGrid.toggle() }
                    .keyboardShortcut("g", modifiers: .command)

                Divider()

                Button(L10n.actualSize) { model.zoomScale = 1.0 }
                    .keyboardShortcut("0", modifiers: .command)

                Button(L10n.zoomIn) { model.zoomScale = min(10, model.zoomScale * 1.25) }
                    .keyboardShortcut("=", modifiers: .command)

                Button(L10n.zoomOut) { model.zoomScale = max(0.1, model.zoomScale / 1.25) }
                    .keyboardShortcut("-", modifiers: .command)
            }
        }
    }

    private func openImageFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp, .webP, .heic]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.openImage(url: url)
    }

    private func openProjectFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [ProjectFileService.utType]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.loadProject(from: url)
    }
}
