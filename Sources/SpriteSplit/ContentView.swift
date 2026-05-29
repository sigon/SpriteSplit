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
        .navigationTitle(model.sourceFileName.isEmpty ? L10n.appName : model.sourceFileName)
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
            Picker(L10n.gridLabel, selection: Binding(
                get: { Int(model.gridSize) },
                set: { model.gridSize = CGFloat($0) }
            )) {
                Text("16").tag(16)
                Text("32").tag(32)
                Text("64").tag(64)
            }

            Picker(L10n.outputLabel, selection: Binding(
                get: { Int(model.outputSize.width) },
                set: { model.outputSize = CGSize(width: $0, height: $0) }
            )) {
                Text("16×16").tag(16)
                Text("32×32").tag(32)
                Text("64×64").tag(64)
            }

            Button(action: { model.showGrid.toggle() }) {
                Image(systemName: model.showGrid ? "grid" : "grid")
                    .foregroundColor(model.showGrid ? .accentColor : .secondary)
            }
            .help(L10n.toggleGridHelp)

            Button(action: { Task { await model.exportSelections() } }) {
                Image(systemName: "square.and.arrow.up")
            }
            .help(L10n.exportHelp)
            .disabled(model.selections.isEmpty)
        }
    }
}
