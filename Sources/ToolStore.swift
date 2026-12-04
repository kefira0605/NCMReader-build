import Combine
import Foundation

/// 收藏夹里的一项：显示名 + 沙盒里的 HTML 文件名。
struct ToolItem: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var fileName: String
    var addedAt: Date
}

/// HTML 工具收藏夹：文件复制进 App 沙盒，元数据存 UserDefaults。
final class ToolStore: ObservableObject {
    @Published private(set) var items: [ToolItem] = []

    private let defaults = UserDefaults.standard
    private let storageKey = "tools.v1"

    init() {
        load()
        removeMissingFiles()
    }

    func fileURL(for item: ToolItem) -> URL {
        AppFiles.tools.appendingPathComponent(item.fileName)
    }

    func html(for item: ToolItem) throws -> String {
        let url = fileURL(for: item)
        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) else {
            throw AppError("这个 HTML 不是 UTF-8 编码，打不开")
        }
        return text
    }

    /// 从“文件”App 选中的 URL 导入；导入的是副本，之后原文件删了也能打开。
    @discardableResult
    func importHTML(from url: URL) throws -> ToolItem {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) else {
            throw AppError("这个 HTML 不是 UTF-8 编码，换个文件试试")
        }

        let id = UUID().uuidString
        let fileName = "\(id).html"
        try FileManager.default.createDirectory(at: AppFiles.tools, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: AppFiles.tools.appendingPathComponent(fileName), options: .atomic)

        let displayName = (url.lastPathComponent as NSString).deletingPathExtension
        let item = ToolItem(
            id: id,
            name: displayName.isEmpty ? "未命名工具" : displayName,
            fileName: fileName,
            addedAt: Date()
        )
        items.insert(item, at: 0)
        save()
        return item
    }

    func rename(_ item: ToolItem, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].name = String(trimmed.prefix(40))
        save()
    }

    func delete(_ item: ToolItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items.remove(at: index)
            save()
        }
        try? FileManager.default.removeItem(at: fileURL(for: item))
    }

    func delete(at offsets: IndexSet) {
        let targets = offsets.map { items[$0] }
        targets.forEach { delete($0) }
    }

    // MARK: 持久化

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([ToolItem].self, from: data) else {
            items = []
            return
        }
        items = decoded.sorted { $0.addedAt > $1.addedAt }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: storageKey)
    }

    private func removeMissingFiles() {
        let alive = items.filter { FileManager.default.fileExists(atPath: fileURL(for: $0).path) }
        if alive.count != items.count {
            items = alive
            save()
        }
    }
}
