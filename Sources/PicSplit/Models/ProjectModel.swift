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
