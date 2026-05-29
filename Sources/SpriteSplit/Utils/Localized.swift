import Foundation

enum L10n {
    private static var isChinese: Bool {
        guard let lang = Locale.current.language.languageCode?.identifier else { return false }
        return lang == "zh"
    }

    // App
    static var appName: String { isChinese ? "SpriteSplit" : "SpriteSplit" }
    static var windowTitle: String { isChinese ? "SpriteSplit" : "SpriteSplit" }

    // Menu - File
    static var openImage: String { isChinese ? "打开图片..." : "Open Image..." }
    static var openProject: String { isChinese ? "打开项目..." : "Open Project..." }
    static var save: String { isChinese ? "保存" : "Save" }
    static var saveAs: String { isChinese ? "另存为..." : "Save As..." }
    static var exportSelections: String { isChinese ? "导出选区..." : "Export Selections..." }

    // Menu - View
    static var viewMenu: String { isChinese ? "视图" : "View" }
    static var toggleGrid: String { isChinese ? "切换网格" : "Toggle Grid" }
    static var actualSize: String { isChinese ? "实际大小" : "Actual Size" }
    static var zoomIn: String { isChinese ? "放大" : "Zoom In" }
    static var zoomOut: String { isChinese ? "缩小" : "Zoom Out" }

    // Panel
    static var selections: String { isChinese ? "选区" : "Selections" }
    static var noSelections: String { isChinese ? "暂无选区\n拖拽工作区创建选区" : "No selections\nDrag on the workspace to create" }
    static var exportAll: String { isChinese ? "导出全部" : "Export All" }
    static var removeBg: String { isChinese ? "去背景" : "Remove BG" }
    static var tolerance: String { isChinese ? "容差" : "Tolerance" }
    static var deleteSelection: String { isChinese ? "删除此选区" : "Delete this selection" }
    static var bgApplied: String { isChinese ? "已去背景" : "BG Removed" }
    static var dragOrOpen: String { isChinese ? "拖拽图片到此处或 File → Open 打开" : "Drop image here or File → Open" }
    static var name: String { isChinese ? "名称" : "Name" }
    static var apply: String { isChinese ? "应用" : "Apply" }
    static var cancel: String { isChinese ? "取消" : "Cancel" }

    // Export/Save
    static var export: String { isChinese ? "导出" : "Export" }
    static var selectExportDir: String { isChinese ? "选择导出文件夹" : "Select Export Folder" }
    static var exportFailed: String { isChinese ? "导出失败" : "Export Failed" }
    static var saveFailed: String { isChinese ? "保存失败" : "Save Failed" }
    static var loadFailed: String { isChinese ? "加载失败" : "Load Failed" }
    static var sourceMoved: String { isChinese ? "原图已移动，请重新定位" : "Source image moved, please relocate" }

    // Toolbar
    static var gridLabel: String { isChinese ? "网格" : "Grid" }
    static var outputLabel: String { isChinese ? "输出" : "Output" }
    static var toggleGridHelp: String { isChinese ? "切换网格 (⌘G)" : "Toggle Grid (⌘G)" }
    static var exportHelp: String { isChinese ? "导出选区 (⌘E)" : "Export Selections (⌘E)" }

    // Errors
    static var cannotLoadSource: String { isChinese ? "无法加载原图" : "Cannot load source image" }
    static var cannotCrop: String { isChinese ? "无法裁剪选区" : "Cannot crop selection" }
    static var cannotCreateFile: String { isChinese ? "无法创建导出文件" : "Cannot create export file" }
    static var cannotWriteFile: String { isChinese ? "无法写入导出文件" : "Cannot write export file" }
}
