import SwiftUI
import AppKit

struct WorkspaceView: View {
    @Environment(AppViewModel.self) private var model

    var body: some View {
        GeometryReader { geometry in
            let viewSize = geometry.size

            ZStack {
                Color.black.opacity(0.9)

                if let image = model.displayImage {
                    let displaySize = fitSize(model.displaySize, in: viewSize)

                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        HStack(spacing: 0) {
                            Spacer(minLength: 0)
                            ZStack(alignment: .topLeading) {
                                Image(nsImage: image)
                                    .resizable()
                                    .frame(width: displaySize.width, height: displaySize.height)

                                if model.showGrid {
                                    GridOverlay(
                                        imageSize: model.displaySize,
                                        viewSize: displaySize,
                                        gridSize: model.gridSize
                                    )
                                }

                                SelectionOverlay(
                                    selections: model.selections,
                                    selectedID: model.selectedID,
                                    imageSize: model.displaySize,
                                    viewSize: displaySize,
                                    isDragging: model.isDraggingSelection,
                                    dragRect: model.currentDragRect,
                                    onSelect: { model.selectedID = $0 },
                                    onMove: { id, origin in
                                        model.moveSelection(id: id, to: origin)
                                    },
                                    onResize: { id, size in
                                        model.resizeSelection(id: id, to: size)
                                    },
                                    onNewSelectionStart: { pt in
                                        model.isDraggingSelection = true
                                        model.dragStart = pt
                                    },
                                    onNewSelectionUpdate: { pt in
                                        model.dragCurrent = pt
                                    },
                                    onNewSelectionEnd: {
                                        model.commitDragSelection(constrainSquare: true)
                                    },
                                    onMoveEnd: { id, origin in
                                        model.moveSelection(id: id, to: origin)
                                    },
                                    onResizeEnd: { id, size, origin in
                                        model.resizeSelection(id: id, to: size)
                                        model.moveSelection(id: id, to: origin)
                                    }
                                )
                            }
                            .frame(width: displaySize.width, height: displaySize.height)
                            Spacer(minLength: 0)
                        }
                        .frame(maxHeight: .infinity)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    emptyState
                }

                DropTargetView { url in
                    model.openImage(url: url)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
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
}
