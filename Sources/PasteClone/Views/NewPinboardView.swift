import SwiftUI

struct NewPinboardView: View {
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var selectedColorHex = "#FF6B6B"
    let onCreate: (String, String) -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("新建收藏夹")
                .font(.headline)

            TextField("收藏夹名称", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 250)

            VStack(alignment: .leading, spacing: 8) {
                Text("选择颜色")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                HStack(spacing: 8) {
                    ForEach(Pinboard.availableColors, id: \.hex) { colorInfo in
                        Circle()
                            .fill(Color(hex: colorInfo.hex) ?? .gray)
                            .frame(width: 28, height: 28)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary, lineWidth: selectedColorHex == colorInfo.hex ? 2 : 0)
                            )
                            .onTapGesture {
                                selectedColorHex = colorInfo.hex
                            }
                    }
                }
            }

            HStack(spacing: 12) {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("创建") {
                    guard !name.isEmpty else { return }
                    onCreate(name, selectedColorHex)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 320)
    }
}
