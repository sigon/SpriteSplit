import SwiftUI
import AppKit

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
                                outputSize: model.outputSize,
                                sourceImage: model.displayImage
                            )
                            .onTapGesture { model.selectedID = selection.id }
                        }
                    }
                    .padding(8)
                }
            }

            Divider()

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
    let sourceImage: NSImage?

    var body: some View {
        VStack(spacing: 4) {
            // 预览图：保持原始宽高比
            thumbnailView
                .aspectRatio(selection.rect.width / selection.rect.height, contentMode: .fit)
                .frame(maxWidth: 180, maxHeight: 80)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? Color.accentColor : Color.white.opacity(0.2), lineWidth: isSelected ? 2 : 1)
                )

            // 信息栏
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
        .background(isSelected ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
        .cornerRadius(6)
    }

    @ViewBuilder
    private var thumbnailView: some View {
        if let cropped = croppedImage {
            Image(nsImage: cropped)
                .resizable()
                .aspectRatio(contentMode: .fit)
        } else {
            Rectangle()
                .fill(Color.secondary.opacity(0.15))
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(.secondary.opacity(0.5))
                )
        }
    }

    private var croppedImage: NSImage? {
        guard let source = sourceImage else { return nil }

        let imageSize = source.size
        let cropRect = selection.rect

        // 确保裁剪区域在图片范围内
        guard cropRect.intersects(CGRect(origin: .zero, size: imageSize)) else { return nil }
        let clamped = cropRect.intersection(CGRect(origin: .zero, size: imageSize))

        // NSImage 内部坐标系原点在左下角，draw(from:) 使用 NSImage 自身坐标
        // source.size 的 height 是图片高度，从底部算
        let flippedY = imageSize.height - clamped.origin.y - clamped.height

        let result = NSImage(size: clamped.size)
        result.lockFocus()
        source.draw(
            in: NSRect(origin: .zero, size: clamped.size),
            from: NSRect(x: clamped.origin.x, y: flippedY, width: clamped.width, height: clamped.height),
            operation: .copy,
            fraction: 1.0
        )
        result.unlockFocus()

        return result
    }
}
