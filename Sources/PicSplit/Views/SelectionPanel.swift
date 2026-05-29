import SwiftUI
import AppKit

struct SelectionPanel: View {
    @Environment(AppViewModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            // 去背景开关 + 容差
            VStack(spacing: 4) {
                HStack {
                    Text("选区 (\(model.selections.count))")
                        .font(.headline)
                    Spacer()
                    Button(action: {
                        model.removeBackground.toggle()
                        if model.removeBackground, let img = model.displayImage {
                            Task { await model.backgroundRemover.process(image: img) }
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: model.removeBackground
                                ? "person.crop.circle.badge.checkmark"
                                : "person.crop.circle")
                            Text(model.removeBackground ? "已去背景" : "去背景")
                                .font(.caption)
                        }
                    }
                    .buttonStyle(.borderless)
                }

                if model.removeBackground {
                    HStack(spacing: 8) {
                        Text("容差")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Slider(value: Binding(
                            get: { Double(model.backgroundRemover.tolerance) },
                            set: {
                                model.backgroundRemover.tolerance = Float($0)
                                if let img = model.displayImage {
                                    Task { await model.backgroundRemover.process(image: img) }
                                }
                            }
                        ), in: 0.02...0.40, step: 0.01)
                        Text(String(format: "%.2f", model.backgroundRemover.tolerance))
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 6)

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
                            let source: NSImage? = {
                                if model.removeBackground,
                                   let masked = model.backgroundRemover.maskedFullImage {
                                    return NSImage(cgImage: masked,
                                        size: NSSize(width: masked.width, height: masked.height))
                                }
                                return model.displayImage
                            }()

                            SelectionRow(
                                selection: selection,
                                isSelected: selection.id == model.selectedID,
                                outputSize: model.outputSize,
                                sourceImage: source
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
            thumbnailView
                .aspectRatio(selection.rect.width / selection.rect.height, contentMode: .fit)
                .frame(maxWidth: 180, maxHeight: 80)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? Color.accentColor : Color.white.opacity(0.2), lineWidth: isSelected ? 2 : 1)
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
            operation: .copy,
            fraction: 1.0
        )
        result.unlockFocus()
        return result
    }
}
