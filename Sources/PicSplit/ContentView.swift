import SwiftUI

struct ContentView: View {
    @State private var model = AppViewModel()

    var body: some View {
        NavigationSplitView {
            SelectionPanel()
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        } detail: {
            WorkspaceView()
        }
        .environment(model)
        .navigationTitle(model.sourceFileName.isEmpty ? "PicSplit" : model.sourceFileName)
        .toolbar { toolbarContent }
        .onKeyPress(.delete) {
            model.deleteSelection()
            return .handled
        }
        .onKeyPress(keys: [KeyEquivalent("g")]) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            model.showGrid.toggle()
            return .handled
        }
        .onKeyPress(keys: [KeyEquivalent("e")]) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            Task { await model.exportSelections() }
            return .handled
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            // 网格大小选择器
            Picker("网格", selection: Binding(
                get: { Int(model.gridSize) },
                set: { model.gridSize = CGFloat($0) }
            )) {
                Text("16").tag(16)
                Text("32").tag(32)
                Text("64").tag(64)
            }

            // 输出尺寸选择器
            Picker("输出", selection: Binding(
                get: { Int(model.outputSize.width) },
                set: { model.outputSize = CGSize(width: $0, height: $0) }
            )) {
                Text("16×16").tag(16)
                Text("32×32").tag(32)
                Text("64×64").tag(64)
            }

            // 网格开关
            Button(action: { model.showGrid.toggle() }) {
                Image(systemName: model.showGrid ? "grid" : "grid")
                    .foregroundColor(model.showGrid ? .accentColor : .secondary)
            }
            .help("切换网格 (⌘G)")

            // 去背景开关
            Button(action: { model.backgroundRemover.isEnabled.toggle() }) {
                Image(systemName: model.backgroundRemover.isEnabled
                    ? "person.crop.circle.badge.checkmark"
                    : "person.crop.circle")
                    .foregroundColor(model.backgroundRemover.isEnabled ? .accentColor : .secondary)
            }
            .help("去背景")

            // 导出按钮
            Button(action: { Task { await model.exportSelections() } }) {
                Image(systemName: "square.and.arrow.up")
            }
            .help("导出选区 (⌘E)")
            .disabled(model.selections.isEmpty)
        }
    }
}
