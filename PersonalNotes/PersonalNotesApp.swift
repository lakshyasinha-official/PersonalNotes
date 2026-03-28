import SwiftUI
import FirebaseCore
import GoogleSignIn

@main
struct FolioApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    private let appState: AppState

    init() {
        // Firebase must be configured before AppState (which starts the Auth listener)
        FirebaseApp.configure()
        appState = AppState.shared
        appState.refreshPinState()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .preferredColorScheme(appState.colorScheme)
        }
    }
}

// MARK: - AppDelegate
@objc final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // FirebaseApp.configure() is called in FolioApp.init() — nothing needed here
        return true
    }

    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        GIDSignIn.sharedInstance.handle(url)
    }
}

// MARK: - Root View
struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            switch appState.screen {
            case .signIn:
                GoogleSignInView()
            case .pinSetup:
                PINSetupView(mode: .create)
            case .pinLock:
                PINLockView()
            case .main:
                LibraryView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.screen)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            appState.onBackground()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            appState.onForeground()
        }
    }
}
