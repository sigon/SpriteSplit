import AppKit

@Observable
final class BackgroundRemover {
    var isProcessing: Bool = false
    var hasForeground: Bool = false
    var maskedFullImage: CGImage?

    var tolerance: Float = 0.15

    func process(image: NSImage) async {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            hasForeground = false
            return
        }

        isProcessing = true
        defer { isProcessing = false }

        maskedFullImage = floodFillMask(cgImage: cgImage)
        hasForeground = maskedFullImage != nil
    }

    // MARK: - 边缘泛洪 → 灰度 mask → CGImage.masking()

    func floodFillMask(cgImage: CGImage) -> CGImage? {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let src = rep.bitmapData else { return nil }

        let w = rep.pixelsWide, h = rep.pixelsHigh
        let bpp = rep.bitsPerPixel / 8
        let rowBytes = rep.bytesPerRow
        let total = w * h

        // 自动检测背景色
        var samples: [(Int32, Int32, Int32)] = []
        func addSample(_ x: Int, _ y: Int) {
            let off = y * rowBytes + x * bpp
            samples.append((Int32(src[off]), Int32(src[off+1]), Int32(src[off+2])))
        }
        for x in 0..<w { addSample(x, 0); addSample(x, h - 1) }
        for y in 1..<(h - 1) { addSample(0, y); addSample(w - 1, y) }

        let bgR = samples.map(\.0).sorted()[samples.count / 2]
        let bgG = samples.map(\.1).sorted()[samples.count / 2]
        let bgB = samples.map(\.2).sorted()[samples.count / 2]
        let th = Int32(Float(255) * tolerance)

        // 泛洪标记
        var visited = [UInt8](repeating: 0, count: total)
        var queue = [(Int, Int)]()
        queue.reserveCapacity(total / 4)

        func isBg(_ x: Int, _ y: Int) -> Bool {
            let off = y * rowBytes + x * bpp
            return max(abs(Int32(src[off]) - bgR),
                       abs(Int32(src[off+1]) - bgG),
                       abs(Int32(src[off+2]) - bgB)) < th
        }

        func enq(_ x: Int, _ y: Int) {
            guard x >= 0, x < w, y >= 0, y < h else { return }
            let idx = y * w + x
            guard visited[idx] == 0 else { return }
            visited[idx] = isBg(x, y) ? 1 : 2
            if visited[idx] == 1 { queue.append((x, y)) }
        }

        for x in 0..<w { enq(x, 0); enq(x, h - 1) }
        for y in 1..<(h - 1) { enq(0, y); enq(w - 1, y) }

        let dirs = [(0, 1), (0, -1), (1, 0), (-1, 0)]
        var head = 0
        while head < queue.count {
            let (cx, cy) = queue[head]; head += 1
            for (dx, dy) in dirs {
                let nx = cx + dx, ny = cy + dy
                guard nx >= 0, nx < w, ny >= 0, ny < h else { continue }
                let idx = ny * w + nx
                guard visited[idx] == 0 else { continue }
                visited[idx] = isBg(nx, ny) ? 1 : 2
                if visited[idx] == 1 { queue.append((nx, ny)) }
            }
        }

        // 创建灰度 mask: 255 = 保留, 0 = 透明
        guard let maskCtx = CGContext(
            data: nil, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: w,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }

        guard let maskData = maskCtx.data?.bindMemory(to: UInt8.self, capacity: total) else { return nil }

        for y in 0..<h {
            for x in 0..<w {
                maskData[y * w + x] = visited[y * w + x] == 1 ? 0 : 255
            }
        }

        guard let maskImage = maskCtx.makeImage() else { return nil }

        // CGImage.masking() — 标准灰度 mask，不会出错
        return cgImage.masking(maskImage)
    }
}
