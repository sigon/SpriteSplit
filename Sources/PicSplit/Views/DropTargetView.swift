import SwiftUI
import AppKit

struct DropTargetView: NSViewRepresentable {
    let onDrop: (URL) -> Void

    func makeNSView(context: Context) -> DropTargetNSView {
        let view = DropTargetNSView()
        view.onDrop = onDrop
        return view
    }

    func updateNSView(_ nsView: DropTargetNSView, context: Context) {
        nsView.onDrop = onDrop
    }
}

final class DropTargetNSView: NSView {
    var onDrop: ((URL) -> Void)?

    override init(frame: NSRect) {
        super.init(frame: frame)
        // explicit pasteboard type for macOS drag-and-drop
        registerForDraggedTypes([NSPasteboard.PasteboardType.fileURL])
        print("[DropTarget] registered for dragged types")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        print("[DropTarget] draggingEntered, pasteboard types: \(sender.draggingPasteboard.types ?? [])")
        return .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        print("[DropTarget] performDragOperation")
        guard let items = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self]) as? [URL],
              let url = items.first else {
            print("[DropTarget] failed to read URL from pasteboard")
            return false
        }
        print("[DropTarget] got URL: \(url.path)")
        onDrop?(url)
        return true
    }
}
