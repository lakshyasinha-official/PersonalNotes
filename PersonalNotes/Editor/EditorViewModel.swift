import SwiftUI
import Combine
import FirebaseFirestore

enum SaveStatus {
    case idle, saving, saved, error
}

@Observable
final class EditorViewModel {
    // MARK: - Data
    var page: Page
    var blocks: [Block] = []
    var saveStatus: SaveStatus = .idle

    // MARK: - UI State
    var focusedBlockId: String?
    var showAddBlockMenu = false
    var showFormattingToolbar = false
    var showEmojiPicker = false

    // MARK: - Selection for formatting
    var selectedRange: NSRange?
    var selectedBlockId: String?

    private let firestoreService = FirestoreService.shared
    private var listener: ListenerRegistration?
    private var saveTask: Task<Void, Never>?
    private var uid: String
    private var bookId: String

    init(page: Page, uid: String, bookId: String) {
        self.page = page
        self.uid = uid
        self.bookId = bookId
    }

    // MARK: - Load
    func startListening() {
        listener = firestoreService.observeBlocks(uid: uid, bookId: bookId, pageId: page.id) { [weak self] blocks in
            guard let self else { return }
            // Only update if not currently editing to avoid cursor jumps
            if self.blocks.isEmpty {
                self.blocks = blocks.isEmpty ? [Block(type: .body, order: 0)] : blocks
            }
        }
        Task {
            do {
                let fetched = try await firestoreService.fetchBlocks(uid: uid, bookId: bookId, pageId: page.id)
                if blocks.isEmpty {
                    blocks = fetched.isEmpty ? [Block(type: .body, order: 0)] : fetched
                }
            } catch {}
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
        saveTask?.cancel()
    }

    // MARK: - Auto-save (debounced)
    func scheduleAutoSave() {
        saveTask?.cancel()
        saveStatus = .saving
        saveTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(Constants.App.autoSaveDebounce * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await performSave()
        }
    }

    private func performSave() async {
        do {
            // Re-index orders
            for i in blocks.indices { blocks[i].order = i }
            try await firestoreService.saveBlocks(blocks, uid: uid, bookId: bookId, pageId: page.id)
            try await firestoreService.updatePageTitle(page.title, pageId: page.id, uid: uid, bookId: bookId)
            saveStatus = .saved
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if saveStatus == .saved { saveStatus = .idle }
        } catch {
            saveStatus = .error
        }
    }

    // MARK: - Block Operations

    func addBlock(type: BlockType, after blockId: String?) {
        let insertIndex: Int
        if let id = blockId, let idx = blocks.firstIndex(where: { $0.id == id }) {
            insertIndex = idx + 1
        } else {
            insertIndex = blocks.count
        }

        var newBlock = Block(type: type, order: insertIndex)
        if type == .date { newBlock.selectedDate = Date() }

        blocks.insert(newBlock, at: insertIndex)
        focusedBlockId = newBlock.id
        scheduleAutoSave()
    }

    func deleteBlock(id: String) {
        guard blocks.count > 1 else {
            // Clear instead of delete if it's the only block
            if let idx = blocks.firstIndex(where: { $0.id == id }) {
                blocks[idx].text = ""
            }
            return
        }
        if let idx = blocks.firstIndex(where: { $0.id == id }) {
            blocks.remove(at: idx)
            // Focus previous block
            if idx > 0 { focusedBlockId = blocks[idx - 1].id }
        }
        Task {
            try? await firestoreService.deleteBlock(id, uid: uid, bookId: bookId, pageId: page.id)
        }
        scheduleAutoSave()
    }

    func updateBlock(_ block: Block) {
        if let idx = blocks.firstIndex(where: { $0.id == block.id }) {
            var updated = block
            updated.updatedAt = Date()
            blocks[idx] = updated
            scheduleAutoSave()
        }
    }

    func moveBlockUp(id: String) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }), idx > 0 else { return }
        blocks.swapAt(idx, idx - 1)
        scheduleAutoSave()
    }

    func moveBlockDown(id: String) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }), idx < blocks.count - 1 else { return }
        blocks.swapAt(idx, idx + 1)
        scheduleAutoSave()
    }

    func duplicateBlock(id: String) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        var copy = blocks[idx]
        copy.id = UUID().uuidString
        copy.createdAt = Date()
        copy.updatedAt = Date()
        blocks.insert(copy, at: idx + 1)
        scheduleAutoSave()
    }

    func changeBlockType(id: String, to type: BlockType) {
        if let idx = blocks.firstIndex(where: { $0.id == id }) {
            blocks[idx].type = type
            if type == .date && blocks[idx].selectedDate == nil {
                blocks[idx].selectedDate = Date()
            }
            scheduleAutoSave()
        }
    }

    func reorderBlocks(from source: IndexSet, to destination: Int) {
        blocks.move(fromOffsets: source, toOffset: destination)
        scheduleAutoSave()
    }

    // MARK: - Title
    func updateTitle(_ title: String) {
        page.title = title
        scheduleAutoSave()
    }

    // MARK: - Image block
    func setImageBlock(id: String, url: String, storagePath: String) {
        if let idx = blocks.firstIndex(where: { $0.id == id }) {
            blocks[idx].imageURL = url
            blocks[idx].imageStoragePath = storagePath
            scheduleAutoSave()
        }
    }

    // MARK: - File block
    func setFileBlock(id: String, url: String, storagePath: String, fileName: String, fileSize: Int64, fileExt: String) {
        if let idx = blocks.firstIndex(where: { $0.id == id }) {
            blocks[idx].fileURL = url
            blocks[idx].fileStoragePath = storagePath
            blocks[idx].fileName = fileName
            blocks[idx].fileSizeBytes = fileSize
            blocks[idx].fileExtension = fileExt
            scheduleAutoSave()
        }
    }
}
