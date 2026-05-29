import CoreGraphics

func snapToGrid(value: CGFloat, gridSize: CGFloat) -> CGFloat {
    guard gridSize > 0 else { return value }
    return round(value / gridSize) * gridSize
}

func clampRect(_ rect: CGRect, to bounds: CGRect) -> CGRect {
    var result = rect
    if result.minX < bounds.minX { result.origin.x = bounds.minX }
    if result.minY < bounds.minY { result.origin.y = bounds.minY }
    if result.maxX > bounds.maxX { result.origin.x = bounds.maxX - result.width }
    if result.maxY > bounds.maxY { result.origin.y = bounds.maxY - result.height }
    return result
}

func imageToView(rect: CGRect, imageSize: CGSize, viewSize: CGSize) -> CGRect {
    guard imageSize.width > 0, imageSize.height > 0 else { return .zero }
    let displaySize = fitSize(imageSize, in: viewSize)
    let scaleX = displaySize.width / imageSize.width
    let scaleY = displaySize.height / imageSize.height
    let offsetX = (viewSize.width - displaySize.width) / 2
    let offsetY = (viewSize.height - displaySize.height) / 2
    return CGRect(
        x: rect.origin.x * scaleX + offsetX,
        y: rect.origin.y * scaleY + offsetY,
        width: rect.width * scaleX,
        height: rect.height * scaleY
    )
}

func viewToImage(rect: CGRect, imageSize: CGSize, viewSize: CGSize) -> CGRect {
    guard imageSize.width > 0, imageSize.height > 0 else { return .zero }
    let displaySize = fitSize(imageSize, in: viewSize)
    let scaleX = imageSize.width / displaySize.width
    let scaleY = imageSize.height / displaySize.height
    let offsetX = (viewSize.width - displaySize.width) / 2
    let offsetY = (viewSize.height - displaySize.height) / 2
    return CGRect(
        x: (rect.origin.x - offsetX) * scaleX,
        y: (rect.origin.y - offsetY) * scaleY,
        width: rect.width * scaleX,
        height: rect.height * scaleY
    )
}

func fitSize(_ size: CGSize, in container: CGSize) -> CGSize {
    guard size.width > 0, size.height > 0 else { return .zero }
    let scale = min(container.width / size.width, container.height / size.height)
    return CGSize(width: size.width * scale, height: size.height * scale)
}
