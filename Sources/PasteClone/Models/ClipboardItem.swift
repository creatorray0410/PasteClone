import Foundation
import AppKit
import UniformTypeIdentifiers

enum ClipboardItemType: String, Codable, CaseIterable {
    case text = "text"
    case richText = "richText"
    case image = "image"
    case url = "url"
    case fileURL = "fileURL"
    case color = "color"
    case other = "other"

    var displayName: String {
        switch self {
        case .text: return "文本"
        case .richText: return "富文本"
        case .image: return "图片"
        case .url: return "链接"
        case .fileURL: return "文件"
        case .color: return "颜色"
        case .other: return "其他"
        }
    }

    var iconName: String {
        switch self {
        case .text: return "doc.text"
        case .richText: return "doc.richtext"
        case .image: return "photo"
        case .url: return "link"
        case .fileURL: return "doc"
        case .color: return "paintpalette"
        case .other: return "questionmark.square"
        }
    }
}

class ClipboardItem: Identifiable, ObservableObject, Codable {
    let id: UUID
    @Published var title: String
    let content: String
    let type: ClipboardItemType
    let sourceAppName: String
    let sourceAppBundleID: String
    let dateCreated: Date
    var imageData: Data?
    @Published var isPinned: Bool
    var pinboardID: UUID?

    enum CodingKeys: String, CodingKey {
        case id, title, content, type, sourceAppName, sourceAppBundleID, dateCreated, imageData, isPinned, pinboardID
    }

    init(id: UUID = UUID(), title: String = "", content: String, type: ClipboardItemType,
         sourceAppName: String = "", sourceAppBundleID: String = "",
         dateCreated: Date = Date(), imageData: Data? = nil,
         isPinned: Bool = false, pinboardID: UUID? = nil) {
        self.id = id
        self.title = title.isEmpty ? Self.generateTitle(content: content, type: type) : title
        self.content = content
        self.type = type
        self.sourceAppName = sourceAppName
        self.sourceAppBundleID = sourceAppBundleID
        self.dateCreated = dateCreated
        self.imageData = imageData
        self.isPinned = isPinned
        self.pinboardID = pinboardID
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        content = try container.decode(String.self, forKey: .content)
        type = try container.decode(ClipboardItemType.self, forKey: .type)
        sourceAppName = try container.decode(String.self, forKey: .sourceAppName)
        sourceAppBundleID = try container.decode(String.self, forKey: .sourceAppBundleID)
        dateCreated = try container.decode(Date.self, forKey: .dateCreated)
        imageData = try container.decodeIfPresent(Data.self, forKey: .imageData)
        isPinned = try container.decode(Bool.self, forKey: .isPinned)
        pinboardID = try container.decodeIfPresent(UUID.self, forKey: .pinboardID)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(content, forKey: .content)
        try container.encode(type, forKey: .type)
        try container.encode(sourceAppName, forKey: .sourceAppName)
        try container.encode(sourceAppBundleID, forKey: .sourceAppBundleID)
        try container.encode(dateCreated, forKey: .dateCreated)
        try container.encode(imageData, forKey: .imageData)
        try container.encode(isPinned, forKey: .isPinned)
        try container.encode(pinboardID, forKey: .pinboardID)
    }

    static func generateTitle(content: String, type: ClipboardItemType) -> String {
        switch type {
        case .text, .richText:
            let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count > 50 {
                return String(trimmed.prefix(50)) + "..."
            }
            return trimmed
        case .url:
            if let url = URL(string: content) {
                return url.host ?? content
            }
            return content
        case .image:
            return "图片"
        case .fileURL:
            if let url = URL(string: content) {
                return url.lastPathComponent
            }
            return "文件"
        case .color:
            return "颜色: \(content)"
        case .other:
            return "其他内容"
        }
    }

    var displayContent: String {
        switch type {
        case .text, .richText:
            return content
        case .url:
            return content
        case .image:
            return "[图片]"
        case .fileURL:
            return content
        case .color:
            return content
        case .other:
            return content
        }
    }

    var characterCount: Int {
        return content.count
    }

    var nsImage: NSImage? {
        guard let data = imageData else { return nil }
        return NSImage(data: data)
    }

    var relativeTimeString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: dateCreated, relativeTo: Date())
    }

    func copyToClipboard(asPlainText: Bool = false) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch type {
        case .text:
            pasteboard.setString(content, forType: .string)
        case .richText:
            if asPlainText {
                pasteboard.setString(content, forType: .string)
            } else {
                pasteboard.setString(content, forType: .string)
            }
        case .image:
            if let data = imageData, let image = NSImage(data: data) {
                pasteboard.writeObjects([image])
            }
        case .url:
            if let url = URL(string: content) {
                pasteboard.setString(content, forType: .string)
                pasteboard.setString(content, forType: .URL)
            }
        case .fileURL:
            pasteboard.setString(content, forType: .string)
        case .color, .other:
            pasteboard.setString(content, forType: .string)
        }
    }
}
