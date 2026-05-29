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

        // 设置全图源，预计算默认容差蒙版
        if let cg = displayImage?.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            backgroundRemover.setSource(cg)
        }
    }

    // MARK: - 选区操作

    func selectNextID() {
        selectedID = selections.first?.id
    }

    func commitDragSelection(constrainSquare: Bool) {
        guard var rect = currentDragRect else { return }

        // 最小选区 4 像素（image 空间坐标）
        if rect.width < 4 || rect.height < 4 { return }

        // 始终正方形
        let side = max(rect.width, rect.height)
        rect = CGRect(x: rect.origin.x, y: rect.origin.y, width: side, height: side)

        let snapped = CGRect(
            x: snapToGrid(value: rect.origin.x, gridSize: gridSize),
            y: snapToGrid(value: rect.origin.y, gridSize: gridSize),
            width: snapToGrid(value: rect.width, gridSize: gridSize),
            height: snapToGrid(value: rect.height, gridSize: gridSize)
        )

        var selection = SelectionModel(rect: snapped)
        selection.name = "\(sourceFileName)_\(selections.count + 1)"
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
        var sel = selections[index]
        // 移动也只用 1px 步长，不做 32px 跳
        sel.rect.origin = CGPoint(
            x: snapToGrid(value: origin.x, gridSize: 1),
            y: snapToGrid(value: origin.y, gridSize: 1)
        )
        selections[index] = sel  // 替换整个元素触发 @Observable 更新
    }

    func resizeSelection(id: UUID, to size: CGSize) {
        guard let index = selections.firstIndex(where: { $0.id == id }) else { return }
        var sel = selections[index]
        let step = max(1, gridSize / 4)  // resize 用更细的步长
        sel.rect.size = CGSize(
            width: snapToGrid(value: size.width, gridSize: step),
            height: snapToGrid(value: size.height, gridSize: step)
        )
        selections[index] = sel
    }

    func setSelectionRect(id: UUID, rect: CGRect) {
        guard let index = selections.firstIndex(where: { $0.id == id }) else { return }
        var sel = selections[index]
        sel.rect = rect
        selections[index] = sel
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
                displaySize: displaySize,
                outputSize: outputSize,
                backgroundRemover: backgroundRemover,
                to: directoryURL,
                baseName: sourceFileName
            )
        } catch {
            print("导出失败: \(error.localizedDescription)")
        }
    }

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
}
