import AppKit
import CoreGraphics
import UniformTypeIdentifiers

struct ExportService {
    static func export(
        selections: [SelectionModel],
        from sourceURL: URL,
        outputSize: CGSize,
        backgroundRemover: BackgroundRemover?,
        to directoryURL: URL,
        baseName: String
    ) async throws -> [URL] {
        guard let fullCG = ImageLoader.fullResolutionCGImage(from: sourceURL) else {
            throw ExportError.cannotLoadSource
        }

        var exportedURLs: [URL] = []

        for (index, selection) in selections.enumerated() {
            let cropRect = selection.rect.integral

            guard let cropped = fullCG.cropping(to: cropRect) else {
                throw ExportError.cannotCrop(selection: index)
            }

            let processed: CGImage
            if let remover = backgroundRemover, remover.isEnabled, remover.hasForeground {
                processed = remover.applyMask(to: cropped) ?? cropped
            } else {
                processed = cropped
            }

            let scaled = scaleImage(processed, to: outputSize)
            let fileName = "\(baseName)_\(String(format: "%03d", index + 1)).png"
            let fileURL = directoryURL.appendingPathComponent(fileName)

            try savePNG(image: scaled, to: fileURL)
            exportedURLs.append(fileURL)
        }

        return exportedURLs
    }

    private static func scaleImage(_ image: CGImage, to size: CGSize) -> CGImage {
        let colorSpace = image.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
        let targetWidth = Int(size.width)
        let targetHeight = Int(size.height)

        guard let context = CGContext(
            data: nil,
            width: targetWidth,
            height: targetHeight,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }

        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(targetWidth), height: CGFloat(targetHeight)))
        return context.makeImage() ?? image
    }

    private static func savePNG(image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw ExportError.cannotCreateFile
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw ExportError.cannotWriteFile
        }
    }
}

enum ExportError: LocalizedError {
    case cannotLoadSource
    case cannotCrop(selection: Int)
    case cannotCreateFile
    case cannotWriteFile

    var errorDescription: String? {
        switch self {
        case .cannotLoadSource: return "无法加载原图"
        case .cannotCrop(let i): return "无法裁剪选区 \(i + 1)"
        case .cannotCreateFile: return "无法创建导出文件"
        case .cannotWriteFile: return "无法写入导出文件"
        }
    }
}
