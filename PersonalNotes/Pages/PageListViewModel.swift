import SwiftUI
import FirebaseFirestore

@Observable
final class PageListViewModel {
    var pages: [Page] = []
    var error: String?

    // Sheet/alert state
    var showDeleteAlert = false
    var pageToDelete: Page?

    private var listener: ListenerRegistration?
    private let firestoreService = FirestoreService.shared
    private var uid: String = ""
    private var bookId: String = ""

    func startListening(uid: String, bookId: String) {
        self.uid = uid
        self.bookId = bookId
        listener = firestoreService.observePages(uid: uid, bookId: bookId) { [weak self] pages in
            self?.pages = pages
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }

    func createPage() async -> Page? {
        let page = Page(
            title: "Untitled",
            bookId: bookId,
            userId: uid,
            order: pages.count
        )
        do {
            try await firestoreService.createPage(page)
            return page
        } catch {
            self.error = error.localizedDescription
            return nil
        }
    }

    func renamePage(_ page: Page, newTitle: String) async {
        guard !newTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        var updated = page
        updated.title = newTitle
        updated.updatedAt = Date()
        do {
            try await firestoreService.updatePage(updated)
        } catch { self.error = error.localizedDescription }
    }

    func duplicatePage(_ page: Page) async {
        let copy = Page(
            title: page.title + " (Copy)",
            icon: page.icon,
            bookId: page.bookId,
            userId: page.userId,
            order: pages.count
        )
        do {
            try await firestoreService.createPage(copy)
            // Copy blocks
            let blocks = try await firestoreService.fetchBlocks(uid: uid, bookId: bookId, pageId: page.id)
            for var block in blocks {
                let newId = UUID().uuidString
                block.id = newId
                try await firestoreService.saveBlock(block, uid: uid, bookId: bookId, pageId: copy.id)
            }
        } catch { self.error = error.localizedDescription }
    }

    func deletePage(_ page: Page) async {
        do {
            try await firestoreService.deletePage(page, uid: uid)
        } catch { self.error = error.localizedDescription }
    }

    func reorderPages(from source: IndexSet, to destination: Int) {
        pages.move(fromOffsets: source, toOffset: destination)
        // Update order values in Firestore
        Task {
            do {
                for (index, var page) in pages.enumerated() {
                    if page.order != index {
                        page.order = index
                        try await firestoreService.updatePage(page)
                    }
                }
            } catch { self.error = error.localizedDescription }
        }
    }
}
