import SwiftUI
import FirebaseAuth

struct LibraryView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = LibraryViewModel()
    @State private var showSettings = false
    @State private var selectedBook: Book?
    @State private var renameText = ""

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if viewModel.books.isEmpty && !viewModel.isLoading {
                        emptyState
                    } else {
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(viewModel.books) { book in
                                    NavigationLink(value: book) {
                                        BookCardView(
                                            book: book,
                                            onRename: {
                                                viewModel.bookToRename = book
                                                renameText = book.title
                                                viewModel.showRenameAlert = true
                                            },
                                            onDelete: {
                                                viewModel.bookToDelete = book
                                                viewModel.showDeleteAlert = true
                                            }
                                        )
                                    }
                                    .buttonStyle(BookCardButtonStyle())
                                }
                            }
                            .padding(16)
                            .padding(.bottom, 80)
                        }
                    }
                }
                .navigationTitle("Library")
                .navigationDestination(for: Book.self) { book in
                    PageListView(book: book, uid: appState.currentUser?.uid ?? "")
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "person.circle")
                                .font(.system(size: 20))
                        }
                    }
                }

                // FAB
                Button {
                    viewModel.newBookTitle = ""
                    viewModel.newBookColor = Constants.Colors.bookPalette.first ?? "#3D3BF3"
                    viewModel.showCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Constants.Colors.accent)
                        .clipShape(Circle())
                        .shadow(color: Constants.Colors.accent.opacity(0.4), radius: 8, y: 4)
                }
                .padding(20)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $viewModel.showCreateSheet) {
            CreateBookSheet(viewModel: viewModel)
        }
        .alert("Rename Book", isPresented: $viewModel.showRenameAlert) {
            TextField("Book title", text: $renameText)
            Button("Rename") {
                if let book = viewModel.bookToRename {
                    Task { await viewModel.renameBook(book, newTitle: renameText) }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete Book?", isPresented: $viewModel.showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let book = viewModel.bookToDelete {
                    Task { await viewModel.deleteBook(book) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the book and all its pages.")
        }
        .onAppear {
            if let uid = appState.currentUser?.uid {
                viewModel.startListening(uid: uid)
            }
        }
        .onDisappear { viewModel.stopListening() }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "books.vertical")
                .font(.system(size: 64))
                .foregroundColor(Constants.Colors.accent.opacity(0.4))
            Text("No Books Yet")
                .font(.system(size: 22, weight: .semibold))
            Text("Tap + to create your first book")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
    }
}

// MARK: - Create Book Sheet
struct CreateBookSheet: View {
    @Bindable var viewModel: LibraryViewModel
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let columns = Array(repeating: GridItem(.flexible()), count: 6)

    var body: some View {
        NavigationStack {
            Form {
                Section("Book Title") {
                    TextField("Enter title…", text: $viewModel.newBookTitle)
                }
                Section("Cover Color") {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(Constants.Colors.bookPalette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex) ?? .indigo)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .strokeBorder(.white, lineWidth: viewModel.newBookColor == hex ? 3 : 0)
                                )
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color(hex: hex) ?? .indigo, lineWidth: viewModel.newBookColor == hex ? 2 : 0)
                                        .padding(-1)
                                )
                                .onTapGesture { viewModel.newBookColor = hex }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("New Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        if let uid = appState.currentUser?.uid {
                            Task {
                                await viewModel.createBook(uid: uid)
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.newBookTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
