import SwiftUI
import AppKit

@main
struct PicSplitApp: App {
    @State private var model = AppViewModel()

    var body: some Scene {
        Window("PicSplit", id: "main") {
            ContentView()
                .environment(model)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandGroup(after: .newItem) {
                Button("打开图片...") { openImageFile() }
                    .keyboardShortcut("o", modifiers: .command)

                Divider()

                // TODO: Task 14 — uncomment when saveProject/saveProjectAs/loadProject/ProjectFileService are implemented
                // Button("打开项目...") { openProjectFile() }
                // Button("保存") { model.saveProject() }
                //     .keyboardShortcut("s", modifiers: .command)
                // Button("另存为...") { model.saveProjectAs() }
                //     .keyboardShortcut("s", modifiers: [.command, .shift])
            }

            CommandGroup(after: .saveItem) {
                Button("导出选区...") {
                    Task { await model.exportSelections() }
                }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(model.selections.isEmpty)
            }

            CommandMenu("视图") {
                Button("切换网格") { model.showGrid.toggle() }
                    .keyboardShortcut("g", modifiers: .command)

                Divider()

                Button("实际大小") { model.zoomScale = 1.0 }
                    .keyboardShortcut("0", modifiers: .command)

                Button("放大") { model.zoomScale = min(10, model.zoomScale * 1.25) }
                    .keyboardShortcut("=", modifiers: .command)

                Button("缩小") { model.zoomScale = max(0.1, model.zoomScale / 1.25) }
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

    // TODO: Task 14 — uncomment when ProjectFileService and loadProject are implemented
    // private func openProjectFile() {
    //     let panel = NSOpenPanel()
    //     panel.allowedContentTypes = [ProjectFileService.utType]
    //     panel.allowsMultipleSelection = false
    //     guard panel.runModal() == .OK, let url = panel.url else { return }
    //     model.loadProject(from: url)
    // }
}
