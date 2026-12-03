import Foundation

enum IndexCache {
    static var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("LibraryIndex.html")
    }

    static func load() -> String? {
        guard let data = try? Data(contentsOf: fileURL),
              let html = String(data: data, encoding: .utf8),
              !html.isEmpty else {
            return nil
        }
        return html
    }

    static func save(_ html: String) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try html.write(to: fileURL, atomically: true, encoding: .utf8)
    }
}
