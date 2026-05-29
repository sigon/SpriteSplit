import SwiftUI

struct GridOverlay: View {
    let imageSize: CGSize
    let viewSize: CGSize
    let gridSize: CGFloat

    var body: some View {
        Canvas { context, size in
            guard gridSize > 0 else { return }

            let displaySize = fitSize(imageSize, in: viewSize)
            let offsetX = (viewSize.width - displaySize.width) / 2
            let offsetY = (viewSize.height - displaySize.height) / 2

            let scaleX = displaySize.width / imageSize.width
            let scaleY = displaySize.height / imageSize.height

            let gridStepX = gridSize * scaleX
            let gridStepY = gridSize * scaleY

            var x: CGFloat = offsetX
            while x <= offsetX + displaySize.width {
                var path = Path()
                path.move(to: CGPoint(x: x, y: offsetY))
                path.addLine(to: CGPoint(x: x, y: offsetY + displaySize.height))
                context.stroke(path, with: .color(.white.opacity(0.15)), lineWidth: 0.5)
                x += gridStepX
            }

            var y: CGFloat = offsetY
            while y <= offsetY + displaySize.height {
                var path = Path()
                path.move(to: CGPoint(x: offsetX, y: y))
                path.addLine(to: CGPoint(x: offsetX + displaySize.width, y: y))
                context.stroke(path, with: .color(.white.opacity(0.15)), lineWidth: 0.5)
                y += gridStepY
            }
        }
    }
}
