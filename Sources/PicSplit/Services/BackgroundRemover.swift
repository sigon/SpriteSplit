import AppKit

@Observable
final class BackgroundRemover {
    var isProcessing: Bool = false

    // 缓存：按容差值存储蒙版图
    private var cache: [Float: CGImage] = [:]
    private var fullCGImage: CGImage?

    /// 获取指定容差的蒙版图（自动计算或从缓存取）
    func maskedImage(tolerance: Float) -> CGImage? {
        // 四舍五入容差到两位小数做 key
        let key = round(tolerance * 100) / 100

        if let cached = cache[key] { return cached }

        guard let cg = fullCGImage else { return nil }

        if let result = floodFill(cgImage: cg, tolerance: key) {
            cache[key] = result
            return result
        }
        return nil
    }

    /// 设置全图源，从已有缓存取或预计算默认容差
    func setSource(_ cgImage: CGImage) {
        fullCGImage = cgImage
        cache.removeAll()
        // 预计算默认容差
        _ = maskedImage(tolerance: 0.15)
    }

    /// 边缘泛洪去背景
    private func floodFill(cgImage: CGImage, tolerance: Float) -> CGImage? {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let src = rep.bitmapData else { return nil }

        let w = rep.pixelsWide, h = rep.pixelsHigh
        let bpp = rep.bitsPerPixel / 8
        let rowBytes = rep.bytesPerRow
        let total = w * h

        // 检测背景色
        var samples: [(Int32, Int32, Int32)] = []
        for x in 0..<w {
            for y in [0, h - 1] {
                let off = y * rowBytes + x * bpp
                samples.append((Int32(src[off]), Int32(src[off+1]), Int32(src[off+2])))
            }
        }
        for y in 1..<(h - 1) {
            for x in [0, w - 1] {
                let off = y * rowBytes + x * bpp
                samples.append((Int32(src[off]), Int32(src[off+1]), Int32(src[off+2])))
            }
        }
        let bgR = samples.map(\.0).sorted()[samples.count / 2]
        let bgG = samples.map(\.1).sorted()[samples.count / 2]
        let bgB = samples.map(\.2).sorted()[samples.count / 2]
        let th = Int32(Float(255) * tolerance)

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
        return cgImage.masking(maskImage)
    }
}
