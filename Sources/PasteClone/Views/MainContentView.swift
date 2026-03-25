import SwiftUI
import AppKit

struct MainContentView: View {
    @ObservedObject var clipboardManager = ClipboardManager.shared
    @State private var selectedItem: ClipboardItem? = nil
    @State private var showingPinboards = false
    @State private var selectedPinboard: Pinboard? = nil
    @State private var showingNewPinboard = false
    @State private var searchText = ""
    @State private var selectedFilter: ClipboardItemType? = nil
    @State private var hoveredItemID: UUID? = nil
    @State private var selectedIndex: Int = 0

    var displayItems: [ClipboardItem] {
        if let pinboard = selectedPinboard {
            if searchText.isEmpty {
                return pinboard.items
            }
            return pinboard.items.filter {
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.title.localizedCaseInsensitiveContains(searchText)
            }
        }

        var items = clipboardManager.clipboardHistory

        if let filter = selectedFilter {
            items = items.filter { $0.type == filter }
        }

        if !searchText.isEmpty {
            items = items.filter {
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.sourceAppName.localizedCaseInsensitiveContains(searchText)
            }
        }

        return items
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top toolbar
            toolbarView

            Divider()
                .opacity(0.5)

            // Main content area
            HStack(spacing: 0) {
                // Pinboards sidebar (toggleable)
                if showingPinboards {
                    pinboardsSidebar
                        .frame(width: 180)
                        .transition(.move(edge: .leading))

                    Divider()
                        .opacity(0.5)
                }

                // Clipboard items horizontal scroll
                if displayItems.isEmpty {
                    emptyStateView
                } else {
                    clipboardItemsView
                }
            }
        }
        .background(
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
        )
    }

    // MARK: - Toolbar

    var toolbarView: some View {
        HStack(spacing: 12) {
            // Pinboards toggle
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showingPinboards.toggle()
                }
            }) {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(showingPinboards ? .accentColor : .secondary)
            }
            .buttonStyle(.plain)
            .help("显示/隐藏收藏夹 (⌘B)")

            // Divider
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(width: 1, height: 16)

            // Title
            if let pinboard = selectedPinboard {
                HStack(spacing: 6) {
                    Circle()
                        .fill(pinboard.color)
                        .frame(width: 8, height: 8)
                    Text(pinboard.name)
                        .font(.system(size: 13, weight: .semibold))
                }
                Button(action: { selectedPinboard = nil }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text("剪贴板历史")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.primary)
                }
            }

            Spacer()

            // Filter buttons
            filterButtons

            // Search field
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 11))
                TextField("搜索...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .frame(width: 140)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.primary.opacity(0.06))
            .cornerRadius(8)

            // Pause indicator
            if clipboardManager.isPaused {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 6, height: 6)
                    Text("已暂停")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.orange)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(4)
            }

            // Item count
            Text("\(displayItems.count) 项")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.primary.opacity(0.05))
                .cornerRadius(4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Filter Buttons

    var filterButtons: some View {
        HStack(spacing: 2) {
            FilterChip(title: "全部", icon: "tray.full", isSelected: selectedFilter == nil) {
                selectedFilter = nil
            }
            FilterChip(title: "文本", icon: "doc.text", isSelected: selectedFilter == .text) {
                selectedFilter = selectedFilter == .text ? nil : .text
            }
            FilterChip(title: "图片", icon: "photo", isSelected: selectedFilter == .image) {
                selectedFilter = selectedFilter == .image ? nil : .image
            }
            FilterChip(title: "链接", icon: "link", isSelected: selectedFilter == .url) {
                selectedFilter = selectedFilter == .url ? nil : .url
            }
        }
    }

    // MARK: - Clipboard Items View

    var clipboardItemsView: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: true) {
                LazyHStack(spacing: 10) {
                    ForEach(Array(displayItems.enumerated()), id: \.element.id) { index, item in
                        ClipboardCardView(
                            item: item,
                            index: index,
                            isSelected: selectedItem?.id == item.id,
                            isHovered: hoveredItemID == item.id,
                            pinboards: clipboardManager.pinboards,
                            onSelect: {
                                selectedItem = item
                                selectedIndex = index
                            },
                            onPaste: {
                                pasteItem(item)
                            },
                            onPastePlainText: {
                                pasteItem(item, asPlainText: true)
                            },
                            onDelete: {
                                withAnimation {
                                    clipboardManager.deleteItem(item)
                                }
                            },
                            onPin: { pinboard in
                                clipboardManager.pinItem(item, to: pinboard)
                            }
                        )
                        .id(item.id)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.1)) {
                                hoveredItemID = hovering ? item.id : nil
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
    }

    // MARK: - Pinboards Sidebar

    var pinboardsSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("收藏夹")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                Spacer()
                Button(action: { showingNewPinboard = true }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
                .help("新建收藏夹")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()
                .opacity(0.5)

            // All items
            SidebarRow(
                name: "全部历史",
                icon: "clock.arrow.circlepath",
                color: .secondary,
                isSelected: selectedPinboard == nil,
                count: clipboardManager.clipboardHistory.count
            ) {
                selectedPinboard = nil
            }

            // Pinboard list
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 1) {
                    ForEach(clipboardManager.pinboards) { pinboard in
                        SidebarRow(
                            name: pinboard.name,
                            icon: "pin.fill",
                            color: pinboard.color,
                            isSelected: selectedPinboard?.id == pinboard.id,
                            count: pinboard.items.count
                        ) {
                            selectedPinboard = pinboard
                        }
                        .contextMenu {
                            Button("删除") {
                                clipboardManager.deletePinboard(pinboard)
                                if selectedPinboard?.id == pinboard.id {
                                    selectedPinboard = nil
                                }
                            }
                        }
                    }
                }
            }

            Spacer()
        }
        .background(Color.primary.opacity(0.02))
        .sheet(isPresented: $showingNewPinboard) {
            NewPinboardView { name, colorHex in
                clipboardManager.createPinboard(name: name, colorHex: colorHex)
            }
        }
    }

    // MARK: - Empty State

    var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 44, weight: .thin))
                .foregroundColor(.secondary.opacity(0.4))

            VStack(spacing: 6) {
                Text(searchText.isEmpty ? "剪贴板历史为空" : "未找到匹配项")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
                Text(searchText.isEmpty ? "复制一些内容即可开始记录" : "尝试其他搜索关键词")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Actions

    func pasteItem(_ item: ClipboardItem, asPlainText: Bool = false) {
        item.copyToClipboard(asPlainText: asPlainText)

        // Hide panel
        if let panel = NSApp.windows.first(where: { $0 is FloatingPanel }) as? FloatingPanel {
            panel.hidePanel()
        }

        // Simulate Cmd+V after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            simulatePaste()
        }
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
            .foregroundColor(isSelected ? .accentColor : .secondary)
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sidebar Row

struct SidebarRow: View {
    let name: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let count: Int
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                    .foregroundColor(color)
                    .frame(width: 16)
                Text(name)
                    .font(.system(size: 12))
                    .lineLimit(1)
                Spacer()
                Text("\(count)")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Color.primary.opacity(0.06))
                    .cornerRadius(4)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.12) : (isHovered ? Color.primary.opacity(0.04) : Color.clear))
            )
            .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Visual Effect View

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

// MARK: - Simulate Paste

func simulatePaste() {
    let source = CGEventSource(stateID: .combinedSessionState)

    let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)
    keyDown?.flags = .maskCommand
    keyDown?.post(tap: .cghidEventTap)

    let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
    keyUp?.flags = .maskCommand
    keyUp?.post(tap: .cghidEventTap)
}
