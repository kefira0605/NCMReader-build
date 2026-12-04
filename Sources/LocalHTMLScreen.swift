import SwiftUI

struct LocalHTMLDocument: Identifiable {
    let id = UUID()
    let name: String
    let html: String
}

struct LocalHTMLScreen: View {
    let document: LocalHTMLDocument
    @Environment(\.dismiss) private var dismiss

    @State private var shareItem: ShareItem?
    @State private var errorMessage: String?
    @State private var exportedName: String?

    var body: some View {
        NavigationStack {
            HTMLViewerView(
                html: document.html,
                onExported: { url in
                    shareItem = ShareItem(url: url)
                    exportedName = url.lastPathComponent
                },
                onError: { message in
                    errorMessage = message
                }
            )
            .ignoresSafeArea(edges: .bottom)
            .overlay(alignment: .top) {
                if let exportedName {
                    Text("已存到「文件 → 我的 iPhone → 书库 → 导出」\n\(exportedName)")
                        .font(.caption)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.top, 8)
                        .padding(.horizontal, 16)
                }
            }
            .navigationTitle(document.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("关闭")
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.url])
            }
            .alert("出错了", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
}
