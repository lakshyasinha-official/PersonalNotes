import Foundation
import FirebaseFirestore

final class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    private init() {}

    // MARK: - Helpers
    private func userRef(_ uid: String) -> DocumentReference {
        db.collection(Constants.Firestore.users).document(uid)
    }
    private func booksRef(_ uid: String) -> CollectionReference {
        userRef(uid).collection(Constants.Firestore.books)
    }
    private func pagesRef(_ uid: String, bookId: String) -> CollectionReference {
        booksRef(uid).document(bookId).collection(Constants.Firestore.pages)
    }
    private func blocksRef(_ uid: String, bookId: String, pageId: String) -> CollectionReference {
        pagesRef(uid, bookId: bookId).document(pageId).collection(Constants.Firestore.blocks)
    }

    // MARK: - Books

    func observeBooks(uid: String, onChange: @escaping ([Book]) -> Void) -> ListenerRegistration {
        booksRef(uid)
            .order(by: "order")
            .addSnapshotListener { snapshot, _ in
                let books = snapshot?.documents.compactMap {
                    Book.from(firestoreData: $0.data())
                } ?? []
                onChange(books)
            }
    }

    func createBook(_ book: Book) async throws {
        try await booksRef(book.userId).document(book.id).setData(book.firestoreData)
    }

    func updateBook(_ book: Book) async throws {
        try await booksRef(book.userId).document(book.id).setData(book.firestoreData, merge: true)
    }

    func deleteBook(_ book: Book) async throws {
        // Delete all pages first
        let pages = try await fetchPages(uid: book.userId, bookId: book.id)
        for page in pages {
            try await deletePage(page, uid: book.userId)
        }
        try await booksRef(book.userId).document(book.id).delete()
    }

    // MARK: - Pages

    func observePages(uid: String, bookId: String, onChange: @escaping ([Page]) -> Void) -> ListenerRegistration {
        pagesRef(uid, bookId: bookId)
            .order(by: "order")
            .addSnapshotListener { snapshot, _ in
                let pages = snapshot?.documents.compactMap {
                    Page.from(firestoreData: $0.data())
                } ?? []
                onChange(pages)
            }
    }

    func fetchPages(uid: String, bookId: String) async throws -> [Page] {
        let snapshot = try await pagesRef(uid, bookId: bookId).getDocuments()
        return snapshot.documents.compactMap { Page.from(firestoreData: $0.data()) }
    }

    func createPage(_ page: Page) async throws {
        try await pagesRef(page.userId, bookId: page.bookId).document(page.id).setData(page.firestoreData)
        // Increment page count
        try await booksRef(page.userId).document(page.bookId).updateData([
            "pageCount": FieldValue.increment(Int64(1)),
            "updatedAt": Date()
        ])
    }

    func updatePage(_ page: Page) async throws {
        try await pagesRef(page.userId, bookId: page.bookId).document(page.id).setData(page.firestoreData, merge: true)
    }

    func deletePage(_ page: Page, uid: String) async throws {
        // Delete all blocks
        let blocks = try await fetchBlocks(uid: uid, bookId: page.bookId, pageId: page.id)
        for block in blocks {
            try await blocksRef(uid, bookId: page.bookId, pageId: page.id).document(block.id).delete()
        }
        try await pagesRef(uid, bookId: page.bookId).document(page.id).delete()
        // Decrement page count
        try await booksRef(uid).document(page.bookId).updateData([
            "pageCount": FieldValue.increment(Int64(-1)),
            "updatedAt": Date()
        ])
    }

    // MARK: - Blocks

    func observeBlocks(uid: String, bookId: String, pageId: String, onChange: @escaping ([Block]) -> Void) -> ListenerRegistration {
        blocksRef(uid, bookId: bookId, pageId: pageId)
            .order(by: "order")
            .addSnapshotListener { snapshot, _ in
                let blocks = snapshot?.documents.compactMap {
                    Block.from(firestoreData: $0.data())
                } ?? []
                onChange(blocks)
            }
    }

    func fetchBlocks(uid: String, bookId: String, pageId: String) async throws -> [Block] {
        let snapshot = try await blocksRef(uid, bookId: bookId, pageId: pageId).getDocuments()
        return snapshot.documents.compactMap { Block.from(firestoreData: $0.data()) }
            .sorted { $0.order < $1.order }
    }

    func saveBlock(_ block: Block, uid: String, bookId: String, pageId: String) async throws {
        try await blocksRef(uid, bookId: bookId, pageId: pageId).document(block.id).setData(block.firestoreData)
    }

    func saveBlocks(_ blocks: [Block], uid: String, bookId: String, pageId: String) async throws {
        let batch = db.batch()
        for block in blocks {
            let ref = blocksRef(uid, bookId: bookId, pageId: pageId).document(block.id)
            batch.setData(block.firestoreData, forDocument: ref)
        }
        try await batch.commit()
    }

    func deleteBlock(_ blockId: String, uid: String, bookId: String, pageId: String) async throws {
        try await blocksRef(uid, bookId: bookId, pageId: pageId).document(blockId).delete()
    }

    func updatePageTitle(_ title: String, pageId: String, uid: String, bookId: String) async throws {
        try await pagesRef(uid, bookId: bookId).document(pageId).updateData([
            "title": title,
            "updatedAt": Date()
        ])
        // Update book's updatedAt
        try await booksRef(uid).document(bookId).updateData(["updatedAt": Date()])
    }
}
