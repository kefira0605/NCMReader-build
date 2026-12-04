import Foundation

/// App 沙盒里的固定目录：导出结果、收藏的工具 HTML。
enum AppFiles {
    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var exports: URL {
        documents.appendingPathComponent("导出", isDirectory: true)
    }

    static var tools: URL {
        documents.appendingPathComponent("工具", isDirectory: true)
    }

    /// 把文件名里对 iOS 不友好的字符换掉，保留中文。
    static func sanitize(_ rawName: String) -> String {
        let banned = CharacterSet(charactersIn: "/\\:*?\"<>|\n\r\t")
        let cleaned = rawName
            .components(separatedBy: banned)
            .joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "导出" : String(cleaned.prefix(120))
    }

    /// 目录里已有同名文件时追加 (1)(2)…，不覆盖用户已有文件。
    static func uniqueURL(in directory: URL, name: String) -> URL {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let safe = sanitize(name)
        let nsName = safe as NSString
        var base = nsName.deletingPathExtension
        if base.trimmingCharacters(in: .whitespaces).isEmpty { base = "导出" }
        let ext = nsName.pathExtension
        func make(_ stem: String) -> URL {
            ext.isEmpty
                ? directory.appendingPathComponent(stem)
                : directory.appendingPathComponent("\(stem).\(ext)")
        }
        var candidate = make(base)
        var counter = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = make("\(base) (\(counter))")
            counter += 1
        }
        return candidate
    }

    @discardableResult
    static func write(data: Data, name: String) throws -> URL {
        let url = uniqueURL(in: exports, name: name)
        try data.write(to: url, options: .atomic)
        return url
    }
}
