import SwiftUI

struct AddBlockMenu: View {
    let onSelect: (BlockType) -> Void
    @Environment(\.dismiss) private var dismiss

    private let sections: [(String, [BlockType])] = [
        ("Text", [.body, .h1, .h2, .h3, .quote, .callout]),
        ("Media", [.image, .file]),
        ("Other",  [.date, .divider])
    ]

    var body: some View {
        NavigationStack {
            List {
                ForEach(sections, id: \.0) { section in
                    Section(section.0) {
                        ForEach(section.1, id: \.self) { type in
                            Button {
                                onSelect(type)
                                dismiss()
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: type.icon)
                                        .font(.system(size: 16))
                                        .foregroundColor(Constants.Colors.accent)
                                        .frame(width: 32, height: 32)
                                        .background(Constants.Colors.accent.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    Text(type.displayName)
                                        .font(.system(size: 16))
                                        .foregroundColor(.primary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add Block")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
