import SwiftUI
import WebKit

struct LocalHTMLDocument: Identifiable {
    let id = UUID()
    let name: String
    let html: String
}

struct LocalHTMLScreen: View {
    let document: LocalHTMLDocument
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            LocalHTMLWebView(html: document.html)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(document.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel("关闭本地 HTML")
                    }
                }
        }
    }
}

private struct LocalHTMLWebView: UIViewRepresentable {
    let html: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        webView.loadHTMLString(html, baseURL: nil)
        context.coordinator.loadedHTML = html
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.loadedHTML != html else { return }
        context.coordinator.loadedHTML = html
        webView.loadHTMLString(html, baseURL: nil)
    }

    final class Coordinator {
        var loadedHTML: String?
    }
}
