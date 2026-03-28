import SwiftUI

struct FormattingState {
    var isBold = false
    var isItalic = false
    var isUnderline = false
    var isStrikethrough = false
    var textColor: String? = nil
    var highlightColor: String? = nil
}

struct FormattingToolbar: View {
    @Binding var state: FormattingState
    let onApply: (FormattingAction) -> Void

    @State private var showTextColors = false
    @State private var showHighlightColors = false

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                // Bold
                FormatButton(
                    label: "B",
                    isActive: state.isBold,
                    font: .system(size: 16, weight: .bold)
                ) { onApply(.bold) }

                // Italic
                FormatButton(
                    label: "I",
                    isActive: state.isItalic,
                    font: .system(size: 16, weight: .regular).italic()
                ) { onApply(.italic) }

                // Underline
                FormatButton(
                    label: "U",
                    isActive: state.isUnderline,
                    font: .system(size: 16, weight: .regular)
                ) { onApply(.underline) }

                // Strikethrough
                FormatButton(
                    label: "S̶",
                    isActive: state.isStrikethrough,
                    font: .system(size: 16, weight: .regular)
                ) { onApply(.strikethrough) }

                Divider().frame(height: 24).padding(.horizontal, 4)

                // Text Color
                Menu {
                    colorPickerMenu(colors: Constants.Colors.textColors, action: { onApply(.textColor($0)) })
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "textformat")
                            .font(.system(size: 15))
                        Circle()
                            .fill(Color(hex: state.textColor ?? "#000000") ?? .primary)
                            .frame(width: 8, height: 8)
                    }
                    .frame(width: 44, height: 32)
                    .background(Color(.secondarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .foregroundColor(.primary)

                // Highlight Color
                Menu {
                    colorPickerMenu(colors: Constants.Colors.highlightColors, action: { onApply(.highlight($0)) })
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "highlighter")
                            .font(.system(size: 15))
                        Circle()
                            .fill(Color(hex: state.highlightColor ?? "#FFF9C4") ?? .yellow.opacity(0.4))
                            .frame(width: 8, height: 8)
                    }
                    .frame(width: 44, height: 32)
                    .background(Color(.secondarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .foregroundColor(.primary)

                Divider().frame(height: 24).padding(.horizontal, 4)

                // Clear formatting
                Button {
                    onApply(.clearFormatting)
                } label: {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 15))
                        .frame(width: 36, height: 32)
                        .background(Color(.secondarySystemFill))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 8, y: 2)
    }

    @ViewBuilder
    private func colorPickerMenu(colors: [String], action: @escaping (String) -> Void) -> some View {
        ForEach(colors, id: \.self) { hex in
            Button {
                action(hex)
            } label: {
                Label(hex, systemImage: "circle.fill")
            }
        }
        Divider()
        Button("Clear Color") { action("") }
    }
}

// MARK: - Formatting Actions
enum FormattingAction {
    case bold, italic, underline, strikethrough
    case textColor(String)
    case highlight(String)
    case clearFormatting
}

// MARK: - Format Button
struct FormatButton: View {
    let label: String
    let isActive: Bool
    let font: Font
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(font)
                .frame(width: 36, height: 32)
                .background(isActive ? Constants.Colors.accent.opacity(0.15) : Color(.secondarySystemFill))
                .foregroundColor(isActive ? Constants.Colors.accent : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }
}
