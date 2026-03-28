import Foundation
import SwiftUI

struct Book: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var title: String
    var coverColorHex: String
    var userId: String
    var pageCount: Int
    var order: Int
    var createdAt: Date
    var updatedAt: Date

    var coverColor: Color {
        Color(hex: coverColorHex) ?? Constants.Colors.accent
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        coverColorHex: String = "#3D3BF3",
        userId: String,
        pageCount: Int = 0,
        order: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.coverColorHex = coverColorHex
        self.userId = userId
        self.pageCount = pageCount
        self.order = order
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var firestoreData: [String: Any] {
        [
            "id": id,
            "title": title,
            "coverColorHex": coverColorHex,
            "userId": userId,
            "pageCount": pageCount,
            "order": order,
            "createdAt": createdAt,
            "updatedAt": updatedAt
        ]
    }

    static func from(firestoreData data: [String: Any]) -> Book? {
        guard
            let id = data["id"] as? String,
            let title = data["title"] as? String,
            let userId = data["userId"] as? String
        else { return nil }

        return Book(
            id: id,
            title: title,
            coverColorHex: data["coverColorHex"] as? String ?? "#3D3BF3",
            userId: userId,
            pageCount: data["pageCount"] as? Int ?? 0,
            order: data["order"] as? Int ?? 0,
            createdAt: data["createdAt"] as? Date ?? Date(),
            updatedAt: data["updatedAt"] as? Date ?? Date()
        )
    }
}
