import SwiftUI
import UniformTypeIdentifiers

struct WorkspaceView: View {
    @Environment(AppViewModel.self) private var model
    @State private var isSpacePressed = false
    @State private var initialZoom: CGFloat = 1.0

    var body: some View {
        GeometryReader { geometry in
            let viewSize = geometry.size

            ZStack {
                Color.black.opacity(0.9)

                if let image = model.displayImage {
                    let displaySize = fitSize(model.displaySize, in: viewSize)

                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: displaySize.width, height: displaySize.height)
                        .position(x: viewSize.width / 2, y: viewSize.height / 2)
                        .scaleEffect(model.zoomScale)
                        .offset(model.panOffset)

                    if model.showGrid {
                        GridOverlay(
                            imageSize: model.displaySize,
                            viewSize: viewSize,
                            gridSize: model.gridSize
                        )
                    }

                    SelectionOverlay(
                        selections: model.selections,
                        selectedID: model.selectedID,
                        imageSize: model.displaySize,
                        viewSize: viewSize,
                        isDragging: model.isDraggingSelection,
                        dragRect: model.currentDragRect,
                        onSelect: { model.selectedID = $0 },
                        onMove: { id, origin in model.moveSelection(id: id, to: origin) },
                        onResize: { id, size in model.resizeSelection(id: id, to: size) }
                    )
                } else {
                    emptyState
                }
            }
            .gesture(spaceDragGesture)
            .gesture(selectionDragGesture)
            .gesture(magnifyGesture)
            .onKeyPress(keys: [KeyEquivalent.space], phases: KeyPress.Phases.all) { press in
                isSpacePressed = (press.phase == .down)
                return .handled
            }
            .onDrop(of: [UTType.fileURL], isTargeted: nil as Binding<Bool>?) { providers in
                handleDrop(providers: providers)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("拖拽图片到此处或 File → Open 打开")
                .font(.title3)
                .foregroundColor(.secondary)
        }
    }

    private var selectionDragGesture: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                if isSpacePressed { return }
                if !model.isDraggingSelection {
                    model.isDraggingSelection = true
                    model.dragStart = value.startLocation
                }
                model.dragCurrent = value.location
            }
            .onEnded { _ in
                guard model.isDraggingSelection else { return }
                let constrainSquare = NSEvent.modifierFlags.contains(.shift)
                model.commitDragSelection(constrainSquare: constrainSquare)
            }
    }

    private var spaceDragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard isSpacePressed else { return }
                model.panOffset = CGSize(
                    width: model.panOffset.width + value.translation.width,
                    height: model.panOffset.height + value.translation.height
                )
            }
    }

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                model.zoomScale = max(0.1, min(10, initialZoom * value.magnification))
            }
            .onEnded { _ in
                initialZoom = model.zoomScale
            }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
            guard let data = data as? Data,
                  let path = String(data: data, encoding: .utf8),
                  let url = URL(string: path) else { return }
            DispatchQueue.main.async {
                model.openImage(url: url)
            }
        }
        return true
    }
}
