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

    @MainActor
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
