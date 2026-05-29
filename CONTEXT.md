# PicSplit — Context

A Mac-native image cropping tool for extracting sprite/asset regions from AI-generated images.

## Domain Glossary

- **选区 (Selection)**: A rectangular region placed on the source image for export. Multiple selections can overlap. Created by drag-to-place in the workspace. Edges snap to the active grid when moved or resized. Minimum size is 1 grid unit. Cannot extend beyond image bounds. Hold Shift while dragging to constrain to 1:1 square.
- **网格 (Grid)**: A visual overlay on the workspace at a configurable spacing (16×16, 32×32, 64×64). Selection edges snap to grid lines. Toggled via Cmd+G or toolbar button.
- **输出尺寸 (Output Size)**: The target pixel dimensions each selection is scaled to on export (e.g., 32×32). A global setting applied to all selections. Supports presets (16×16, 32×32, 64×64) and custom input. Distinct from the selection's pixel size on the source image.
- **原图 (Source Image)**: The image loaded by the user, displayed in the workspace panel.
- **去背景 (Background Removal)**: Uses macOS Vision framework (`VNGenerateForegroundInstanceMaskRequest`, macOS 14+) to detect and remove the background from the entire source image. Applied once; results visible in both workspace and selection previews. Controlled via a toggle in the toolbar; silently disables on detection failure.
- **工作区 (Workspace Panel)**: Left panel showing the source image with grid overlay where users create and adjust selections. Supports zoom (scroll wheel/trackpad, Cmd+/-, Cmd+0 fit-to-window) and pan (Space+drag). Displays a drop-target prompt ("拖拽图片到此处或 File → Open 打开") when no image is loaded.
- **选区面板 (Selection Panel)**: Right panel listing all selections with background-removed thumbnails, coordinates, and original pixel dimensions. Single-select; clicking a selection navigates the workspace to that selection.
- **项目文件 (Project File)**: A `.picsplit` file that stores a reference to the source image path and all selection data. Autosaves session state; prompts to save on close if unsaved changes. If the source image is moved, prompts to relocate it on open.

## Key Decisions

- Target platform: macOS 14+ (Sonoma)
- Framework: SwiftUI
- Single-window application
- No undo/redo
- Export format: PNG only (transparency support needed)
- Selections can overlap; each exports as an independent file
- Export naming: `{source_filename}_{index}.png`
- Pan is Space+drag; creating selection is direct drag (no modifier)
- Menus: File, Edit, View; no Preferences window; settings on toolbar
- Large images: display at screen-resolution downsampled; export crops from original resolution
- Empty state: blank workspace with drop-target prompt text
- Keyboard shortcuts: Cmd+O (Open), Cmd+S (Save), Cmd+Shift+S (Save As), Cmd+E (Export All), Cmd+0 (Fit), Cmd+= (Zoom In), Cmd+- (Zoom Out), Cmd+G (Toggle Grid), Delete (Remove Selection)
