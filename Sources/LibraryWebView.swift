import SwiftUI
import WebKit

struct LibraryWebView: UIViewRepresentable {
    let html: String
    let baseURL: URL?
    let onDownload: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.userContentController.add(context.coordinator, name: "download")
        configuration.userContentController.addUserScript(
            WKUserScript(source: Self.bridgeScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .clear

        context.coordinator.load(html: html, baseURL: baseURL, in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.loadedHTML != html {
            context.coordinator.load(html: html, baseURL: baseURL, in: webView)
        }
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "download")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var parent: LibraryWebView
        var loadedHTML: String?

        init(_ parent: LibraryWebView) {
            self.parent = parent
        }

        func load(html: String, baseURL: URL?, in webView: WKWebView) {
            loadedHTML = html
            webView.loadHTMLString(html, baseURL: baseURL)
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "download",
                  let body = message.body as? [String: Any],
                  let path = body["path"] as? String else {
                return
            }
            parent.onDownload(path)
        }
    }

    private static let bridgeScript = """
    (function () {
      if (window.__ncmBridgeInstalled) { return; }
      window.__ncmBridgeInstalled = true;

      var footer = document.querySelector('footer');
      if (footer) {
        footer.textContent = '单文件离线可用 · 点“下载”由 NCMReader 直接保存，可分享到 Reeden';
      }

      document.addEventListener('click', function (event) {
        var target = event.target;
        var link = target && target.closest ? target.closest('a.dl') : null;
        if (!link) { return; }

        event.preventDefault();
        event.stopPropagation();

        var row = link.closest('tr');
        var pathNode = row ? row.querySelector('.path') : null;
        var path = pathNode ? pathNode.textContent.trim() : '';

        if (!path || path === '—') {
          var href = link.getAttribute('href') || '';
          var marker = 'cloudreve://my/';
          var markerIndex = href.indexOf(marker);
          if (markerIndex >= 0) {
            path = decodeURIComponent(href.slice(markerIndex + marker.length).split('?')[0]);
          }
        }

        if (path && path !== '—') {
          window.webkit.messageHandlers.download.postMessage({ path: path });
        }
      }, true);
    })();
    """
}
