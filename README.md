# Folio — Rich-Text Notebook App

A Notion-inspired iOS notebook app built with SwiftUI, Firebase, and Google Sign-In. Features a block-based rich-text editor, Google cloud sync, and a custom 6-digit app-level PIN lock.

---

## Setup Instructions

### 1. Firebase Console Setup

1. Go to [Firebase Console](https://console.firebase.google.com) and create a new project.
2. Add an **iOS app** with bundle ID: `lakshya.sinha.PersonalNotes`
3. Enable the following Firebase services:
   - **Authentication** → Sign-in method → **Google** (enable it)
   - **Firestore Database** → Create in production mode
   - **Storage** → Get started

4. Download `GoogleService-Info.plist` and **replace** the placeholder file at:
   `PersonalNotes/GoogleService-Info.plist`

### 2. Google Sign-In URL Scheme

In Xcode:
1. Select the `PersonalNotes` target → **Info** tab → **URL Types**
2. Add a new URL type:
   - **Identifier**: `com.google.GoogleSignIn`
   - **URL Schemes**: paste the value of `REVERSED_CLIENT_ID` from your `GoogleService-Info.plist`
     (looks like `com.googleusercontent.apps.XXXXXXX-XXXXX`)

### 3. Firestore Security Rules

In Firebase Console → Firestore → Rules, paste:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### 4. Firebase Storage Rules

In Firebase Console → Storage → Rules, paste:

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 5. Swift Package Dependencies

Open the project in Xcode. On first open, Xcode will automatically resolve:
- **Firebase iOS SDK** (≥ 11.0.0) — `FirebaseAuth`, `FirebaseFirestore`, `FirebaseStorage`
- **GoogleSignIn-iOS** (≥ 7.0.0)

If packages don't resolve automatically: **File → Packages → Resolve Package Versions**

---

## How to Run

1. Complete all setup steps above
2. Open `PersonalNotes.xcodeproj` in Xcode
3. Select a simulator or physical device (iOS 18+)
4. Build & Run (`⌘R`)

---

## Architecture

```
Folio/
├── App/
│   ├── PersonalNotesApp.swift   Entry point (FolioApp), AppDelegate, RootView
│   └── AppState.swift           Global observable state (auth, lock, theme)
├── Auth/
│   ├── GoogleSignInView.swift   Sign-in screen with custom Google button
│   └── AuthViewModel.swift      Google Sign-In + Firebase Auth logic
├── PIN/
│   ├── PINLockView.swift        Lock screen (custom numpad, lockout timer)
│   ├── PINSetupView.swift       PIN creation + change flow
│   └── PINViewModel.swift       PIN logic, keychain access, attempt tracking
├── Library/
│   ├── LibraryView.swift        Book grid (home screen)
│   ├── BookCardView.swift       Book card component
│   └── LibraryViewModel.swift   Firestore CRUD for books
├── Pages/
│   ├── PageListView.swift       Pages list with drag-reorder
│   ├── PageRowView.swift        Page row component
│   └── PageListViewModel.swift  Firestore CRUD for pages
├── Editor/
│   ├── PageEditorView.swift     Main editor (title + block list)
│   ├── BlockView.swift          Block dispatcher + all block type views
│   ├── FormattingToolbar.swift  Bold/italic/color formatting toolbar
│   ├── AddBlockMenu.swift       "/" block type picker sheet
│   └── EditorViewModel.swift    Block CRUD, auto-save debounce
├── Models/
│   ├── Book.swift               Book data model + Firestore serialization
│   ├── Page.swift               Page data model + Firestore serialization
│   └── Block.swift              Block model (all types) + Firestore serialization
├── Services/
│   ├── FirestoreService.swift   All Firestore reads/writes/listeners
│   ├── StorageService.swift     Firebase Storage upload/download
│   └── KeychainService.swift    PIN keychain storage (Security framework)
├── Settings/
│   └── SettingsView.swift       Profile, PIN change, theme, sign-out
└── Utilities/
    ├── Constants.swift          App-wide constants (colors, keys, timings)
    └── Extensions.swift         Color+Hex, Date formatting, shake effect
```

### Key Architecture Decisions

**`@Observable` + `AppState` singleton**
All global state (auth user, lock state, color scheme) lives in `AppState.shared`, injected via SwiftUI's `@Environment`. Views bind to it reactively.

**PIN stored in iOS Keychain only**
The 6-digit PIN is stored using `SecItemAdd`/`SecItemCopyMatching` with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. It is never sent to Firestore or stored in `UserDefaults`.

**Block-based editor**
Each page is a `[Block]` array. Blocks are stored as individual Firestore documents under `/users/{uid}/books/{bookId}/pages/{pageId}/blocks/{blockId}`. The editor uses `@Binding` to propagate changes back to `EditorViewModel`, which debounces saves by 1.5 seconds.

**Auto-save debounce**
`EditorViewModel.scheduleAutoSave()` cancels any pending `Task` and reschedules a save 1.5 seconds later. This avoids hammering Firestore on every keystroke.

**Background lock**
`AppState` records `backgroundedAt` when the app resigns active. On foreground, if >30 seconds have elapsed, `lock()` is called and the PIN screen is shown.

**Firestore data structure**
```
/users/{uid}/
  books/{bookId}       ← Book metadata
    pages/{pageId}     ← Page metadata
      blocks/{blockId} ← Individual content blocks
```

---

## Feature Checklist

- [x] Google Sign-In via Firebase Auth
- [x] Custom 6-digit PIN lock (no Face ID / Touch ID)
- [x] PIN stored in iOS Keychain
- [x] 5-attempt lockout → 60-second timer
- [x] 10-attempt hard lockout → sign out
- [x] Background re-lock after 30 seconds
- [x] Book grid (library) with cover colors
- [x] Book create / rename / delete
- [x] Page list with drag reorder
- [x] Page create / rename / duplicate / delete
- [x] Block-based editor: H1/H2/H3/Body/Callout/Quote
- [x] Date block with date picker
- [x] Image block (PhotosPicker + Firebase Storage)
- [x] File attachment block (UIDocumentPicker + Firebase Storage)
- [x] Divider block
- [x] Formatting toolbar (Bold / Italic / Underline / Strikethrough / Color / Highlight)
- [x] Auto-save with 1.5s debounce + "Saving…/Saved" indicator
- [x] Emoji icon picker for pages
- [x] Settings: profile, change PIN, lock now, theme, sign out
- [x] Light / Dark / System theme
- [x] Deep indigo accent color (#3D3BF3)
