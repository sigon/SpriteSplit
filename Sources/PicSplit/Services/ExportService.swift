import AppKit
import CoreGraphics
import UniformTypeIdentifiers

struct ExportService {
    static func export(
        selections: [SelectionModel],
        from sourceURL: URL,
        displaySize: CGSize,
        outputSize: CGSize,
        removeBackground: Bool,
        tolerance: Float,
        to directoryURL: URL,
        baseName: String
    ) async throws -> [URL] {
        guard let fullImage = NSImage(contentsOf: sourceURL) else {
            throw ExportError.cannotLoadSource
        }

        let imageSize = fullImage.size
        let scaleX = imageSize.width / displaySize.width
        let scaleY = imageSize.height / displaySize.height

        // 去背景：对全分辨率图片运行泛洪
        let workImage: NSImage
        if removeBackground {
            if let cg = fullImage.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                let remover = BackgroundRemover()
                remover.tolerance = tolerance
                if let masked = remover.floodFillMask(cgImage: cg) {
                    workImage = NSImage(cgImage: masked,
                                        size: NSSize(width: masked.width, height: masked.height))
                } else {
                    workImage = fullImage
                }
            } else {
                workImage = fullImage
            }
        } else {
            workImage = fullImage
        }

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

            let cropped = NSImage(size: cropRect.size)
            cropped.lockFocus()
            workImage.draw(
                in: NSRect(origin: .zero, size: cropRect.size),
                from: sourceRect, operation: .copy, fraction: 1.0
            )
            cropped.unlockFocus()

            guard let croppedCG = cropped.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                throw ExportError.cannotCrop(selection: index)
            }

            let scaled = scaleImage(croppedCG, to: outputSize)
            let fileName = "\(baseName)_\(String(format: "%03d", index + 1)).png"
            let fileURL = directoryURL.appendingPathComponent(fileName)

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
