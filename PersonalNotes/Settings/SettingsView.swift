import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var showChangePIN = false
    @State private var showSignOutConfirmation = false
    @State private var selectedTheme: ThemeOption = .system

    enum ThemeOption: String, CaseIterable {
        case light = "Light"
        case dark = "Dark"
        case system = "System"

        var colorScheme: ColorScheme? {
            switch self {
            case .light:  return .light
            case .dark:   return .dark
            case .system: return nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // Profile section
                Section {
                    HStack(spacing: 14) {
                        AsyncImage(url: URL(string: appState.currentUser?.photoURL?.absoluteString ?? "")) { phase in
                            if case .success(let image) = phase {
                                image.resizable().scaledToFill()
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .font(.system(size: 44))
                                    .foregroundColor(Constants.Colors.accent)
                            }
                        }
                        .frame(width: 56, height: 56)
                        .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 3) {
                            Text(appState.currentUser?.displayName ?? "Folio User")
                                .font(.system(size: 17, weight: .semibold))
                            Text(appState.currentUser?.email ?? "")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Security section
                Section("Security") {
                    Button {
                        showChangePIN = true
                    } label: {
                        Label("Change PIN", systemImage: "lock.rotation")
                            .foregroundColor(.primary)
                    }

                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            appState.lock()
                        }
                    } label: {
                        Label("Lock App Now", systemImage: "lock")
                            .foregroundColor(.primary)
                    }
                }

                // Appearance section
                Section("Appearance") {
                    Picker("Theme", selection: $selectedTheme) {
                        ForEach(ThemeOption.allCases, id: \.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedTheme) { _, theme in
                        appState.setTheme(theme.colorScheme)
                    }
                }

                // Account section
                Section("Account") {
                    Button(role: .destructive) {
                        showSignOutConfirmation = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }

                // About section
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Constants.App.version)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("App")
                        Spacer()
                        Text(Constants.App.name)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showChangePIN) {
            PINSetupView(mode: .change)
                .environment(appState)
        }
        .confirmationDialog("Sign Out", isPresented: $showSignOutConfirmation, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) { appState.signOut() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You'll need to sign in again with Google. Your PIN will be cleared.")
        }
        .onAppear {
            selectedTheme = switch appState.colorScheme {
            case .light:  .light
            case .dark:   .dark
            default:      .system
            }
        }
    }
}
