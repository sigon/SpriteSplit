import Foundation
import CoreGraphics

struct SelectionModel: Identifiable, Codable, Equatable {
    var id: UUID
    var rect: CGRect
    var removeBg: Bool = false
    var bgTolerance: Float = 0.15
    var name: String = ""

    init(id: UUID = UUID(), rect: CGRect = .zero) {
        self.id = id
        self.rect = rect
    }
}
