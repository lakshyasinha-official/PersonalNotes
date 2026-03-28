import Foundation

struct Page: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var title: String
    var icon: String
    var bookId: String
    var userId: String
    var order: Int
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        title: String = "Untitled",
        icon: String = "📄",
        bookId: String,
        userId: String,
        order: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.bookId = bookId
        self.userId = userId
        self.order = order
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var firestoreData: [String: Any] {
        [
            "id": id,
            "title": title,
            "icon": icon,
            "bookId": bookId,
            "userId": userId,
            "order": order,
            "createdAt": createdAt,
            "updatedAt": updatedAt
        ]
    }

    static func from(firestoreData data: [String: Any]) -> Page? {
        guard
            let id = data["id"] as? String,
            let bookId = data["bookId"] as? String,
            let userId = data["userId"] as? String
        else { return nil }

        return Page(
            id: id,
            title: data["title"] as? String ?? "Untitled",
            icon: data["icon"] as? String ?? "📄",
            bookId: bookId,
            userId: userId,
            order: data["order"] as? Int ?? 0,
            createdAt: data["createdAt"] as? Date ?? Date(),
            updatedAt: data["updatedAt"] as? Date ?? Date()
        )
    }
}
