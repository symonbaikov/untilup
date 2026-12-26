import Foundation
import Storage
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    /// Declared in project.yml.
    static let untilupHistory = UTType(exportedAs: "app.untilup.history")
}

/// A copy of the history, on its way to where the user wants it.
struct HistoryFile: FileDocument {
    static let readableContentTypes: [UTType] = [.untilupHistory]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }

    static var name: String { "Untilup \(Date.now.formatted(.iso8601.year().month().day()))" }

    /// Not on the main thread: the file may have to come out of iCloud Drive first.
    @concurrent static func read(_ url: URL) async throws -> HistoryCopy {
        let isOpen = url.startAccessingSecurityScopedResource()
        defer { if isOpen { url.stopAccessingSecurityScopedResource() } }
        var problem: NSError?
        var result: Result<Data, any Error>?
        NSFileCoordinator().coordinate(readingItemAt: url, error: &problem) { place in
            result = Result { try Data(contentsOf: place) }
        }
        if let problem { throw problem }
        return try HistoryCopy(result?.get() ?? Data())
    }
}
