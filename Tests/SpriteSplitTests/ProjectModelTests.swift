import XCTest
@testable import SpriteSplit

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
