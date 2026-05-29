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
    var onNewSelectionStart: (CGPoint) -> Void = { _ in }
    var onNewSelectionUpdate: (CGPoint) -> Void = { _ in }
    var onNewSelectionEnd: () -> Void = {}
    var onMoveEnd: (UUID, CGPoint) -> Void = { _, _ in }
    var onResizeEnd: (UUID, CGSize, CGPoint) -> Void = { _, _, _ in }

    private let handleSize: CGFloat = 14

    @State private var dragTarget: DragTarget?
    @State private var dragStartPoint: CGPoint = .zero

    private enum DragTarget {
        case newSelection
        case move(id: UUID, startOrigin: CGPoint)
        case resize(id: UUID, corner: Corner, startOrigin: CGPoint, startSize: CGSize)
    }

    private enum Corner { case topLeading, topTrailing, bottomLeading, bottomTrailing }

    var body: some View {
        let invX = imageSize.width / viewSize.width   // image → view: divide
        let invY = imageSize.height / viewSize.height
        let scaleX = viewSize.width / imageSize.width  // view → image: multiply
        let scaleY = viewSize.height / imageSize.height

        Canvas { context, size in

            for selection in selections {
                let isSel = selection.id == selectedID
                let vr = viewRect(selection, invX: invX, invY: invY)

                context.fill(Path(vr),
                    with: .color(isSel ? Color.accentColor.opacity(0.12) : Color.accentColor.opacity(0.05)))
                context.stroke(Path(vr),
                    with: .color(isSel ? Color.accentColor : Color.white.opacity(0.5)),
                    lineWidth: isSel ? 2 : 1)

                if isSel {
                    let h: CGFloat = 6
                    for pt in cornerPoints(vr) {
                        context.fill(Path(ellipseIn: CGRect(x: pt.x-h, y: pt.y-h, width: h*2, height: h*2)),
                                     with: .color(.accentColor))
                    }
                }
            }

            if isDragging, let rect = dragRect {
                let vr = CGRect(x: rect.origin.x/invX, y: rect.origin.y/invY,
                                width: rect.width/invX, height: rect.height/invY)
                context.fill(Path(vr), with: .color(Color.accentColor.opacity(0.15)))
                context.stroke(Path(vr), with: .color(.accentColor), lineWidth: 1)
            }
        }
        .gesture(combinedGesture(invX: invX, invY: invY, scaleX: scaleX, scaleY: scaleY))
        // 保持响应区域，Canvas 默认不占手势空间
        .contentShape(Rectangle())
    }

    private func viewRect(_ sel: SelectionModel, invX: CGFloat, invY: CGFloat) -> CGRect {
        CGRect(x: sel.rect.origin.x/invX, y: sel.rect.origin.y/invY,
               width: sel.rect.width/invX, height: sel.rect.height/invY)
    }

    private func cornerPoints(_ vr: CGRect) -> [CGPoint] {
        [CGPoint(x: vr.minX, y: vr.minY),
         CGPoint(x: vr.maxX, y: vr.minY),
         CGPoint(x: vr.minX, y: vr.maxY),
         CGPoint(x: vr.maxX, y: vr.maxY)]
    }

    // MARK: - 统一手势

    // invX = imageSize/viewSize: for view→image (*), image→view (/)
    // scaleX = viewSize/imageSize: for image→view (*)
    private func combinedGesture(invX: CGFloat, invY: CGFloat, scaleX: CGFloat, scaleY: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let pt = value.startLocation
                let translation = value.translation

                if dragTarget == nil {
                    // 首次：hit test 判断操作类型
                    dragStartPoint = pt
                    let imgPt = CGPoint(x: pt.x * invX, y: pt.y * invY)

                    // 检查角手柄（用 invX/invY 做 image→view 转换）
                    if let selected = selections.first(where: { $0.id == selectedID }) {
                        let vr = viewRect(selected, invX: invX, invY: invY)
                        let corners = zip([Corner.topLeading, .topTrailing, .bottomLeading, .bottomTrailing],
                                          cornerPoints(vr))
                        for (corner, cp) in corners {
                            let hr = CGRect(x: cp.x - handleSize/2, y: cp.y - handleSize/2,
                                            width: handleSize, height: handleSize)
                            if hr.contains(pt) {
                                dragTarget = .resize(id: selected.id, corner: corner,
                                                     startOrigin: selected.rect.origin,
                                                     startSize: selected.rect.size)
                                return
                            }
                        }
                        if vr.contains(pt) {
                            dragTarget = .move(id: selected.id, startOrigin: selected.rect.origin)
                            return
                        }
                    }

                    // 检查其他选区
                    for sel in selections.reversed() where sel.id != selectedID {
                        let vr = viewRect(sel, invX: invX, invY: invY)
                        if vr.contains(pt) {
                            onSelect(sel.id)
                            dragTarget = .move(id: sel.id, startOrigin: sel.rect.origin)
                            return
                        }
                    }

                    // 空白区域 → 新建选区
                    dragTarget = .newSelection
                    onNewSelectionStart(imgPt)
                }

                // 持续拖拽（用 invX/invY 做 view→image 转换）
                switch dragTarget {
                case .newSelection:
                    let imgPt = CGPoint(x: value.location.x * invX, y: value.location.y * invY)
                    onNewSelectionUpdate(imgPt)
                case .move(let id, let startOrigin):
                    let dx = translation.width
                    let dy = translation.height
                    onMove(id, CGPoint(x: startOrigin.x + dx, y: startOrigin.y + dy))
                case .resize(let id, let corner, let startOrigin, let startSize):
                    // 直接用 view 坐标做像素步进（1:1），不做放大
                    let dw = translation.width
                    let dh = translation.height
                    var newOrigin = startOrigin
                    var newSize = startSize

                    switch corner {
                    case .bottomTrailing:
                        newSize = CGSize(width: startSize.width + dw, height: startSize.height + dh)
                    case .topLeading:
                        newSize = CGSize(width: startSize.width - dw, height: startSize.height - dh)
                        newOrigin = CGPoint(x: startOrigin.x + dw, y: startOrigin.y + dh)
                    case .topTrailing:
                        newSize = CGSize(width: startSize.width + dw, height: startSize.height - dh)
                        newOrigin = CGPoint(x: startOrigin.x, y: startOrigin.y + dh)
                    case .bottomLeading:
                        newSize = CGSize(width: startSize.width - dw, height: startSize.height + dh)
                        newOrigin = CGPoint(x: startOrigin.x + dw, y: startOrigin.y)
                    }

                    let side = max(newSize.width, newSize.height, 4)
                    onResizeEnd(id, CGSize(width: side, height: side), newOrigin)
                case nil:
                    break
                }
            }
            .onEnded { _ in
                if case .newSelection = dragTarget {
                    onNewSelectionEnd()
                }
                dragTarget = nil
            }
    }
}
