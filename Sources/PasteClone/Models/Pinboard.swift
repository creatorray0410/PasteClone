import Foundation
import SwiftUI

class Pinboard: Identifiable, ObservableObject, Codable {
    let id: UUID
    @Published var name: String
    @Published var colorHex: String
    @Published var items: [ClipboardItem]
    let dateCreated: Date

    enum CodingKeys: String, CodingKey {
        case id, name, colorHex, items, dateCreated
    }

    init(id: UUID = UUID(), name: String, colorHex: String = "#FF6B6B", items: [ClipboardItem] = [], dateCreated: Date = Date()) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.items = items
        self.dateCreated = dateCreated
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        colorHex = try container.decode(String.self, forKey: .colorHex)
        items = try container.decode([ClipboardItem].self, forKey: .items)
        dateCreated = try container.decode(Date.self, forKey: .dateCreated)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(colorHex, forKey: .colorHex)
        try container.encode(items, forKey: .items)
        try container.encode(dateCreated, forKey: .dateCreated)
    }

    var color: Color {
        Color(hex: colorHex) ?? .red
    }

    static let availableColors: [(name: String, hex: String)] = [
        ("红色", "#FF6B6B"),
        ("橙色", "#FF9F43"),
        ("黄色", "#FECA57"),
        ("绿色", "#48DBFB"),
        ("蓝色", "#54A0FF"),
        ("紫色", "#A29BFE"),
        ("粉色", "#FD79A8"),
        ("青色", "#00CEC9"),
    ]
}

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }

        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }
}
