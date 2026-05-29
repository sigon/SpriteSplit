import Foundation
import UniformTypeIdentifiers

struct ProjectFileService {
    static let fileExtension = "spritesplit"
    static let utType = UTType(filenameExtension: fileExtension) ?? .json

    static func save(_ project: ProjectModel, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(project)
        try data.write(to: url)
    }

    static func load(from url: URL) throws -> ProjectModel {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        return try decoder.decode(ProjectModel.self, from: data)
    }
}
