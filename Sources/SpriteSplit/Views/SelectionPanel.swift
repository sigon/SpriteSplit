import SwiftUI
import AppKit

struct SelectionPanel: View {
    @Environment(AppViewModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            HStack {
                Text("\(L10n.selections) (\(model.selections.count))")
                    .font(.headline)
                Spacer()
                if !model.sourceFileName.isEmpty {
                    Text(model.sourceFileName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 4)

            Divider()

            if model.selections.isEmpty {
                Spacer()
                Text(L10n.noSelections)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach($model.selections) { $selection in
                            let src: NSImage? = {
                                // 去背景 → 用该选区容差对应的蒙版图裁剪
                                if selection.removeBg,
                                   let masked = model.backgroundRemover.maskedImage(tolerance: selection.bgTolerance) {
                                    return NSImage(cgImage: masked,
                                        size: NSSize(width: masked.width, height: masked.height))
                                }
                                return model.displayImage
                            }()

                            SelectionRowView(
                                selection: $selection,
                                isSelected: selection.id == model.selectedID,
                                outputSize: model.outputSize,
                                sourceImage: src,
                                onDelete: {
                                    model.selectedID = selection.id
                                    model.deleteSelection()
                                }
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
                    Label(L10n.exportAll, systemImage: "square.and.arrow.up")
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
        .frame(minWidth: 240)
    }
}

struct SelectionRowView: View {
    @Binding var selection: SelectionModel
    let isSelected: Bool
    let outputSize: CGSize
    let sourceImage: NSImage?
    var onDelete: (() -> Void)?

    var body: some View {
        VStack(spacing: 2) {
            // 名称 + 删除按钮
            HStack(spacing: 4) {
                TextField(L10n.name, text: $selection.name)
                    .font(.caption)
                    .textFieldStyle(.roundedBorder)
                    .disabled(sourceImage == nil)

                Button(action: { onDelete?() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.deleteSelection)
            }

            // 缩略图
            thumbnailView
                .aspectRatio(selection.rect.width / selection.rect.height, contentMode: .fit)
                .frame(maxWidth: 180, maxHeight: 80)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? Color.accentColor : Color.white.opacity(0.2),
                                lineWidth: isSelected ? 2 : 1)
                )

            // 尺寸 + 输出
            HStack {
                Text("\(Int(selection.rect.width))×\(Int(selection.rect.height))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Spacer()
                Text("→ \(Int(outputSize.width))×\(Int(outputSize.height))")
                    .font(.caption2)
                    .foregroundColor(.accentColor)
            }

            // 去背景开关 + 容差
            HStack(spacing: 4) {
                Toggle(L10n.removeBg, isOn: $selection.removeBg)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(.caption2)

                if selection.removeBg {
                    Slider(value: $selection.bgTolerance, in: 0.02...0.40, step: 0.01)
                        .controlSize(.mini)
                    Text(String(format: "%.2f", selection.bgTolerance))
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundColor(.secondary)
                }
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

        guard cropRect.intersects(CGRect(origin: .zero, size: imageSize)) else { return nil }
        let clamped = cropRect.intersection(CGRect(origin: .zero, size: imageSize))

        let flippedY = imageSize.height - clamped.origin.y - clamped.height
        let result = NSImage(size: clamped.size)
        result.lockFocus()
        source.draw(
            in: NSRect(origin: .zero, size: clamped.size),
            from: NSRect(x: clamped.origin.x, y: flippedY, width: clamped.width, height: clamped.height),
            operation: .copy, fraction: 1.0
        )
        result.unlockFocus()
        return result
    }
}
