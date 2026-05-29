import XCTest
@testable import SpriteSplit

final class GeometryHelpersTests: XCTestCase {
    func testSnapToGrid() {
        XCTAssertEqual(snapToGrid(value: 47, gridSize: 16), 48)
        XCTAssertEqual(snapToGrid(value: 7, gridSize: 16), 0)
        XCTAssertEqual(snapToGrid(value: 32, gridSize: 32), 32)
    }

    func testClampRect() {
        let bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
        let result = clampRect(CGRect(x: -5, y: 90, width: 20, height: 20), to: bounds)
        XCTAssertEqual(result, CGRect(x: 0, y: 80, width: 20, height: 20))
    }

    func testImageToViewTransform() {
        let imageSize = CGSize(width: 200, height: 200)
        let viewSize = CGSize(width: 100, height: 100)
        let rect = imageToView(rect: CGRect(x: 50, y: 50, width: 100, height: 100),
                               imageSize: imageSize, viewSize: viewSize)
        XCTAssertEqual(rect, CGRect(x: 25, y: 25, width: 50, height: 50))
    }

    func testViewToImageTransform() {
        let imageSize = CGSize(width: 200, height: 200)
        let viewSize = CGSize(width: 100, height: 100)
        let rect = viewToImage(rect: CGRect(x: 25, y: 25, width: 50, height: 50),
                               imageSize: imageSize, viewSize: viewSize)
        XCTAssertEqual(rect, CGRect(x: 50, y: 50, width: 100, height: 100))
    }
}
