import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var clipboardManager: ClipboardManager
    @EnvironmentObject var settingsManager: SettingsManager
    @State private var newExcludedApp = ""

    var body: some View {
        TabView {
            generalSettings
                .tabItem {
                    Label("通用", systemImage: "gear")
                }

            privacySettings
                .tabItem {
                    Label("隐私", systemImage: "lock.shield")
                }

            aboutView
                .tabItem {
                    Label("关于", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 350)
    }

    var generalSettings: some View {
        Form {
            Section("历史记录") {
                Picker("保留历史天数", selection: $settingsManager.maxHistoryDays) {
                    Text("1 天").tag(1)
                    Text("7 天").tag(7)
                    Text("30 天").tag(30)
                    Text("90 天").tag(90)
                    Text("365 天").tag(365)
                    Text("无限制").tag(0)
                }
            }

            Section("快捷键") {
                HStack {
                    Text("打开剪贴板历史")
                    Spacer()
                    Text("⇧⌘V")
                        .font(.system(size: 12, design: .monospaced))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.1))
                        .cornerRadius(4)
                }
            }
        }
        .padding()
    }

    var privacySettings: some View {
        Form {
            Section("排除的应用") {
                Text("以下应用的复制内容不会被记录：")
                    .font(.caption)
                    .foregroundColor(.secondary)

                List {
                    ForEach(Array(settingsManager.excludedBundleIDs), id: \.self) { bundleID in
                        HStack {
                            Text(bundleID)
                                .font(.system(size: 12, design: .monospaced))
                            Spacer()
                            Button(action: {
                                settingsManager.removeExcludedApp(bundleID)
                            }) {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 120)

                HStack {
                    TextField("Bundle ID", text: $newExcludedApp)
                        .textFieldStyle(.roundedBorder)
                    Button("添加") {
                        guard !newExcludedApp.isEmpty else { return }
                        settingsManager.addExcludedApp(newExcludedApp)
                        newExcludedApp = ""
                    }
                }
            }
        }
        .padding()
    }

    var aboutView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.on.clipboard.fill")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("PasteClone")
                .font(.title)
                .fontWeight(.bold)

            Text("版本 1.0.0")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("一款类似 Paste 的 Mac 剪贴板管理工具")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding()
    }
}
