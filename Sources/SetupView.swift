import SwiftUI

struct SetupView: View {
    @ObservedObject var settings: AppSettings
    var isFirstRun: Bool = false
    var onSaved: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var errorMessage: String?
    @State private var isSaving = false

    var body: some View {
        Form {
            Section {
                TextField("WebDAV 地址", text: $settings.baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .textContentType(.URL)

                TextField("用户名", text: $settings.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.username)

                SecureField("密码", text: $settings.password)
                    .textContentType(.password)

                TextField("索引路径", text: $settings.indexPath)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("Cloudreve WebDAV")
            } footer: {
                Text("地址填到 /dav 为止，例如 https://pan.lansod.cn/dav。索引路径默认是 小说书库/书库索引.html。")
            }

            Section {
                Button {
                    save()
                } label: {
                    HStack {
                        Spacer()
                        if isSaving {
                            ProgressView()
                        } else {
                            Text(isFirstRun ? "保存并连接" : "保存")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(isSaving)
            } footer: {
                Text("账号密码只保存在本机 Keychain，不会上传到其他服务器。")
            }
        }
        .navigationTitle(isFirstRun ? "连接书库" : "设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isFirstRun {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
        .alert("无法保存", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func save() {
        isSaving = true
        defer { isSaving = false }

        do {
            try settings.save()
            onSaved?()
            if !isFirstRun {
                dismiss()
            }
        } catch {
            errorMessage = (error as? AppError)?.message ?? error.localizedDescription
        }
    }
}
