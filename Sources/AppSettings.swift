import Combine
import Foundation

final class AppSettings: ObservableObject {
    @Published var baseURL: String
    @Published var username: String
    @Published var indexPath: String
    @Published var password: String

    private let defaults = UserDefaults.standard
    private let service = Bundle.main.bundleIdentifier ?? "io.github.ncmreader.app"
    private let passwordAccount = "webdav-password"

    init() {
        baseURL = defaults.string(forKey: "webdav.baseURL") ?? "https://pan.lansod.cn/dav"
        username = defaults.string(forKey: "webdav.username") ?? ""
        indexPath = defaults.string(forKey: "webdav.indexPath") ?? "小说书库/书库索引.html"
        password = Keychain.read(service: service, account: passwordAccount)
    }

    var isConfigured: Bool {
        guard let url = URL(string: baseURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            return false
        }
        return !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !password.isEmpty
            && !indexPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func save() throws {
        let trimmedURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            throw AppError("WebDAV 地址必须是完整的 http:// 或 https:// 地址")
        }

        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUser.isEmpty else {
            throw AppError("请填写 WebDAV 用户名")
        }
        guard !password.isEmpty else {
            throw AppError("请填写 WebDAV 密码")
        }

        let trimmedPath = indexPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPath.isEmpty else {
            throw AppError("请填写索引文件路径")
        }

        baseURL = trimmedURL
        username = trimmedUser
        indexPath = trimmedPath

        defaults.set(baseURL, forKey: "webdav.baseURL")
        defaults.set(username, forKey: "webdav.username")
        defaults.set(indexPath, forKey: "webdav.indexPath")
        try Keychain.save(password, service: service, account: passwordAccount)
    }
}
