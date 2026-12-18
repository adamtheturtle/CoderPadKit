import Foundation

/// A temporary Screen archive or logo reference.
public nonisolated struct ScreenTemporaryFile: Decodable, Hashable, Sendable {
    public let id: String
}

/// Supported temporary upload media.
public nonisolated enum ScreenUploadType: String, CaseIterable, Sendable {
    case gzip = "application/gzip"
    case png = "image/png"
    case jpeg = "image/jpeg"
    case gif = "image/gif"
}

public nonisolated extension ScreenClient {
    /// The service accepts at most 52,428,800 bytes.
    static let maximumTemporaryFileBytes = 52_428_800

    /// Sends original gzip archive bytes in one request, returning a temporary file ID.
    /// Permission failures use the normal HTTP error contract. Writes are never retried.
    func uploadTemporaryFile(_ archive: Data) async throws -> ScreenTemporaryFile {
        try await uploadTemporaryFile(archive, contentType: .gzip)
    }

    /// Uploads an archive or test logo without converting the original bytes.
    func uploadTemporaryFile(_ content: Data, contentType: ScreenUploadType) async throws -> ScreenTemporaryFile {
        guard content.count <= Self.maximumTemporaryFileBytes else {
            throw CoderPadError.decode("Screen uploads must not exceed 52,428,800 bytes.")
        }
        var request = try authorizedRequest(path: "/temporary-file", method: "POST")
        request.setValue(contentType.rawValue, forHTTPHeaderField: "Content-Type")
        request.setValue(String(content.count), forHTTPHeaderField: "Content-Length")
        request.httpBody = content
        return try await decode(ScreenTemporaryFile.self, from: data(for: request).0)
    }
}
