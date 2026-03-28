import Foundation

// MARK: - Block Type
enum BlockType: String, Codable, CaseIterable {
    case h1, h2, h3, body, callout, quote
    case date
    case image
    case file
    case divider

    var displayName: String {
        switch self {
        case .h1: return "Heading 1"
        case .h2: return "Heading 2"
        case .h3: return "Heading 3"
        case .body: return "Body Text"
        case .callout: return "Callout"
        case .quote: return "Quote"
        case .date: return "Date"
        case .image: return "Image"
        case .file: return "File"
        case .divider: return "Divider"
        }
    }

    var icon: String {
        switch self {
        case .h1: return "textformat.size.larger"
        case .h2: return "textformat.size"
        case .h3: return "textformat.size.smaller"
        case .body: return "text.alignleft"
        case .callout: return "megaphone"
        case .quote: return "text.quote"
        case .date: return "calendar"
        case .image: return "photo"
        case .file: return "paperclip"
        case .divider: return "minus"
        }
    }
}

// MARK: - Image Display Size
enum ImageDisplaySize: String, Codable {
    case small, medium, fullWidth

    var displayName: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .fullWidth: return "Full Width"
        }
    }
}

// MARK: - Format Range
struct FormatRange: Codable, Equatable, Hashable {
    var start: Int
    var end: Int
    var isBold: Bool
    var isItalic: Bool
    var isUnderline: Bool
    var isStrikethrough: Bool
    var textColor: String?
    var highlightColor: String?

    init(
        start: Int,
        end: Int,
        isBold: Bool = false,
        isItalic: Bool = false,
        isUnderline: Bool = false,
        isStrikethrough: Bool = false,
        textColor: String? = nil,
        highlightColor: String? = nil
    ) {
        self.start = start
        self.end = end
        self.isBold = isBold
        self.isItalic = isItalic
        self.isUnderline = isUnderline
        self.isStrikethrough = isStrikethrough
        self.textColor = textColor
        self.highlightColor = highlightColor
    }
}

// MARK: - Block
struct Block: Identifiable, Codable, Equatable {
    var id: String
    var type: BlockType
    var order: Int

    // Text content
    var text: String
    var formatRanges: [FormatRange]

    // Callout
    var calloutIcon: String

    // Date block
    var selectedDate: Date?

    // Image block
    var imageURL: String?
    var imageStoragePath: String?
    var imageSize: ImageDisplaySize

    // File block
    var fileName: String?
    var fileURL: String?
    var fileStoragePath: String?
    var fileSizeBytes: Int64?
    var fileExtension: String?

    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        type: BlockType = .body,
        order: Int = 0,
        text: String = "",
        formatRanges: [FormatRange] = [],
        calloutIcon: String = "💡",
        selectedDate: Date? = nil,
        imageURL: String? = nil,
        imageStoragePath: String? = nil,
        imageSize: ImageDisplaySize = .medium,
        fileName: String? = nil,
        fileURL: String? = nil,
        fileStoragePath: String? = nil,
        fileSizeBytes: Int64? = nil,
        fileExtension: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.order = order
        self.text = text
        self.formatRanges = formatRanges
        self.calloutIcon = calloutIcon
        self.selectedDate = selectedDate
        self.imageURL = imageURL
        self.imageStoragePath = imageStoragePath
        self.imageSize = imageSize
        self.fileName = fileName
        self.fileURL = fileURL
        self.fileStoragePath = fileStoragePath
        self.fileSizeBytes = fileSizeBytes
        self.fileExtension = fileExtension
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    // MARK: Firestore serialization
    var firestoreData: [String: Any] {
        var data: [String: Any] = [
            "id": id,
            "type": type.rawValue,
            "order": order,
            "text": text,
            "calloutIcon": calloutIcon,
            "imageSize": imageSize.rawValue,
            "createdAt": createdAt,
            "updatedAt": updatedAt
        ]
        if let date = selectedDate { data["selectedDate"] = date }
        if let url = imageURL { data["imageURL"] = url }
        if let path = imageStoragePath { data["imageStoragePath"] = path }
        if let name = fileName { data["fileName"] = name }
        if let url = fileURL { data["fileURL"] = url }
        if let path = fileStoragePath { data["fileStoragePath"] = path }
        if let size = fileSizeBytes { data["fileSizeBytes"] = size }
        if let ext = fileExtension { data["fileExtension"] = ext }

        let rangesData: [[String: Any]] = formatRanges.map { range in
            var d: [String: Any] = [
                "start": range.start,
                "end": range.end,
                "isBold": range.isBold,
                "isItalic": range.isItalic,
                "isUnderline": range.isUnderline,
                "isStrikethrough": range.isStrikethrough
            ]
            if let color = range.textColor { d["textColor"] = color }
            if let highlight = range.highlightColor { d["highlightColor"] = highlight }
            return d
        }
        data["formatRanges"] = rangesData
        return data
    }

    static func from(firestoreData data: [String: Any]) -> Block? {
        guard
            let id = data["id"] as? String,
            let typeRaw = data["type"] as? String,
            let type = BlockType(rawValue: typeRaw),
            let order = data["order"] as? Int
        else { return nil }

        let formatRanges: [FormatRange] = (data["formatRanges"] as? [[String: Any]] ?? []).compactMap { d in
            guard let start = d["start"] as? Int, let end = d["end"] as? Int else { return nil }
            return FormatRange(
                start: start, end: end,
                isBold: d["isBold"] as? Bool ?? false,
                isItalic: d["isItalic"] as? Bool ?? false,
                isUnderline: d["isUnderline"] as? Bool ?? false,
                isStrikethrough: d["isStrikethrough"] as? Bool ?? false,
                textColor: d["textColor"] as? String,
                highlightColor: d["highlightColor"] as? String
            )
        }

        return Block(
            id: id, type: type, order: order,
            text: data["text"] as? String ?? "",
            formatRanges: formatRanges,
            calloutIcon: data["calloutIcon"] as? String ?? "💡",
            selectedDate: data["selectedDate"] as? Date,
            imageURL: data["imageURL"] as? String,
            imageStoragePath: data["imageStoragePath"] as? String,
            imageSize: ImageDisplaySize(rawValue: data["imageSize"] as? String ?? "medium") ?? .medium,
            fileName: data["fileName"] as? String,
            fileURL: data["fileURL"] as? String,
            fileStoragePath: data["fileStoragePath"] as? String,
            fileSizeBytes: data["fileSizeBytes"] as? Int64,
            fileExtension: data["fileExtension"] as? String,
            createdAt: data["createdAt"] as? Date ?? Date(),
            updatedAt: data["updatedAt"] as? Date ?? Date()
        )
    }
}
