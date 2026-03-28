import SwiftUI
import FirebaseFirestore

@Observable
final class LibraryViewModel {
    var books: [Book] = []
    var isLoading = false
    var error: String?

    // Sheet / alert state
    var showCreateSheet = false
    var showRenameAlert = false
    var showDeleteAlert = false
    var bookToRename: Book?
    var bookToDelete: Book?
    var newBookTitle = ""
    var newBookColor = Constants.Colors.bookPalette.first ?? "#3D3BF3"

    private var listener: ListenerRegistration?
    private let firestoreService = FirestoreService.shared

    func startListening(uid: String) {
        listener = firestoreService.observeBooks(uid: uid) { [weak self] books in
            self?.books = books
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }

    func createBook(uid: String) async {
        guard !newBookTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let book = Book(
            title: newBookTitle.trimmingCharacters(in: .whitespaces),
            coverColorHex: newBookColor,
            userId: uid,
            order: books.count
        )
        do {
            try await firestoreService.createBook(book)
            newBookTitle = ""
            newBookColor = Constants.Colors.bookPalette.first ?? "#3D3BF3"
        } catch {
            self.error = error.localizedDescription
        }
    }

    func renameBook(_ book: Book, newTitle: String) async {
        guard !newTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        var updated = book
        updated.title = newTitle.trimmingCharacters(in: .whitespaces)
        updated.updatedAt = Date()
        do {
            try await firestoreService.updateBook(updated)
        } catch {
            self.error = error.localizedDescription
        }
    }

    func deleteBook(_ book: Book) async {
        do {
            try await firestoreService.deleteBook(book)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
