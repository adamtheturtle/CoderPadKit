import Foundation
import PaginatedRESTClient

/// A pending export is distinct from a successfully generated empty file.
public nonisolated enum ReviewResult<Value: Sendable>: Sendable {
    case preparing
    case ready(Value)
}

public nonisolated struct PadArtifactIndex: Decodable, Sendable {
    enum CodingKeys: String, CodingKey {
        case pad
        case version
        case generatedAt = "generated_at"
        case artifacts
    }

    public struct Artifact: Decodable, Sendable {
        enum CodingKeys: String, CodingKey {
            case name
            case kind
            case signedURL = "signed_url"
            case contentType = "content_type"
            case bytes
            case sha256
        }

        public let name: String
        public let kind: String
        public let signedURL: URL?
        public let contentType: String?
        public let bytes: Int?
        public let sha256: String?
    }

    public let pad: String
    public let version: Int
    public let generatedAt: String
    public let artifacts: [Artifact]
}

public nonisolated struct ExternalQuestion: Codable, Sendable {
    enum CodingKeys: String, CodingKey {
        case questionID = "question_id"
        case language
        case title
        case contents
        case fileContents = "file_contents"
        case candidateInstructions = "candidate_instructions"
        case solution
        case projectTemplateVersion = "project_template_version"
        case customDatabaseID = "custom_database_id"
        case aiAssistEnabled = "ai_assist_enabled"
    }

    public var questionID: String
    public var language: String
    public var title: String?
    public var contents: String?
    public var fileContents: [[String: JSONValue]]?
    public var candidateInstructions: [[String: JSONValue]]?
    public var solution: String?
    public var projectTemplateVersion: String?
    public var customDatabaseID: Int?
    public var aiAssistEnabled: Bool?

    public init(id: String, language: String) {
        questionID = id
        self.language = language
    }
}

public nonisolated struct ContentPage: Decodable, Sendable {
    enum CodingKeys: String, CodingKey {
        case items
        case nextPage = "next_page"
        case total
    }

    public struct Item: Decodable, Sendable {
        enum CodingKeys: String, CodingKey {
            case externalID = "external_id"
            case title
            case language
            case visibility
            case status
            case difficultyLevel = "difficulty_level"
            case tags
            case hasPrivateContent = "has_private_content"
            case seenAt = "seen_at"
        }

        public let externalID: String
        public let title: String
        public let language: String?
        public let visibility: String
        public let status: String
        public let difficultyLevel: Int?
        public let tags: [JSONValue]
        public let hasPrivateContent: Bool
        public let seenAt: String
    }

    public let items: [Item]
    public let nextPage: String?
    public let total: Int
    public var nextCursor: String? {
        guard let nextPage else { return nil }
        return URLComponents(string: nextPage)?.queryItems?.first { $0.name == "cursor" }?.value
    }
}

public nonisolated struct ContentVocabulary: Decodable, Sendable {
    enum CodingKeys: String, CodingKey {
        case tags
        case languages
        case projectTemplates = "project_templates"
        case difficulties
        case links
    }

    public let tags: [JSONValue]
    public let languages: [String]
    public let projectTemplates: [JSONValue]
    public let difficulties: [JSONValue]
    public let links: [String: JSONValue]
}

public nonisolated struct PadFeedbackPage: Decodable, Sendable {
    enum CodingKeys: String, CodingKey {
        case padFeedbacks = "pad_feedbacks"
        case total
        case nextPage = "next_page"
    }

    public struct Report: Decodable, Sendable {
        enum CodingKeys: String, CodingKey {
            case id
            case category
            case padID = "pad_id"
            case text
            case option
            case createdAt = "created_at"
        }

        public let id: Int
        public let category: String
        public let padID: String?
        public let text: String?
        public let option: String?
        public let createdAt: String
    }

    public let padFeedbacks: [Report]
    public let total: Int
    public let nextPage: String?
}

public extension CoderPadClient {
    /// Opaque cursors and Base64 file identifiers can contain literal plus signs.
    private func reviewURL(_ path: String, query: [URLQueryItem]) throws -> URL {
        var parts = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false)
        parts?.queryItems = query
        let encoded = parts?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        parts?.percentEncodedQuery = encoded
        guard let url = parts?.url else { throw CoderPadError.decode("Invalid review URL") }
        return url
    }

    private func reviewBody(_ request: RESTRequest) async throws -> Data? {
        let response = try await URLSessionTransport(session: session).response(for: request)
        switch response.statusCode {
        case 200: return response.data
        case 202: return nil
        default: throw CoderPadError.http(response.statusCode, "Review unavailable")
        }
    }

    func padArtifacts(padID: String) async throws -> ReviewResult<PadArtifactIndex> {
        try Self.validatePadID(padID)
        let request = try rest.authorizedRequest(method: "GET", path: "/api/pads/\(padID)/artifacts")
        guard let body = try await reviewBody(request) else { return .preparing }
        return try .ready(JSONDecoder().decode(PadArtifactIndex.self, from: body))
    }

    func environmentFile(id: Int, fileID: String) async throws -> ReviewResult<String> {
        try Self.validatePositiveResourceID(id, kind: "pad environment")
        let query = [URLQueryItem(name: "file_id", value: fileID)]
        let url = try reviewURL("/api/pad_environments/\(id)/file", query: query)
        let request = try rest.authorizedGET(url, headers: ["Accept": "text/plain, application/json"])
        guard let body = try await reviewBody(request) else { return .preparing }
        guard let text = String(data: body, encoding: .utf8) else { throw CoderPadError.decode("Invalid file text") }
        return .ready(text)
    }

    /// Each submission creates a new environment. Do not retry on transport failure.
    func addExternalQuestion(padID: String, question: ExternalQuestion) async throws {
        try Self.validatePadID(padID)
        guard !question.questionID.isEmpty, !question.language.isEmpty,
              question.contents == nil || question.fileContents == nil,
              (question.fileContents?.count ?? 0) <= 400
        else {
            throw CoderPadError.decode("Invalid external question")
        }
        let request = try rest.authorizedRequest(method: "POST", path: "/api/pads/\(padID)/add_question",
                                                 headers: ["Content-Type": "application/json"],
                                                 body: JSONEncoder().encode(question))
        try await rest.performNoContent(request: request)
    }

    func contentItems(library: String = "org", cursor: String? = nil, updatedSince: String? = nil,
                      perPage: Int? = nil) async throws -> ContentPage {
        var query = [URLQueryItem(name: "library", value: library)]
        if let cursor { query.append(URLQueryItem(name: "cursor", value: cursor)) }
        if let updatedSince { query.append(URLQueryItem(name: "updated_since", value: updatedSince)) }
        if let perPage { query.append(URLQueryItem(name: "per_page", value: String(perPage))) }
        let url = try reviewURL("/api/content_items", query: query)
        return try await rest.performWithRetry(ContentPage.self, request: rest.authorizedGET(url))
    }

    func contentVocabulary() async throws -> ContentVocabulary {
        try await rest.fetch(ContentVocabulary.self, path: "/api/content_items/vocabulary")
    }

    func organizationFeedback(page: Int = 1, sort: String? = nil) async throws -> PadFeedbackPage {
        var query = [URLQueryItem(name: "page", value: String(page))]
        if let sort { query.append(URLQueryItem(name: "sort", value: sort)) }
        let url = try reviewURL("/api/organization/pad_feedbacks", query: query)
        return try await rest.performWithRetry(PadFeedbackPage.self, request: rest.authorizedGET(url))
    }
}
