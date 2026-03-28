import SwiftUI

struct PageListView: View {
    let book: Book
    let uid: String
    @Environment(AppState.self) private var appState
    @State private var viewModel = PageListViewModel()
    @State private var editMode: EditMode = .inactive
    @State private var selectedPageIds = Set<String>()
    @State private var showMultiDeleteAlert = false

    private var isEditing: Bool { editMode == .active }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if viewModel.pages.isEmpty {
                    emptyState
                } else {
                    List(selection: $selectedPageIds) {
                        ForEach(viewModel.pages) { page in
                            NavigationLink(value: page) {
                                PageRowView(page: page)
                            }
                            .onLongPressGesture {
                                guard !isEditing else { return }
                                viewModel.pageToDelete = page
                                viewModel.showDeleteAlert = true
                            }
                        }
                    }
                    .listStyle(.plain)
                    .environment(\.editMode, $editMode)
                }
            }
            .navigationTitle(book.title)
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: Page.self) { page in
                PageEditorView(page: page, book: book, uid: uid)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if isEditing {
                        Button("Done") {
                            selectedPageIds.removeAll()
                            editMode = .inactive
                        }
                    } else {
                        Button("Edit") { editMode = .active }
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    if isEditing && !selectedPageIds.isEmpty {
                        Button(role: .destructive) {
                            showMultiDeleteAlert = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                                .foregroundColor(.red)
                        }
                    }
                }
            }

            // FAB — hidden while editing
            if !isEditing {
                Button {
                    Task { await viewModel.createPage() }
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
        .alert("Delete Page?", isPresented: $viewModel.showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let page = viewModel.pageToDelete {
                    Task { await viewModel.deletePage(page) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This page and all its content will be permanently deleted.")
        }
        .alert("Delete \(selectedPageIds.count) page\(selectedPageIds.count == 1 ? "" : "s")?",
               isPresented: $showMultiDeleteAlert) {
            Button("Delete", role: .destructive) {
                let ids = selectedPageIds
                selectedPageIds.removeAll()
                editMode = .inactive
                Task {
                    for page in viewModel.pages where ids.contains(page.id) {
                        await viewModel.deletePage(page)
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .onAppear {
            viewModel.startListening(uid: uid, bookId: book.id)
        }
        .onDisappear { viewModel.stopListening() }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "doc.text")
                .font(.system(size: 64))
                .foregroundColor(book.coverColor.opacity(0.4))
            Text("No Pages Yet")
                .font(.system(size: 22, weight: .semibold))
            Text("Tap + to create your first page")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
    }
}
