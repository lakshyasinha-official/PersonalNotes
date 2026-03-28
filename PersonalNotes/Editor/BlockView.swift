import SwiftUI
import PhotosUI

// MARK: - BlockView (dispatcher)
struct BlockView: View {
    @Binding var block: Block
    let isFocused: Bool
    let uid: String
    let bookId: String
    let pageId: String
    let onRequestFocus: () -> Void
    let onAddBelow: (BlockType) -> Void
    let onDelete: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onDuplicate: () -> Void
    let onChangeType: (BlockType) -> Void
    let onChange: (Block) -> Void

    var body: some View {
        blockContent
            .contentShape(Rectangle())
            .contextMenu { blockContextMenu }
    }

    private var topPadding: CGFloat {
        switch block.type {
        case .h1: return 6
        case .h2: return 5
        default:  return 4
        }
    }

    @ViewBuilder
    private var blockContent: some View {
        switch block.type {
        case .h1, .h2, .h3, .body, .quote, .callout:
            TextBlockView(
                block: $block,
                isFocused: isFocused,
                onRequestFocus: onRequestFocus,
                onAddBelow: onAddBelow,
                onDelete: onDelete,
                onChange: onChange
            )
        case .date:
            DateBlockView(block: $block, onChange: onChange)
        case .image:
            ImageBlockView(block: $block, uid: uid, bookId: bookId, pageId: pageId, onChange: onChange)
        case .file:
            FileBlockView(block: $block, uid: uid, bookId: bookId, pageId: pageId, onChange: onChange)
        case .divider:
            DividerBlockView()
        }
    }

    @ViewBuilder
    private var blockContextMenu: some View {
        Button("Move Up", systemImage: "arrow.up") { onMoveUp() }
        Button("Move Down", systemImage: "arrow.down") { onMoveDown() }
        Button("Duplicate", systemImage: "doc.on.doc") { onDuplicate() }
        Divider()
        Menu("Turn Into") {
            ForEach(BlockType.allCases.filter { $0 != block.type && $0 != .image && $0 != .file && $0 != .divider && $0 != .date }, id: \.self) { type in
                Button(type.displayName) { onChangeType(type) }
            }
        }
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive) { onDelete() }
    }
}

// MARK: - TextBlockView
struct TextBlockView: View {
    @Binding var block: Block
    let isFocused: Bool
    let onRequestFocus: () -> Void
    let onAddBelow: (BlockType) -> Void
    let onDelete: () -> Void
    let onChange: (Block) -> Void

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if block.type == .callout {
                calloutWrapper
            } else if block.type == .quote {
                quoteWrapper
            } else {
                textEditor
                    .padding(.vertical, 2)
            }
        }
        .onChange(of: isFocused) { _, focused in
            self.focused = focused
        }
        .onAppear {
            if isFocused { focused = true }
        }
    }

    private var textEditor: some View {
        TextField(placeholder, text: $block.text, axis: .vertical)
            .font(blockFont)
            .focused($focused)
            .onChange(of: block.text) { _, newText in
                if let range = newText.range(of: "@Today", options: .caseInsensitive) {
                    let dateString = Date().fullDateString
                    block.text = newText.replacingCharacters(in: range, with: dateString)
                    onChange(block)
                } else {
                    onChange(block)
                }
            }
            .onTapGesture { onRequestFocus() }
    }

    private var calloutWrapper: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(block.calloutIcon)
                .font(.title3)
            textEditor
        }
        .padding(12)
        .background(Color(.secondarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var quoteWrapper: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(Color(.separator))
                .frame(width: 3)
                .clipShape(Capsule())
            textEditor
                .italic()
                .foregroundColor(.secondary)
        }
    }

    private var placeholder: String {
        switch block.type {
        case .h1: return "Heading 1"
        case .h2: return "Heading 2"
        case .h3: return "Heading 3"
        case .callout: return "Callout text…"
        case .quote: return "Quote…"
        default: return "Type something, or '/' for commands"
        }
    }

    private var blockFont: Font {
        switch block.type {
        case .h1: return .system(size: 28, weight: .bold)
        case .h2: return .system(size: 22, weight: .semibold)
        case .h3: return .system(size: 18, weight: .semibold)
        default: return .system(size: 16)
        }
    }
}

// MARK: - DateBlockView
struct DateBlockView: View {
    @Binding var block: Block
    let onChange: (Block) -> Void
    @State private var showPicker = false

    var body: some View {
        Button {
            showPicker = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .foregroundColor(Constants.Colors.accent)
                Text((block.selectedDate ?? Date()).fullDateString)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Constants.Colors.accent)
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showPicker) {
            DatePickerSheet(date: Binding(
                get: { block.selectedDate ?? Date() },
                set: {
                    block.selectedDate = $0
                    onChange(block)
                }
            ))
        }
    }
}

struct DatePickerSheet: View {
    @Binding var date: Date
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker("Select Date", selection: $date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding()
                .navigationTitle("Select Date")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - ImageBlockView
struct ImageBlockView: View {
    @Binding var block: Block
    let uid: String
    let bookId: String
    let pageId: String
    let onChange: (Block) -> Void

    @State private var pickerItem: PhotosPickerItem?
    @State private var isUploading = false
    @State private var showFullscreen = false
    @State private var showSizeMenu = false

    var body: some View {
        Group {
            if let urlString = block.imageURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: imageMaxWidth)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .onTapGesture { showFullscreen = true }
                            .contextMenu {
                                Menu("Resize") {
                                    Button("Small")      { block.imageSize = .small;    onChange(block) }
                                    Button("Medium")     { block.imageSize = .medium;   onChange(block) }
                                    Button("Full Width") { block.imageSize = .fullWidth; onChange(block) }
                                }
                            }
                            .fullScreenCover(isPresented: $showFullscreen) {
                                FullscreenImageView(url: url)
                            }
                    case .failure:
                        imagePlaceholder(label: "Failed to load")
                    default:
                        ProgressView().frame(height: 120)
                    }
                }
            } else if isUploading {
                ProgressView("Uploading…")
                    .frame(height: 80)
            } else {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    imagePlaceholder(label: "Tap to add image")
                }
                .onChange(of: pickerItem) { _, item in
                    guard let item else { return }
                    Task { await uploadImage(item) }
                }
            }
        }
    }

    private var imageMaxWidth: CGFloat? {
        switch block.imageSize {
        case .small:     return 180
        case .medium:    return 340
        case .fullWidth: return nil
        }
    }

    private func imagePlaceholder(label: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "photo")
                .font(.title2)
            Text(label)
                .font(.subheadline)
        }
        .foregroundColor(.secondary)
        .frame(maxWidth: .infinity)
        .frame(height: 80)
        .background(Color(.secondarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func uploadImage(_ item: PhotosPickerItem) async {
        isUploading = true
        defer { isUploading = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let uiImage = UIImage(data: data)
            else { return }
            let result = try await StorageService.shared.uploadImage(uiImage, uid: uid, pageId: pageId)
            block.imageURL = result.url
            block.imageStoragePath = result.path
            onChange(block)
        } catch {}
    }
}

// MARK: - FullscreenImageView
struct FullscreenImageView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFit()
                }
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .foregroundColor(.white)
                    .padding(20)
            }
        }
    }
}

// MARK: - FileBlockView
struct FileBlockView: View {
    @Binding var block: Block
    let uid: String
    let bookId: String
    let pageId: String
    let onChange: (Block) -> Void

    @State private var showPicker = false
    @State private var isUploading = false

    var body: some View {
        Group {
            if let fileName = block.fileName {
                // File card
                HStack(spacing: 12) {
                    Image(systemName: (block.fileExtension ?? "").fileIcon)
                        .font(.title2)
                        .foregroundColor(Constants.Colors.accent)
                        .frame(width: 44, height: 44)
                        .background(Constants.Colors.accent.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(fileName)
                            .font(.system(size: 15, weight: .medium))
                            .lineLimit(1)
                        if let size = block.fileSizeBytes {
                            Text(size.formattedFileSize)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()

                    if let urlString = block.fileURL, let url = URL(string: urlString) {
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundColor(Constants.Colors.accent)
                        }
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else if isUploading {
                ProgressView("Uploading file…").frame(height: 60)
            } else {
                Button {
                    showPicker = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "paperclip")
                        Text("Tap to attach file")
                    }
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .background(Color(.secondarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .sheet(isPresented: $showPicker) {
                    DocumentPickerView { url in
                        Task { await uploadFile(url: url) }
                    }
                }
            }
        }
    }

    private func uploadFile(url: URL) async {
        isUploading = true
        defer { isUploading = false }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let data = try Data(contentsOf: url)
            let ext = url.pathExtension
            let mime = mimeType(for: ext)
            let result = try await StorageService.shared.uploadFile(
                data: data, fileName: url.lastPathComponent,
                mimeType: mime, uid: uid, pageId: pageId
            )
            block.fileName = url.lastPathComponent
            block.fileURL = result.url
            block.fileStoragePath = result.path
            block.fileSizeBytes = Int64(data.count)
            block.fileExtension = ext
            onChange(block)
        } catch {}
    }

    private func mimeType(for ext: String) -> String {
        switch ext.lowercased() {
        case "pdf": return "application/pdf"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "doc", "docx": return "application/msword"
        default: return "application/octet-stream"
        }
    }
}

// MARK: - DocumentPickerView
struct DocumentPickerView: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data, .item])
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first { onPick(url) }
        }
    }
}

// MARK: - DividerBlockView
struct DividerBlockView: View {
    var body: some View {
        Divider()
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
    }
}
