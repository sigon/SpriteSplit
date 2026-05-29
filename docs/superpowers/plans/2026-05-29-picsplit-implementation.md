# PicSplit 实现计划

> **给执行代理的说明：** 必须使用 superpowers:subagent-driven-development（推荐）或 superpowers:executing-plans 按任务逐步实现。步骤使用 checkbox（`- [ ]`）格式跟踪。

**目标：** 构建 Mac 原生图片裁剪工具（macOS 14+），加载图片、拖拽创建选区（支持网格吸附）、Vision 去背景、选区导出为缩放后的 PNG。

**架构：** 单窗口 SwiftUI 应用，MVVM 模式 + `@Observable` 宏。`NavigationSplitView` 双面板布局：左侧工作区（图片 + 网格 + 选区叠加层 + 缩放/平移手势），右侧选区面板（缩略图列表）。Services 层处理图片加载/降采样、Vision 去背景和 PNG 导出。项目文件（.picsplit）以 JSON 存储原图路径引用和选区数据。

**技术栈：** Swift 5.9+, SwiftUI, macOS 14+, Vision 框架, UniformTypeIdentifiers

---

## 文件结构

```
PicSplit/
├── Package.swift
├── Sources/
│   └── PicSplit/
│       ├── PicSplitApp.swift
│       ├── ContentView.swift
│       ├── Models/
│       │   ├── SelectionModel.swift
│       │   └── ProjectModel.swift
│       ├── ViewModels/
│       │   └── AppViewModel.swift
│       ├── Views/
│       │   ├── WorkspaceView.swift
│       │   ├── GridOverlay.swift
│       │   ├── SelectionOverlay.swift
│       │   └── SelectionPanel.swift
│       ├── Services/
│       │   ├── ImageLoader.swift
│       │   ├── BackgroundRemover.swift
│       │   └── ExportService.swift
│       └── Utils/
│           └── GeometryHelpers.swift
└── Tests/
    └── PicSplitTests/
        ├── GeometryHelpersTests.swift
        ├── SelectionModelTests.swift
        ├── ProjectModelTests.swift
        └── ExportServiceTests.swift
```

---

### 任务 1：项目初始化

**涉及文件：**
- 新建：`Package.swift`
- 新建：`Sources/PicSplit/PicSplitApp.swift`

- [ ] **步骤 1：创建 Package.swift**

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PicSplit",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "PicSplit",
            path: "Sources/PicSplit"
        ),
        .testTarget(
            name: "PicSplitTests",
            dependencies: ["PicSplit"],
            path: "Tests/PicSplitTests"
        ),
    ]
)
```

- [ ] **步骤 2：创建最小 PicSplitApp.swift**

```swift
import SwiftUI

@main
struct PicSplitApp: App {
    var body: some Scene {
        Window("PicSplit", id: "main") {
            ContentView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1200, height: 800)
    }
}
```

- [ ] **步骤 3：验证编译**

运行：`swift build`
预期：ContentView 未定义（预期失败，任务 14 修复）

- [ ] **步骤 4：提交**

```bash
git add Package.swift Sources/PicSplit/PicSplitApp.swift
git commit -m "feat: 创建项目脚手架，包含 Package.swift 和应用入口"
```

---

### 任务 2：数据模型

**涉及文件：**
- 新建：`Sources/PicSplit/Models/SelectionModel.swift`
- 新建：`Sources/PicSplit/Models/ProjectModel.swift`

- [ ] **步骤 1：创建 SelectionModel.swift**

```swift
import Foundation
import CoreGraphics

struct SelectionModel: Identifiable, Codable, Equatable {
    var id: UUID
    var rect: CGRect

    init(id: UUID = UUID(), rect: CGRect = .zero) {
        self.id = id
        self.rect = rect
    }
}
```

- [ ] **步骤 2：创建 ProjectModel.swift**

```swift
import Foundation

struct ProjectModel: Codable {
    var sourceImagePath: String?
    var selections: [SelectionModel]
    var outputSize: CGSize
    var gridSize: CGFloat

    init(
        sourceImagePath: String? = nil,
        selections: [SelectionModel] = [],
        outputSize: CGSize = CGSize(width: 32, height: 32),
        gridSize: CGFloat = 32
    ) {
        self.sourceImagePath = sourceImagePath
        self.selections = selections
        self.outputSize = outputSize
        self.gridSize = gridSize
    }
}
```

- [ ] **步骤 3：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 4：提交**

```bash
git add Sources/PicSplit/Models/
git commit -m "feat: 添加 SelectionModel 和 ProjectModel 数据类型"
```

---

### 任务 3：几何计算工具

**涉及文件：**
- 新建：`Sources/PicSplit/Utils/GeometryHelpers.swift`
- 新建：`Tests/PicSplitTests/GeometryHelpersTests.swift`

- [ ] **步骤 1：写失败测试**

```swift
import XCTest
@testable import PicSplit

final class GeometryHelpersTests: XCTestCase {
    func testSnapToGrid() {
        XCTAssertEqual(snapToGrid(value: 47, gridSize: 16), 48)
        XCTAssertEqual(snapToGrid(value: 7, gridSize: 16), 0)
        XCTAssertEqual(snapToGrid(value: 32, gridSize: 32), 32)
    }

    func testClampRect() {
        let bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
        let result = clampRect(CGRect(x: -5, y: 90, width: 20, height: 20), to: bounds)
        XCTAssertEqual(result, CGRect(x: 0, y: 80, width: 20, height: 20))
    }

    func testImageToViewTransform() {
        let imageSize = CGSize(width: 200, height: 200)
        let viewSize = CGSize(width: 100, height: 100)
        let rect = imageToView(rect: CGRect(x: 50, y: 50, width: 100, height: 100),
                               imageSize: imageSize, viewSize: viewSize)
        XCTAssertEqual(rect, CGRect(x: 25, y: 25, width: 50, height: 50))
    }

    func testViewToImageTransform() {
        let imageSize = CGSize(width: 200, height: 200)
        let viewSize = CGSize(width: 100, height: 100)
        let rect = viewToImage(rect: CGRect(x: 25, y: 25, width: 50, height: 50),
                               imageSize: imageSize, viewSize: viewSize)
        XCTAssertEqual(rect, CGRect(x: 50, y: 50, width: 100, height: 100))
    }
}
```

- [ ] **步骤 2：运行测试确认失败**

运行：`swift test --filter GeometryHelpersTests`
预期：失败 — 模块/函数未找到

- [ ] **步骤 3：创建 GeometryHelpers.swift**

```swift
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
```

- [ ] **步骤 4：运行测试确认通过**

运行：`swift test --filter GeometryHelpersTests`
预期：全部通过

- [ ] **步骤 5：提交**

```bash
git add Sources/PicSplit/Utils/GeometryHelpers.swift Tests/PicSplitTests/GeometryHelpersTests.swift
git commit -m "feat: 添加几何计算工具，支持网格吸附、矩形裁剪和坐标变换"
```

---

### 任务 4：图片加载服务

**涉及文件：**
- 新建：`Sources/PicSplit/Services/ImageLoader.swift`

- [ ] **步骤 1：创建 ImageLoader.swift**

```swift
import AppKit
import CoreGraphics

struct ImageLoader {
    static func load(from url: URL) -> NSImage? {
        return NSImage(contentsOf: url)
    }

    static func downsampledCGImage(from url: URL, maxDimension: CGFloat = 2048) -> CGImage? {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        return CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary)
    }

    static func fullResolutionCGImage(from url: URL) -> CGImage? {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
    }
}
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Services/ImageLoader.swift
git commit -m "feat: 添加图片加载服务，支持降采样和原分辨率加载"
```

---

### 任务 5：去背景服务

**涉及文件：**
- 新建：`Sources/PicSplit/Services/BackgroundRemover.swift`

- [ ] **步骤 1：创建 BackgroundRemover.swift**

```swift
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
            let mask = try result.generateScaledMaskForImage(forInstances: result.allInstances, from: handler)
            maskImage = mask
            hasForeground = true
        } catch {
            hasForeground = false
            maskImage = nil
        }
    }

    func applyMask(to image: CGImage) -> CGImage? {
        guard let mask = maskImage else { return image }

        let maskBounds = CGRect(x: 0, y: 0, width: CGFloat(mask.width), height: CGFloat(mask.height))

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
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Services/BackgroundRemover.swift
git commit -m "feat: 添加基于 Vision 框架的去背景服务"
```

---

### 任务 6：导出服务

**涉及文件：**
- 新建：`Sources/PicSplit/Services/ExportService.swift`
- 新建：`Tests/PicSplitTests/ExportServiceTests.swift`

- [ ] **步骤 1：创建 ExportService.swift**

```swift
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
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Services/ExportService.swift
git commit -m "feat: 添加导出服务，支持缩放裁剪和去背景的 PNG 导出"
```

---

### 任务 7：AppViewModel

**涉及文件：**
- 新建：`Sources/PicSplit/ViewModels/AppViewModel.swift`

- [ ] **步骤 1：创建 AppViewModel.swift**

```swift
import SwiftUI
import AppKit
import Combine

@Observable
final class AppViewModel {
    // 图片状态
    var sourceImage: NSImage?
    var sourceImageURL: URL?
    var sourceFileName: String = ""

    // 显示状态
    var displayImage: NSImage?
    var displaySize: CGSize = .zero

    // 选区
    var selections: [SelectionModel] = []
    var selectedID: UUID?

    // 设置
    var gridSize: CGFloat = 32
    var outputSize: CGSize = CGSize(width: 32, height: 32)

    // 网格和背景
    var showGrid: Bool = true
    var backgroundRemover = BackgroundRemover()

    // 缩放/平移
    var zoomScale: CGFloat = 1.0
    var panOffset: CGSize = .zero

    // 拖拽创建选区状态
    var isDraggingSelection: Bool = false
    var dragStart: CGPoint = .zero
    var dragCurrent: CGPoint = .zero

    var currentDragRect: CGRect? {
        guard isDraggingSelection else { return nil }
        let minX = min(dragStart.x, dragCurrent.x)
        let minY = min(dragStart.y, dragCurrent.y)
        let width = abs(dragCurrent.x - dragStart.x)
        let height = abs(dragCurrent.y - dragStart.y)
        return CGRect(x: minX, y: minY, width: width, height: height)
    }

    var selectedSelection: SelectionModel? {
        guard let id = selectedID else { return nil }
        return selections.first { $0.id == id }
    }

    // MARK: - 图片加载

    func openImage(url: URL) {
        sourceImageURL = url
        sourceFileName = url.deletingPathExtension().lastPathComponent

        if let downsampled = ImageLoader.downsampledCGImage(from: url, maxDimension: 2048) {
            let nsImage = NSImage(cgImage: downsampled, size: NSSize(
                width: downsampled.width,
                height: downsampled.height
            ))
            sourceImage = nsImage
            displayImage = nsImage
            displaySize = CGSize(width: downsampled.width, height: downsampled.height)
        }

        Task {
            await backgroundRemover.process(image: sourceImage!)
        }
    }

    // MARK: - 选区操作

    func selectNextID() {
        selectedID = selections.first?.id
    }

    func commitDragSelection(constrainSquare: Bool) {
        guard var rect = currentDragRect else { return }

        if rect.width < gridSize || rect.height < gridSize { return }

        if constrainSquare {
            let side = max(rect.width, rect.height)
            rect = CGRect(x: rect.origin.x, y: rect.origin.y, width: side, height: side)
        }

        let snapped = CGRect(
            x: snapToGrid(value: rect.origin.x, gridSize: gridSize),
            y: snapToGrid(value: rect.origin.y, gridSize: gridSize),
            width: snapToGrid(value: rect.width, gridSize: gridSize),
            height: snapToGrid(value: rect.height, gridSize: gridSize)
        )

        let selection = SelectionModel(rect: snapped)
        selections.append(selection)
        selectedID = selection.id
        isDraggingSelection = false
    }

    func deleteSelection() {
        guard let id = selectedID else { return }
        selections.removeAll { $0.id == id }
        selectedID = selections.first?.id
    }

    func moveSelection(id: UUID, to origin: CGPoint) {
        guard let index = selections.firstIndex(where: { $0.id == id }) else { return }
        let snapped = CGPoint(
            x: snapToGrid(value: origin.x, gridSize: gridSize),
            y: snapToGrid(value: origin.y, gridSize: gridSize)
        )
        selections[index].rect.origin = snapped
    }

    func resizeSelection(id: UUID, to size: CGSize) {
        guard let index = selections.firstIndex(where: { $0.id == id }) else { return }
        let snapped = CGSize(
            width: snapToGrid(value: size.width, gridSize: gridSize),
            height: snapToGrid(value: size.height, gridSize: gridSize)
        )
        selections[index].rect.size = snapped
    }

    func setSelectionRect(id: UUID, rect: CGRect) {
        guard let index = selections.firstIndex(where: { $0.id == id }) else { return }
        selections[index].rect = rect
    }

    // MARK: - 导出

    func exportSelections() async {
        guard let url = sourceImageURL, !selections.isEmpty else { return }

        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "导出"
        panel.message = "选择导出文件夹"

        guard panel.runModal() == .OK, let directoryURL = panel.url else { return }

        do {
            let _ = try await ExportService.export(
                selections: selections,
                from: url,
                outputSize: outputSize,
                backgroundRemover: backgroundRemover,
                to: directoryURL,
                baseName: sourceFileName
            )
        } catch {
            print("导出失败: \(error.localizedDescription)")
        }
    }
}
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/ViewModels/AppViewModel.swift
git commit -m "feat: 添加 AppViewModel，管理图片加载、选区和导出逻辑"
```

---

### 任务 8：网格叠加视图

**涉及文件：**
- 新建：`Sources/PicSplit/Views/GridOverlay.swift`

- [ ] **步骤 1：创建 GridOverlay.swift**

```swift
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
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Views/GridOverlay.swift
git commit -m "feat: 添加 GridOverlay 视图，在工作区渲染网格线"
```

---

### 任务 9：选区叠加视图

**涉及文件：**
- 新建：`Sources/PicSplit/Views/SelectionOverlay.swift`

- [ ] **步骤 1：创建 SelectionOverlay.swift**

```swift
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
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Views/SelectionOverlay.swift
git commit -m "feat: 添加 SelectionOverlay，支持拖拽移动、四角缩放和拖拽创建选区"
```

---

### 任务 10：工作区视图

**涉及文件：**
- 新建：`Sources/PicSplit/Views/WorkspaceView.swift`

- [ ] **步骤 1：创建 WorkspaceView.swift**

```swift
import SwiftUI
import UniformTypeIdentifiers

struct WorkspaceView: View {
    @Environment(AppViewModel.self) private var model
    @State private var isShiftPressed = false
    @State private var isSpacePressed = false

    var body: some View {
        GeometryReader { geometry in
            let viewSize = geometry.size

            ZStack {
                Color.black.opacity(0.9)

                if let image = model.displayImage {
                    let displaySize = fitSize(model.displaySize, in: viewSize)

                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: displaySize.width, height: displaySize.height)
                        .position(x: viewSize.width / 2, y: viewSize.height / 2)
                        .scaleEffect(model.zoomScale)
                        .offset(model.panOffset)

                    if model.showGrid {
                        GridOverlay(
                            imageSize: model.displaySize,
                            viewSize: viewSize,
                            gridSize: model.gridSize
                        )
                    }

                    SelectionOverlay(
                        selections: model.selections,
                        selectedID: model.selectedID,
                        imageSize: model.displaySize,
                        viewSize: viewSize,
                        isDragging: model.isDraggingSelection,
                        dragRect: model.currentDragRect,
                        onSelect: { model.selectedID = $0 },
                        onMove: { id, origin in model.moveSelection(id: id, to: origin) },
                        onResize: { id, size in model.resizeSelection(id: id, to: size) }
                    )
                } else {
                    emptyState
                }
            }
            .gesture(spaceDragGesture)
            .gesture(selectionDragGesture)
            .onMagnifyGesture { value in
                model.zoomScale = max(0.1, min(10, model.zoomScale * value))
            }
            .onKeyPress(.space, phases: .all) { phase in
                isSpacePressed = phase.isActive
                return .handled
            }
            .onKeyPress(.shift, phases: .all) { phase in
                isShiftPressed = phase.isActive
                return .handled
            }
            .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                handleDrop(providers: providers)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("拖拽图片到此处或 File → Open 打开")
                .font(.title3)
                .foregroundColor(.secondary)
        }
    }

    private var selectionDragGesture: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                if isSpacePressed { return }
                if !model.isDraggingSelection {
                    model.isDraggingSelection = true
                    model.dragStart = value.startLocation
                }
                model.dragCurrent = value.location
            }
            .onEnded { _ in
                guard model.isDraggingSelection else { return }
                model.commitDragSelection(constrainSquare: isShiftPressed)
            }
    }

    private var spaceDragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard isSpacePressed else { return }
                model.panOffset = CGSize(
                    width: model.panOffset.width + value.translation.width,
                    height: model.panOffset.height + value.translation.height
                )
            }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
            guard let data = data as? Data,
                  let path = String(data: data, encoding: .utf8),
                  let url = URL(string: path) else { return }
            DispatchQueue.main.async {
                model.openImage(url: url)
            }
        }
        return true
    }
}
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Views/WorkspaceView.swift
git commit -m "feat: 添加 WorkspaceView，包含图片显示、手势交互、拖放导入和空状态"
```

---

### 任务 11：选区面板视图

**涉及文件：**
- 新建：`Sources/PicSplit/Views/SelectionPanel.swift`

- [ ] **步骤 1：创建 SelectionPanel.swift**

```swift
import SwiftUI

struct SelectionPanel: View {
    @Environment(AppViewModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            Text("选区 (\(model.selections.count))")
                .font(.headline)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            if model.selections.isEmpty {
                Spacer()
                Text("暂无选区\n拖拽工作区创建选区")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(model.selections) { selection in
                            SelectionRow(
                                selection: selection,
                                isSelected: selection.id == model.selectedID,
                                outputSize: model.outputSize
                            )
                            .onTapGesture { model.selectedID = selection.id }
                        }
                    }
                    .padding(8)
                }
            }

            Divider()

            // 底部操作栏
            HStack {
                Button(action: { Task { await model.exportSelections() } }) {
                    Label("导出全部", systemImage: "square.and.arrow.up")
                }
                .disabled(model.selections.isEmpty)
                .buttonStyle(.borderedProminent)

                Spacer()

                Button(action: { model.deleteSelection() }) {
                    Image(systemName: "trash")
                }
                .disabled(model.selectedID == nil)
            }
            .padding(8)
        }
        .frame(minWidth: 220)
    }
}

struct SelectionRow: View {
    let selection: SelectionModel
    let isSelected: Bool
    let outputSize: CGSize

    var body: some View {
        VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 4)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                )
                .frame(height: 60)
                .overlay(
                    Text("选区")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                )

            HStack {
                Text("(\(Int(selection.rect.origin.x)), \(Int(selection.rect.origin.y)))")
                    .font(.caption2)
                Text("\(Int(selection.rect.width))×\(Int(selection.rect.height))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Spacer()
                Text("→ \(Int(outputSize.width))×\(Int(outputSize.height))")
                    .font(.caption2)
                    .foregroundColor(.accentColor)
            }
        }
        .padding(6)
        .background(isSelected ? Color.accentColor.opacity(0.08) : Color.clear)
        .cornerRadius(6)
    }
}
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/Views/SelectionPanel.swift
git commit -m "feat: 添加 SelectionPanel，包含选区列表、尺寸信息和导出/删除操作"
```

---

### 任务 12：ContentView 组装

**涉及文件：**
- 新建：`Sources/PicSplit/ContentView.swift`

- [ ] **步骤 1：创建 ContentView.swift（含键盘快捷键）**

```swift
import SwiftUI

struct ContentView: View {
    @State private var model = AppViewModel()

    var body: some View {
        NavigationSplitView {
            SelectionPanel()
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        } detail: {
            WorkspaceView()
        }
        .environment(model)
        .navigationTitle(model.sourceFileName.isEmpty ? "PicSplit" : model.sourceFileName)
        .toolbar { toolbarContent }
        .onKeyPress(.delete) { phase in
            if phase == .down { model.deleteSelection() }
            return .handled
        }
        .onKeyPress("g", modifiers: .command) { phase in
            if phase == .down { model.showGrid.toggle() }
            return .handled
        }
        .onKeyPress("e", modifiers: .command) { phase in
            if phase == .down { Task { await model.exportSelections() } }
            return .handled
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            // 网格大小选择器
            Picker("网格", selection: Binding(
                get: { Int(model.gridSize) },
                set: { model.gridSize = CGFloat($0) }
            )) {
                Text("16").tag(16)
                Text("32").tag(32)
                Text("64").tag(64)
            }

            // 输出尺寸选择器
            Picker("输出", selection: Binding(
                get: { Int(model.outputSize.width) },
                set: { model.outputSize = CGSize(width: $0, height: $0) }
            )) {
                Text("16×16").tag(16)
                Text("32×32").tag(32)
                Text("64×64").tag(64)
            }

            // 网格开关
            Button(action: { model.showGrid.toggle() }) {
                Image(systemName: model.showGrid ? "grid" : "grid")
                    .foregroundColor(model.showGrid ? .accentColor : .secondary)
            }
            .help("切换网格 (⌘G)")

            // 去背景开关
            Button(action: { model.backgroundRemover.isEnabled.toggle() }) {
                Image(systemName: model.backgroundRemover.isEnabled
                    ? "person.crop.circle.badge.checkmark"
                    : "person.crop.circle")
                    .foregroundColor(model.backgroundRemover.isEnabled ? .accentColor : .secondary)
            }
            .help("去背景")

            // 导出按钮
            Button(action: { Task { await model.exportSelections() } }) {
                Image(systemName: "square.and.arrow.up")
            }
            .help("导出选区 (⌘E)")
            .disabled(model.selections.isEmpty)
        }
    }
}
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/ContentView.swift
git commit -m "feat: 添加 ContentView，包含双面板布局、工具栏和键盘快捷键"
```

---

### 任务 13：菜单命令

**涉及文件：**
- 修改：`Sources/PicSplit/PicSplitApp.swift`

- [ ] **步骤 1：更新 PicSplitApp.swift，添加完整菜单**

```swift
import SwiftUI
import AppKit

@main
struct PicSplitApp: App {
    @State private var model = AppViewModel()

    var body: some Scene {
        Window("PicSplit", id: "main") {
            ContentView()
                .environment(model)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandGroup(after: .newItem) {
                Button("打开图片...") { openImageFile() }
                    .keyboardShortcut("o", modifiers: .command)

                Divider()

                Button("打开项目...") { openProjectFile() }
                Button("保存") { model.saveProject() }
                    .keyboardShortcut("s", modifiers: .command)
                Button("另存为...") { model.saveProjectAs() }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
            }

            CommandGroup(after: .saveItem) {
                Button("导出选区...") {
                    Task { await model.exportSelections() }
                }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(model.selections.isEmpty)
            }

            CommandMenu("视图") {
                Button("切换网格") { model.showGrid.toggle() }
                    .keyboardShortcut("g", modifiers: .command)

                Divider()

                Button("实际大小") { model.zoomScale = 1.0 }
                    .keyboardShortcut("0", modifiers: .command)

                Button("放大") { model.zoomScale = min(10, model.zoomScale * 1.25) }
                    .keyboardShortcut("=", modifiers: .command)

                Button("缩小") { model.zoomScale = max(0.1, model.zoomScale / 1.25) }
                    .keyboardShortcut("-", modifiers: .command)
            }
        }
    }

    private func openImageFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp, .webP, .heic]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.openImage(url: url)
    }

    private func openProjectFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [ProjectFileService.utType]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.loadProject(from: url)
    }
}
```

- [ ] **步骤 2：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 3：提交**

```bash
git add Sources/PicSplit/PicSplitApp.swift
git commit -m "feat: 添加菜单命令，包含打开、保存、导出、网格切换和缩放"
```

---

### 任务 14：项目文件保存/加载

**涉及文件：**
- 新建：`Sources/PicSplit/Services/ProjectFileService.swift`
- 新建：`Tests/PicSplitTests/ProjectModelTests.swift`
- 修改：`Sources/PicSplit/ViewModels/AppViewModel.swift`

- [ ] **步骤 1：创建测试**

```swift
import XCTest
@testable import PicSplit

final class ProjectModelTests: XCTestCase {
    func testProjectEncodeDecode() throws {
        let project = ProjectModel(
            sourceImagePath: "/Users/test/image.png",
            selections: [
                SelectionModel(rect: CGRect(x: 0, y: 0, width: 32, height: 32)),
                SelectionModel(rect: CGRect(x: 64, y: 128, width: 64, height: 64)),
            ],
            outputSize: CGSize(width: 32, height: 32),
            gridSize: 16
        )

        let encoder = JSONEncoder()
        let data = try encoder.encode(project)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(ProjectModel.self, from: data)

        XCTAssertEqual(decoded.sourceImagePath, project.sourceImagePath)
        XCTAssertEqual(decoded.selections.count, 2)
        XCTAssertEqual(decoded.selections[0].rect.width, 32)
        XCTAssertEqual(decoded.outputSize, project.outputSize)
        XCTAssertEqual(decoded.gridSize, 16)
    }
}
```

- [ ] **步骤 2：运行测试确认状态**

运行：`swift test --filter ProjectModelTests`
预期：通过（macOS 14+ 的 CGRect 原生支持 Codable）

- [ ] **步骤 3：创建 ProjectFileService.swift**

```swift
import Foundation
import UniformTypeIdentifiers

struct ProjectFileService {
    static let fileExtension = "picsplit"
    static let utType = UTType(filenameExtension: fileExtension) ?? .json

    static func save(_ project: ProjectModel, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(project)
        try data.write(to: url)
    }

    static func load(from url: URL) throws -> ProjectModel {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        return try decoder.decode(ProjectModel.self, from: data)
    }
}
```

- [ ] **步骤 4：在 AppViewModel 中添加保存/加载方法**

在 `AppViewModel` 末尾追加：

```swift
// MARK: - 项目文件保存/加载

var currentProjectURL: URL?
var hasUnsavedChanges: Bool = false

func saveProject() {
    guard let url = currentProjectURL else {
        saveProjectAs()
        return
    }
    let project = ProjectModel(
        sourceImagePath: sourceImageURL?.path,
        selections: selections,
        outputSize: outputSize,
        gridSize: gridSize
    )
    do {
        try ProjectFileService.save(project, to: url)
        hasUnsavedChanges = false
    } catch {
        print("保存失败: \(error.localizedDescription)")
    }
}

func saveProjectAs() {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [ProjectFileService.utType]
    panel.nameFieldStringValue = "\(sourceFileName).\(ProjectFileService.fileExtension)"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    currentProjectURL = url
    saveProject()
}

func loadProject(from url: URL) {
    do {
        let project = try ProjectFileService.load(from: url)
        currentProjectURL = url
        gridSize = project.gridSize
        outputSize = project.outputSize
        selections = project.selections
        hasUnsavedChanges = false

        if let path = project.sourceImagePath {
            let imageURL = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: path) {
                openImage(url: imageURL)
            } else {
                relocateSourceImage(originalPath: path)
            }
        }
    } catch {
        print("加载失败: \(error.localizedDescription)")
    }
}

private func relocateSourceImage(originalPath: String) {
    let panel = NSOpenPanel()
    panel.message = "原图已移动，请重新定位: \(originalPath)"
    panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp, .webP, .heic]
    panel.allowsMultipleSelection = false
    guard panel.runModal() == .OK, let url = panel.url else { return }
    openImage(url: url)
}
```

- [ ] **步骤 5：验证编译**

运行：`swift build`
预期：编译成功

- [ ] **步骤 6：运行测试**

运行：`swift test --filter ProjectModelTests`
预期：通过

- [ ] **步骤 7：提交**

```bash
git add Sources/PicSplit/Services/ProjectFileService.swift Sources/PicSplit/ViewModels/AppViewModel.swift Tests/PicSplitTests/ProjectModelTests.swift
git commit -m "feat: 添加项目文件保存/加载，支持 .picsplit 格式和原图重新定位"
```

---

### 任务 15：编译修复和集成测试

**涉及文件：**
- 可能需要修改：`Package.swift`

- [ ] **步骤 1：完整编译并修复所有错误**

运行：`swift build 2>&1`
预期：编译成功 — 检查并修复所有错误

- [ ] **步骤 2：运行全部测试**

运行：`swift test 2>&1`
预期：全部测试通过

- [ ] **步骤 3：Release 编译**

运行：`swift build -c release`
预期：编译成功

- [ ] **步骤 4：最终提交**

```bash
git add -A
git commit -m "fix: 修复编译问题，确认 release 版本构建成功"
```
