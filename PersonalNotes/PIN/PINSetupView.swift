import SwiftUI

struct PINSetupView: View {
    enum SetupMode { case create, change }
    let mode: SetupMode

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    // Internal phases for this view
    private enum Phase {
        case verifyOld       // change mode only: verify existing PIN
        case create          // enter new PIN
        case confirm         // re-enter new PIN
    }

    @State private var phase: Phase = .create
    @State private var digits: [String] = Array(repeating: "", count: Constants.App.pinLength)
    @State private var currentIndex = 0
    @State private var firstPin = ""
    @State private var errorMessage = ""
    @State private var shakeTrigger = false

    private var enteredPin: String { digits.joined() }
    private var isFull: Bool { currentIndex >= Constants.App.pinLength }

    var title: String {
        switch phase {
        case .verifyOld: return "Enter current PIN"
        case .create:    return "Create your Folio PIN"
        case .confirm:   return "Confirm your PIN"
        }
    }

    var subtitle: String {
        if !errorMessage.isEmpty { return errorMessage }
        switch phase {
        case .verifyOld: return "Verify your existing PIN to continue"
        case .create:    return "Choose a 6-digit PIN"
        case .confirm:   return "Re-enter your PIN to confirm"
        }
    }

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Constants.Colors.accent)
                            .frame(width: 72, height: 72)
                        Text("F")
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 60)

                    Text(title)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.primary)
                }

                Spacer()

                // Dots
                PINDotsView(filledCount: currentIndex)
                    .shake(trigger: shakeTrigger)
                    .padding(.bottom, 16)

                // Status text
                Text(subtitle)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(errorMessage.isEmpty ? .secondary : .red)
                    .frame(height: 20)
                    .padding(.bottom, 32)

                // Numpad
                PINNumpad(isLocked: false) { input in
                    switch input {
                    case .digit(let d): pressDigit(d)
                    case .backspace:    pressBackspace()
                    }
                }
                .padding(.horizontal, 40)

                if mode == .change {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                        .padding(.top, 24)
                }
                Spacer().frame(height: 40)
            }
        }
        .onAppear {
            phase = mode == .change ? .verifyOld : .create
        }
    }

    // MARK: - Input handling
    private func pressDigit(_ d: Int) {
        guard currentIndex < Constants.App.pinLength else { return }
        digits[currentIndex] = "\(d)"
        currentIndex += 1
        HapticFeedback.light()
        if isFull {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { evaluate() }
        }
    }

    private func pressBackspace() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
        digits[currentIndex] = ""
        errorMessage = ""
        HapticFeedback.light()
    }

    private func evaluate() {
        switch phase {
        case .verifyOld:
            guard let saved = KeychainService.shared.loadPin() else {
                showError("No PIN found.")
                return
            }
            if enteredPin == saved {
                phase = .create
                reset(clearError: true)
            } else {
                showError("Incorrect PIN.")
            }
        case .create:
            firstPin = enteredPin
            phase = .confirm
            reset(clearError: true)
        case .confirm:
            if enteredPin == firstPin {
                _ = KeychainService.shared.savePin(enteredPin)
                HapticFeedback.success()
                if mode == .change {
                    dismiss()
                } else {
                    AppState.shared.pinCreated()
                }
            } else {
                showError("PINs don't match. Try again.")
                firstPin = ""
                phase = .create
            }
        }
    }

    private func showError(_ msg: String) {
        HapticFeedback.error()
        errorMessage = msg
        shakeTrigger.toggle()
        reset(clearError: false)
    }

    private func reset(clearError: Bool) {
        digits = Array(repeating: "", count: Constants.App.pinLength)
        currentIndex = 0
        if clearError { errorMessage = "" }
    }
}

// MARK: - Shared PIN Dots
struct PINDotsView: View {
    let filledCount: Int
    private let total = Constants.App.pinLength

    var body: some View {
        HStack(spacing: 20) {
            ForEach(0..<total, id: \.self) { i in
                Circle()
                    .fill(i < filledCount ? Constants.Colors.accent : Color(.tertiarySystemFill))
                    .frame(width: 18, height: 18)
                    .overlay(
                        Circle().strokeBorder(
                            i < filledCount ? Constants.Colors.accent : Color(.separator),
                            lineWidth: 1.5
                        )
                    )
                    .animation(.spring(response: 0.2), value: filledCount)
            }
        }
    }
}

// MARK: - Numpad
enum NumpadInput {
    case digit(Int)
    case backspace
}

struct PINNumpad: View {
    let isLocked: Bool
    let onInput: (NumpadInput) -> Void

    private let rows: [[Int?]] = [
        [1, 2, 3],
        [4, 5, 6],
        [7, 8, 9],
        [nil, 0, -1]
    ]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 12) {
                    ForEach(rows[rowIndex].indices, id: \.self) { colIndex in
                        if let key = rows[rowIndex][colIndex] {
                            if key == -1 {
                                NumpadKey(label: nil, systemImage: "delete.left", isLocked: isLocked) {
                                    onInput(.backspace)
                                }
                            } else {
                                NumpadKey(label: "\(key)", systemImage: nil, isLocked: isLocked) {
                                    onInput(.digit(key))
                                }
                            }
                        } else {
                            Color.clear.frame(maxWidth: .infinity).frame(height: 72)
                        }
                    }
                }
            }
        }
    }
}

struct NumpadKey: View {
    let label: String?
    let systemImage: String?
    let isLocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let label {
                    Text(label)
                        .font(.system(size: 28, weight: .regular, design: .rounded))
                        .foregroundColor(isLocked ? .secondary : .primary)
                } else if let img = systemImage {
                    Image(systemName: img)
                        .font(.system(size: 22, weight: .regular))
                        .foregroundColor(isLocked ? .secondary : .primary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .background(
                Circle()
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 72, height: 72)
            )
        }
        .buttonStyle(NumpadButtonStyle())
        .disabled(isLocked)
    }
}

struct NumpadButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Circle()
                    .fill(configuration.isPressed ? Color(.tertiarySystemFill) : Color.clear)
                    .frame(width: 72, height: 72)
            )
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
