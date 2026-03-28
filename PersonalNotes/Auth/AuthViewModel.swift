import SwiftUI
import FirebaseAuth
import GoogleSignIn
import FirebaseCore

@Observable
final class AuthViewModel {
    var isLoading = false
    var errorMessage: String?

    func signInWithGoogle() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            guard let clientID = FirebaseApp.app()?.options.clientID else {
                throw AuthError.missingClientID
            }

            let config = GIDConfiguration(clientID: clientID)
            GIDSignIn.sharedInstance.configuration = config

            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootVC = windowScene.windows.first?.rootViewController else {
                throw AuthError.noRootViewController
            }

            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            guard let idToken = result.user.idToken?.tokenString else {
                throw AuthError.missingToken
            }

            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: result.user.accessToken.tokenString
            )
            try await Auth.auth().signIn(with: credential)
            // AppState's auth listener picks up the signed-in user automatically
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

enum AuthError: LocalizedError {
    case missingClientID
    case noRootViewController
    case missingToken

    var errorDescription: String? {
        switch self {
        case .missingClientID: return "Firebase client ID not found. Check GoogleService-Info.plist."
        case .noRootViewController: return "Could not find root view controller."
        case .missingToken: return "Google Sign-In did not return an ID token."
        }
    }
}
