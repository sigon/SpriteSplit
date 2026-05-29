import Foundation
import CoreGraphics

struct SelectionModel: Identifiable, Codable, Equatable {
    var id: UUID
    var rect: CGRect

    init(id: UUID = UUID(), rect: CGRect = .zero) {
        self.id = id
        self.rect = rect
    }
}
