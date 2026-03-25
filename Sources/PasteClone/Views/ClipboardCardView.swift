import SwiftUI
import AppKit

struct ClipboardCardView: View {
    let item: ClipboardItem
    let index: Int
    let isSelected: Bool
    let isHovered: Bool
    let pinboards: [Pinboard]
    let onSelect: () -> Void
    let onPaste: () -> Void
    let onPastePlainText: () -> Void
    let onDelete: () -> Void
    let onPin: (Pinboard) -> Void

    private let cardWidth: CGFloat = 200
    private let cardHeight: CGFloat = 200

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card header with app icon and info
            cardHeader

            Divider()
                .opacity(0.3)

            // Card content
            cardContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

            Divider()
                .opacity(0.3)

            // Card footer
            cardFooter
        }
        .frame(width: cardWidth, height: cardHeight)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(
                    isSelected ? Color.accentColor :
                    isHovered ? Color.accentColor.opacity(0.3) :
                    Color.primary.opacity(0.08),
                    lineWidth: isSelected ? 2 : 1
                )
        )
        .shadow(
            color: .black.opacity(isHovered ? 0.12 : 0.04),
            radius: isHovered ? 10 : 4,
            y: isHovered ? 4 : 2
        )
        .scaleEffect(isHovered ? 1.03 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        .onTapGesture(count: 2) {
            onPaste()
        }
        .onTapGesture(count: 1) {
            onSelect()
        }
        .contextMenu {
            contextMenuItems
        }
    }

    // MARK: - Card Header

    var cardHeader: some View {
        HStack(spacing: 6) {
            // Source app icon
            Group {
                if let appIcon = getAppIcon(bundleID: item.sourceAppBundleID) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 14, height: 14)
                } else {
                    Image(systemName: item.type.iconName)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
            }

            Text(item.sourceAppName.isEmpty ? item.type.displayName : item.sourceAppName)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)

            Spacer()

            // Quick paste shortcut badge
            if index < 9 {
                Text("⌘\(index + 1)")
                    .font(.system(size: 8, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.5))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.04))
                    .cornerRadius(3)
            }

            // Type indicator
            typeIndicator
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
    }

    var typeIndicator: some View {
        Group {
            switch item.type {
            case .url:
                Circle()
                    .fill(Color.blue)
                    .frame(width: 6, height: 6)
            case .image:
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
            case .richText:
                Circle()
                    .fill(Color.purple)
                    .frame(width: 6, height: 6)
            default:
                EmptyView()
            }
        }
    }

    // MARK: - Card Content

    @ViewBuilder
    var cardContent: some View {
        Group {
            switch item.type {
            case .text, .richText:
                textContentView
            case .image:
                imageContentView
            case .url:
                urlContentView
            case .fileURL:
                fileContentView
            case .color:
                colorContentView
            case .other:
                textContentView
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    var textContentView: some View {
        Text(item.content)
            .font(.system(size: 11, design: .default))
            .foregroundColor(.primary.opacity(0.85))
            .lineLimit(7)
            .lineSpacing(2)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    var imageContentView: some View {
        Group {
            if let nsImage = item.nsImage {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .cornerRadius(4)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "photo")
                        .font(.system(size: 28, weight: .thin))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("图片")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    var urlContentView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                    .font(.system(size: 16))
                    .foregroundColor(.blue)

                if let url = URL(string: item.content), let host = url.host {
                    Text(host)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                }
            }

            Text(item.content)
                .font(.system(size: 10))
                .foregroundColor(.blue.opacity(0.8))
                .lineLimit(4)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    var fileContentView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "doc.fill")
                .font(.system(size: 24))
                .foregroundColor(.secondary)
            Text(item.title)
                .font(.system(size: 11))
                .foregroundColor(.primary)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    var colorContentView: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: item.content) ?? .gray)
                .frame(maxHeight: .infinity)
            Text(item.content)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.primary)
        }
    }

    // MARK: - Card Footer

    var cardFooter: some View {
        HStack(spacing: 4) {
            Image(systemName: "clock")
                .font(.system(size: 8))
                .foregroundColor(.secondary.opacity(0.5))

            Text(item.relativeTimeString)
                .font(.system(size: 9))
                .foregroundColor(.secondary.opacity(0.6))

            Spacer()

            if item.type == .text || item.type == .richText {
                Text("\(item.characterCount)字")
                    .font(.system(size: 9, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.5))
            } else if item.type == .image, let data = item.imageData {
                let kb = data.count / 1024
                Text("\(kb)KB")
                    .font(.system(size: 9, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.5))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }

    // MARK: - Card Background

    var cardBackground: some View {
        Group {
            switch item.type {
            case .url:
                LinearGradient(
                    colors: [Color.blue.opacity(0.03), Color.blue.opacity(0.01)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .image:
                Color.primary.opacity(0.02)
            default:
                Color(NSColor.controlBackgroundColor).opacity(0.8)
            }
        }
    }

    // MARK: - Context Menu

    @ViewBuilder
    var contextMenuItems: some View {
        Button(action: onPaste) {
            Label("粘贴", systemImage: "doc.on.doc")
        }

        if item.type == .text || item.type == .richText {
            Button(action: onPastePlainText) {
                Label("粘贴为纯文本", systemImage: "textformat")
            }
        }

        Divider()

        Button(action: { item.copyToClipboard() }) {
            Label("复制到剪贴板", systemImage: "doc.on.clipboard")
        }

        if item.type == .url {
            Button(action: {
                if let url = URL(string: item.content) {
                    NSWorkspace.shared.open(url)
                }
            }) {
                Label("在浏览器中打开", systemImage: "safari")
            }
        }

        Divider()

        if !pinboards.isEmpty {
            Menu("添加到收藏夹") {
                ForEach(pinboards) { pinboard in
                    Button(action: { onPin(pinboard) }) {
                        Label(pinboard.name, systemImage: "pin")
                    }
                }
            }
            Divider()
        }

        Button(role: .destructive, action: onDelete) {
            Label("删除", systemImage: "trash")
        }
    }

    // MARK: - Helpers

    func getAppIcon(bundleID: String) -> NSImage? {
        guard !bundleID.isEmpty else { return nil }
        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let icon = NSWorkspace.shared.icon(forFile: appURL.path)
            icon.size = NSSize(width: 16, height: 16)
            return icon
        }
        return nil
    }
}
