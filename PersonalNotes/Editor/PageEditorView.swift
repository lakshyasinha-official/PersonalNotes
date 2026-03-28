import SwiftUI

struct PageEditorView: View {
    let page: Page
    let book: Book
    let uid: String

    @State private var viewModel: EditorViewModel
    @State private var showEmojiPicker = false
    @State private var formattingState = FormattingState()

    init(page: Page, book: Book, uid: String) {
        self.page = page
        self.book = book
        self.uid = uid
        _viewModel = State(initialValue: EditorViewModel(page: page, uid: uid, bookId: book.id))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Page Icon + Title
                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            showEmojiPicker = true
                        } label: {
                            Text(viewModel.page.icon)
                                .font(.system(size: 40))
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showEmojiPicker) {
                            EmojiPickerView { emoji in
                                viewModel.page.icon = emoji
                                viewModel.scheduleAutoSave()
                                showEmojiPicker = false
                            }
                            .frame(width: 300, height: 350)
                        }

                        TextField("Untitled", text: $viewModel.page.title, axis: .vertical)
                            .font(.system(size: 34, weight: .bold))
                            .onChange(of: viewModel.page.title) { _, title in
                                viewModel.updateTitle(title)
                            }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    // Blocks
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach($viewModel.blocks) { $block in
                            BlockView(
                                block: $block,
                                isFocused: viewModel.focusedBlockId == block.id,
                                uid: uid,
                                bookId: book.id,
                                pageId: page.id,
                                onRequestFocus: { viewModel.focusedBlockId = block.id },
                                onAddBelow: { type in viewModel.addBlock(type: type, after: block.id) },
                                onDelete: { viewModel.deleteBlock(id: block.id) },
                                onMoveUp: { viewModel.moveBlockUp(id: block.id) },
                                onMoveDown: { viewModel.moveBlockDown(id: block.id) },
                                onDuplicate: { viewModel.duplicateBlock(id: block.id) },
                                onChangeType: { type in viewModel.changeBlockType(id: block.id, to: type) },
                                onChange: { updatedBlock in viewModel.updateBlock(updatedBlock) }
                            )
                            .id(block.id)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 2)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.95).combined(with: .opacity),
                                removal: .scale(scale: 0.95).combined(with: .opacity)
                            ))
                        }
                    }
                    .animation(.spring(response: 0.3), value: viewModel.blocks.count)

                    // Tap empty space to focus last block
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .frame(height: 300)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.focusedBlockId = viewModel.blocks.last?.id
                        }
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                saveStatusView
            }
        }
        .onAppear {
            viewModel.startListening()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                viewModel.focusedBlockId = viewModel.blocks.first?.id
            }
        }
        .onDisappear { viewModel.stopListening() }
    }

    @ViewBuilder
    private var saveStatusView: some View {
        switch viewModel.saveStatus {
        case .saving:
            HStack(spacing: 4) {
                ProgressView().scaleEffect(0.7)
                Text("Saving…").font(.caption).foregroundColor(.secondary)
            }
        case .saved:
            HStack(spacing: 4) {
                Image(systemName: "checkmark").font(.caption)
                Text("Saved").font(.caption)
            }
            .foregroundColor(.secondary)
        case .error:
            Image(systemName: "exclamationmark.triangle")
                .foregroundColor(.orange)
        case .idle:
            EmptyView()
        }
    }
}

// MARK: - Emoji Picker (basic)
struct EmojiPickerView: View {
    let onSelect: (String) -> Void

    private let emojis = ["📄", "📝", "📖", "📚", "💡", "🎯", "🔥", "⭐", "🌟",
                          "📌", "🏷️", "🗂️", "📊", "📈", "🧠", "💻", "🎨", "🎵",
                          "🏆", "🌈", "❤️", "🚀", "🔑", "🎉", "🌿", "🧪", "📷"]

    let columns = Array(repeating: GridItem(.flexible()), count: 6)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(emojis, id: \.self) { emoji in
                    Button {
                        onSelect(emoji)
                    } label: {
                        Text(emoji)
                            .font(.title2)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
}
