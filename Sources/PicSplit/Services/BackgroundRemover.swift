import Vision
import CoreImage
import AppKit

@Observable
final class BackgroundRemover {
    var isEnabled: Bool = true
    var isProcessing: Bool = false
    var hasForeground: Bool = true
    private var maskImage: CGImage?

    func process(image: NSImage) async {
        guard isEnabled else { return }
        isProcessing = true
        defer { isProcessing = false }

        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            hasForeground = false
            return
        }

        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage)

        do {
            try handler.perform([request])
            guard let result = request.results?.first else {
                hasForeground = false
                maskImage = nil
                return
            }
            let maskPixelBuffer = try result.generateScaledMaskForImage(forInstances: result.allInstances, from: handler)
            let ciImage = CIImage(cvPixelBuffer: maskPixelBuffer)
            let ciContext = CIContext()
            maskImage = ciContext.createCGImage(ciImage, from: ciImage.extent)
            hasForeground = true
        } catch {
            hasForeground = false
            maskImage = nil
        }
    }

    func applyMask(to image: CGImage) -> CGImage? {
        guard let mask = maskImage else { return image }

        guard let masked = image.masking(mask) ?? maskImageToCGImage(mask: mask, source: image) else {
            return image
        }
        return masked
    }

    private func maskImageToCGImage(mask: CGImage, source: CGImage) -> CGImage? {
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: source.width,
            height: source.height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        let rect = CGRect(x: 0, y: 0, width: source.width, height: source.height)
        context.clip(to: rect, mask: mask)
        context.draw(source, in: rect)
        return context.makeImage()
    }

    func cgImage(from nsImage: NSImage) -> CGImage? {
        return nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}
