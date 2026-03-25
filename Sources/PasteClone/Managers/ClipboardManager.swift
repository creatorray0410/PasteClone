import Foundation
import AppKit
import Combine

class ClipboardManager: ObservableObject {
    static let shared = ClipboardManager()

    @Published var clipboardHistory: [ClipboardItem] = []
    @Published var pinboards: [Pinboard] = []
    @Published var isPaused: Bool = false
    @Published var searchText: String = ""
    @Published var selectedFilter: ClipboardItemType? = nil

    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private let maxHistoryCount = 500
    private let saveDebouncer = PassthroughSubject<Void, Never>()
    private var cancellables = Set<AnyCancellable>()

    private var dataFileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("PasteClone")
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        return appDir.appendingPathComponent("clipboard_history.json")
    }

    private var pinboardsFileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("PasteClone")
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        return appDir.appendingPathComponent("pinboards.json")
    }

    private init() {
        loadHistory()
        loadPinboards()

        // Debounce saves
        saveDebouncer
            .debounce(for: .seconds(2), scheduler: DispatchQueue.main)
            .sink { [weak self] in
                self?.persistHistory()
                self?.persistPinboards()
            }
            .store(in: &cancellables)
    }

    // MARK: - Monitoring

    func startMonitoring() {
        lastChangeCount = NSPasteboard.general.changeCount
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        persistHistory()
        persistPinboards()
    }

    private func checkClipboard() {
        guard !isPaused else { return }

        let pasteboard = NSPasteboard.general
        let currentCount = pasteboard.changeCount

        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        // Get source app info
        let sourceApp = NSWorkspace.shared.frontmostApplication
        let appName = sourceApp?.localizedName ?? "未知"
        let bundleID = sourceApp?.bundleIdentifier ?? ""

        // Check excluded apps
        if SettingsManager.shared.excludedBundleIDs.contains(bundleID) {
            return
        }

        // Determine content type and extract
        if let items = pasteboard.pasteboardItems {
            for item in items {
                if let newItem = extractClipboardItem(from: item, appName: appName, bundleID: bundleID, pasteboard: pasteboard) {
                    // Check for duplicates
                    if let existingIndex = clipboardHistory.firstIndex(where: { $0.content == newItem.content && $0.type == newItem.type }) {
                        clipboardHistory.remove(at: existingIndex)
                    }
                    clipboardHistory.insert(newItem, at: 0)

                    // Trim history
                    if clipboardHistory.count > maxHistoryCount {
                        clipboardHistory = Array(clipboardHistory.prefix(maxHistoryCount))
                    }

                    saveDebouncer.send()
                    break // Only process first item
                }
            }
        }
    }

    private func extractClipboardItem(from item: NSPasteboardItem, appName: String, bundleID: String, pasteboard: NSPasteboard) -> ClipboardItem? {
        // Check for images first
        if let imageData = pasteboard.data(forType: .tiff) ?? pasteboard.data(forType: .png) {
            return ClipboardItem(
                content: "[图片]",
                type: .image,
                sourceAppName: appName,
                sourceAppBundleID: bundleID,
                imageData: imageData
            )
        }

        // Check for URLs
        if let urlString = item.string(forType: .URL) ?? item.string(forType: NSPasteboard.PasteboardType(rawValue: "public.url")),
           let _ = URL(string: urlString) {
            return ClipboardItem(
                content: urlString,
                type: .url,
                sourceAppName: appName,
                sourceAppBundleID: bundleID
            )
        }

        // Check for file URLs
        if let fileURLString = item.string(forType: NSPasteboard.PasteboardType(rawValue: "public.file-url")) {
            return ClipboardItem(
                content: fileURLString,
                type: .fileURL,
                sourceAppName: appName,
                sourceAppBundleID: bundleID
            )
        }

        // Check for text (including rich text)
        if let text = item.string(forType: .string), !text.isEmpty {
            let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
            // Check if it's a URL
            if let url = URL(string: trimmedText), url.scheme != nil, (url.scheme == "http" || url.scheme == "https") {
                return ClipboardItem(
                    content: trimmedText,
                    type: .url,
                    sourceAppName: appName,
                    sourceAppBundleID: bundleID
                )
            }

            let hasRTF = item.data(forType: .rtf) != nil
            return ClipboardItem(
                content: text,
                type: hasRTF ? .richText : .text,
                sourceAppName: appName,
                sourceAppBundleID: bundleID
            )
        }

        return nil
    }

    // MARK: - Filtering & Search

    var filteredHistory: [ClipboardItem] {
        var items = clipboardHistory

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

    // MARK: - Actions

    func deleteItem(_ item: ClipboardItem) {
        clipboardHistory.removeAll { $0.id == item.id }
        saveDebouncer.send()
    }

    func clearHistory() {
        clipboardHistory.removeAll()
        persistHistory()
    }

    func pinItem(_ item: ClipboardItem, to pinboard: Pinboard) {
        let pinnedItem = ClipboardItem(
            title: item.title,
            content: item.content,
            type: item.type,
            sourceAppName: item.sourceAppName,
            sourceAppBundleID: item.sourceAppBundleID,
            dateCreated: item.dateCreated,
            imageData: item.imageData,
            isPinned: true,
            pinboardID: pinboard.id
        )
        pinboard.items.append(pinnedItem)
        saveDebouncer.send()
    }

    func unpinItem(_ item: ClipboardItem, from pinboard: Pinboard) {
        pinboard.items.removeAll { $0.id == item.id }
        saveDebouncer.send()
    }

    // MARK: - Pinboards

    func createPinboard(name: String, colorHex: String) {
        let pinboard = Pinboard(name: name, colorHex: colorHex)
        pinboards.append(pinboard)
        saveDebouncer.send()
    }

    func deletePinboard(_ pinboard: Pinboard) {
        pinboards.removeAll { $0.id == pinboard.id }
        saveDebouncer.send()
    }

    func renamePinboard(_ pinboard: Pinboard, to name: String) {
        pinboard.name = name
        objectWillChange.send()
        saveDebouncer.send()
    }

    // MARK: - Persistence

    private func persistHistory() {
        do {
            let data = try JSONEncoder().encode(clipboardHistory)
            try data.write(to: dataFileURL)
        } catch {
            print("Failed to save history: \(error)")
        }
    }

    private func loadHistory() {
        guard FileManager.default.fileExists(atPath: dataFileURL.path) else { return }
        do {
            let data = try Data(contentsOf: dataFileURL)
            clipboardHistory = try JSONDecoder().decode([ClipboardItem].self, from: data)
        } catch {
            print("Failed to load history: \(error)")
        }
    }

    private func persistPinboards() {
        do {
            let data = try JSONEncoder().encode(pinboards)
            try data.write(to: pinboardsFileURL)
        } catch {
            print("Failed to save pinboards: \(error)")
        }
    }

    private func loadPinboards() {
        guard FileManager.default.fileExists(atPath: pinboardsFileURL.path) else { return }
        do {
            let data = try Data(contentsOf: pinboardsFileURL)
            pinboards = try JSONDecoder().decode([Pinboard].self, from: data)
        } catch {
            print("Failed to load pinboards: \(error)")
        }
    }
}
