import SwiftUI

struct BookCardView: View {
    let book: Book
    let onRename: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Cover
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(book.coverColor.gradient)
                .aspectRatio(0.75, contentMode: .fit)

            // Info overlay
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                HStack(spacing: 4) {
                    Image(systemName: "doc.text")
                        .font(.caption2)
                    Text("\(book.pageCount) page\(book.pageCount == 1 ? "" : "s")")
                        .font(.caption2)
                    Spacer()
                    Text(book.updatedAt.relativeDescription)
                        .font(.caption2)
                }
                .foregroundColor(.white.opacity(0.75))
            }
            .padding(14)
        }
        .contextMenu {
            Button("Rename", systemImage: "pencil") { onRename() }
            Button("Delete", systemImage: "trash", role: .destructive) { onDelete() }
        }
    }
}

// MARK: - Press animation button style
struct BookCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}
