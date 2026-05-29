import AppKit
import CoreGraphics
import UniformTypeIdentifiers

struct ExportService {
    static func export(
        selections: [SelectionModel],
        from sourceURL: URL,
        displaySize: CGSize,
        outputSize: CGSize,
        backgroundRemover: BackgroundRemover,
        to directoryURL: URL,
        baseName: String
    ) async throws -> [URL] {
        guard let fullImage = NSImage(contentsOf: sourceURL),
              let fullCG = fullImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ExportError.cannotLoadSource
        }

        let imageSize = fullImage.size
        let scaleX = imageSize.width / displaySize.width
        let scaleY = imageSize.height / displaySize.height

        // 设置全图源并预计算
        backgroundRemover.setSource(fullCG)

        var exportedURLs: [URL] = []

        for (index, selection) in selections.enumerated() {
            let cropRect = CGRect(
                x: selection.rect.origin.x * scaleX,
                y: selection.rect.origin.y * scaleY,
                width: selection.rect.width * scaleX,
                height: selection.rect.height * scaleY
            ).integral

            let flippedY = imageSize.height - cropRect.origin.y - cropRect.height
            let sourceRect = NSRect(x: cropRect.origin.x, y: flippedY,
                                     width: cropRect.width, height: cropRect.height)

            let srcImg: NSImage = {
                if selection.removeBg,
                   let masked = backgroundRemover.maskedImage(tolerance: selection.bgTolerance) {
                    return NSImage(cgImage: masked, size: NSSize(width: masked.width, height: masked.height))
                }
                return fullImage
            }()

            let cropped = NSImage(size: cropRect.size)
            cropped.lockFocus()
            srcImg.draw(
                in: NSRect(origin: .zero, size: cropRect.size),
                from: sourceRect, operation: .copy, fraction: 1.0
            )
            cropped.unlockFocus()

            guard let croppedCG = cropped.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                throw ExportError.cannotCrop(selection: index)
            }

            let scaled = scaleImage(croppedCG, to: outputSize)
            let name = selection.name.isEmpty
                ? "\(baseName)_\(String(format: "%03d", index + 1))"
                : selection.name
            let fileURL = directoryURL.appendingPathComponent("\(name).png")

            try savePNG(image: scaled, to: fileURL)
            exportedURLs.append(fileURL)
        }

        return exportedURLs
    }

    private static func scaleImage(_ image: CGImage, to size: CGSize) -> CGImage {
        let colorSpace = image.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
        let tw = Int(size.width), th = Int(size.height)

        guard let ctx = CGContext(
            data: nil, width: tw, height: th,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }

        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(tw), height: CGFloat(th)))
        return ctx.makeImage() ?? image
    }

    private static func savePNG(image: CGImage, to url: URL) throws {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw ExportError.cannotCreateFile
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { throw ExportError.cannotWriteFile }
    }
}

enum ExportError: LocalizedError {
    case cannotLoadSource, cannotCrop(selection: Int), cannotCreateFile, cannotWriteFile

    var errorDescription: String? {
        switch self {
        case .cannotLoadSource: return "无法加载原图"
        case .cannotCrop(let i): return "无法裁剪选区 \(i + 1)"
        case .cannotCreateFile: return "无法创建导出文件"
        case .cannotWriteFile: return "无法写入导出文件"
        }
    }
}
