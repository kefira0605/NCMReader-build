import SwiftUI
import UniformTypeIdentifiers

struct LibraryScreen: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var downloader: DownloadManager
    @Binding var showSettings: Bool

    @State private var html: String?
    @State private var errorMessage: String?
    @State private var banner: String?
    @State private var isLoading = false
    @State private var isSyncing = false
    @State private var showHTMLImporter = false
    @State private var loadGeneration = 0

    var body: some View {
        ZStack(alignment: .top) {
            if let html {
                LibraryWebView(
                    html: html,
                    baseURL: URL(string: settings.baseURL),
                    onDownload: { path in
                        Task { await downloader.download(path: path, settings: settings) }
                    }
                )
                .ignoresSafeArea(edges: .bottom)
            } else if isLoading {
                VStack(spacing: 14) {
                    ProgressView()
                    Text("正在拉取书库索引…")
                        .foregroundStyle(.secondary)
                }
            } else {
                ContentUnavailableView {
                    Label("书库没有加载", systemImage: "books.vertical")
                } description: {
                    Text(errorMessage ?? "请检查 WebDAV 设置")
                } actions: {
                    Button("重试") {
                        Task { await reload() }
                    }
                    Button("打开本地 HTML") {
                        showHTMLImporter = true
                    }
                    Button("设置") {
                        showSettings = true
                    }
                }
            }

            if let banner, html != nil {
                Text(banner)
                    .font(.caption)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.top, 8)
                    .padding(.horizontal, 16)
            }

            if downloader.isDownloading {
                Color.black.opacity(0.18)
                    .ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView()
                    Text("正在下载…")
                        .font(.subheadline)
                }
                .padding(24)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                .frame(maxHeight: .infinity, alignment: .center)
            }
        }
        .navigationTitle("书库")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showHTMLImporter = true
                } label: {
                    Image(systemName: "doc.text")
                }
                .accessibilityLabel("打开本地 HTML")
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                if isSyncing {
                    ProgressView()
                } else {
                    Button {
                        Task { await reload() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .task {
            await initialLoad()
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SetupView(settings: settings, onSaved: {
                    Task { await reload() }
                })
            }
        }
        .sheet(item: $downloader.shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .fileImporter(
            isPresented: $showHTMLImporter,
            allowedContentTypes: [.html]
        ) { result in
            switch result {
            case .success(let url):
                Task { @MainActor in
                    openLocalHTML(url)
                }
            case .failure(let error):
                banner = "打开本地 HTML 失败：\(error.localizedDescription)"
            }
        }
        .alert("下载失败", isPresented: Binding(
            get: { downloader.errorMessage != nil },
            set: { if !$0 { downloader.errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(downloader.errorMessage ?? "")
        }
    }

    @MainActor
    private func initialLoad() async {
        if html == nil, let cached = IndexCache.load() {
            html = cached
            banner = "当前显示缓存索引，点右上角同步"
        }
        await reload()
    }

    @MainActor
    private func reload() async {
        guard !isSyncing else { return }
        isSyncing = true
        let generation = loadGeneration
        if html == nil {
            isLoading = true
        }
        defer {
            isSyncing = false
            isLoading = false
        }

        do {
            let client = WebDAVClient(settings: settings)
            let fetched = try await client.fetchIndexHTML()
            guard generation == loadGeneration else { return }
            html = fetched
            errorMessage = nil
            banner = nil
            Task.detached(priority: .utility) { try? IndexCache.save(fetched) }
        } catch {
            guard generation == loadGeneration else { return }
            let message = (error as? AppError)?.message ?? error.localizedDescription
            if html == nil {
                errorMessage = message
            } else {
                banner = "同步失败：\(message)"
            }
        }
    }

    @MainActor
    private func openLocalHTML(_ url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            guard let text = String(data: data, encoding: .utf8) else {
                throw AppError("本地 HTML 不是 UTF-8 编码，暂时无法打开")
            }
            loadGeneration += 1
            html = text
            isLoading = false
            errorMessage = nil
            banner = "本地 HTML：\(url.lastPathComponent) · 点右上角刷新回到云端"
        } catch {
            banner = "打开本地 HTML 失败：\(error.localizedDescription)"
        }
    }
}
