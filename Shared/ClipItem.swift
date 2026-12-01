import Foundation

struct ClipItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var text: String
    var createdAt: Date = .now
    var isPinned: Bool = false

    enum Kind {
        case link, email, number, multiline, text

        var symbol: String {
            switch self {
            case .link: "link"
            case .email: "envelope"
            case .number: "number"
            case .multiline: "text.alignleft"
            case .text: "textformat"
            }
        }

        var label: String {
            switch self {
            case .link: "リンク"
            case .email: "メール"
            case .number: "数字"
            case .multiline: "テキスト"
            case .text: "テキスト"
            }
        }
    }

    var kind: Kind {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.contains(where: \.isWhitespace) {
            if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
               ["http", "https"].contains(scheme), url.host != nil {
                return .link
            }
            if trimmed.range(of: #"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil {
                return .email
            }
            if trimmed.range(of: #"^[+\-]?[\d,\.\-]+$"#, options: .regularExpression) != nil,
               trimmed.contains(where: \.isNumber) {
                return .number
            }
        }
        return trimmed.contains("\n") ? .multiline : .text
    }

    var url: URL? {
        kind == .link ? URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)) : nil
    }
}
