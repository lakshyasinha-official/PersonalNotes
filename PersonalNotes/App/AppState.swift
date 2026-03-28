import SwiftUI
import FirebaseAuth

enum AppScreen {
    case signIn
    case pinSetup
    case pinLock
    case main
}

@Observable
final class AppState {
    static let shared = AppState()

    // MARK: - Auth
    var currentUser: User?
    var isAuthenticated: Bool { currentUser != nil }

    // MARK: - PIN
    var hasPin: Bool = false
    var isLocked: Bool = true
    var screen: AppScreen = .signIn

    // MARK: - Theme
    var colorScheme: ColorScheme? = nil

    private var backgroundedAt: Date?
    private var authListener: AuthStateDidChangeListenerHandle?

    private init() {
        setupAuthListener()
        loadTheme()
    }

    // MARK: - Auth listener
    private func setupAuthListener() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            self.currentUser = user
            self.updateScreen()
        }
    }

    func updateScreen() {
        if !isAuthenticated {
            screen = .signIn
        } else if !hasPin {
            screen = .pinSetup
        } else if isLocked {
            screen = .pinLock
        } else {
            screen = .main
        }
    }

    // MARK: - Lock / Unlock
    func unlock() {
        isLocked = false
        backgroundedAt = nil
        updateScreen()
    }

    func lock() {
        guard isAuthenticated else { return }
        isLocked = true
        updateScreen()
    }

    func onForeground() {
        guard isAuthenticated, hasPin else { return }
        if let bg = backgroundedAt,
           Date().timeIntervalSince(bg) > Constants.App.backgroundLockDelay {
            lock()
        }
        backgroundedAt = nil
    }

    func onBackground() {
        backgroundedAt = Date()
    }

    // MARK: - Pin lifecycle
    func pinCreated() {
        hasPin = true
        isLocked = false
        updateScreen()
    }

    func signOut() {
        try? Auth.auth().signOut()
        KeychainService.shared.deletePin()
        hasPin = false
        isLocked = true
        currentUser = nil
        screen = .signIn
    }

    // MARK: - Theme
    func setTheme(_ scheme: ColorScheme?) {
        colorScheme = scheme
        let val = scheme == nil ? "system" : (scheme == .dark ? "dark" : "light")
        UserDefaults.standard.set(val, forKey: "appTheme")
    }

    private func loadTheme() {
        switch UserDefaults.standard.string(forKey: "appTheme") {
        case "dark":  colorScheme = .dark
        case "light": colorScheme = .light
        default:      colorScheme = nil
        }
    }

    func refreshPinState() {
        hasPin = KeychainService.shared.hasPin()
    }
}
