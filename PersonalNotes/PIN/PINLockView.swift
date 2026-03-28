import SwiftUI

struct PINLockView: View {
    @Environment(AppState.self) private var appState

    @State private var digits: [String] = Array(repeating: "", count: Constants.App.pinLength)
    @State private var currentIndex = 0
    @State private var errorMessage = ""
    @State private var shakeTrigger = false
    @State private var isLocked = false
    @State private var lockCountdown = 0
    @State private var lockTimer: Timer?
    @State private var failedAttempts = 0
    @State private var totalFailedAttempts = 0

    private var enteredPin: String { digits.joined() }
    private var isFull: Bool { currentIndex >= Constants.App.pinLength }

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

                    Text("Enter your Folio PIN")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.primary)
                }

                Spacer()

                // Dots
                PINDotsView(filledCount: currentIndex)
                    .shake(trigger: shakeTrigger)
                    .padding(.bottom, 16)

                // Error / countdown
                Text(errorMessage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.red)
                    .frame(height: 20)
                    .padding(.bottom, 32)

                // Numpad
                PINNumpad(isLocked: isLocked) { input in
                    switch input {
                    case .digit(let d): pressDigit(d)
                    case .backspace:    pressBackspace()
                    }
                }
                .padding(.horizontal, 40)

                // Forgot PIN
                Button("Forgot PIN?") {
                    appState.signOut()
                }
                .font(.system(size: 15))
                .foregroundColor(Constants.Colors.accent)
                .padding(.top, 24)
                .padding(.bottom, 40)
            }
        }
    }

    // MARK: - Input
    private func pressDigit(_ d: Int) {
        guard !isLocked, currentIndex < Constants.App.pinLength else { return }
        digits[currentIndex] = "\(d)"
        currentIndex += 1
        HapticFeedback.light()
        if isFull {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { checkPin() }
        }
    }

    private func pressBackspace() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
        digits[currentIndex] = ""
        if !isLocked { errorMessage = "" }
        HapticFeedback.light()
    }

    private func checkPin() {
        guard let saved = KeychainService.shared.loadPin() else { return }
        if enteredPin == saved {
            HapticFeedback.success()
            appState.unlock()
        } else {
            failedAttempts += 1
            totalFailedAttempts += 1

            if totalFailedAttempts >= Constants.App.hardLockAttempts {
                appState.signOut()
                return
            }

            if failedAttempts >= Constants.App.maxPinAttempts {
                startLockout()
            } else {
                let remaining = Constants.App.maxPinAttempts - failedAttempts
                showError("Incorrect PIN. \(remaining) attempt\(remaining == 1 ? "" : "s") remaining.")
            }
        }
    }

    private func startLockout() {
        isLocked = true
        lockCountdown = Int(Constants.App.lockoutDuration)
        updateLockMessage()
        lockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            lockCountdown -= 1
            updateLockMessage()
            if lockCountdown <= 0 {
                lockTimer?.invalidate()
                lockTimer = nil
                isLocked = false
                failedAttempts = 0
                errorMessage = ""
            }
        }
        reset(clearError: false)
    }

    private func updateLockMessage() {
        errorMessage = "Too many attempts. Try again in \(lockCountdown)s."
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
