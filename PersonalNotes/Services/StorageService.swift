import Foundation
import FirebaseStorage
import UIKit

final class StorageService {
    static let shared = StorageService()
    private let storage = Storage.storage()
    private init() {}

    // MARK: - Image Upload

    func uploadImage(_ image: UIImage, uid: String, pageId: String) async throws -> (url: String, path: String) {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            throw StorageError.compressionFailed
        }
        let fileName = "\(UUID().uuidString).jpg"
        let path = "\(Constants.Storage.images)/\(uid)/\(pageId)/\(fileName)"
        let ref = storage.reference().child(path)

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        _ = try await ref.putDataAsync(data, metadata: metadata)
        let url = try await ref.downloadURL()
        return (url.absoluteString, path)
    }

    // MARK: - File Upload

    func uploadFile(data: Data, fileName: String, mimeType: String, uid: String, pageId: String) async throws -> (url: String, path: String) {
        let path = "\(Constants.Storage.files)/\(uid)/\(pageId)/\(UUID().uuidString)_\(fileName)"
        let ref = storage.reference().child(path)

        let metadata = StorageMetadata()
        metadata.contentType = mimeType

        _ = try await ref.putDataAsync(data, metadata: metadata)
        let url = try await ref.downloadURL()
        return (url.absoluteString, path)
    }

    // MARK: - Delete

    func deleteFile(atPath path: String) async throws {
        try await storage.reference().child(path).delete()
    }

    // MARK: - Download

    func downloadData(fromPath path: String, maxSize: Int64 = 50 * 1024 * 1024) async throws -> Data {
        try await storage.reference().child(path).data(maxSize: maxSize)
    }
}

enum StorageError: LocalizedError {
    case compressionFailed

    var errorDescription: String? {
        switch self {
        case .compressionFailed: return "Failed to compress image."
        }
    }
}
