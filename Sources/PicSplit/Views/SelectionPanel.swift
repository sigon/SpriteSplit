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
