import SwiftUI

enum Constants {
    enum App {
        static let name = "Folio"
        static let version = "1.0.0"
        static let tagline = "Your ideas. Organised."
        static let pinLength = 6
        static let maxPinAttempts = 5
        static let hardLockAttempts = 10
        static let lockoutDuration: TimeInterval = 60
        static let backgroundLockDelay: TimeInterval = 30
        static let autoSaveDebounce: TimeInterval = 1.5
    }

    enum Colors {
        static let accent = Color(hex: "#3D3BF3") ?? .indigo
        static let bookPalette: [String] = [
            "#3D3BF3", "#E94B3C", "#F5A623", "#F8D74C",
            "#4CAF50", "#2196F3", "#9C27B0", "#FF69B4",
            "#00BCD4", "#795548", "#607D8B", "#FF5722"
        ]
        static let textColors: [String] = [
            "#000000", "#E94B3C", "#F5A623", "#4CAF50",
            "#2196F3", "#9C27B0"
        ]
        static let highlightColors: [String] = [
            "#FFF9C4", "#FFCDD2", "#C8E6C9", "#BBDEFB",
            "#E1BEE7", "#FFE0B2"
        ]
    }

    enum Firestore {
        static let users = "users"
        static let books = "books"
        static let pages = "pages"
        static let blocks = "blocks"
    }

    enum Keychain {
        static let pinKey = "com.folio.app.pin"
        static let service = "FolioApp"
    }

    enum Storage {
        static let images = "images"
        static let files = "files"
    }
}
