import SwiftUI

struct RootView: View {
    @ObservedObject var settings: AppSettings
    @StateObject private var downloader = DownloadManager()
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            if settings.isConfigured {
                LibraryScreen(
                    settings: settings,
                    downloader: downloader,
                    showSettings: $showSettings
                )
            } else {
                SetupView(settings: settings, isFirstRun: true)
            }
        }
    }
}
