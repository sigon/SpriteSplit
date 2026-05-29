import SwiftUI

struct SelectionOverlay: View {
    let selections: [SelectionModel]
    let selectedID: UUID?
    let imageSize: CGSize
    let viewSize: CGSize
    let isDragging: Bool
    let dragRect: CGRect?

    var onSelect: (UUID) -> Void = { _ in }
    var onMove: (UUID, CGPoint) -> Void = { _, _ in }
    var onResize: (UUID, CGSize) -> Void = { _, _ in }

    var body: some View {
        ZStack {
            ForEach(selections) { selection in
                SelectionHandleView(
                    selection: selection,
                    isSelected: selection.id == selectedID,
                    imageSize: imageSize,
                    viewSize: viewSize,
                    onTap: { onSelect(selection.id) },
                    onMove: { origin in onMove(selection.id, origin) },
                    onResize: { size in onResize(selection.id, size) }
                )
            }

            if isDragging, let rect = dragRect {
                Rectangle()
                    .stroke(Color.accentColor, lineWidth: 1)
                    .background(Color.accentColor.opacity(0.15))
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
            }
        }
    }
}

struct SelectionHandleView: View {
    let selection: SelectionModel
    let isSelected: Bool
    let imageSize: CGSize
    let viewSize: CGSize

    var onTap: () -> Void = {}
    var onMove: (CGPoint) -> Void = { _ in }
    var onResize: (CGSize) -> Void = { _ in }

    private var viewRect: CGRect {
        imageToView(rect: selection.rect, imageSize: imageSize, viewSize: viewSize)
    }

    @State private var dragOffset: CGSize = .zero

    var body: some View {
        let rect = viewRect
        ZStack {
            Rectangle()
                .stroke(isSelected ? Color.accentColor : Color.white.opacity(0.6), lineWidth: isSelected ? 2 : 1)
                .background(Color.accentColor.opacity(isSelected ? 0.1 : 0.05))

            if isSelected {
                // 四角缩放手柄
                handle(at: .topLeading, in: rect)
                handle(at: .topTrailing, in: rect)
                handle(at: .bottomLeading, in: rect)
                handle(at: .bottomTrailing, in: rect)
            }
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
        .onTapGesture { onTap() }
        .gesture(
            DragGesture()
                .onChanged { value in
                    dragOffset = value.translation
                }
                .onEnded { value in
                    let newOrigin = CGPoint(
                        x: selection.rect.origin.x + value.translation.width / (viewRect.width / selection.rect.width),
                        y: selection.rect.origin.y + value.translation.height / (viewRect.height / selection.rect.height)
                    )
                    onMove(newOrigin)
                    dragOffset = .zero
                }
        )
    }

    private func handle(at corner: Corner, in rect: CGRect) -> some View {
        let handleSize: CGFloat = 8
        let point = corner.point(in: rect)
        return Circle()
            .fill(Color.accentColor)
            .frame(width: handleSize, height: handleSize)
            .position(point)
            .gesture(
                DragGesture()
                    .onChanged { _ in }
                    .onEnded { value in
                        let scaleX = imageSize.width / viewSize.width
                        let scaleY = imageSize.height / viewSize.height
                        let newWidth = selection.rect.width + value.translation.width * scaleX
                        let newHeight = selection.rect.height + value.translation.height * scaleY
                        onResize(CGSize(width: max(newWidth, 1), height: max(newHeight, 1)))
                    }
            )
    }
}

private enum Corner {
    case topLeading, topTrailing, bottomLeading, bottomTrailing

    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeading: return CGPoint(x: rect.minX, y: rect.minY)
        case .topTrailing: return CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeading: return CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomTrailing: return CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }
}
